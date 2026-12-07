#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

export ENRA_SOURCE_ONLY=true
export ENRA_CONFIG_DIR="$TMP_DIR/etc"
export ENRA_CONFIG_FILE="$TMP_DIR/etc/enra.conf"
export ENRA_DNSMASQ_FILE="$TMP_DIR/etc/dnsmasq.conf"
export ENRA_DNSMASQ_LEASE_FILE="$TMP_DIR/var/dnsmasq.leases"
export ENRA_TEST_ROOT="$ROOT_DIR"
export ENRA_TEST_SYSTEMCTL_LOG="$TMP_DIR/systemctl.log"
mkdir -p "$ENRA_CONFIG_DIR" "$TMP_DIR/bin" "$TMP_DIR/var"

cat > "$ENRA_CONFIG_FILE" <<'EOF'
NETWORK_MODE=routed
WIFI_IF=wlan0
WIFI_MAC=
UPLINK_IF=ens33
UPLINK_MAC=
SSID=ENRA
SSID_HEX=454e5241
COUNTRY_CODE=NL
BAND=2.4
CHANNEL=6
SECURITY=transition
AP_GATEWAY=192.168.10.1
AP_PREFIX=24
AP_NETWORK=192.168.10.0/24
DHCP_START=192.168.10.100
DHCP_END=192.168.10.200
DNS_UPSTREAM=1.1.1.1
DRIVER_MODULE=
AUTO_DISCOVER_WIFI=true
AUTO_UP_INTERFACES=true
AUTO_UP_EXCLUDE=
AUTO_ADD_INTERFACES=true
ALLOW_INTER_SEGMENT_TRAFFIC=false
SEGMENT_ALLOW_PAIRS=()
DHCP_RESERVATIONS=()
SEGMENT_IFACES=(eth0 eth1)
SEGMENT_MACS=(02:00:00:00:00:10 02:00:00:00:00:20)
SEGMENT_NAMES=(Ethernet-A Ethernet-B)
SEGMENT_GATEWAYS=(192.168.10.1 192.168.20.1)
SEGMENT_PREFIXES=(24 24)
SEGMENT_NETWORKS=(192.168.10.0/24 192.168.20.0/24)
SEGMENT_DHCP_STARTS=(192.168.10.100 192.168.20.100)
SEGMENT_DHCP_ENDS=(192.168.10.200 192.168.20.200)
EOF

cat > "$ENRA_DNSMASQ_FILE" <<'EOF'
# Existing dnsmasq configuration before the test.
EOF
chmod 600 "$ENRA_CONFIG_FILE" "$ENRA_DNSMASQ_FILE"

cat > "$TMP_DIR/bin/systemctl" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$ENRA_TEST_SYSTEMCTL_LOG"
[[ "${ENRA_TEST_SYSTEMCTL_FAIL:-0}" != "1" ]]
EOF

cat > "$TMP_DIR/bin/python3" <<'EOF'
#!/usr/bin/env bash
if [[ "${1:-}" == "-" ]]; then
    shift
    iface="$1"
    network="$2"
    source_ip="$3"
    dhcp_start="$4"
    dhcp_end="$5"
    target="$6"
    printf '%s|%s|%s\n' "$iface" "$network" "$target" >> "$ENRA_TEST_ARP_SCAN_LOG"
    case "$iface:$target" in
        eth0:10.60.0.116)
            printf '%s\n' "10.60.0.116 aa:bb:cc:dd:ee:60 REACHABLE"
            ;;
        eth0:)
            printf '%s\n' "192.168.10.40 aa:bb:cc:dd:ee:40 REACHABLE"
            ;;
        eth1:)
            printf '%s\n' "192.168.20.40 aa:bb:cc:dd:ee:41 REACHABLE"
            ;;
    esac
    exit 0
fi
exec /usr/bin/python3 "$@"
EOF
chmod +x "$TMP_DIR/bin/python3"
export ENRA_TEST_ARP_SCAN_LOG="$TMP_DIR/arp-scan.log"

cat > "$TMP_DIR/bin/ip" <<'EOF'
#!/usr/bin/env bash
case "$*" in
    "-4 route get 192.168.10.25")
        printf '%s\n' "192.168.10.25 dev eth0 src 192.168.10.1"
        ;;
    "-4 route get 192.168.20.25")
        printf '%s\n' "192.168.20.25 dev eth1 src 192.168.20.1"
        ;;
    "neigh show dev eth0")
        printf '%s\n' \
            "192.168.10.25 lladdr aa:bb:cc:dd:ee:10 REACHABLE" \
            "192.168.10.30 lladdr aa:bb:cc:dd:ee:30 STALE"
        ;;
    "neigh show dev eth1")
        printf '%s\n' "192.168.20.30 lladdr aa:bb:cc:dd:ee:40 DELAY"
        ;;
    *)
        exit 1
        ;;
