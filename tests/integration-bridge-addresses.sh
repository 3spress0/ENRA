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
namespace="enra-bridge-$$"
helper="$(mktemp)"

cleanup() {
    ip netns del "$namespace" >/dev/null 2>&1 || true
    rm -f "$helper"
}
trap cleanup EXIT

awk '
    /^move_global_addresses\(\) \{/ { active = 1 }
    active { print }
    active && /^}/ { exit }
' "$ENRA_SCRIPT" > "$helper"

grep -q '^move_global_addresses() {$' "$helper" || {
    printf '[FAIL] Could not extract move_global_addresses().\n' >&2
    exit 1
}

ip netns add "$namespace"
ip -n "$namespace" link add br-enra type bridge
ip -n "$namespace" link add enra-test0 type veth peer name enra-peer0
ip -n "$namespace" link set lo up
ip -n "$namespace" link set br-enra up
ip -n "$namespace" address add 10.60.0.1/24 dev enra-test0
ip -n "$namespace" -6 address add fd00:60::1/64 dev enra-test0

ip netns exec "$namespace" bash -c '
    set -Eeuo pipefail
    source "$1"
    move_global_addresses enra-test0 br-enra
' _ "$helper"

for expected in "10.60.0.1/24" "fd00:60::1/64"; do
    if ip -n "$namespace" -o address show dev enra-test0 | awk '{print $4}' | grep -Fxq "$expected"; then
        printf '[FAIL] %s remained on the bridge port.\n' "$expected" >&2
        exit 1
    fi
    if ! ip -n "$namespace" -o address show dev br-enra | awk '{print $4}' | grep -Fxq "$expected"; then
        printf '[FAIL] %s was not moved to br-enra.\n' "$expected" >&2
        exit 1
    fi
done
printf '[PASS] Static IPv4 and IPv6 addresses move from the Ethernet port to br-enra.\n'

# The operation must be safe to repeat after an interrupted/reconciled start.
ip netns exec "$namespace" bash -c '
    set -Eeuo pipefail
    source "$1"
    move_global_addresses enra-test0 br-enra
' _ "$helper"

ip -n "$namespace" link set enra-test0 master br-enra
ip -n "$namespace" link set enra-test0 up
ip -n "$namespace" link set enra-peer0 up
ip -n "$namespace" link set enra-test0 nomaster

ip netns exec "$namespace" bash -c '
    set -Eeuo pipefail
    source "$1"
    move_global_addresses br-enra enra-test0
' _ "$helper"

for expected in "10.60.0.1/24" "fd00:60::1/64"; do
    if ip -n "$namespace" -o address show dev br-enra | awk '{print $4}' | grep -Fxq "$expected"; then
        printf '[FAIL] %s remained on br-enra after restoration.\n' "$expected" >&2
        exit 1
    fi
    if ! ip -n "$namespace" -o address show dev enra-test0 | awk '{print $4}' | grep -Fxq "$expected"; then
        printf '[FAIL] %s was not restored to the Ethernet port.\n' "$expected" >&2
        exit 1
    fi
done

printf '[PASS] Bridge stop restores IPv4 and IPv6 addresses to the Ethernet port.\n'
