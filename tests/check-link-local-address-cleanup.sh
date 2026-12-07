#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
ENRA_SCRIPT="$ROOT_DIR/enra.sh"
tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT
mkdir -p "$tmp_dir/bin"

awk '
    /^remove_ipv4_link_local_address\(\) \{/ { active = 1 }
    active { print }
    active && /^}/ { exit }
' "$ENRA_SCRIPT" > "$tmp_dir/remove-link-local.sh"
grep -q '^remove_ipv4_link_local_address() {$' "$tmp_dir/remove-link-local.sh"

cat > "$tmp_dir/bin/ip" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$ENRA_TEST_IP_CALLS"
case "$*" in
    "-4 -o address show dev ens33 scope global")
        printf '%s\n' "2: ens33 inet 169.254.234.92/16 brd 169.254.255.255 scope global ens33"
        printf '%s\n' "2: ens33 inet 192.0.2.10/24 brd 192.0.2.255 scope global ens33"
        ;;
    "-4 address del 169.254.234.92/16 dev ens33")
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
log() { printf '[INFO] %s\n' "$*"; }
die() { printf '[ERROR] %s\n' "$*" >&2; exit 1; }
EOF
cat "$tmp_dir/remove-link-local.sh" >> "$tmp_dir/helpers.sh"

export PATH="$tmp_dir/bin:$PATH"
export ENRA_TEST_IP_CALLS="$tmp_dir/ip.calls"
source "$tmp_dir/helpers.sh"

remove_ipv4_link_local_address ens33

grep -Fq -- '-4 address del 169.254.234.92/16 dev ens33' "$ENRA_TEST_IP_CALLS"
if grep -Fq -- '192.0.2.10/24' "$ENRA_TEST_IP_CALLS"; then
    printf '[FAIL] Cleanup attempted to remove a non-link-local address.\n' >&2
    exit 1
fi

printf '[PASS] Stale 169.254/16 address is removed.\n'
printf '[PASS] Other assigned IPv4 addresses are preserved.\n'
printf 'ENRA link-local address cleanup checks passed.\n'