esac
EOF
chmod +x "$TMP_DIR/bin/systemctl" "$TMP_DIR/bin/ip"
export PATH="$TMP_DIR/bin:$PATH"

fail() {
    printf '[FAIL] %s\n' "$*" >&2
    exit 1
}

pass() {
    printf '[PASS] %s\n' "$*"
}

run_dhcp() {
    bash -c '
        source "$ENRA_TEST_ROOT/enra.sh"
        require_root() { :; }
        require_systemd() { :; }
        setup_dhcp "$@"
    ' enra-test "$@"
}

run_devices() {
    bash -c '
        source "$ENRA_TEST_ROOT/enra.sh"
        require_root() { :; }
        devices "$@"
    ' enra-test "$@"
}

assert_unchanged() {
    local expected="$1" actual="$2" label="$3"
    cmp -s "$expected" "$actual" || fail "$label changed unexpectedly"
}

run_dhcp reserve eth0 AA:BB:CC:DD:EE:01 192.168.10.50 printer ||
    fail "Could not create a DHCP reservation with a hostname"
grep -Fqx 'dhcp-host=aa:bb:cc:dd:ee:01,192.168.10.50,printer,infinite' "$ENRA_DNSMASQ_FILE" ||
    fail "Hostname reservation was not generated correctly"
grep -Fq 'DHCP_RESERVATIONS=([0]=eth0\|aa:bb:cc:dd:ee:01\|192.168.10.50\|printer' "$ENRA_CONFIG_FILE" ||
    fail "Reservation was not persisted in ENRA configuration"
pass "Reservation is saved and rendered with its hostname"

run_dhcp reserve eth1 AA:BB:CC:DD:EE:02 192.168.20.50 ||
    fail "Could not create a DHCP reservation without a hostname"
grep -Fqx 'dhcp-host=aa:bb:cc:dd:ee:02,192.168.20.50,,infinite' "$ENRA_DNSMASQ_FILE" ||
    fail "Hostname-less reservation does not preserve the lease-time field"
dnsmasq --test --conf-file="$ENRA_DNSMASQ_FILE" >/dev/null ||
    fail "dnsmasq rejected the generated reservation configuration"
pass "Hostname-less reservations use a valid empty hostname field and dnsmasq accepts the configuration"

config_before="$TMP_DIR/config.before"
dnsmasq_before="$TMP_DIR/dnsmasq.before"
cp -a "$ENRA_CONFIG_FILE" "$config_before"
cp -a "$ENRA_DNSMASQ_FILE" "$dnsmasq_before"

expect_failure() {
    local label="$1"
    shift
    if run_dhcp "$@" >/dev/null 2>&1; then
        fail "$label unexpectedly succeeded"
    fi
    assert_unchanged "$config_before" "$ENRA_CONFIG_FILE" "$label modified the ENRA configuration"
    assert_unchanged "$dnsmasq_before" "$ENRA_DNSMASQ_FILE" "$label modified dnsmasq configuration"
    pass "$label is rejected without changing configuration"
}

expect_failure "Duplicate MAC" reserve eth1 aa:bb:cc:dd:ee:01 192.168.20.60
expect_failure "Duplicate IPv4 address" reserve eth1 aa:bb:cc:dd:ee:03 192.168.10.50
expect_failure "Address outside selected subnet" reserve eth1 aa:bb:cc:dd:ee:03 192.168.30.50
expect_failure "Segment gateway address" reserve eth1 aa:bb:cc:dd:ee:03 192.168.20.1
expect_failure "Invalid MAC address" reserve eth1 not-a-mac 192.168.20.60
expect_failure "Invalid hostname" reserve eth1 aa:bb:cc:dd:ee:03 192.168.20.60 'bad hostname'

cp -a "$ENRA_CONFIG_FILE" "$config_before"
cp -a "$ENRA_DNSMASQ_FILE" "$dnsmasq_before"
export ENRA_TEST_SYSTEMCTL_FAIL=1
if run_dhcp reserve eth1 aa:bb:cc:dd:ee:03 192.168.20.60 >/dev/null 2>&1; then
    fail "Reservation unexpectedly succeeded when the dnsmasq restart failed"
