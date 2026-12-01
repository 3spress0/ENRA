#!/usr/bin/env bash
set -Eeuo pipefail

if [[ "$EUID" -ne 0 ]]; then
    printf 'Run this integration test as root.\n' >&2
    exit 1
fi

for command in ip nft ping sysctl; do
    command -v "$command" >/dev/null 2>&1 || {
        printf 'Missing test dependency: %s\n' "$command" >&2
        exit 1
    }
done

suffix="$$"
router="enra-pair-router-$suffix"
pc="enra-pair-pc-$suffix"
pi="enra-pair-pi-$suffix"
wifi="enra-pair-wifi-$suffix"
guest="enra-pair-guest-$suffix"
namespaces=("$router" "$pc" "$pi" "$wifi" "$guest")

cleanup() {
    local namespace
    for namespace in "${namespaces[@]}"; do
        ip netns del "$namespace" >/dev/null 2>&1 || true
    done
}
trap cleanup EXIT

for namespace in "${namespaces[@]}"; do
    ip netns add "$namespace"
    ip -n "$namespace" link set lo up
done

create_link() {
    local router_if="$1" peer_if="$2" peer_ns="$3"
    ip link add "$router_if" type veth peer name "$peer_if"
    ip link set "$router_if" netns "$router"
    ip link set "$peer_if" netns "$peer_ns"
}

create_link r-pc c-pc "$pc"
create_link r-pi c-pi "$pi"
create_link r-wifi c-wifi "$wifi"
create_link r-guest c-guest "$guest"

ip -n "$router" address add 10.43.0.1/24 dev r-pc
ip -n "$router" address add 10.44.0.1/24 dev r-pi
ip -n "$router" address add 10.42.0.1/24 dev r-wifi
ip -n "$router" address add 10.45.0.1/24 dev r-guest

ip -n "$pc" address add 10.43.0.10/24 dev c-pc
ip -n "$pi" address add 10.44.0.10/24 dev c-pi
ip -n "$wifi" address add 10.42.0.10/24 dev c-wifi
ip -n "$guest" address add 10.45.0.10/24 dev c-guest

for pair in "$router:r-pc" "$router:r-pi" "$router:r-wifi" "$router:r-guest" \
            "$pc:c-pc" "$pi:c-pi" "$wifi:c-wifi" "$guest:c-guest"; do
    namespace="${pair${:*}"
    iface="${pair#*:}"
    ip -n "$namespace" link set "$iface" up
done

ip -n "$pc" route add default via 10.43.0.1
ip -n "$pi" route add default via 10.44.0.1
ip -n "$wifi" route add default via 10.42.0.1
ip -n "$guest" route add default via 10.45.0.1
ip netns exec "$router" sysctl -q -w net.ipv4.ip_forward=1

apply_firewall() {
    local policy="$1" pair_rules=""
    case "$policy" in
        pair)
            pair_rules=$'        iifname "r-pc" oifname "r-pi" meta nfproto ipv4 ip saddr 10.43.0.0/24 ip daddr 10.44.0.0/24 accept\n'
            pair_rules+=$'        iifname "r-pi" oifname "r-pc" meta nfproto ipv4 ip saddr 10.44.0.0/24 ip daddr 10.43.0.0/24 accept'
            ;;
        all)
            pair_rules='        iifname { "r-pc", "r-pi", "r-wifi", "r-guest" } oifname { "r-pc", "r-pi", "r-wifi", "r-guest" } meta nfproto ipv4 accept'
            ;;
        isolated) ;;
        *) printf 'Unknown policy: %s\n' "$policy" >&2; exit 1 ;;
    esac

    ip netns exec "$router" nft flush ruleset
    ip netns exec "$router" nft -f - <<EOF
table inet enra {
    chain forward {
        type filter hook forward priority filter; policy accept;
        iifname { "r-pc", "r-pi", "r-wifi", "r-guest" } oifname { "r-pc", "r-pi", "r-wifi", "r-guest" } meta nfproto ipv4 jump segment_policy
    }
    chain segment_policy {
        $pair_rules
        iifname { "r-pc", "r-pi", "r-wifi", "r-guest" } drop
        oifname { "r-pc", "r-pi", "r-wifi", "r-guest" } drop
    }
}
EOF
}

pass() { printf '[PASS] %s\n' "$1"; }
fail() { printf '[FAIL] %s\n' "$1" >&2; exit 1; }

expect_success() {
    local description="$1"
    shift
    "$@" >/dev/null 2>&1 && pass "$description" || fail "$description"
}

expect_blocked() {
    local description="$1"
    shift
    if "$@" >/dev/null 2>&1; then
        fail "$description"
    fi
    pass "$description"
}

ping_between() {
    local source="$1" destination="$2"
    ip netns exec "$source" ping -4 -c 1 -W 1 "$destination"
}

apply_firewall isolated
expect_blocked "PC and Pi are isolated when no segment pair is allowed" ping_between "$pc" 10.44.0.10

apply_firewall pair
expect_success "Explicit PC-to-Pi rule permits the requested connection" ping_between "$pc" 10.44.0.10
expect_success "Explicit Pi-to-PC rule permits the reverse connection" ping_between "$pi" 10.43.0.10
expect_blocked "Wi-Fi cannot access the Pi through an unrelated pair rule" ping_between "$wifi" 10.44.0.10
expect_blocked "PC cannot access the guest segment through an unrelated pair rule" ping_between "$pc" 10.45.0.10

apply_firewall all
expect_success "Global allow-all permits Wi-Fi to reach the guest segment" ping_between "$wifi" 10.45.0.10

printf 'Segment-pair firewall integration tests passed.\n'
