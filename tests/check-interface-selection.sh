#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
ENRA_SCRIPT="$ROOT_DIR/enra.sh"
tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT
mkdir -p "$tmp_dir/bin" "$tmp_dir/sys/class/net/ens33" "$tmp_dir/sys/class/net/ens34" "$tmp_dir/sys/class/net/ens35"

awk '
    /^choose_interface\(\) \{/ { active = 1 }
    active { print }
    active && /^}/ { exit }
' "$ENRA_SCRIPT" > "$tmp_dir/choose-interface.sh"
grep -q '^choose_interface() {$' "$tmp_dir/choose-interface.sh"

cat > "$tmp_dir/bin/ip" <<'EOF'
#!/usr/bin/env bash
[[ "$*" == "link show dev "* ]]
EOF
chmod +x "$tmp_dir/bin/ip"

cat > "$tmp_dir/helpers.sh" <<'EOF'
die() {
    printf '[ERROR] %s\n' "$*" >&2
    exit 1
}
interface_type_label() { printf 'Wired'; }
interface_link_label() { printf 'Connected'; }
interface_ipv4_label() { printf '-'; }
is_default_route_interface() { [[ "$1" == "${ENRA_TEST_DEFAULT_ROUTE:-ens33}" ]]; }
EOF
cat "$tmp_dir/choose-interface.sh" >> "$tmp_dir/helpers.sh"

cat > "$tmp_dir/run-selection.sh" <<'EOF'
#!/usr/bin/env bash
set -Eeuo pipefail
source "$ENRA_TEST_HELPERS"
WIFI_IF=""
BRIDGE_IF="br-enra"
UPLINK_IF="ens33"
SEGMENT_IFACES=(ens34)
selected="$(choose_interface "Select an additional wired segment." yes yes yes yes)"
printf '%s\n' "$selected"
EOF
chmod +x "$tmp_dir/run-selection.sh"

export PATH="$tmp_dir/bin:$PATH"
export ENRA_SYS_CLASS_NET="$tmp_dir/sys/class/net"
export ENRA_TEST_HELPERS="$tmp_dir/helpers.sh"

selected="$(printf '\n' | "$tmp_dir/run-selection.sh" 2>"$tmp_dir/menu.out")"
[[ "$selected" == "ens35" ]] || {
    printf '[FAIL] Expected ens35 as the only available adapter, got: %s\n' "$selected" >&2
    cat "$tmp_dir/menu.out" >&2
    exit 1
}
grep -Fq 'ens33' "$tmp_dir/menu.out"
grep -Fq 'ens34' "$tmp_dir/menu.out"
grep -Fq 'In use; not selectable' "$tmp_dir/menu.out"
grep -Fq 'ens35' "$tmp_dir/menu.out"
printf '[PASS] Upstream and previously assigned adapters are excluded from additional segment choices.\n'

cat > "$tmp_dir/run-no-free-adapter.sh" <<'EOF'
#!/usr/bin/env bash
set -Eeuo pipefail
source "$ENRA_TEST_HELPERS"
WIFI_IF=""
BRIDGE_IF="br-enra"
UPLINK_IF="ens33"
SEGMENT_IFACES=(ens34 ens35)
choose_interface "Select an additional wired segment." yes yes yes yes
EOF
chmod +x "$tmp_dir/run-no-free-adapter.sh"

set +e
"$tmp_dir/run-no-free-adapter.sh" >"$tmp_dir/no-free.out" 2>&1
status=$?
set -e
if (( status == 0 )) || ! grep -q 'No unused network adapter is available' "$tmp_dir/no-free.out"; then
    printf '[FAIL] Wizard did not clearly stop when no unused adapter remains.\n' >&2
    cat "$tmp_dir/no-free.out" >&2
    exit 1
fi
printf '[PASS] Wizard reports when no unused wired adapter remains.\n'

printf 'ENRA network adapter selection checks passed.\n'
