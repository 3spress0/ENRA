#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
ENRA_SCRIPT="$ROOT_DIR/enra.sh"
tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT
mkdir -p "$tmp_dir/bin"

awk '
    /^validate_routed_port_addresses\(\) \{/ { active = 1 }
    active { print }
    active && /^}/ { exit }
' "$ENRA_SCRIPT" > "$tmp_dir/validate-addresses.sh"
awk '
    /^remove_dynamic_addresses\(\) \{/ { active = 1 }
    active { print }
    active && /^}/ { exit }
' "$ENRA_SCRIPT" > "$tmp_dir/remove-dynamic-addresses.sh"
grep -q '^validate_routed_port_addresses() {$' "$tmp_dir/validate-addresses.sh"
grep -q '^remove_dynamic_addresses() {$' "$tmp_dir/remove-dynamic-addresses.sh"

cat > "$tmp_dir/bin/ip" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$ENRA_TEST_IP_CALLS"
case "$*" in
    "-o address show dev ens33 scope global")
        if [[ "$ENRA_TEST_ADDRESS_MODE" == "static" ]]; then
            printf '%s\n' "2: ens33 inet 192.168.161.128/24 brd 192.168.161.255 scope global ens33"
        else
            printf '%s\n' "2: ens33 inet 192.168.161.128/24 brd 192.168.161.255 scope global dynamic noprefixroute ens33"
        fi
        ;;
    "-4 -o address show dev ens33 scope global")
        printf '%s\n' "2: ens33 inet 192.168.161.128/24 brd 192.168.161.255 scope global dynamic noprefixroute ens33"
        printf '%s\n' "2: ens33 inet 192.0.2.10/24 brd 192.0.2.255 scope global ens33"
        ;;
    "-6 -o address show dev ens33 scope global")
        printf '%s\n' "2: ens33 inet6 2001:db8::10/64 scope global dynamic noprefixroute"
        printf '%s\n' "2: ens33 inet6 2001:db8::20/64 scope global"
        ;;
    "-4 address del 192.168.161.128/24 dev ens33"|"-6 address del 2001:db8::10/64 dev ens33")
        exit 0
        ;;
    *)
        printf 'Unexpected ip invocation: %s\n' "$*" >&2
        exit 2
        ;;
esac
EOF
chmod +x "$tmp_dir/bin/ip"

cat > "$tmp_dir/helpers.sh" <<'EOF'
die() {
    printf '[ERROR] %s\n' "$*" >&2
    exit 1
}
log() { printf '[INFO] %s\n' "$*"; }
EOF
cat "$tmp_dir/validate-addresses.sh" "$tmp_dir/remove-dynamic-addresses.sh" >> "$tmp_dir/helpers.sh"

export PATH="$tmp_dir/bin:$PATH"
export ENRA_TEST_IP_CALLS="$tmp_dir/ip.calls"
export ENRA_TEST_ADDRESS_MODE=dynamic
source "$tmp_dir/helpers.sh"

validate_routed_port_addresses ens33
printf '[PASS] DHCP-assigned IPv4 addresses are eligible for explicit ENRA takeover.\n'

export ENRA_TEST_ADDRESS_MODE=static
if (validate_routed_port_addresses ens33) >"$tmp_dir/static.out" 2>&1; then
    printf '[FAIL] A static global address was incorrectly accepted.\n' >&2
    exit 1
fi
grep -Fq 'already has a static global IP address (192.168.161.128/24)' "$tmp_dir/static.out"
printf '[PASS] Static global addresses remain protected.\n'

export ENRA_TEST_ADDRESS_MODE=cleanup
remove_dynamic_addresses ens33
grep -Fq -- '-4 address del 192.168.161.128/24 dev ens33' "$ENRA_TEST_IP_CALLS"
grep -Fq -- '-6 address del 2001:db8::10/64 dev ens33' "$ENRA_TEST_IP_CALLS"
if grep -Fq -- 'address del 192.0.2.10/24' "$ENRA_TEST_IP_CALLS" ||
   grep -Fq -- 'address del 2001:db8::20/64' "$ENRA_TEST_IP_CALLS"; then
    printf '[FAIL] Cleanup attempted to remove a static address.\n' >&2
    exit 1
fi
printf '[PASS] Dynamic IPv4 and IPv6 addresses are released.\n'
printf '[PASS] Static IPv4 and IPv6 addresses are preserved.\n'
printf 'ENRA routed address ownership checks passed.\n'
