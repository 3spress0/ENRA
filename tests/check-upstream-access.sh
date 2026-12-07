#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

export ENRA_SOURCE_ONLY=true
export ENRA_CONFIG_DIR="$TMP_DIR/etc"
export ENRA_CONFIG_FILE="$TMP_DIR/etc/enra.conf"
export ENRA_TEST_ROOT="$ROOT_DIR"
mkdir -p "$ENRA_CONFIG_DIR" "$TMP_DIR/bin"

cat > "$ENRA_CONFIG_FILE" <<'EOF'
NETWORK_MODE=routed
ACCESS_MODE=wifi
WIFI_IF=wlan0
WIFI_MAC=02:00:00:00:00:01
UPLINK_IF=ens35
UPLINK_MAC=02:00:00:00:00:35
SSID=ENRA
SSID_HEX=454e5241
COUNTRY_CODE=NL
BAND=2.4
CHANNEL=6
SECURITY=transition
AP_GATEWAY=10.42.0.1
AP_PREFIX=24
AP_NETWORK=10.42.0.0/24
DHCP_START=10.42.0.50
DHCP_END=10.42.0.200
DNS_UPSTREAM=1.1.1.1
DRIVER_MODULE=
AUTO_DISCOVER_WIFI=true
AUTO_UP_INTERFACES=true
AUTO_UP_EXCLUDE=
AUTO_ADD_INTERFACES=true
ALLOW_INTER_SEGMENT_TRAFFIC=false
SEGMENT_ALLOW_PAIRS=()
UPSTREAM_ACCESS_RULES=()
DHCP_RESERVATIONS=()
SEGMENT_IFACES=(wlan0 ens33 ens34)
SEGMENT_MACS=(02:00:00:00:00:01 02:00:00:00:00:33 02:00:00:00:00:34)
SEGMENT_NAMES=(Wi-Fi Ethernet-1 Ethernet-2)
SEGMENT_GATEWAYS=(10.42.0.1 10.43.0.1 10.44.0.1)
SEGMENT_PREFIXES=(24 24 24)
SEGMENT_NETWORKS=(10.42.0.0/24 10.43.0.0/24 10.44.0.0/24)
SEGMENT_DHCP_STARTS=(10.42.0.50 10.43.0.50 10.44.0.50)
SEGMENT_DHCP_ENDS=(10.42.0.200 10.43.0.200 10.44.0.200)
EOF
chmod 600 "$ENRA_CONFIG_FILE"

cat > "$TMP_DIR/bin/ip" <<'EOF'
#!/usr/bin/env bash
case "$*" in
    "-4 route get 192.168.150.1")
        printf '%s\n' "192.168.150.1 dev ens35 src 192.168.150.130"
        ;;
    "-4 route get 198.51.100.1")
        printf '%s\n' "198.51.100.1 dev ens34 src 10.44.0.1"
        ;;
    *)
        printf 'Unexpected ip invocation: %s\n' "$*" >&2
        exit 2
        ;;
esac
EOF

cat > "$TMP_DIR/bin/systemctl" <<'EOF'
#!/usr/bin/env bash
case "$*" in
    "is-active --quiet enra-network.service")
        exit 0
        ;;
    "restart enra-network.service")
        [[ "${ENRA_TEST_SYSTEMCTL_FAIL:-0}" != "1" ]]
        ;;
    *)
        exit 0
        ;;
esac
EOF
chmod +x "$TMP_DIR/bin/ip" "$TMP_DIR/bin/systemctl"
export PATH="$TMP_DIR/bin:$PATH"

fail() { printf '[FAIL] %s\n' "$*" >&2; exit 1; }
pass() { printf '[PASS] %s\n' "$*"; }

run_access() {
    bash -c '
        source "$ENRA_TEST_ROOT/enra.sh"
        require_root() { :; }
        require_systemd() { :; }
        setup_access "$@"
    ' enra-test "$@"
}

run_rebind() {
    bash -c '
        source "$ENRA_TEST_ROOT/enra.sh"
        UPSTREAM_ACCESS_RULES=("192.168.150.1|ens34|10.44.0.116|tcp|22")
        rebind_upstream_access_interface ens34 lan0
        [[ "${UPSTREAM_ACCESS_RULES[0]}" == "192.168.150.1|lan0|10.44.0.116|tcp|22" ]]
    '
}

