#!/usr/bin/env bash
set -Eeuo pipefail

if [[ "$EUID" -ne 0 ]]; then
    printf 'Run this integration test as root.\n' >&2
    exit 1
fi

for command in ip python3; do
    command -v "$command" >/dev/null 2>&1 || {
        printf 'Missing test dependency: %s\n' "$command" >&2
        exit 1
    }
done

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
TMP_DIR="$(mktemp -d)"
router="enra-discovery-router-$$"
pico="enra-discovery-pico-$$"
dmz="enra-discovery-dmz-$$"
namespaces=("$router" "$pico" "$dmz")
relay_pid=""
dmz_pid=""
pico_responder_pid=""

cleanup() {
    [[ -z "$relay_pid" ]] || kill "$relay_pid" >/dev/null 2>&1 || true
    [[ -z "$dmz_pid" ]] || kill "$dmz_pid" >/dev/null 2>&1 || true
    [[ -z "$pico_responder_pid" ]] || kill "$pico_responder_pid" >/dev/null 2>&1 || true
    for namespace in "${namespaces[@]}"; do
        ip netns del "$namespace" >/dev/null 2>&1 || true
    done
    rm -rf "$TMP_DIR"
}
trap cleanup EXIT

for namespace in "${namespaces[@]}"; do
    ip netns add "$namespace"
    ip -n "$namespace" link set lo up
done

ip link add r-wifi type veth peer name p-wifi
ip link set r-wifi netns "$router"
ip link set p-wifi netns "$pico"
ip link add r-dmz type veth peer name d-dmz
ip link set r-dmz netns "$router"
ip link set d-dmz netns "$dmz"

ip -n "$router" address add 10.42.0.1/24 dev r-wifi
ip -n "$router" address add 10.44.0.1/24 dev r-dmz
ip -n "$pico" address add 10.42.0.113/24 dev p-wifi
ip -n "$dmz" address add 10.44.0.116/24 dev d-dmz

for pair in "$router:r-wifi" "$router:r-dmz" "$pico:p-wifi" "$dmz:d-dmz"; do
    namespace="${pair%%:*}"
    iface="${pair#*:}"
    ip -n "$namespace" link set "$iface" up
done

ip netns exec "$router" sysctl -q -w net.ipv4.ip_forward=0
cat > "$TMP_DIR/enra.conf" <<'EOF'
NETWORK_MODE="routed"
ALLOW_INTER_SEGMENT_TRAFFIC=false
SEGMENT_IFACES=("r-wifi" "r-dmz")
SEGMENT_ALLOW_PAIRS=("r-wifi|r-dmz")
EOF

cat > "$TMP_DIR/dmz.py" <<'PY'
import json
import socket
import sys

ready = sys.argv[1]
sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
sock.bind(("0.0.0.0", 5005))
open(ready, "w").close()
sock.settimeout(5)
data, address = sock.recvfrom(1024)
if data != b"DMZ_DISCOVER_V1":
    raise SystemExit("unexpected discovery payload")
probe = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
probe.connect(address)
ip = probe.getsockname()[0]
probe.close()
reply = {"service": "dmz", "ip": ip, "mqtt_port": 1883, "mqtt_user": "test", "mqtt_password": "test"}
sock.sendto(json.dumps(reply).encode(), address)
PY

start_relay() {
    ip netns exec "$router" python3 "$ROOT_DIR/udp_discovery_relay.py" --config "$TMP_DIR/enra.conf" >"$TMP_DIR/relay.log" 2>&1 &
    relay_pid=$!
    for _ in {1..40}; do
        grep -q 'listening on UDP 5005' "$TMP_DIR/relay.log" && return 0
        if ! kill -0 "$relay_pid" 2>/dev/null; then break; fi
        sleep 0.1
    done
    cat "$TMP_DIR/relay.log" >&2
    printf 'Discovery relay did not start.\n' >&2
    return 1
}

start_dmz() {
    local ready="$TMP_DIR/dmz-ready"
    rm -f "$ready"
    ip netns exec "$dmz" python3 "$TMP_DIR/dmz.py" "$ready" >"$TMP_DIR/dmz.log" 2>&1 &
    dmz_pid=$!
    for _ in {1..40}; do
        [[ -f "$ready" ]] && return 0
        if ! kill -0 "$dmz_pid" 2>/dev/null; then break; fi
        sleep 0.1
    done
    cat "$TMP_DIR/dmz.log" >&2
    printf 'DMZ responder did not start.\n' >&2
    return 1
}

