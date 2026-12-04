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
ACCESS_MODE="wired"
ENRA_INTERFACE_REBOUND=no

ip() {
    [[ "$1" == "link" && "$2" == "show" && "$3" == "dev" && -d "$ENRA_SYS_CLASS_NET/$4" ]]
}
interface_type_label() {
    [[ -e "$ENRA_SYS_CLASS_NET/$1/device" ]] && printf 'Wired' || printf 'Unknown'
}
save_main_config() { SAVED=yes; }
write_dnsmasq_config() { DNSMASQ_WRITTEN=yes; }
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
    /^release_interface_to_network_manager\(\) \{/ { active = 1 }
    active { print }
    active && /^}/ { exit }
' "$ENRA_SCRIPT" >> "$TMP_DIR/helpers.sh"

awk '
    /^resolve_uplink_interface\(\) \{/ { active = 1 }
    active { print }
    active && /^}/ { exit }
' "$ENRA_SCRIPT" >> "$TMP_DIR/helpers.sh"

awk '
    /^resolve_wired_segment_interfaces\(\) \{/ { active = 1 }
    active { print }
    active && /^}/ { exit }
' "$ENRA_SCRIPT" >> "$TMP_DIR/helpers.sh"

mkdir -p "$TMP_DIR/bin"
cat > "$TMP_DIR/bin/nmcli" <<'NMCLI'
#!/usr/bin/env bash
printf '%s\n' "$3" >> "$ENRA_TEST_RELEASED"
NMCLI
chmod +x "$TMP_DIR/bin/nmcli"
export ENRA_TEST_RELEASED="$TMP_DIR/released-ifaces"
export PATH="$TMP_DIR/bin:$PATH"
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
grep -Fxq 'ens33' "$ENRA_TEST_RELEASED" || {
    printf '[FAIL] Replaced upstream interface was not returned to NetworkManager.\n' >&2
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


# A configured LAN name is reused by different hardware. ENRA must recover
# the saved LAN adapter by MAC rather than assign the segment to the new NIC.
ENRA_SYS_CLASS_NET="$TMP_DIR/sys-segment-rebind"
mkdir -p "$ENRA_SYS_CLASS_NET"
make_nic ens34 "02:00:00:00:01:02"
make_nic enp6s0 "02:00:00:00:01:01"
make_nic ens38 "02:00:00:00:02:02"
make_nic enp7s0 "02:00:00:00:02:01"
UPLINK_IF=ens33
WIFI_IF=""
SEGMENT_IFACES=(ens34 ens38)
SEGMENT_MACS=("02:00:00:00:01:01" "02:00:00:00:02:01")
SEGMENT_NAMES=("Ethernet 1" "Ethernet 2")
ENRA_INTERFACE_REBOUND=no
SAVED=no
DNSMASQ_WRITTEN=no
resolve_wired_segment_interfaces
[[ "${SEGMENT_IFACES[0]}" == "enp6s0" && "${SEGMENT_IFACES[1]}" == "enp7s0" ]] || {
    printf '[FAIL] Wired segment did not follow its saved MAC after an interface rename.\n' >&2
    exit 1
}
[[ "${SEGMENT_MACS[0]}" == "02:00:00:00:01:01" && "$ENRA_INTERFACE_REBOUND" == "yes" ]] || {
    printf '[FAIL] Wired segment identity was not preserved during recovery.\n' >&2
    exit 1
}
[[ "$SAVED" == "yes" && "$DNSMASQ_WRITTEN" == "yes" ]] || {
    printf '[FAIL] Recovered wired segment was not persisted to config and DHCP/DNS.\n' >&2
    exit 1
}
grep -Fxq 'ens34' "$ENRA_TEST_RELEASED" && grep -Fxq 'ens38' "$ENRA_TEST_RELEASED" || {
    printf '[FAIL] Not all replaced LAN interface names were returned to NetworkManager.\n' >&2
    exit 1
}
printf '[PASS] Wired LAN segments recover by saved MAC after an interface rename.\n'

# Never claim the wrong physical port when the saved LAN adapter is absent.
ENRA_SYS_CLASS_NET="$TMP_DIR/sys-segment-mismatch"
mkdir -p "$ENRA_SYS_CLASS_NET"
make_nic eth1 "02:00:00:00:01:09"
SEGMENT_IFACES=(eth1)
SEGMENT_MACS=("02:00:00:00:01:01")
SEGMENT_NAMES=("Ethernet 1")
ENRA_INTERFACE_REBOUND=no
if resolve_wired_segment_interfaces; then
    printf '[FAIL] ENRA claimed a different Ethernet adapter for a saved LAN segment.\n' >&2
    exit 1
fi
[[ "${SEGMENT_IFACES[0]}" == "eth1" && "${SEGMENT_MACS[0]}" == "02:00:00:00:01:01" ]] || {
    printf '[FAIL] Missing wired adapter identity was overwritten.\n' >&2
    exit 1
}
printf '[PASS] ENRA refuses to assign a reused interface name to the wrong LAN segment.\n'

# A missing segment with a saved MAC can still be restored under a new name.
ENRA_SYS_CLASS_NET="$TMP_DIR/sys-segment-rename"
mkdir -p "$ENRA_SYS_CLASS_NET"
make_nic enp8s0 "02:00:00:00:02:01"
SEGMENT_IFACES=(eth9)
SEGMENT_MACS=("02:00:00:00:02:01")
SEGMENT_NAMES=("Ethernet 2")
ENRA_INTERFACE_REBOUND=no
SAVED=no
DNSMASQ_WRITTEN=no
resolve_wired_segment_interfaces
[[ "${SEGMENT_IFACES[0]}" == "enp8s0" ]] || {
    printf '[FAIL] Missing wired segment was not restored by its saved MAC.\n' >&2
    exit 1
}
printf '[PASS] Missing wired segments are restored when their original adapter returns under a new name.\n'

# Wi-Fi mode can also contain additional wired routed segments. Never apply
# an Ethernet MAC recovery to the Wi-Fi segment at index zero.
ENRA_SYS_CLASS_NET="$TMP_DIR/sys-wifi-segments"
mkdir -p "$ENRA_SYS_CLASS_NET"
make_nic enp1s0 "02:00:00:00:03:01"
make_nic ens34 "02:00:00:00:03:02"
ACCESS_MODE=wifi
WIFI_IF=wlan0
UPLINK_IF=ens33
UPLINK_MAC="02:00:00:00:03:03"
SEGMENT_IFACES=(wlan0 ens34)
SEGMENT_MACS=("02:00:00:00:03:01" "02:00:00:00:03:02")
SEGMENT_NAMES=("Wi-Fi" "Ethernet 1")
[[ "$ACCESS_MODE" == "wifi" && "$WIFI_IF" == "wlan0" && "${SEGMENT_NAMES[0]}" == "Wi-Fi" ]] || {
    printf '[FAIL] Wi-Fi adapter identity test fixture was not initialized correctly.\\n' >&2
    exit 1
}
ENRA_INTERFACE_REBOUND=no
resolve_wired_segment_interfaces
[[ "${SEGMENT_IFACES[0]}" == "wlan0" && "${SEGMENT_IFACES[1]}" == "ens34" ]] || {
    printf '[FAIL] Wired adapter recovery modified the Wi-Fi segment.\n' >&2
    exit 1
}
printf '[PASS] Wired adapter recovery skips the Wi-Fi segment in Wi-Fi routed mode.\n'
printf 'ENRA adapter identity tests passed.\n'