run_access allow 192.168.150.1 ens34 10.44.0.116 tcp 22 ||
    fail "Could not add a TCP access rule"
grep -Fq 'UPSTREAM_ACCESS_RULES=([0]=192.168.150.1\|ens34\|10.44.0.116\|tcp\|22' "$ENRA_CONFIG_FILE" ||
    fail "TCP access rule was not persisted"
pass "TCP rule is saved in the main ENRA configuration"

run_access allow 192.168.150.1 ens34 10.44.0.116 udp 1883 ||
    fail "Could not add a UDP access rule"
run_access allow 192.168.150.1 ens34 10.44.0.116 icmp ||
    fail "Could not add an ICMP access rule"
access_list="$(run_access list)" || fail "Could not list upstream access rules"
grep -Fq '192.168.150.1' <<< "$access_list" || fail "Source IP missing from access list"
grep -Fq '10.44.0.116' <<< "$access_list" || fail "Destination IP missing from access list"
grep -Fq 'tcp' <<< "$access_list" || fail "TCP protocol missing from access list"
grep -Fq '1883' <<< "$access_list" || fail "UDP port missing from access list"
grep -Fq 'icmp' <<< "$access_list" || fail "ICMP protocol missing from access list"
pass "TCP, UDP and ICMP rules are listed with exact endpoints"

if run_access allow 192.168.150.1 ens34 10.44.0.116 tcp 22 >/dev/null 2>&1; then
    fail "Duplicate access rule was accepted"
fi
pass "Duplicate access rules are rejected"

if run_access allow 192.168.150.1 ens34 10.45.0.116 tcp 22 >/dev/null 2>&1; then
    fail "Destination outside the selected segment was accepted"
fi
pass "Destinations outside the selected segment are rejected"

if run_access allow 198.51.100.1 ens34 10.44.0.116 tcp 22 >/dev/null 2>&1; then
    fail "Source routed through a LAN segment was accepted"
fi
pass "Sources not routed through the ENRA uplink are rejected"

if run_access allow 192.168.150.1 ens34 10.44.0.116 tcp 0 >/dev/null 2>&1; then
    fail "TCP destination port zero was accepted"
fi
if run_access allow 192.168.150.1 ens34 10.44.0.116 icmp 8 >/dev/null 2>&1; then
    fail "ICMP rule with a port was accepted"
fi
pass "Invalid ports and protocol arguments are rejected"

run_rebind || fail "Access rules were not rebound when a segment interface was renamed"
pass "Access rules follow the configured segment when its interface is renamed"

printf '%s\n' 'UPSTREAM_ACCESS_RULES+=( "192.168.150.1|oldens|172.16.0.5|tcp|2222" )' >> "$ENRA_CONFIG_FILE"
run_access remove 192.168.150.1 oldens 172.16.0.5 tcp 2222 ||
    fail "Could not remove a stale rule for a former segment"
pass "Stale rules can be removed after a segment subnet or interface changes"

run_access remove 192.168.150.1 ens34 10.44.0.116 udp 1883 ||
    fail "Could not remove a UDP access rule"
access_list="$(run_access list)"
if grep -Fq '1883' <<< "$access_list"; then
    fail "Removed UDP rule remains in the access list"
fi
pass "Removing a rule updates persistent configuration"

before="$TMP_DIR/config.before"
cp -a "$ENRA_CONFIG_FILE" "$before"
export ENRA_TEST_SYSTEMCTL_FAIL=1
if run_access allow 192.168.150.1 ens34 10.44.0.116 tcp 443 >/dev/null 2>&1; then
    fail "Access rule was accepted after firewall restart failure"
fi
unset ENRA_TEST_SYSTEMCTL_FAIL
cmp -s "$before" "$ENRA_CONFIG_FILE" || fail "Failed firewall restart did not restore the previous configuration"
pass "Failed firewall restart rolls back the access-rule configuration"

printf 'ENRA upstream access checks passed.\n'
