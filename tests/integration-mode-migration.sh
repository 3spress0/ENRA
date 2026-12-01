#!/usr/bin/env bash
set -Eeuo pipefail

if [[ "$EUID" -ne 0 ]]; then
    printf 'Run this integration test as root.\n' >&2
    exit 1
fi

command -v ip >/dev/null 2>&1 || {
    printf 'Missing test dependency: iproute2.\n' >&2
    exit 1
}

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
ENRA_SCRIPT="$ROOT_DIR/enra.sh"
namespace="enra-migrate-$$"
helper="$(mktemp)"
tmp_dir="$(mktemp -d)"

cleanup() {
    ip netns del "$namespace" >/dev/null 2>&1 || true
    rm -f "$helper"
    rm -rf "$tmp_dir"
}
trap cleanup EXIT

awk '
    /^move_global_addresses\(\) \{/ { active = 1 }
    active { print }
    active && /^}/ { exit }
' "$ENRA_SCRIPT" > "$helper"

awk '
    /^release_previous_bridge_for_routed_mode\(\) \{/ { active = 1 }
    active { print }
    active && /^}/ { exit }
' "$ENRA_SCRIPT" >> "$helper"

grep -q '^move_global_addresses() {$' "$helper" || {
    printf '[FAIL] Could not extract move_global_addresses().\n' >&2
    exit 1
}
grep -q '^release_previous_bridge_for_routed_mode() {$' "$helper" || {
    printf '[FAIL] Could not extract the bridge-to-routed migration function.\n' >&2
    exit 1
}

mkdir -p "$tmp_dir/bin"
cat > "$tmp_dir/bin/systemctl" <<'EOF'
#!/usr/bin/env bash
exit 0
EOF
chmod +x "$tmp_dir/bin/systemctl"

ip netns add "$namespace"
ip -n "$namespace" link add br-enra type bridge
ip -n "$namespace" link add enra-test0 type veth peer name enra-peer0
ip -n "$namespace" link set lo up
ip -n "$namespace" link set br-enra up
ip -n "$namespace" link set enra-test0 master br-enra
ip -n "$namespace" address add 10.60.0.1/24 dev br-enra
ip -n "$namespace" -6 address add fd00:60::1/64 dev br-enra
ip -n "$namespace" link set enra-test0 up
ip -n "$namespace" link set enra-peer0 up

ip netns exec "$namespace" env PATH="$tmp_dir/bin:$PATH" bash -c '
    set -Eeuo pipefail
    die() { printf "[ERROR] %s\\n" "$*" >&2; exit 1; }
    log() { :; }
    success() { :; }
    source "$1"
    PREVIOUS_NETWORK_MODE=bridge
    NETWORK_MODE=routed
    PREVIOUS_BRIDGE_UPLINK_IF=enra-test0
    PREVIOUS_BRIDGE_ADDRESSES=("10.60.0.1/24" "fd00:60::1/64")
    SEGMENT_IFACES=("enra-test0")
    BRIDGE_IF=br-enra
    release_previous_bridge_for_routed_mode
' _ "$helper"

if ip -n "$namespace" link show dev br-enra >/dev/null 2>&1; then
    printf '[FAIL] Previous br-enra bridge still exists.\n' >&2
    exit 1
fi

ip netns exec "$namespace" bash -c '
    set -Eeuo pipefail
    [[ ! -L /sys/class/net/enra-test0/master ]] || {
        printf "[FAIL] Ethernet segment remains attached to a bridge.\\n" >&2
        exit 1
    }
    if ip -o address show dev enra-test0 scope global | grep -q .; then
        printf "[FAIL] Previous bridge IP addresses remain on the routed segment.\\n" >&2
        exit 1
    fi
'

printf '[PASS] Bridge-to-routed migration releases the bridge and clears its IPv4/IPv6 addresses from the reused segment.\n'
