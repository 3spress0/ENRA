#!/usr/bin/env bash
set -Eeuo pipefail

if [[ "$EUID" -ne 0 ]]; then
    printf 'Run this integration test as root.\n' >&2
    exit 1
fi

for command in ip ping python3; do
    command -v "$command" >/dev/null 2>&1 || {
        printf 'Missing test dependency: %s\n' "$command" >&2
        exit 1
    }
done

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
ENRA_SCRIPT="$ROOT_DIR/enra.sh"
suffix="$$"
router="enra-mon-router-$suffix"
device_a="enra-mon-a-$suffix"
device_b="enra-mon-b-$suffix"
namespaces=("$router" "$device_a" "$device_b")
tmp="$(mktemp -d)"
monitor_pid=""

cleanup() {
    if [[ -n "$monitor_pid" ]]; then
        kill -INT "$monitor_pid" >/dev/null 2>&1 || true
        wait "$monitor_pid" >/dev/null 2>&1 || true
    fi
    for namespace in "${namespaces[@]}"; do
        ip netns del "$namespace" >/dev/null 2>&1 || true
    done
    rm -rf "$tmp"
}
trap cleanup EXIT

for namespace in "${namespaces[@]}"; do
    ip netns add "$namespace"
    ip -n "$namespace" link set lo up
done

ip link add r-a type veth peer name a0
ip link set r-a netns "$router"
ip link set a0 netns "$device_a"
ip link add r-b type veth peer name b0
ip link set r-b netns "$router"
ip link set b0 netns "$device_b"

ip -n "$router" address add 10.42.0.1/24 dev r-a
ip -n "$router" address add 10.43.0.1/24 dev r-b
ip -n "$device_a" address add 10.42.0.10/24 dev a0
ip -n "$device_b" address add 10.43.0.10/24 dev b0

for pair in "$router:r-a" "$router:r-b" "$device_a:a0" "$device_b:b0"; do
    namespace="${pair%%:*}"
    iface="${pair#*:}"
    ip -n "$namespace" link set "$iface" up
done

ip -n "$device_a" route add default via 10.42.0.1
ip -n "$device_b" route add default via 10.43.0.1
ip netns exec "$router" sysctl -q -w net.ipv4.ip_forward=1

cat > "$tmp/enra.conf" <<'EOF'
NETWORK_MODE="routed"
ACCESS_MODE="wired"
WIFI_IF=""
WIFI_MAC=""
UPLINK_IF="r-up"
UPLINK_MAC=""
SEGMENT_IFACES=("r-a" "r-b")
SEGMENT_MACS=("" "")
SEGMENT_NAMES=("Wi-Fi" "DMZ")
SEGMENT_GATEWAYS=("10.42.0.1" "10.43.0.1")
SEGMENT_PREFIXES=("24" "24")
SEGMENT_NETWORKS=("10.42.0.0/24" "10.43.0.0/24")
SEGMENT_DHCP_STARTS=("10.42.0.50" "10.43.0.50")
SEGMENT_DHCP_ENDS=("10.42.0.200" "10.43.0.200")
EOF

device_a_mac="$(ip -n "$device_a" -o link show dev a0 | awk '{for (i=1;i<=NF;i++) if ($i=="link/ether") {print $(i+1); exit}}')"
device_b_mac="$(ip -n "$device_b" -o link show dev b0 | awk '{for (i=1;i<=NF;i++) if ($i=="link/ether") {print $(i+1); exit}}')"
expiry="$(( $(date +%s) + 3600 ))"
printf '%s %s 10.42.0.10 pico-test *\n%s %s 10.43.0.10 dmz-test *\n' \
    "$expiry" "$device_a_mac" "$expiry" "$device_b_mac" > "$tmp/dnsmasq.leases"

ip netns exec "$router" env ENRA_CONFIG_DIR="$tmp" ENRA_CONFIG_FILE="$tmp/enra.conf" \
    ENRA_DNSMASQ_LEASE_FILE="$tmp/dnsmasq.leases" \
    bash "$ENRA_SCRIPT" devices monitor --duration 5 > "$tmp/monitor.log" 2>&1 &
monitor_pid=$!

sleep 1
ip netns exec "$device_a" ping -4 -c 4 -i 0.2 -W 1 10.43.0.10 >/dev/null
wait "$monitor_pid"
monitor_pid=""

grep -Fq "FORWARDED" "$tmp/monitor.log" || {
    cat "$tmp/monitor.log" >&2
    printf 'The monitor did not report forwarded inter-segment traffic.\n' >&2
    exit 1
}
grep -Fq "10.42.0.10" "$tmp/monitor.log" || {
    cat "$tmp/monitor.log" >&2
    printf 'The monitor did not identify the source device.\n' >&2
    exit 1
}
grep -Fq "10.43.0.10" "$tmp/monitor.log" || {
    cat "$tmp/monitor.log" >&2
    printf 'The monitor did not identify the destination device.\n' >&2
    exit 1
}
grep -Fq "Wi-Fi" "$tmp/monitor.log" || {
    cat "$tmp/monitor.log" >&2
    printf 'The monitor did not identify the source segment.\n' >&2
    exit 1
}
grep -Fq "DMZ" "$tmp/monitor.log" || {
    cat "$tmp/monitor.log" >&2
    printf 'The monitor did not identify the destination segment.\n' >&2
    exit 1
}
grep -Fq "pico-test" "$tmp/monitor.log" || {
    cat "$tmp/monitor.log" >&2
    printf 'The monitor did not identify the source device hostname.\n' >&2
    exit 1
}
grep -Fq "dmz-test" "$tmp/monitor.log" || {
    cat "$tmp/monitor.log" >&2
    printf 'The monitor did not identify the destination device hostname.\n' >&2
    exit 1
}
grep -Fq "$device_a_mac" "$tmp/monitor.log" || {
    cat "$tmp/monitor.log" >&2
    printf 'The monitor did not identify the source device MAC address.\n' >&2
    exit 1
}
grep -Fq "$device_b_mac" "$tmp/monitor.log" || {
    cat "$tmp/monitor.log" >&2
    printf 'The monitor did not identify the destination device MAC address.\n' >&2
    exit 1
}

printf 'Device communication monitor integration test passed.\n'