run_client() {
    local expected="$1"
    ip netns exec "$pico" python3 - "$expected" <<'PY'
import json
import socket
import sys

expected = sys.argv[1]
sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
sock.setsockopt(socket.SOL_SOCKET, socket.SO_BROADCAST, 1)
sock.settimeout(2.5)
sock.sendto(b"DMZ_DISCOVER_V1", ("10.42.0.255", 5005))
data, _ = sock.recvfrom(1024)
reply = json.loads(data.decode())
assert reply["service"] == "dmz", reply
assert reply["ip"] == expected, reply
assert reply["mqtt_port"] == 1883, reply
assert reply["mqtt_user"] == "test", reply
assert reply["mqtt_password"] == "test", reply
print(reply["ip"])
PY
}

start_relay
start_dmz
run_client 10.44.0.116
wait "$dmz_pid" || true
dmz_pid=""

ip -n "$router" address del 10.44.0.1/24 dev r-dmz
ip -n "$router" address add 10.45.0.1/24 dev r-dmz
ip -n "$dmz" address del 10.44.0.116/24 dev d-dmz
ip -n "$dmz" address add 10.45.0.120/24 dev d-dmz
start_dmz
run_client 10.45.0.120
wait "$dmz_pid" || true
dmz_pid=""

cat > "$TMP_DIR/enra.conf" <<'EOF'
NETWORK_MODE="routed"
UPLINK_IF="r-dmz"
ALLOW_INTER_SEGMENT_TRAFFIC=false
ALLOW_UPSTREAM_SEGMENT_TRAFFIC=false
SEGMENT_IFACES=("r-wifi")
SEGMENT_ALLOW_PAIRS=()
EOF

if ip netns exec "$pico" python3 - <<'PY'
import socket

sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
sock.setsockopt(socket.SOL_SOCKET, socket.SO_BROADCAST, 1)
sock.settimeout(1.25)
sock.sendto(b"DMZ_DISCOVER_V1", ("10.42.0.255", 5005))
try:
    sock.recvfrom(1024)
except TimeoutError:
    raise SystemExit(0)
raise SystemExit("discovery crossed a segment pair that is not allowed")
PY
then
    :
else
    printf 'Discovery was not blocked by the segment-pair policy.\n' >&2
    exit 1
fi

start_dmz
run_client 10.45.0.120
wait "$dmz_pid" || true
dmz_pid=""

cat > "$TMP_DIR/pico-responder.py" <<'PY'
import json
import socket
import sys

ready = sys.argv[1]
sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
sock.bind(("0.0.0.0", 5005))
open(ready, "w").close()
sock.settimeout(5)
data, address = sock.recvfrom(1024)
if data != b"DMZ_DISCOVER_V1":
    raise SystemExit("unexpected discovery payload")
probe = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
probe.connect(address)
ip = probe.getsockname()[0]
probe.close()
sock.sendto(json.dumps({"service": "dmz", "ip": ip, "mqtt_port": 1883}).encode(), address)
PY

start_pico_responder() {
    local ready="$TMP_DIR/pico-ready"
    rm -f "$ready"
    ip netns exec "$pico" python3 "$TMP_DIR/pico-responder.py" "$ready" >"$TMP_DIR/pico.log" 2>&1 &
    pico_responder_pid=$!
    for _ in {1..40}; do
        [[ -f "$ready" ]] && return 0
        if ! kill -0 "$pico_responder_pid" 2>/dev/null; then break; fi
        sleep 0.1
    done
    cat "$TMP_DIR/pico.log" >&2
    printf 'Pico-side responder did not start.\n' >&2
    return 1
}

run_upstream_client() {
    local expected="$1"
    ip netns exec "$dmz" python3 - "$expected" <<'PY'
import json
import socket
import sys

expected = sys.argv[1]
sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
sock.setsockopt(socket.SOL_SOCKET, socket.SO_BROADCAST, 1)
sock.settimeout(1.5)
sock.sendto(b"DMZ_DISCOVER_V1", ("10.45.0.255", 5005))
data, _ = sock.recvfrom(1024)
reply = json.loads(data.decode())
assert reply["service"] == "dmz", reply
assert reply["ip"] == expected, reply
print(reply["ip"])
PY
}

pico_responder_pid=""
start_pico_responder
if run_upstream_client 10.42.0.113 >/dev/null 2>&1; then
    printf 'Upstream-to-segment discovery bypassed the upstream access policy.\n' >&2
    exit 1
fi
wait "$pico_responder_pid" 2>/dev/null || true
pico_responder_pid=""

sed -i 's/ALLOW_UPSTREAM_SEGMENT_TRAFFIC=false/ALLOW_UPSTREAM_SEGMENT_TRAFFIC=true/' "$TMP_DIR/enra.conf"
start_pico_responder
run_upstream_client 10.42.0.113
wait "$pico_responder_pid" 2>/dev/null || true
pico_responder_pid=""

wait "$dmz_pid" 2>/dev/null || true
dmz_pid=""
printf 'UDP discovery relay integration checks passed.\n'
