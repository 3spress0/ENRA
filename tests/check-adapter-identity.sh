#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
ENRA_SCRIPT="$ROOT_DIR/enra.sh"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

cat > "$TMP_DIR/helpers.sh" <<'HELPERS'
ENRA_SYS_CLASS_NET=""
UPLINK_IF=""
UPLINK_MAC=""
WIFI_IF=""
BRIDGE_IF="br-enra"
NETWORK_MODE="routed"
ENRA_INTERFACE_REBOUND=no

ip() {
    [[ "$1" == "link" && "$2" == "show" && "$3" == "dev" && -d "$ENRA_SYS_CLASS_NET/$4" ]]
}
interface_type_label() {
    [[ -e "$ENRA_SYS_CLASS_NET/$1/device" ]] && printf 'Wired' || printf 'Unknown'
}
save_main_config() { SAVED=yes; }
configure_network_manager() { :; }
configure_networkd_unmanaged() { :; }
log() { :; }
warn() { :; }
success() { :; }
rm() {
    if [[ "$1" == "-f" && "$2" == /etc/systemd/network/00-enra-* ]]; then return 0; fi
    command rm "$@"
}
HELPERS

awk '
    /^interface_mac\(\) \{/ { active = 1 }
    active { print }
    active && /^}/ { exit }
' "$ENRA_SCRIPT" >> "$TMP_DIR/helpers.sh"

awk '
    /^resolve_uplink_interface\(\) \{/ { active = 1 }
    active { print }
    active && /^}/ { exit }
' "$ENRA_SCRIPT" >> "$TMP_DIR/helpers.sh"

source "$TMP_DIR/helpers.sh"

make_nic() {
    local iface="$1" mac="$2"
    mkdir -p "$ENRA_SYS_CLASS_NET/$iface"
    touch "$ENRA_SYS_CLASS_NET/$iface/device"
    printf '%s\n' "$mac" > "$ENRA_SYS_CLASS_NET/$iface/address"
}

# A configured Linux name is reused by different hardware, while the original
# adapter appears under a new name. ENRA must follow the saved MAC, not the name.
ENRA_SYS_CLASS_NET="$TMP_DIR/sys"
mkdir -p "$ENRA_SYS_CLASS_NET"
make_nic ens33 "02:00:00:00:00:02"
make_nic enp2s0 "02:00:00:00:00:01"
UPLINK_IF=ens33
UPLINK_MAC="02:00:00:00:00:01"
ENRA_INTERFACE_REBOUND=no
resolve_uplink_interface
[[ "$UPLINK_IF" == "enp2s0" ]] || {
    printf '[FAIL] ENRA followed a reused interface name instead of the saved upstream MAC.\n' >&2
    exit 1
}
[[ "$UPLINK_MAC" == "02:00:00:00:00:01" && "$ENRA_INTERFACE_REBOUND" == "yes" ]] || {
    printf '[FAIL] Upstream adapter identity was not preserved during rebinding.\n' >&2
    exit 1
}
printf '[PASS] Upstream follows its saved MAC when Linux reuses an interface name.\n'

# If the saved adapter is absent, do not silently claim the different device
# that happens to have inherited the old Linux interface name.
ENRA_SYS_CLASS_NET="$TMP_DIR/sys-missing"
mkdir -p "$ENRA_SYS_CLASS_NET"
make_nic eth0 "02:00:00:00:00:09"
UPLINK_IF=eth0
UPLINK_MAC="02:00:00:00:00:01"
ENRA_INTERFACE_REBOUND=no
if resolve_uplink_interface; then
    printf '[FAIL] ENRA claimed an upstream adapter whose MAC did not match the saved identity.\n' >&2
    exit 1
fi
[[ "$UPLINK_IF" == "eth0" && "$UPLINK_MAC" == "02:00:00:00:00:01" ]] || {
    printf '[FAIL] Missing upstream identity was overwritten.\n' >&2
    exit 1
}
printf '[PASS] ENRA refuses to claim a different upstream adapter when the saved device is absent.\n'

# Legacy configurations without a saved MAC remain supported and acquire one.
ENRA_SYS_CLASS_NET="$TMP_DIR/sys-legacy"
mkdir -p "$ENRA_SYS_CLASS_NET"
make_nic enp4s0 "02:00:00:00:00:04"
UPLINK_IF=enp4s0
UPLINK_MAC=""
ENRA_INTERFACE_REBOUND=no
SAVED=no
resolve_uplink_interface
[[ "$UPLINK_MAC" == "02:00:00:00:00:04" && "$SAVED" == "yes" ]] || {
    printf '[FAIL] Legacy configuration did not learn its upstream adapter MAC.\n' >&2
    exit 1
}
printf '[PASS] Legacy configurations without a saved MAC are migrated safely.\n'

printf 'ENRA adapter identity tests passed.\n'