fi
unset ENRA_TEST_SYSTEMCTL_FAIL
assert_unchanged "$config_before" "$ENRA_CONFIG_FILE" "Rollback after dnsmasq restart failure did not restore ENRA configuration"
assert_unchanged "$dnsmasq_before" "$ENRA_DNSMASQ_FILE" "Rollback after dnsmasq restart failure did not restore dnsmasq configuration"
pass "Failed dnsmasq restart restores both configuration files"

run_dhcp remove AA:BB:CC:DD:EE:01 ||
    fail "Could not remove a DHCP reservation"
if grep -Fq 'aa:bb:cc:dd:ee:01' "$ENRA_DNSMASQ_FILE"; then
    fail "Removed reservation remains in dnsmasq configuration"
fi
pass "Reservation removal updates persistent and dnsmasq configuration"

if run_dhcp remove aa:bb:cc:dd:ee:ff >/dev/null 2>&1; then
    fail "Removing a nonexistent reservation unexpectedly succeeded"
fi
pass "Removing an unknown MAC address returns an error"

now="$(date +%s)"
printf '%s %s %s %s %s\n' "$((now + 3600))" "aa:bb:cc:dd:ee:10" "192.168.10.25" "laptop" "*" > "$ENRA_DNSMASQ_LEASE_FILE"
printf '%s %s %s %s %s\n' "$((now - 60))" "aa:bb:cc:dd:ee:11" "192.168.10.99" "expired-device" "*" >> "$ENRA_DNSMASQ_LEASE_FILE"
printf '%s %s %s %s %s\n' "0" "aa:bb:cc:dd:ee:20" "192.168.20.25" "pico" "*" >> "$ENRA_DNSMASQ_LEASE_FILE"

device_output="$(run_devices)" || fail "Device inventory command failed"
grep -Fq 'laptop' <<< "$device_output" || fail "Active DHCP lease hostname is missing from device inventory"
grep -Fq 'pico' <<< "$device_output" || fail "Infinite DHCP lease hostname is missing from device inventory"
grep -Fq '192.168.10.30' <<< "$device_output" || fail "Neighbour-only device is missing from device inventory"
grep -Fq '192.168.20.30' <<< "$device_output" || fail "Second-segment neighbour is missing from device inventory"
grep -Fq 'REACHABLE' <<< "$device_output" || fail "Neighbour state is missing from device inventory"
grep -Fq 'LEASED' <<< "$device_output" || fail "Lease-only device is not marked as leased"
if grep -Fq '192.168.10.99' <<< "$device_output" || grep -Fq 'expired-device' <<< "$device_output"; then
    fail "Expired DHCP lease was shown as a current device"
fi
pass "Device inventory merges active leases and neighbour entries and ignores expired leases"


grep -Fq 'socket.socket(socket.AF_PACKET, socket.SOCK_RAW, socket.htons(0x0806))' "$ENRA_TEST_ROOT/enra.sh" ||
    fail "ARP discovery socket is not configured for the ARP ethertype"
grep -Fq 'arp_socket.bind((iface, socket.htons(0x0806)))' "$ENRA_TEST_ROOT/enra.sh" ||
    fail "ARP discovery socket is not bound to the ARP protocol"

device_scan_output="$(run_devices scan)" || fail "Active device scan failed"
grep -Fq '192.168.10.40' <<< "$device_scan_output" || fail "ARP scan missed the device on the first segment"
grep -Fq '192.168.20.40' <<< "$device_scan_output" || fail "ARP scan missed the device on the second segment"
grep -Fq 'eth0' <<< "$device_scan_output" || fail "ARP-discovered device is missing its interface mapping"
pass "Active ARP scan discovers and labels devices on every configured segment"

targeted_scan_output="$(run_devices scan 10.60.0.116)" || fail "Targeted ARP scan failed"
grep -Fq '10.60.0.116' <<< "$targeted_scan_output" || fail "Targeted ARP scan missed the Raspberry Pi's previous IP address"
grep -Fq 'aa:bb:cc:dd:ee:60' <<< "$targeted_scan_output" || fail "Targeted ARP scan missed the Raspberry Pi MAC address"
grep -Fq 'eth0' <<< "$targeted_scan_output" || fail "Targeted ARP scan did not identify which LAN port has the Pi"
grep -Fq 'eth0|192.168.10.0/24|10.60.0.116' "$ENRA_TEST_ARP_SCAN_LOG" || fail "Targeted scan was not sent through the first segment"
grep -Fq 'eth1|192.168.20.0/24|10.60.0.116' "$ENRA_TEST_ARP_SCAN_LOG" || fail "Targeted scan was not sent through the second segment"
pass "Targeted ARP scan checks the previous Pi address on every LAN port"

printf 'ENRA DHCP integration checks passed.\n'
