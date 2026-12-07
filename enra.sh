#!/usr/bin/env bash
set -Eeuo pipefail

readonly ENRA_VERSION="0.10.8"
readonly CONFIG_DIR="${ENRA_CONFIG_DIR:-/etc/enra}"
readonly CONFIG_FILE="${ENRA_CONFIG_FILE:-$CONFIG_DIR/enra.conf}"
readonly HOSTAPD_FILE="${ENRA_HOSTAPD_FILE:-$CONFIG_DIR/hostapd.conf}"
readonly DNSMASQ_FILE="${ENRA_DNSMASQ_FILE:-$CONFIG_DIR/dnsmasq.conf}"
readonly DNSMASQ_LEASE_FILE="${ENRA_DNSMASQ_LEASE_FILE:-/var/lib/enra/dnsmasq.leases}"
readonly BRIDGE_IF="br-enra"
readonly INSTALLED_SCRIPT="/usr/local/sbin/enra"
readonly UPDATE_SCRIPT="/usr/local/sbin/enra-update"
readonly RTL8821AU_REPO="https://github.com/morrownr/8821au-20210708.git"
readonly RTL8821AU_DIR="/usr/local/src/enra/8821au-20210708"

C_CYAN=$'\033[0;36m'
C_WHITE=$'\033[0;37m'
C_GREY=$'\033[0;90m'
C_RED=$'\033[0;31m'
C_GREEN=$'\033[0;32m'
C_RESET=$'\033[0m'

print_banner() {
    printf '%b\n' \
'\033[0;37m   \033[0;36m▄▄\033[0;96m▄▄▄▄▄▄▄\033[0;36m▄\033[0;37m     \033[0;36m▄▄\033[0;96m▄▄▄▄▄▄▄\033[0;36m▄\033[0;37m       \033[0;36m▄▄\033[0;96m▄▄▄▄▄\033[0;36m▄▄▄\033[0;37m       \033[0;36m▄▄\033[0;96m▄▄▄▄▄\033[0;36m▄▄▄\033[0;37m   \033[0m' \
'\033[0;36m░\033[0;96;46m▄\033[0;36m▄\033[0;37m \033[0;36m▀\033[0;96;46m▐████▀\033[0;36m▀\033[0;37m   \033[0;36m░\033[0;96;46m▄\033[0;36m▄\033[0;37m \033[0;36m▀\033[0;96;46m▐████▀\033[0;36m▀\033[0;37m \033[0;36m▄\033[0;96;46m▄\033[0;36m░\033[0;37m \033[0;36m░\033[0;96;46m▄\033[0;36m▄\033[0;37m \033[0;36m▀\033[0;96;46m▀▐███▀\033[0;36m▀\033[0;37m \033[0;36m▄\033[0;96;46m▄\033[0;36m░\033[0;37m \033[0;36m░\033[0;96;46m▄\033[0;36m▄\033[0;37m \033[0;36m▀\033[0;96;46m▀▐███▀\033[0;36m▀\033[0;37m \033[0;36m▄\033[0;96;46m▄\033[0;36m░\033[0m' \
'\033[0;36m░\033[0;96;46m██▀\033[0;37m        \033[0;90m░░\033[0;37m \033[0;36m░\033[0;96;46m██▀\033[0;37m        \033[0;96;46m███\033[0;36m░\033[0;37m \033[0;36m░\033[0;96;46m██░\033[0;36m░\033[0;37m       \033[0;96;46m▄▐█\033[0;36m░\033[0;37m \033[0;36m░\033[0;96;46m██░\033[0;36m░\033[0;37m       \033[0;96;46m▄▐█\033[0;36m░\033[0m' \
'\033[0;36m░\033[0;96;46m██▌\033[0;37m \033[0;90m░░░░░░░░░\033[0;37m \033[0;36m░\033[0;96;46m██▌\033[0;37m \033[0;90m░░░░░░\033[0;37m \033[0;96;46m██▌\033[0;36m░\033[0;37m \033[0;36m░\033[0;96;46m██▒\033[0;36m░\033[0;37m \033[0;90m░░░░\033[0;37m \033[0;36m░\033[0;96;46m███\033[0;36m░\033[0;37m \033[0;36m░\033[0;96;46m██▒\033[0;36m░\033[0;37m \033[0;90m░░░░\033[0;37m \033[0;36m░\033[0;96;46m███\033[0;36m░\033[0m' \
'\033[0;36m░\033[0;96;46m██▀\033[0;37m \033[0;90m░░░░░░░░░\033[0;37m \033[0;36m░\033[0;96;46m██▀\033[0;37m \033[0;90m░░░░░░\033[0;37m \033[0;96;46m▐█▌\033[0;36m░\033[0;37m \033[0;36m░\033[0;96;46m██▓\033[0;36m░\033[0;37m \033[0;90m░░░░\033[0;37m  \033[0;96;46m▐██\033[0;36m░\033[0;37m \033[0;36m░\033[0;96;46m██▓\033[0;36m░\033[0;37m \033[0;90m░░░░\033[0;37m  \033[0;96;46m▐██\033[0;36m░\033[0m' \
'\033[0;36m░\033[0;96;46m▒\033[0;36m▀\033[0;37m \033[0;36m▄▄\033[0;96m▄▄▄\033[0;36m▄\033[0;96m▄\033[0;36m▄\033[0;37m   \033[0;36m░\033[0;96;46m▒\033[0;36m▀\033[0;37m  \033[0;90m░░░░░░\033[0;37m  \033[0;36m▀█░\033[0;37m \033[0;36m░\033[0;96;46m▀\033[0;36m▀\033[0;37m \033[0;36m▄▄\033[0;96m▄▄▄\033[0;36m▄\033[0;96m▄\033[0;36m▄\033[0;37m \033[0;36m▀\033[0;96;46m▀\033[0;36m░\033[0;37m \033[0;36m░\033[0;96;46m▀\033[0;36m▀\033[0;37m \033[0;36m▄▄\033[0;96m▄▄▄\033[0;36m▄\033[0;96m▄\033[0;36m▄\033[0;37m \033[0;36m▀\033[0;96;46m▀\033[0;36m░\033[0m' \
'\033[0;37m   \033[0;36m█\033[0;96;46m▓▓█▓████\033[0;36m█░\033[0;37m    \033[0;90m░░░░░░░░░░\033[0;37m       \033[0;36m█\033[0;96;46m▓▓█▓████\033[0;36m█\033[0;37m       \033[0;36m█\033[0;96;46m▓▓█▓████\033[0;36m█\033[0;37m   \033[0m' \
'\033[0;36m░\033[0;96;46m▄\033[0;36m▄\033[0;37m            \033[0;36m░\033[0;96;46m▄\033[0;36m▄\033[0;37m  \033[0;90m░░░░░░\033[0;37m  \033[0;36m▄\033[0;96;46m█\033[0;36m░\033[0;37m \033[0;36m░█▄\033[0;37m          \033[0;36m▄\033[0;96;46m▄\033[0;36m░\033[0;37m \033[0;36m░█▄\033[0;37m          \033[0;36m▄\033[0;96;46m▄\033[0;36m░\033[0m' \
'\033[0;36m░\033[0;96;46m██▌\033[0;37m \033[0;90m░░░░░░░░░\033[0;37m \033[0;36m░\033[0;96;46m██▌\033[0;37m \033[0;90m░░░░░░\033[0;37m \033[0;96;46m▄██\033[0;36m░\033[0;37m \033[0;36m░\033[0;96;46m▓▌▄\033[0;37m \033[0;90m░░░░░\033[0;37m \033[0;36m░\033[0;96;46m▀██\033[0;36m░\033[0;37m \033[0;36m░\033[0;96;46m▓▌▄\033[0;37m \033[0;90m░░░░░\033[0;37m \033[0;36m░\033[0;96;46m▀██\033[0;36m░\033[0m' \
'\033[0;36m░\033[0;96;46m██▌\033[0;37m \033[0;90m░░░░░░░░░\033[0;37m \033[0;36m░\033[0;96;46m██▌\033[0;37m \033[0;90m░░░░░░\033[0;37m \033[0;96;46m███\033[0;36m░\033[0;37m \033[0;36m░\033[0;96;46m███\033[0;37m \033[0;90m░░░░░\033[0;37m \033[0;36m░\033[0;96;46m▐██\033[0;36m░\033[0;37m \033[0;36m░\033[0;96;46m███\033[0;37m \033[0;90m░░░░░\033[0;37m \033[0;36m░\033[0;96;46m▐██\033[0;36m░\033[0m' \
'\033[0;36m░\033[0;96;46m██▓\033[0;37m        \033[0;90m░░\033[0;37m \033[0;36m░\033[0;96;46m██▓\033[0;37m \033[0;90m░░░░░░\033[0;37m \033[0;96;46m▀██\033[0;36m░\033[0;37m \033[0;36m░\033[0;96;46m█▀█\033[0;37m \033[0;90m░░░░░\033[0;37m \033[0;36m░\033[0;96;46m▀█▀\033[0;36m░\033[0;37m \033[0;36m░\033[0;96;46m█▀█\033[0;37m \033[0;90m░░░░░\033[0;37m \033[0;36m░\033[0;96;46m▀█▀\033[0;36m░\033[0m' \
'\033[0;36m░\033[0;96;46m▒\033[0;36m▀░▄\033[0;96;46m▄▄███▄\033[0;36m▄\033[0;37m   \033[0;36m░\033[0;96;46m▒\033[0;36m▀\033[0;37m  \033[0;90m░░░░░░\033[0;37m  \033[0;36m▀\033[0;96;46m▐\033[0;36m░\033[0;37m \033[0;36m░\033[0;96;46m█\033[0;36m▀\033[0;37m  \033[0;90m░░░░░\033[0;37m   \033[0;36m▀\033[0;96;46m \033[0;36m░\033[0;37m \033[0;36m░\033[0;96;46m█\033[0;36m▀\033[0;37m  \033[0;90m░░░░░\033[0;37m   \033[0;36m▀\033[0;96;46m \033[0;36m░\033[0m'
    printf '%b\n' "$C_CYAN ENRA$C_WHITE: espress0's Network Routing Architecture$C_RESET" \
        "$C_GREY Version $ENRA_VERSION | Linux network infrastructure$C_RESET" ""
}


log() { printf '%b[ENRA]%b %s\n' "$C_CYAN" "$C_RESET" "$*"; }
success() { printf '%b[+]%b %s\n' "$C_GREEN" "$C_RESET" "$*"; }
warn() { printf '%b[!]%b %s\n' "$C_GREY" "$C_RESET" "$*" >&2; }
die() { printf '%b[ERROR]%b %s\n' "$C_RED" "$C_RESET" "$*" >&2; exit 1; }

require_root() { [[ "$EUID" -eq 0 ]] || die "Run as root: sudo enra $1"; }
require_systemd() {
    [[ "$(ps -p 1 -o comm= 2>/dev/null | tr -d ' ')" == "systemd" ]] ||
        die "ENRA service integration currently requires systemd."
}

load_config() {
    [[ -f "$CONFIG_FILE" ]] || die "ENRA is not configured. Run: sudo enra setup"
    local config_migrated=no
    # shellcheck source=/etc/enra/enra.conf
    source "$CONFIG_FILE"
    ACCESS_MODE="${ACCESS_MODE:-wifi}"
    case "$ACCESS_MODE" in wifi|wired) ;; *) die "ACCESS_MODE must be wifi or wired." ;; esac
    [[ "$ACCESS_MODE" != "wired" || "$NETWORK_MODE" == "routed" ]] || die "Wired-only access requires Routed network mode."
    READY_MARKER="/run/enra/wifi-ready"
    [[ "$ACCESS_MODE" != "wired" ]] || READY_MARKER="/run/enra/network-ready"
    WIFI_IF="${WIFI_IF:-}"
    WIFI_MAC="${WIFI_MAC:-}"
    UPLINK_MAC="${UPLINK_MAC:-}"
    if [[ -z "${BRIDGE_ADDRESSES+x}" ]]; then
        BRIDGE_ADDRESSES=()
    fi
    AUTO_DISCOVER_WIFI="${AUTO_DISCOVER_WIFI:-true}"
    case "${AUTO_DISCOVER_WIFI,,}" in
        true|yes|1|on) AUTO_DISCOVER_WIFI=true ;;
        false|no|0|off) AUTO_DISCOVER_WIFI=false ;;
        *) die "AUTO_DISCOVER_WIFI must be true or false." ;;
    esac
    AUTO_UP_INTERFACES="${AUTO_UP_INTERFACES:-true}"
    AUTO_UP_EXCLUDE="${AUTO_UP_EXCLUDE:-}"
    AUTO_ADD_INTERFACES="${AUTO_ADD_INTERFACES:-true}"
    ALLOW_INTER_SEGMENT_TRAFFIC="${ALLOW_INTER_SEGMENT_TRAFFIC:-false}"
    case "${ALLOW_INTER_SEGMENT_TRAFFIC,,}" in
        true|yes|1|on) ALLOW_INTER_SEGMENT_TRAFFIC=true ;;
        false|no|0|off) ALLOW_INTER_SEGMENT_TRAFFIC=false ;;
        *) die "ALLOW_INTER_SEGMENT_TRAFFIC must be true or false." ;;
    esac
    if [[ -z "${SEGMENT_ALLOW_PAIRS+x}" ]]; then
        SEGMENT_ALLOW_PAIRS=()
    fi
    if [[ -z "${UPSTREAM_ACCESS_RULES+x}" ]]; then
        UPSTREAM_ACCESS_RULES=()
    fi
    if [[ -z "${DHCP_RESERVATIONS+x}" ]]; then
        DHCP_RESERVATIONS=()
    fi

    # Migrate existing routed configurations in memory.
    if [[ "$NETWORK_MODE" == "routed" && -z "${SEGMENT_IFACES+x}" ]]; then
        if [[ "$ACCESS_MODE" == "wired" ]]; then
            SEGMENT_IFACES=() SEGMENT_NAMES=() SEGMENT_GATEWAYS=()
            SEGMENT_PREFIXES=() SEGMENT_NETWORKS=() SEGMENT_DHCP_STARTS=() SEGMENT_DHCP_ENDS=()
        else
            SEGMENT_IFACES=("$WIFI_IF")
            SEGMENT_NAMES=("Wi-Fi")
            SEGMENT_GATEWAYS=("$AP_GATEWAY")
            SEGMENT_PREFIXES=("$AP_PREFIX")
            SEGMENT_NETWORKS=("$AP_NETWORK")
            SEGMENT_DHCP_STARTS=("$DHCP_START")
            SEGMENT_DHCP_ENDS=("$DHCP_END")
        fi
    fi
    if [[ "$NETWORK_MODE" == "routed" && -z "${SEGMENT_MACS+x}" ]]; then
        SEGMENT_MACS=()
        local segment_iface
        for segment_iface in "${SEGMENT_IFACES[@]}"; do
            SEGMENT_MACS+=("$(interface_mac "$segment_iface" 2>/dev/null || true)")
        done
        config_migrated=yes
    fi
    if [[ "$config_migrated" == "yes" ]]; then
        save_main_config
        log "Migrated routed segment adapter identities into the ENRA configuration."
    fi
}
detect_platform() {
    [[ -r /etc/os-release ]] || die "Cannot identify this Linux distribution."
    . /etc/os-release
    DISTRO_ID="${ID:-unknown}"
    DISTRO_LIKE="${ID_LIKE:-}"
    PRETTY_NAME="${PRETTY_NAME:-$DISTRO_ID}"
    case "$DISTRO_ID $DISTRO_LIKE" in
        *debian*|*ubuntu*) PACKAGE_MANAGER="apt" ;;
        *fedora*|*rhel*|*centos*|*rocky*|*almalinux*) PACKAGE_MANAGER="dnf" ;;
        *arch*|*manjaro*|*endeavouros*) PACKAGE_MANAGER="pacman" ;;
        *opensuse*|*suse*) PACKAGE_MANAGER="zypper" ;;
        *) die "Unsupported distribution: $PRETTY_NAME. Supported package families: Debian/Ubuntu, Fedora/RHEL, Arch and openSUSE." ;;
    esac
}

install_packages() {
    case "$PACKAGE_MANAGER:$1" in
        apt:base)
            export DEBIAN_FRONTEND=noninteractive
            apt-get update
            apt-get install -y iw iproute2 python3
            ;;
        apt:wifi) apt-get install -y hostapd rfkill usbutils wireless-regdb ;;
        apt:routed) apt-get install -y dnsmasq-base nftables ;;
        apt:build)
            export DEBIAN_FRONTEND=noninteractive
            if apt-get install -y build-essential bc dkms git "linux-headers-$(uname -r)"; then
                return 0
            fi
            warn "Headers for the running kernel ($(uname -r)) are unavailable. Installing Debian's current kernel and matching headers instead."
            apt-get install -y linux-image-amd64 linux-headers-amd64 build-essential bc dkms git ||
                die "Could not install a supported Debian kernel and its build dependencies."
            [[ -e "/lib/modules/$(uname -r)/build" ]] || {
                warn "A newer kernel and matching headers are installed. Reboot, then rerun ENRA setup to build the Wi-Fi driver."
                return 2
            }
            ;;
        dnf:base) dnf install -y iw iproute python3 ;;
        dnf:wifi) dnf install -y hostapd rfkill usbutils ;;
        dnf:routed) dnf install -y dnsmasq nftables ;;
        dnf:build)
            if dnf install -y gcc make bc dkms git "kernel-devel-$(uname -r)"; then
                return 0
            fi
            warn "Matching kernel-devel is unavailable. Installing the current kernel and development package."
            dnf install -y kernel kernel-devel gcc make bc dkms git ||
                die "Could not install kernel development dependencies."
            [[ -e "/lib/modules/$(uname -r)/build" ]] || {
                warn "A newer kernel and matching development files are installed. Reboot, then rerun ENRA setup."
                return 2
            }
            ;;
        pacman:base) pacman -Sy --needed --noconfirm iw iproute2 python ;;
        pacman:wifi) pacman -S --needed --noconfirm hostapd rfkill usbutils wireless-regdb ;;
        pacman:routed) pacman -S --needed --noconfirm dnsmasq nftables ;;
        pacman:build) pacman -S --needed --noconfirm base-devel bc dkms git linux-headers ;;
        zypper:base)
            zypper --non-interactive refresh
            zypper --non-interactive install --no-recommends iw iproute2 python3
            ;;
        zypper:wifi) zypper --non-interactive install --no-recommends hostapd rfkill usbutils wireless-regdb ;;
        zypper:routed) zypper --non-interactive install --no-recommends dnsmasq nftables ;;
        zypper:build)
            if zypper --non-interactive install --no-recommends gcc make bc dkms git "kernel-devel-$(uname -r)"; then
                return 0
            fi
            warn "Matching kernel development files are unavailable. Install the current kernel and development packages."
            zypper --non-interactive install --no-recommends kernel-default kernel-default-devel gcc make bc dkms git ||
                die "Could not install kernel development dependencies."
            [[ -e "/lib/modules/$(uname -r)/build" ]] || {
                warn "A newer kernel and matching development files are installed. Reboot, then rerun ENRA setup."
                return 2
            }
            ;;
    esac
}

wireless_list() {
    iw dev 2>/dev/null | awk '$1 == "Interface" {print $2}'
}

interface_uses_rtl8821au() {
    local iface="$1" class_net="${ENRA_SYS_CLASS_NET:-/sys/class/net}" link resolved name
    for link in "$class_net/$iface/device/driver/module" "$class_net/$iface/device/driver"; do
        [[ -L "$link" ]] || continue
        resolved="$(readlink -f "$link" 2>/dev/null || true)"
        [[ -n "$resolved" ]] || continue
        name="${resolved##*/}"
        case "$name" in
            8821au|rtl8821au|rtw_8821au) return 0 ;;
        esac
    done
    return 1
}

supports_ap_mode() {
    local iface="$1" phy
    phy="$(iw dev "$iface" info 2>/dev/null | awk '$1 == "wiphy" {print "phy"$2; exit}')"
    [[ -n "$phy" ]] || return 1

    if iw phy "$phy" info 2>/dev/null |
        awk '/Supported interface modes:/ {in_modes=1; next}
             in_modes && $1 == "*" {
                 if ($2 == "AP") has_ap=1
                 next
             }
             in_modes && NF > 0 {in_modes=0}
             END {exit !has_ap}'; then
        return 0
    fi

    # The upstream 8821au DKMS driver supports AP/hostapd, but some
    # driver/kernel combinations do not report AP through iw consistently.
    # Allow this known driver through to the real hostapd startup check.
    if interface_uses_rtl8821au "$iface"; then
        warn "$iface uses the upstream 8821au driver, which supports AP mode but does not expose it through iw here. Deferring the definitive check to hostapd startup."
        return 0
    fi

    return 1
}

check_ap_mode() {
    local iface="$1" current_type

    [[ -n "$iface" ]] || die "No Wi-Fi interface was supplied for the AP-mode check."
    iw dev "$iface" info >/dev/null 2>&1 ||
        die "Wi-Fi interface $iface is not available."
    supports_ap_mode "$iface" ||
        die "$iface does not advertise AP mode. Check the adapter and its Linux driver."

    current_type="$(iw dev "$iface" info 2>/dev/null | awk '$1 == "type" {print tolower($2); exit}')"
    [[ "$current_type" == "managed" || "$current_type" == "ap" ]] ||
        die "$iface is currently in '$current_type' mode. ENRA expects a managed or AP-mode interface."

    if iw dev "$iface" link 2>/dev/null | grep -q '^Connected to '; then
        die "$iface is currently connected to another Wi-Fi network. Disconnect it before using it as an ENRA access point."
    fi

    success "$iface passed ENRA's AP capability check."
    log "No interface-mode change was attempted. hostapd performs the actual switch to AP mode during startup."
}

wait_for_ap_mode() {
    local iface="$1" attempts=0 current_type
    while (( attempts < 10 )); do
        current_type="$(iw dev "$iface" info 2>/dev/null | awk '$1 == "type" {print tolower($2); exit}')"
        if [[ "$current_type" == "ap" ]] && systemctl is-active --quiet enra-ap.service; then
            return 0
        fi
        attempts=$((attempts + 1))
        sleep 1
    done
    return 1
}

interface_mac() {
    local iface="$1"
    local class_net="${ENRA_SYS_CLASS_NET:-/sys/class/net}"
    [[ -r "$class_net/$iface/address" ]] || return 1
    tr '[:upper:]' '[:lower:]' < "$class_net/$iface/address"
}

release_interface_to_network_manager() {
    local iface="$1"
    [[ -n "$iface" ]] || return 0
    command -v nmcli >/dev/null 2>&1 || return 0
    nmcli device set "$iface" managed yes >/dev/null 2>&1 || true
}

replace_interface_directive() {
    local file="$1" old_iface="$2" new_iface="$3" directive="$4" temp mode
    [[ -f "$file" && -n "$old_iface" && "$old_iface" != "$new_iface" ]] || return 0
    temp="$(mktemp "${file}.XXXXXX")"
    mode="$(stat -c '%a' "$file" 2>/dev/null || printf '600')"
    awk -v prefix="${directive}=" -v old="$old_iface" -v new="$new_iface" '
        $0 == prefix old { print prefix new; next }
        { print }
    ' "$file" > "$temp" || {
        rm -f "$temp"
        return 1
    }
    chmod "$mode" "$temp"
    mv -f -- "$temp" "$file"
}

wireless_ap_interfaces() {
    local iface
    while IFS= read -r iface; do
        [[ -n "$iface" ]] || continue
        supports_ap_mode "$iface" && printf '%s\n' "$iface"
    done < <(wireless_list)
}


interface_type_label() {
    local iface="$1"
    if iw dev "$iface" info >/dev/null 2>&1; then
        printf 'Wi-Fi'
    elif [[ "$(cat "/sys/class/net/$iface/type" 2>/dev/null || printf '0')" == "1" && -e "/sys/class/net/$iface/device" ]]; then
        printf 'Wired'
    else
        printf 'Virtual/other'
    fi
}

interface_link_label() {
    local iface="$1" carrier state kind
    kind="$(interface_type_label "$iface")"
    state="$(cat "/sys/class/net/$iface/operstate" 2>/dev/null || printf 'unknown')"
    if [[ "$kind" == "Wi-Fi" ]]; then
        if iw dev "$iface" link 2>/dev/null | grep -q '^Connected to '; then
            printf 'Connected'
        else
            printf 'Not associated'
        fi
        return 0
    fi
    if [[ -r "/sys/class/net/$iface/carrier" ]]; then
        carrier="$(cat "/sys/class/net/$iface/carrier" 2>/dev/null || true)"
        if [[ "$carrier" == "1" ]]; then
            printf 'Connected'
        elif [[ "$kind" == "Wired" ]]; then
            printf 'Cable unplugged'
        else
            printf 'Not connected'
        fi
        return 0
    fi
    case "$state" in
        up) printf 'Up' ;;
        down) printf 'Down' ;;
        dormant) printf 'Waiting' ;;
        *) printf '%s' "$state" ;;
    esac
}

interface_ipv4_label() {
    local iface="$1" addresses
    addresses="$(ip -o -4 address show dev "$iface" scope global 2>/dev/null | awk '{print $4}' | paste -sd ',' -)"
    printf '%s' "${addresses:--}"
}

is_default_route_interface() {
    local iface="$1"
    if ip -4 route show default 2>/dev/null | awk -v wanted="$iface" '{for (i=1; i<NF; i++) if ($i == "dev" && $(i+1) == wanted) found=1} END {exit !found}'; then
        return 0
    fi
    ip -6 route show default 2>/dev/null | awk -v wanted="$iface" '{for (i=1; i<NF; i++) if ($i == "dev" && $(i+1) == wanted) found=1} END {exit !found}'
}


resolve_wireless_interface() {
    local old_iface="$WIFI_IF" iface candidate="" mac candidates count=0
    if [[ -n "${DRIVER_MODULE:-}" ]]; then
        modprobe "$DRIVER_MODULE" >/dev/null 2>&1 || warn "Could not load the configured Wi-Fi driver module: $DRIVER_MODULE"
    fi
    command -v rfkill >/dev/null 2>&1 && rfkill unblock wifi >/dev/null 2>&1 || true

    if [[ -n "$WIFI_IF" ]] && iw dev "$WIFI_IF" info >/dev/null 2>&1 && supports_ap_mode "$WIFI_IF"; then
        mac="$(interface_mac "$WIFI_IF" 2>/dev/null || true)"
        if [[ -n "${WIFI_MAC:-}" && "$mac" != "$WIFI_MAC" ]]; then
            warn "Configured Wi-Fi interface name $WIFI_IF now refers to a different adapter (${mac:-MAC unavailable}). Searching for the saved adapter $WIFI_MAC."
        else
            if [[ -n "$mac" && ( "$mac" != "${WIFI_MAC:-}" || ( "$NETWORK_MODE" == "routed" && "$mac" != "${SEGMENT_MACS[0]:-}" ) ) ]]; then
                [[ -z "${WIFI_MAC:-}" ]] || ENRA_INTERFACE_REBOUND=yes
                WIFI_MAC="$mac"
                if [[ "$NETWORK_MODE" == "routed" ]]; then
                    SEGMENT_MACS[0]="$mac"
                fi
                save_main_config
                log "Saved Wi-Fi adapter identity: $WIFI_IF ($WIFI_MAC)."
            fi
            return 0
        fi
    fi

    if [[ -n "${WIFI_MAC:-}" ]]; then
        while IFS= read -r iface; do
            [[ -n "$iface" ]] || continue
            supports_ap_mode "$iface" || continue
            mac="$(interface_mac "$iface" 2>/dev/null || true)"
            if [[ "$mac" == "$WIFI_MAC" ]]; then
                candidate="$iface"
                break
            fi
        done < <(wireless_list)
    fi

    if [[ -z "$candidate" ]]; then
        case "${AUTO_DISCOVER_WIFI,,}" in
            true|yes|1|on)
                candidates="$(wireless_ap_interfaces)"
                count="$(grep -c . <<< "$candidates" || true)"
                if (( count == 1 )); then
                    candidate="$candidates"
                elif (( count > 1 )); then
                    warn "Multiple AP-capable Wi-Fi interfaces were detected and the configured adapter is unavailable. Reconnect the configured adapter or run 'enra setup' to select one."
                    return 1
                fi
                ;;
            *)
                warn "Automatic Wi-Fi adapter discovery is disabled."
                return 1
                ;;
        esac
    fi

    if [[ -z "$candidate" ]]; then
        warn "No AP-capable Wi-Fi adapter is currently available."
        return 1
    fi

    WIFI_IF="$candidate"
    WIFI_MAC="$(interface_mac "$candidate" 2>/dev/null || true)"
    ENRA_INTERFACE_REBOUND=yes
    if [[ "$NETWORK_MODE" == "routed" && "${SEGMENT_IFACES[0]:-}" == "$old_iface" ]]; then
        SEGMENT_IFACES[0]="$candidate"
        SEGMENT_MACS[0]="$WIFI_MAC"
    fi

    replace_interface_directive "$HOSTAPD_FILE" "$old_iface" "$candidate" interface
    if [[ "$NETWORK_MODE" == "routed" ]]; then
        replace_interface_directive "$DNSMASQ_FILE" "$old_iface" "$candidate" interface
    fi
    [[ -z "$old_iface" ]] || rm -f "/etc/systemd/network/00-enra-$old_iface.network"
    save_main_config
    configure_network_manager
    configure_networkd_unmanaged
    [[ "$old_iface" == "$candidate" ]] || release_interface_to_network_manager "$old_iface"
    success "Bound ENRA to detected Wi-Fi adapter $WIFI_IF ($WIFI_MAC)."
    return 0
}

resolve_uplink_interface() {
    local old_iface="$UPLINK_IF" iface candidate="" candidate_type mac iface_path
    local class_net="${ENRA_SYS_CLASS_NET:-/sys/class/net}"

    if [[ -n "$UPLINK_IF" ]] && ip link show dev "$UPLINK_IF" >/dev/null 2>&1; then
        mac="$(interface_mac "$UPLINK_IF" 2>/dev/null || true)"
        if [[ -z "${UPLINK_MAC:-}" || "$mac" == "$UPLINK_MAC" ]]; then
            if [[ -n "$mac" && -z "${UPLINK_MAC:-}" ]]; then
                UPLINK_MAC="$mac"
                save_main_config
                log "Saved upstream adapter identity: $UPLINK_IF ($UPLINK_MAC)."
            fi
            return 0
        fi
        warn "Configured upstream interface name $UPLINK_IF now belongs to a different adapter (${mac:-MAC unavailable}). Searching for the saved adapter $UPLINK_MAC."
    fi

    [[ -n "${UPLINK_MAC:-}" ]] || {
        warn "Configured upstream interface $UPLINK_IF is missing and has no saved MAC identity. Run 'enra setup' to select its replacement."
        return 1
    }

    for iface_path in "$class_net"/*; do
        [[ -d "$iface_path" ]] || continue
        iface="${iface_path##*/}"
        [[ "$iface" != "lo" && "$iface" != "$BRIDGE_IF" && "$iface" != "$WIFI_IF" ]] || continue
        candidate_type="$(interface_type_label "$iface")"
        [[ "$candidate_type" == "Wired" || "$candidate_type" == "Wi-Fi" ]] || continue
        mac="$(interface_mac "$iface" 2>/dev/null || true)"
        if [[ -n "$mac" && "$mac" == "$UPLINK_MAC" ]]; then
            candidate="$iface"
            break
        fi
    done

    if [[ -z "$candidate" ]]; then
        warn "The saved upstream adapter ($UPLINK_MAC) is not currently present. Refusing to claim a different adapter; run 'enra setup' to choose a replacement."
        return 1
    fi

    UPLINK_IF="$candidate"
    ENRA_INTERFACE_REBOUND=yes
    [[ -z "$old_iface" ]] || rm -f "/etc/systemd/network/00-enra-$old_iface.network"
    save_main_config
    configure_network_manager
    configure_networkd_unmanaged
    [[ "$old_iface" == "$candidate" ]] || release_interface_to_network_manager "$old_iface"
    success "Rebound ENRA upstream to adapter $UPLINK_IF ($UPLINK_MAC)."
    return 0
}

resolve_wired_segment_interfaces() {
    [[ "$NETWORK_MODE" == "routed" ]] || return 0

    local class_net="${ENRA_SYS_CLASS_NET:-/sys/class/net}"
    local i j first_segment_index=0 old_iface expected_mac current_mac iface_path iface candidate candidate_type used changed=no
    local -a released_ifaces=()
    [[ "$ACCESS_MODE" != "wifi" ]] || first_segment_index=1
    for ((i = first_segment_index; i < ${#SEGMENT_IFACES[@]}; i++)); do
        old_iface="${SEGMENT_IFACES[$i]}"
        expected_mac="${SEGMENT_MACS[$i]:-}"
        current_mac=""
        [[ ! -d "$class_net/$old_iface" ]] || current_mac="$(interface_mac "$old_iface" 2>/dev/null || true)"

        if [[ -d "$class_net/$old_iface" ]]; then
            if [[ -z "$expected_mac" ]]; then
                if [[ -n "$current_mac" ]]; then
                    SEGMENT_MACS[$i]="$current_mac"
                    changed=yes
                fi
                continue
            fi
            [[ "$current_mac" != "$expected_mac" ]] || continue
            warn "Configured LAN interface name $old_iface now belongs to a different adapter (${current_mac:-MAC unavailable}). Searching for the saved adapter $expected_mac."
        fi

        [[ -n "$expected_mac" ]] || {
            warn "LAN interface $old_iface is unavailable and has no saved MAC identity; run 'enra setup' to select its replacement."
            continue
        }

        candidate=""
        for iface_path in "$class_net"/*; do
            [[ -d "$iface_path" ]] || continue
            iface="${iface_path##*/}"
            [[ "$iface" != "lo" && "$iface" != "$BRIDGE_IF" && "$iface" != "$UPLINK_IF" && "$iface" != "$WIFI_IF" ]] || continue
            candidate_type="$(interface_type_label "$iface")"
            [[ "$candidate_type" == "Wired" ]] || continue
            current_mac="$(interface_mac "$iface" 2>/dev/null || true)"
            [[ -n "$current_mac" && "$current_mac" == "$expected_mac" ]] || continue
            [[ -z "${UPLINK_MAC:-}" || "$current_mac" != "$UPLINK_MAC" ]] || continue

            used=no
            for ((j = 0; j < ${#SEGMENT_IFACES[@]}; j++)); do
                [[ "$j" -eq "$i" || "${SEGMENT_IFACES[$j]}" != "$iface" ]] || used=yes
            done
            [[ "$used" == "no" ]] || continue
            candidate="$iface"
            break
        done

        if [[ -n "$candidate" ]]; then
            SEGMENT_IFACES[$i]="$candidate"
            rebind_upstream_access_interface "$old_iface" "$candidate"
            ENRA_INTERFACE_REBOUND=yes
            changed=yes
            if [[ -n "$old_iface" && "$old_iface" != "$candidate" ]]; then
                rm -f "/etc/systemd/network/00-enra-$old_iface.network"
                released_ifaces+=("$old_iface")
            fi
            log "Rebound ${SEGMENT_NAMES[$i]} to adapter $candidate ($expected_mac)."
        elif [[ -d "$class_net/$old_iface" ]]; then
            warn "Refusing to use $old_iface for ${SEGMENT_NAMES[$i]}: its MAC does not match the saved adapter $expected_mac, and the saved adapter is not present."
            return 1
        else
            warn "Saved LAN adapter $expected_mac for ${SEGMENT_NAMES[$i]} is not currently present; the segment will remain unavailable until it returns."
        fi
    done

    if [[ "$changed" == "yes" ]]; then
        save_main_config || { warn "Could not persist the recovered wired LAN adapter identities."; return 1; }
        write_dnsmasq_config || { warn "Could not update DHCP/DNS bindings after wired LAN adapter recovery."; return 1; }
        configure_network_manager
        configure_networkd_unmanaged
        for old_iface in "${released_ifaces[@]}"; do
            release_interface_to_network_manager "$old_iface"
        done
    fi
    return 0
}

resolve_configured_interfaces() {
    local wifi_ready=yes uplink_ready=yes
    resolve_wired_segment_interfaces || wifi_ready=no
    if [[ "$ACCESS_MODE" == "wifi" ]]; then
        resolve_wireless_interface || wifi_ready=no
    else
        local iface found_segment=no
        for iface in "${SEGMENT_IFACES[@]}"; do
            if [[ -d "/sys/class/net/$iface" ]]; then found_segment=yes; break; fi
        done
        if [[ "$found_segment" != "yes" ]]; then
            warn "No configured wired LAN interface is currently available."
            wifi_ready=no
        fi
    fi
    resolve_uplink_interface || uplink_ready=no

    [[ "$wifi_ready" == "yes" ]] || return 1
    if [[ "$uplink_ready" != "yes" ]]; then
        if [[ "$NETWORK_MODE" == "bridge" ]]; then
            warn "Bridge mode is degraded: Wi-Fi remains available, but its Ethernet uplink is disconnected."
        elif [[ "$ACCESS_MODE" == "wired" ]]; then
            warn "Routed mode is degraded: local wired LAN segments remain available, but the upstream interface is unavailable."
        else
            warn "Routed mode is degraded: local Wi-Fi remains available, but its upstream interface is unavailable."
        fi
    fi
    return 0
}


install_rtl8821au_firmware() {
    log "Checking firmware package for RTL8821AU."
    case "$PACKAGE_MANAGER:$DISTRO_ID" in
        apt:debian)
            apt-get install -y firmware-realtek ||
                warn "firmware-realtek unavailable. Debian may need the non-free-firmware repository component enabled."
            ;;
        apt:*)
            apt-get install -y linux-firmware ||
                warn "linux-firmware could not be installed automatically."
            ;;
        dnf:*)
            dnf install -y linux-firmware ||
                warn "linux-firmware could not be installed automatically."
            ;;
        pacman:*)
            pacman -S --needed --noconfirm linux-firmware ||
                warn "linux-firmware could not be installed automatically."
            ;;
        zypper:*)
            zypper --non-interactive install kernel-firmware-realtek ||
                warn "kernel-firmware-realtek could not be installed automatically."
            ;;
    esac
}

install_rtl8821au() {
    local kernel
    kernel="$(uname -r)"
    install_packages build || return $?
    [[ -e "/lib/modules/$kernel/build" ]] || {
        warn "Matching kernel headers are unavailable for $kernel."
        return 2
    }
    mkdir -p "$(dirname "$RTL8821AU_DIR")"
    if [[ ! -d "$RTL8821AU_DIR/.git" ]]; then
        git clone --depth 1 "$RTL8821AU_REPO" "$RTL8821AU_DIR"
    else
        git -C "$RTL8821AU_DIR" pull --ff-only
    fi
    if [[ -f "$RTL8821AU_DIR/core/rtw_xmit.c" ]] &&
       grep -q '_FW_UNDER_SURVEY' "$RTL8821AU_DIR/core/rtw_xmit.c"; then
        sed -i 's/_FW_UNDER_SURVEY/WIFI_UNDER_SURVEY/g' "$RTL8821AU_DIR/core/rtw_xmit.c"
    fi
    (cd "$RTL8821AU_DIR" && sh ./install-driver.sh NoPrompt) ||
        die "RTL8821AU DKMS installation failed. Inspect the DKMS build log."
    modprobe 8821au || die "Could not load the 8821au module."
    DRIVER_MODULE="8821au"
}

discover_driver() {
    local usb_list="$1" result
    if [[ -n "$(wireless_list)" ]]; then return 0; fi
    if [[ "$usb_list" == *"0bda:0811"* ]]; then
        install_rtl8821au_firmware
        modprobe rtw88_8821au >/dev/null 2>&1 || true
        modprobe 8821au >/dev/null 2>&1 || true
        sleep 2
        if [[ -n "$(wireless_list)" ]]; then return 0; fi
        warn "RTL8821AU USB adapter detected, but no wireless interface appeared."
        read -r -p "Install the upstream RTL8821AU DKMS driver? [y/N] " answer
        if [[ ! "$answer" =~ ^[Yy]$ ]]; then
            warn "Wireless driver installation skipped. Connect a supported adapter or install its driver, then rerun ENRA."
            return 1
        fi
        if install_rtl8821au; then
            [[ -n "$(wireless_list)" ]] && return 0
            warn "The driver installed, but no wireless interface appeared. Check dmesg and USB passthrough."
            return 1
        else
            result=$?
            return "$result"
        fi
    fi
    warn "No wireless interface found. ENRA has installed its base dependencies but cannot configure an access point yet."
    warn "Connect a supported Wi-Fi adapter, install its Linux driver/firmware, verify with 'iw dev', then rerun ENRA."
    return 1
}

choose_wireless_interface() {
    local iface selected="" default_index=1 selection selection_number i
    local -a choices=()
    mapfile -t choices < <(wireless_ap_interfaces)
    if (("${#choices[@]}" == 0)); then
        if [[ -n "$(wireless_list)" ]]; then
            die "A Wi-Fi adapter was detected, but none of its drivers advertise access-point support. Check adapter/driver compatibility, then run 'sudo enra setup' again."
        fi
        die "No Wi-Fi adapter was detected. Connect a supported Wi-Fi adapter and run 'sudo enra setup' again."
    fi
    for i in "${!choices[@]}"; do
        if [[ "${choices[$i]}" == "${WIFI_IF:-}" ]]; then
            default_index=$((i + 1))
            break
        fi
    done
    if (("${#choices[@]}" == 1)); then
        WIFI_IF="${choices[0]}"
        success "Detected the Wi-Fi adapter: $WIFI_IF"
    else
        printf '\nWi-Fi adapters that support access-point mode:\n' >&2
        printf '  %-3s %-16s %-16s %-12s\n' "#" "Adapter" "Connection" "IPv4 address" >&2
        for i in "${!choices[@]}"; do
            iface="${choices[$i]}"
            printf '  %-3s %-16s %-16s %-12s\n' "$((i + 1))" "$iface" "$(interface_link_label "$iface")" "$(interface_ipv4_label "$iface")" >&2
        done
        read -r -p "Select the Wi-Fi adapter by number [$default_index]: " selection
        selection="${selection:-$default_index}"
        if [[ "$selection" =~ ^[0-9]+$ ]]; then
            selection_number=$((10#$selection))
        else
            selection_number=0
        fi
        if ((selection_number >= 1 && selection_number <= ${#choices[@]})); then
            WIFI_IF="${choices[$((selection_number - 1))]}"
        else
            for iface in "${choices[@]}"; do
                if [[ "$selection" == "$iface" ]]; then
                    WIFI_IF="$iface"
                    break
                fi
            done
            [[ -n "$WIFI_IF" ]] || die "That selection does not match a listed Wi-Fi adapter."
        fi
    fi
    supports_ap_mode "$WIFI_IF" || die "$WIFI_IF does not advertise access-point mode. Use a compatible Wi-Fi adapter/driver."
    WIFI_MAC="$(interface_mac "$WIFI_IF" 2>/dev/null || true)"
    success "Wi-Fi adapter selected: $WIFI_IF (${WIFI_MAC:-MAC unavailable})"
}


choose_access_mode() {
    local answer default_mode=1 available
    available="$(wireless_ap_interfaces 2>/dev/null || true)"
    if [[ "${ACCESS_MODE:-}" == "wired" || -z "$available" ]]; then default_mode=2; fi
    printf '\nHow will devices connect to ENRA?\n'
    printf '  1) Wi-Fi access point (requires an AP-capable Wi-Fi radio)\n'
    printf '  2) Wired Ethernet networks (no Wi-Fi adapter required)\n'
    read -r -p "Select an access type [$default_mode]: " answer
    answer="${answer:-$default_mode}"
    case "$answer" in
        1|wifi|wireless) ACCESS_MODE="wifi" ;;
        2|wired|ethernet) ACCESS_MODE="wired" ;;
        *) die "Enter 1 for Wi-Fi or 2 for wired Ethernet." ;;
    esac
    READY_MARKER="/run/enra/wifi-ready"
    [[ "$ACCESS_MODE" != "wired" ]] || READY_MARKER="/run/enra/network-ready"
}

choose_network_mode() {
    local answer
    printf '\nHow should devices connected to ENRA reach your network?\n'
    printf '  1) Join my existing network (Bridge)\n'
    printf '     Your current router/firewall continues to provide IP addresses and internet access.\n'
    printf '     Choose this when ENRA should act like an additional Wi-Fi access point.\n'
    printf '  2) Create a separate network (Routed)\n'
    printf '     ENRA provides IP addresses, routing and isolation for connected devices.\n'
    printf '     Choose this when ENRA should create its own network behind your router.\n'
    read -r -p "Select a mode [2]: " answer
    case "$answer" in
        1|bridge) NETWORK_MODE="bridge" ;;
        ""|2|routed) NETWORK_MODE="routed" ;;
        *) die "Enter 1 to join your existing network, or 2 to create a separate network." ;;
    esac
}

choose_interface() {
    local prompt="$1" protect_default="$2" exclude_uplink="${3:-no}" require_wired="${4:-no}" exclude_segments="${5:-no}"
    local iface path kind link ipv4 route selected class_net="${ENRA_SYS_CLASS_NET:-/sys/class/net}" segment_iface
    local default_index=1 default_route_index=0 connected_index=0 selection selection_number i found=no
    local -a choices=()

    printf '\n%s\n' "$prompt" >&2
    printf 'Select an adapter number. Adapters already assigned to ENRA are marked as in use.\n' >&2
    printf '  %-3s %-16s %-14s %-18s %-18s %s\n' "#" "Adapter" "Type" "Link" "IPv4 address" "Role" >&2

    for path in "$class_net"/*; do
        [[ -d "$path" ]] || continue
        iface="${path##*/}"
        [[ "$iface" != "lo" && "$iface" != "$WIFI_IF" && "$iface" != "$BRIDGE_IF" ]] || continue
        kind="$(interface_type_label "$iface")"
        if [[ "$protect_default" == "yes" || "$require_wired" == "yes" ]]; then
            [[ "$kind" == "Wired" ]] || continue
        else
            [[ "$kind" == "Wired" || "$kind" == "Wi-Fi" ]] || continue
        fi
        link="$(interface_link_label "$iface")"
        ipv4="$(interface_ipv4_label "$iface")"
        if [[ "$exclude_uplink" == "yes" && "$iface" == "$UPLINK_IF" ]]; then
            printf '  %-3s %-16s %-14s %-18s %-18s %s\n' "-" "$iface" "$kind" "$link" "$ipv4" "In use; not selectable" >&2
            continue
        fi
        if [[ "$exclude_segments" == "yes" ]]; then
            for segment_iface in "${SEGMENT_IFACES[@]}"; do
                if [[ "$iface" == "$segment_iface" ]]; then
                    printf '  %-3s %-16s %-14s %-18s %-18s %s\n' "-" "$iface" "$kind" "$link" "$ipv4" "In use; not selectable" >&2
                    continue 2
                fi
            done
        fi
        route=" "
        if is_default_route_interface "$iface"; then
            route="Internet"
            if [[ "$protect_default" == "yes" ]]; then
                printf '  %-3s %-16s %-14s %-18s %-18s %s\n' "-" "$iface" "$kind" "$link" "$ipv4" "In use; not selectable" >&2
                continue
            fi
        fi
        choices+=("$iface")
        i="${#choices[@]}"
        printf '  %-3s %-16s %-14s %-18s %-18s %s\n' "$i" "$iface" "$kind" "$link" "$ipv4" "$route" >&2
        if [[ "$link" == "Connected" && "$connected_index" -eq 0 ]]; then
            connected_index="$i"
        fi
        if [[ "$protect_default" != "yes" && "$route" == "Internet" && "$default_route_index" -eq 0 ]]; then
            default_route_index="$i"
        fi
    done

    if [[ "$protect_default" == "yes" ]]; then
        (( connected_index == 0 )) || default_index="$connected_index"
    elif (( default_route_index > 0 )); then
        default_index="$default_route_index"
    elif (( connected_index > 0 )); then
        default_index="$connected_index"
    fi

    (("${#choices[@]}" > 0)) || {
        if [[ "$protect_default" == "yes" ]]; then
            die "No unused network adapter is available. Connect a separate Ethernet cable/adapter for ENRA. Your current internet adapter was intentionally protected."
        fi
        die "No suitable network adapter was detected. Connect the adapter and try again."
    }

    read -r -p "Select an adapter by number [$default_index]: " selected
    selected="${selected:-$default_index}"
    if [[ "$selected" =~ ^[0-9]+$ ]]; then
        selection_number=$((10#$selected))
    else
        selection_number=0
    fi
    if ((selection_number >= 1 && selection_number <= ${#choices[@]})); then
        selected="${choices[$((selection_number - 1))]}"
    else
        for iface in "${choices[@]}"; do
            if [[ "$selected" == "$iface" ]]; then
                found=yes
                break
            fi
        done
        [[ "$found" == "yes" ]] || die "That selection does not match a listed adapter."
    fi
    ip link show dev "$selected" >/dev/null 2>&1 || die "The selected adapter is no longer available: $selected"
    if [[ "$protect_default" == "yes" ]] && is_default_route_interface "$selected"; then
        die "$selected is carrying the computer's internet/default route. Choose a separate adapter connected to the LAN instead."
    fi
    printf '%s' "$selected"
}


capture_bridge_addresses() {
    local iface="$1" line address
    BRIDGE_ADDRESSES=()

    while IFS= read -r line; do
        [[ -n "$line" ]] || continue
        if grep -Eq '(^|[[:space:]])dynamic([[:space:]]|$)' <<< "$line"; then
            die "$iface has a dynamically assigned global IP address. ENRA cannot safely persist a DHCP/SLAAC lease on the bridge. Configure a static address or use Routed mode."
        fi
        address="$(awk '{for (i = 1; i <= NF; i++) if ($i == "inet" || $i == "inet6") {print $(i + 1); exit}}' <<< "$line")"
        [[ -n "$address" ]] && BRIDGE_ADDRESSES+=("$address")
    done < <(ip -o address show dev "$iface" scope global 2>/dev/null)
}

move_global_addresses() {
    local source="$1" target="$2" family address

    for family in -4 -6; do
        while IFS= read -r address; do
            [[ -n "$address" ]] || continue
            if ! ip "$family" -o address show dev "$target" scope global 2>/dev/null |
                awk '{print $4}' | grep -Fxq "$address"; then
                ip "$family" address add "$address" dev "$target" || return 1
            fi
            ip "$family" address del "$address" dev "$source" || return 1
        done < <(ip "$family" -o address show dev "$source" scope global 2>/dev/null | awk '{print $4}')
    done
}

apply_saved_bridge_addresses() {
    local address family
    for address in "${BRIDGE_ADDRESSES[@]}"; do
        [[ -n "$address" ]] || continue
        if [[ "$address" == *:* ]]; then
            family="-6"
        else
            family="-4"
        fi
        ip "$family" address replace "$address" dev "$BRIDGE_IF" || return 1
    done
}

validate_bridge_port() {
    local iface="$1"
    [[ ! -L "/sys/class/net/$iface/master" ]] || die "$iface is already attached to a bridge/master."
    if grep -RqsE "^[[:space:]]*(auto|allow-hotplug|iface)[[:space:]]+$iface([[:space:]]|$)" \
        /etc/network/interfaces /etc/network/interfaces.d 2>/dev/null; then
        die "$iface is configured by ifupdown. Remove that stanza before assigning it to ENRA."
    fi
    capture_bridge_addresses "$iface"
    if (("${#BRIDGE_ADDRESSES[@]}" > 0)); then
        log "Existing static addresses on $iface will be moved to $BRIDGE_IF: ${BRIDGE_ADDRESSES[*]}"
    fi
}



remove_ipv4_link_local_address() {
    local iface="$1" address
    while IFS= read -r address; do
        [[ "$address" == 169.254.* ]] || continue
        ip -4 address del "$address" dev "$iface" ||
            return 1
        log "Removed stale IPv4 link-local address $address from $iface before assigning its ENRA subnet."
    done < <(ip -4 -o address show dev "$iface" scope global 2>/dev/null | awk '{print $4}')
}

validate_routed_port_addresses() {
    local iface="$1" address_line assigned_address
    while IFS= read -r address_line; do
        assigned_address="$(awk '{for (i = 1; i <= NF; i++) if ($i == "inet" || $i == "inet6") {print $(i + 1); exit}}' <<< "$address_line")"
        [[ -n "$assigned_address" ]] || continue
        [[ "$assigned_address" == 169.254.* ]] && continue
        if grep -Eq '(^|[[:space:]])dynamic([[:space:]]|$)' <<< "$address_line"; then
            continue
        fi
        die "$iface already has a static global IP address ($assigned_address). Remove it or choose a dedicated, unconfigured LAN interface."
    done < <(ip -o address show dev "$iface" scope global 2>/dev/null)
}

remove_dynamic_addresses() {
    local iface="$1" family address
    for family in -4 -6; do
        while IFS= read -r address; do
            [[ -n "$address" ]] || continue
            ip "$family" address del "$address" dev "$iface" ||
                return 1
            log "Released dynamic address $address from $iface before assigning its ENRA subnet."
        done < <(ip "$family" -o address show dev "$iface" scope global 2>/dev/null |
            awk '$0 ~ /(^|[[:space:]])dynamic([[:space:]]|$)/ {
                for (i = 1; i <= NF; i++) {
                    if ($i == "inet" || $i == "inet6") {
                        print $(i + 1)
                        break
                    }
                }
            }')
    done
}

validate_routed_port() {
    local iface="$1" i expected master previous_bridge_port=no
    [[ "$iface" =~ ^[[:alnum:]_.:-]{1,15}$ ]] || die "Unsupported interface name: $iface"
    if [[ -L "/sys/class/net/$iface/master" ]]; then
        master="$(basename "$(readlink -f "/sys/class/net/$iface/master")")"
        if [[ "$PREVIOUS_NETWORK_MODE" == "bridge" &&
              "$iface" == "$PREVIOUS_BRIDGE_UPLINK_IF" &&
              "$master" == "$BRIDGE_IF" ]]; then
            previous_bridge_port=yes
        else
            die "$iface is already attached to a bridge/master."
        fi
    fi
    if iw dev 2>/dev/null | awk '$1 == "Interface" {print $2}' | grep -Fxq "$iface"; then
        die "$iface is wireless. Additional routed segments currently require dedicated Ethernet interfaces."
    fi

    if [[ "$previous_bridge_port" == "yes" ]]; then
        if ip -o address show dev "$iface" scope global 2>/dev/null | grep -q .; then
            die "$iface has a global IP address while still attached to the previous ENRA bridge. Stop and inspect the bridge before reconfiguring."
        fi
        if grep -RqsE "^[[:space:]]*(auto|allow-hotplug|iface)[[:space:]]+$iface([[:space:]]|$)" \
            /etc/network/interfaces /etc/network/interfaces.d 2>/dev/null; then
            die "$iface is configured by ifupdown. Remove that stanza before assigning it to an ENRA segment."
        fi
        return 0
    fi

    # A segment already managed by the previous ENRA configuration may keep
    # its assigned address during an in-place setup update.
    for ((i = 0; i < ${#PREVIOUS_SEGMENT_IFACES[@]}; i++)); do
        if [[ "$iface" == "${PREVIOUS_SEGMENT_IFACES[$i]}" ]]; then
            expected="${PREVIOUS_SEGMENT_GATEWAYS[$i]}/${PREVIOUS_SEGMENT_PREFIXES[$i]}"
            if ip -4 -o address show dev "$iface" 2>/dev/null | awk '{print $4}' | grep -Fxq "$expected"; then
                return 0
            fi
        fi
    done

    validate_routed_port_addresses "$iface"
    if grep -RqsE "^[[:space:]]*(auto|allow-hotplug|iface)[[:space:]]+$iface([[:space:]]|$)" \
        /etc/network/interfaces /etc/network/interfaces.d 2>/dev/null; then
        die "$iface is configured by ifupdown. Remove that stanza before assigning it to an ENRA segment."
    fi
}
validate_segment_network() {
    local gateway="$1" prefix="$2" start="$3" end="$4" dns="$5" network
    shift 5
    network="$(python3 - "$gateway" "$prefix" "$start" "$end" "$dns" "$@" <<'PY'
import ipaddress, sys

try:
    gateway = ipaddress.IPv4Address(sys.argv[1])
    prefix = int(sys.argv[2])
    start = ipaddress.IPv4Address(sys.argv[3])
    end = ipaddress.IPv4Address(sys.argv[4])
    ipaddress.IPv4Address(sys.argv[5])
    if not 8 <= prefix <= 30:
        raise ValueError("Subnet prefix must be between 8 and 30.")
    network = ipaddress.IPv4Network((gateway, prefix), strict=False)
    if gateway in (network.network_address, network.broadcast_address):
        raise ValueError("Gateway must be a usable address in the subnet.")
    if start not in network or end not in network or start > end:
        raise ValueError("DHCP range must be ordered and inside the segment subnet.")
    if start in (network.network_address, network.broadcast_address) or end in (network.network_address, network.broadcast_address):
        raise ValueError("DHCP range cannot include the network or broadcast address.")
    if start <= gateway <= end:
        raise ValueError("Gateway must be outside the DHCP range.")
    for existing in sys.argv[6:]:
        if network.overlaps(ipaddress.IPv4Network(existing)):
            raise ValueError(f"Segment subnet overlaps another ENRA segment: {existing}")
    print(network.with_prefixlen)
except ValueError as error:
    raise SystemExit(str(error))
PY
)" || return 1
    if ip route show "$network" 2>/dev/null | grep -q .; then
        local previous_network allowed=no
        for previous_network in "${PREVIOUS_SEGMENT_NETWORKS[@]}"; do
            [[ "$previous_network" != "$network" ]] || allowed=yes
        done
        if [[ "$allowed" != "yes" ]]; then
            printf 'Subnet %s overlaps a route already present on this machine.\n' "$network" >&2
            return 1
        fi
    fi
    printf '%s' "$network"
}


configure_wired_interfaces() {
    local segment_count selected i gateway prefix start end network
    NETWORK_MODE="routed"
    WIFI_IF=""
    WIFI_MAC=""
    UPLINK_IF="$(choose_interface "Select the Ethernet adapter connected to your existing router/internet." no no yes)"
    UPLINK_MAC="$(interface_mac "$UPLINK_IF" 2>/dev/null || true)"
    read -r -p "DNS server for connected devices [1.1.1.1]: " DNS_UPSTREAM
    DNS_UPSTREAM="${DNS_UPSTREAM:-1.1.1.1}"
    python3 -c 'import ipaddress,sys; ipaddress.IPv4Address(sys.argv[1])' "$DNS_UPSTREAM" >/dev/null 2>&1 ||
        die "Enter a valid IPv4 DNS server address, for example 1.1.1.1."
    SEGMENT_IFACES=() SEGMENT_MACS=() SEGMENT_NAMES=() SEGMENT_GATEWAYS=()
    SEGMENT_PREFIXES=() SEGMENT_NETWORKS=() SEGMENT_DHCP_STARTS=() SEGMENT_DHCP_ENDS=()
    read -r -p "How many wired LAN segments should ENRA create? [1]: " segment_count
    segment_count="${segment_count:-1}"
    [[ "$segment_count" =~ ^[0-9]+$ ]] || die "Enter a whole number of wired LAN segments."
    segment_count=$((10#$segment_count))
    (( segment_count >= 1 && segment_count <= 32 )) || die "ENRA supports between 1 and 32 wired LAN segments."
    for ((i = 1; i <= segment_count; i++)); do
        printf '\nWired LAN segment %s of %s\n' "$i" "$segment_count" >&2
        selected="$(choose_interface "Select a dedicated Ethernet adapter for this LAN segment." yes yes yes yes)"
        [[ "$selected" != "$UPLINK_IF" ]] || die "$selected is already assigned as the upstream interface."
        validate_routed_port "$selected"
        gateway="10.$((41 + i)).0.1"; prefix="24"
        start="10.$((41 + i)).0.50"; end="10.$((41 + i)).0.200"
        if ! network="$(validate_segment_network "$gateway" "$prefix" "$start" "$end" "$DNS_UPSTREAM" "${SEGMENT_NETWORKS[@]}" 2>/dev/null)"; then
            network="$(next_segment_network)" || die "ENRA could not find an unused subnet for wired LAN segment $i."
            gateway="${network%.*}.1"; start="${network%.*}.50"; end="${network%.*}.200"
        fi
        SEGMENT_IFACES+=("$selected")
        SEGMENT_MACS+=("$(interface_mac "$selected" 2>/dev/null || true)")
        SEGMENT_NAMES+=("Ethernet $i")
        SEGMENT_GATEWAYS+=("$gateway")
        SEGMENT_PREFIXES+=("$prefix")
        SEGMENT_NETWORKS+=("$network")
        SEGMENT_DHCP_STARTS+=("$start")
        SEGMENT_DHCP_ENDS+=("$end")
        printf '  Assigned subnet: %s (gateway %s)\n' "$network" "$gateway" >&2
    done
    AP_GATEWAY="${SEGMENT_GATEWAYS[0]}"; AP_PREFIX="${SEGMENT_PREFIXES[0]}"
    AP_NETWORK="${SEGMENT_NETWORKS[0]}"; DHCP_START="${SEGMENT_DHCP_STARTS[0]}"
    DHCP_END="${SEGMENT_DHCP_ENDS[0]}"
    SSID="" SSID_HEX="" COUNTRY_CODE="" BAND="" CHANNEL="" SECURITY="" PASSPHRASE=""
    if systemctl is-active --quiet dnsmasq.service; then
        die "The system dnsmasq.service is active. Stop and inspect that service before choosing a separate ENRA network."
    fi
}

configure_interfaces() {
    local segment_count selected i default_gateway gateway prefix start end network existing
    local customize add_segments

    if [[ "$NETWORK_MODE" == "bridge" ]]; then
        UPLINK_IF="$(choose_interface "Select the wired adapter connected to the network you want Wi-Fi to join." yes)"
        UPLINK_MAC="$(interface_mac "$UPLINK_IF" 2>/dev/null || true)"
        [[ "$UPLINK_IF" != "$WIFI_IF" ]] || die "The Wi-Fi adapter and wired adapter must be different."
        validate_bridge_port "$UPLINK_IF"
        AP_GATEWAY="" AP_PREFIX="" AP_NETWORK="" DHCP_START="" DHCP_END="" DNS_UPSTREAM=""
        SEGMENT_IFACES=() SEGMENT_NAMES=() SEGMENT_GATEWAYS=() SEGMENT_PREFIXES=()
        SEGMENT_NETWORKS=() SEGMENT_DHCP_STARTS=() SEGMENT_DHCP_ENDS=()
        return 0
    fi

    UPLINK_IF="$(choose_interface "Select the adapter connected to your existing router/internet." no)"
    UPLINK_MAC="$(interface_mac "$UPLINK_IF" 2>/dev/null || true)"
    [[ "$UPLINK_IF" != "$WIFI_IF" ]] || die "The Wi-Fi adapter and internet adapter must be different."

    read -r -p "DNS server for connected devices [1.1.1.1]: " DNS_UPSTREAM
    DNS_UPSTREAM="${DNS_UPSTREAM:-1.1.1.1}"
    python3 -c 'import ipaddress,sys; ipaddress.IPv4Address(sys.argv[1])' "$DNS_UPSTREAM" >/dev/null 2>&1 ||
        die "Enter a valid IPv4 DNS server address, for example 1.1.1.1."
    SEGMENT_IFACES=("$WIFI_IF")
    SEGMENT_MACS=("$WIFI_MAC")
    SEGMENT_NAMES=("Wi-Fi")
    SEGMENT_GATEWAYS=()
    SEGMENT_PREFIXES=()
    SEGMENT_NETWORKS=()
    SEGMENT_DHCP_STARTS=()
    SEGMENT_DHCP_ENDS=()

    gateway="10.42.0.1"
    prefix="24"
    start="10.42.0.50"
    end="10.42.0.200"
    if ! network="$(validate_segment_network "$gateway" "$prefix" "$start" "$end" "$DNS_UPSTREAM" 2>/dev/null)"; then
        warn "The recommended Wi-Fi subnet is already in use. ENRA will select an unused subnet automatically."
        network="$(next_segment_network)" || die "ENRA could not find an unused Wi-Fi subnet. Connect the adapters you need, then try again."
        gateway="${network%/*}"
        gateway="${gateway%.*}.1"
        start="${gateway%.*}.50"
        end="${gateway%.*}.200"
    fi

    printf '\nENRA has selected safe default network settings for Wi-Fi:\n' >&2
    printf '  Gateway: %s\n  Device address range: %s-%s\n' "$gateway" "$start" "$end" >&2
    read -r -p "Do you need to customize these network settings? [y/N]: " customize
    if [[ "$customize" =~ ^[Yy]$ ]]; then
        read -r -p "Wi-Fi gateway address [$gateway]: " selected
        gateway="${selected:-$gateway}"
        read -r -p "Subnet prefix length [$prefix]: " selected
        prefix="${selected:-$prefix}"
        read -r -p "First device address [$start]: " selected
        start="${selected:-$start}"
        read -r -p "Last device address [$end]: " selected
        end="${selected:-$end}"
        network="$(validate_segment_network "$gateway" "$prefix" "$start" "$end" "$DNS_UPSTREAM")" ||
            die "The custom Wi-Fi network settings are invalid or overlap an existing network."
    fi

    SEGMENT_GATEWAYS+=("$gateway")
    SEGMENT_PREFIXES+=("$prefix")
    SEGMENT_NETWORKS+=("$network")
    SEGMENT_DHCP_STARTS+=("$start")
    SEGMENT_DHCP_ENDS+=("$end")

    printf '\nMost installations only need the Wi-Fi network.\n' >&2
    printf 'Only add wired segments when you have extra Ethernet adapters connected for separate networks.\n' >&2
    read -r -p "Add additional wired network segments? [y/N]: " add_segments
    if [[ "$add_segments" =~ ^[Yy]$ ]]; then
        read -r -p "How many additional wired adapters? [1]: " segment_count
        segment_count="${segment_count:-1}"
    else
        segment_count=0
    fi
    [[ "$segment_count" =~ ^[0-9]+$ ]] || die "Enter a whole number of additional wired adapters."
    segment_count=$((10#$segment_count))
    (( segment_count <= 32 )) || die "ENRA supports up to 32 additional wired network segments."

    for ((i = 1; i <= segment_count; i++)); do
        printf '\nAdditional wired network %s of %s\n' "$i" "$segment_count" >&2
        selected="$(choose_interface "Select a dedicated wired adapter for this separate network." yes yes yes yes)"
        [[ "$selected" != "$UPLINK_IF" && "$selected" != "$WIFI_IF" ]] ||
            die "$selected is already assigned to another ENRA role."
        for existing in "${SEGMENT_IFACES[@]}"; do
            [[ "$selected" != "$existing" ]] || die "$selected is already assigned to another ENRA segment."
        done
        validate_routed_port "$selected"

        default_gateway="10.$((42 + i)).0.1"
        gateway="$default_gateway"
        prefix="24"
        start="10.$((42 + i)).0.50"
        end="10.$((42 + i)).0.200"
        if ! network="$(validate_segment_network "$gateway" "$prefix" "$start" "$end" "$DNS_UPSTREAM" "${SEGMENT_NETWORKS[@]}" 2>/dev/null)"; then
            network="$(next_segment_network)" || die "ENRA could not find an unused subnet for wired network $i."
            gateway="${network%/*}"
            gateway="${gateway%.*}.1"
            start="${gateway%.*}.50"
            end="${gateway%.*}.200"
        fi

        SEGMENT_IFACES+=("$selected")
        SEGMENT_MACS+=("$(interface_mac "$selected" 2>/dev/null || true)")
        SEGMENT_NAMES+=("Ethernet $i")
        SEGMENT_GATEWAYS+=("$gateway")
        SEGMENT_PREFIXES+=("$prefix")
        SEGMENT_NETWORKS+=("$network")
        SEGMENT_DHCP_STARTS+=("$start")
        SEGMENT_DHCP_ENDS+=("$end")
        printf '  Assigned subnet: %s (gateway %s)\n' "$network" "$gateway" >&2
    done

    AP_GATEWAY="${SEGMENT_GATEWAYS[0]}"
    AP_PREFIX="${SEGMENT_PREFIXES[0]}"
    AP_NETWORK="${SEGMENT_NETWORKS[0]}"
    DHCP_START="${SEGMENT_DHCP_STARTS[0]}"
    DHCP_END="${SEGMENT_DHCP_ENDS[0]}"

    if systemctl is-active --quiet dnsmasq.service; then
        die "The system dnsmasq.service is active. Stop and inspect that service before choosing a separate ENRA network."
    fi
    return 0
}


configure_radio() {
    local answer default_channel detected_country
    detected_country="$(iw reg get 2>/dev/null | awk '$1 == "country" {candidate=$2; sub(/:$/, "", candidate); if (candidate ~ /^[A-Z][A-Z]$/) {print candidate; exit}}')"
    [[ "$detected_country" =~ ^[A-Z]{2}$ && "$detected_country" != "00" ]] || detected_country="NL"
    read -r -p "Country/region code (two letters, for example NL) [$detected_country]: " COUNTRY_CODE
    COUNTRY_CODE="${COUNTRY_CODE:-$detected_country}"
    COUNTRY_CODE="${COUNTRY_CODE^^}"
    [[ "$COUNTRY_CODE" =~ ^[A-Z]{2}$ ]] || die "Country/region code must contain two letters."

    printf '\nWi-Fi frequency:\n'
    printf '  1) 2.4 GHz - longer range and widest device compatibility\n'
    printf '  2) 5 GHz   - often faster, but shorter range and not supported by every adapter\n'
    read -r -p "Select frequency [1]: " answer
    case "$answer" in
        ""|1) BAND="2.4"; default_channel=6 ;;
        2) BAND="5"; default_channel=36 ;;
        *) die "Select 1 for 2.4 GHz or 2 for 5 GHz." ;;
    esac
    read -r -p "Wi-Fi channel [$default_channel]: " CHANNEL
    CHANNEL="${CHANNEL:-$default_channel}"
    [[ "$CHANNEL" =~ ^[0-9]{1,3}$ ]] || die "Channel must be numeric."
}


configure_security() {
    local answer
    printf '\nWi-Fi security:\n'
    printf '  1) WPA3 - strongest option; all connecting devices must support WPA3\n'
    printf '  2) WPA2 - works with older devices\n'
    printf '  3) WPA2/WPA3 mixed - recommended when you are unsure about device compatibility\n'
    read -r -p "Select security [3]: " answer
    case "$answer" in
        1) SECURITY="wpa3" ;;
        2) SECURITY="wpa2" ;;
        ""|3) SECURITY="transition" ;;
        *) die "Select 1, 2 or 3 for Wi-Fi security." ;;
    esac
    while true; do
        read -r -s -p "Choose a Wi-Fi password (8-63 printable characters): " PASSPHRASE
        printf '\n'
        [[ "$PASSPHRASE" =~ ^[[:print:]]{8,63}$ ]] && break
        warn "The Wi-Fi password must contain 8-63 printable characters."
    done
    printf 'Keep this password somewhere safe. It is stored in the root-only ENRA configuration and will not be shown again.\n' >&2
}



write_config_array() {
    local name="$1" value index=0
    shift
    printf '%s=(' "$name"
    for value in "$@"; do
        printf '[%s]=%q ' "$index" "$value"
        index=$((index + 1))
    done
    printf ')\n'
}


save_main_config() {
    local config_tmp
    mkdir -p "$CONFIG_DIR"
    chmod 700 "$CONFIG_DIR"
    config_tmp="$(mktemp "$CONFIG_DIR/.enra.conf.XXXXXX")"
    {
        printf 'NETWORK_MODE=%q\nACCESS_MODE=%q\nWIFI_IF=%q\nWIFI_MAC=%q\nUPLINK_IF=%q\nUPLINK_MAC=%q\nSSID=%q\nSSID_HEX=%q\n' \
            "$NETWORK_MODE" "$ACCESS_MODE" "$WIFI_IF" "${WIFI_MAC:-}" "$UPLINK_IF" "${UPLINK_MAC:-}" "$SSID" "$SSID_HEX"
        printf 'AUTO_DISCOVER_WIFI=%q\n' "${AUTO_DISCOVER_WIFI:-true}"
        printf 'COUNTRY_CODE=%q\nBAND=%q\nCHANNEL=%q\nSECURITY=%q\n' "$COUNTRY_CODE" "$BAND" "$CHANNEL" "$SECURITY"
        printf 'AP_GATEWAY=%q\nAP_PREFIX=%q\nAP_NETWORK=%q\n' "$AP_GATEWAY" "$AP_PREFIX" "$AP_NETWORK"
        printf 'DHCP_START=%q\nDHCP_END=%q\nDNS_UPSTREAM=%q\nDRIVER_MODULE=%q\n' \
            "$DHCP_START" "$DHCP_END" "$DNS_UPSTREAM" "${DRIVER_MODULE:-}"
        printf 'AUTO_UP_INTERFACES=%q\nAUTO_UP_EXCLUDE=%q\nAUTO_ADD_INTERFACES=%q\n' \
            "${AUTO_UP_INTERFACES:-true}" "${AUTO_UP_EXCLUDE:-}" "${AUTO_ADD_INTERFACES:-true}"
        printf 'ALLOW_INTER_SEGMENT_TRAFFIC=%q\n' "${ALLOW_INTER_SEGMENT_TRAFFIC:-false}"
        write_config_array SEGMENT_ALLOW_PAIRS "${SEGMENT_ALLOW_PAIRS[@]}"
        write_config_array UPSTREAM_ACCESS_RULES "${UPSTREAM_ACCESS_RULES[@]}"
        write_config_array DHCP_RESERVATIONS "${DHCP_RESERVATIONS[@]}"
        if [[ "$NETWORK_MODE" == "bridge" ]]; then
            write_config_array BRIDGE_ADDRESSES "${BRIDGE_ADDRESSES[@]}"
        elif [[ "$NETWORK_MODE" == "routed" ]]; then
            write_config_array SEGMENT_IFACES "${SEGMENT_IFACES[@]}"
            write_config_array SEGMENT_MACS "${SEGMENT_MACS[@]}"
            write_config_array SEGMENT_NAMES "${SEGMENT_NAMES[@]}"
            write_config_array SEGMENT_GATEWAYS "${SEGMENT_GATEWAYS[@]}"
            write_config_array SEGMENT_PREFIXES "${SEGMENT_PREFIXES[@]}"
            write_config_array SEGMENT_NETWORKS "${SEGMENT_NETWORKS[@]}"
            write_config_array SEGMENT_DHCP_STARTS "${SEGMENT_DHCP_STARTS[@]}"
            write_config_array SEGMENT_DHCP_ENDS "${SEGMENT_DHCP_ENDS[@]}"
        fi
    } > "$config_tmp"
    chmod 600 "$config_tmp"
    mv -f -- "$config_tmp" "$CONFIG_FILE"
}

write_configuration() {
    local ssid_bytes ssid_default="${SSID:-ENRA Wi-Fi}"
    if [[ "$ACCESS_MODE" == "wired" ]]; then
        save_main_config
        write_dnsmasq_config
        return 0
    fi
    printf '\nChoose the Wi-Fi name that will appear on phones, laptops and other devices.\n' >&2
    read -r -p "Wi-Fi network name [$ssid_default]: " SSID
    SSID="${SSID:-$ssid_default}"
    ssid_bytes="$(LC_ALL=C printf '%s' "$SSID" | wc -c)"
    [[ "$ssid_bytes" -ge 1 && "$ssid_bytes" -le 32 ]] || die "Wi-Fi name must contain 1-32 bytes."
    [[ "$SSID" =~ ^[[:print:]]+$ ]] || die "Wi-Fi name must contain printable ASCII characters."
    SSID_HEX="$(printf '%s' "$SSID" | od -An -tx1 | tr -d ' \n')"
    save_main_config
    write_hostapd_config
    [[ "$NETWORK_MODE" != "routed" ]] || write_dnsmasq_config
    unset PASSPHRASE
}


write_hostapd_config() {
    local radio security
    if [[ "$BAND" == "2.4" ]]; then
        radio=$'hw_mode=g\nieee80211n=1'
    else
        radio=$'hw_mode=a\nieee80211n=1\nieee80211ac=1'
    fi
    case "$SECURITY" in
        wpa3) security=$'wpa=2\nwpa_key_mgmt=SAE\nrsn_pairwise=CCMP\nieee80211w=2\nsae_pwe=2' ;;
        wpa2) security=$'wpa=2\nwpa_key_mgmt=WPA-PSK\nrsn_pairwise=CCMP\nieee80211w=1' ;;
        transition) security=$'wpa=2\nwpa_key_mgmt=WPA-PSK SAE\nrsn_pairwise=CCMP\nieee80211w=1\nsae_pwe=2' ;;
        *) die "Unsupported security mode: $SECURITY" ;;
    esac
    {
        printf 'interface=%s\n' "$WIFI_IF"
        [[ "$NETWORK_MODE" != "bridge" ]] || printf 'bridge=%s\n' "$BRIDGE_IF"
        printf 'driver=nl80211\nssid2=%s\n' "$SSID_HEX"
        printf 'country_code=%s\nieee80211d=1\nchannel=%s\n' "$COUNTRY_CODE" "$CHANNEL"
        printf 'wmm_enabled=1\nauth_algs=1\n%s\n%s\nwpa_passphrase=%s\n' "$radio" "$security" "$PASSPHRASE"
    } > "$HOSTAPD_FILE"
    chmod 600 "$HOSTAPD_FILE"
}


write_dnsmasq_config() {
    local i tag netmask
    install -d -m 0755 "$(dirname "$DNSMASQ_LEASE_FILE")"
    {
        printf 'bind-dynamic\nexcept-interface=lo\nno-resolv\nserver=%s\ndhcp-authoritative\ndhcp-leasefile=%s\n' "$DNS_UPSTREAM" "$DNSMASQ_LEASE_FILE"
        for ((i = 0; i < ${#SEGMENT_IFACES[@]}; i++)); do
            tag="enrasegment$i"
            netmask="$(python3 -c 'import ipaddress,sys; print(ipaddress.IPv4Network("0.0.0.0/" + sys.argv[1]).netmask)' "${SEGMENT_PREFIXES[$i]}")"
            printf 'interface=%s\n' "${SEGMENT_IFACES[$i]}"
            printf 'dhcp-range=set:%s,%s,%s,%s,12h\n' "$tag" "${SEGMENT_DHCP_STARTS[$i]}" "${SEGMENT_DHCP_ENDS[$i]}" "$netmask"
            printf 'dhcp-option=tag:%s,option:router,%s\n' "$tag" "${SEGMENT_GATEWAYS[$i]}"
            printf 'dhcp-option=tag:%s,option:dns-server,%s\n' "$tag" "${SEGMENT_GATEWAYS[$i]}"
        done
        local reservation reservation_iface reservation_mac reservation_ip reservation_hostname reservation_index
        for reservation in "${DHCP_RESERVATIONS[@]}"; do
            IFS='|' read -r reservation_iface reservation_mac reservation_ip reservation_hostname <<< "$reservation"
            for ((reservation_index = 0; reservation_index < ${#SEGMENT_IFACES[@]}; reservation_index++)); do
                [[ "$reservation_iface" == "${SEGMENT_IFACES[$reservation_index]}" ]] || continue
                if [[ -n "$reservation_hostname" && "$reservation_hostname" != "-" ]]; then
                    printf 'dhcp-host=%s,%s,%s,infinite\n' "$reservation_mac" "$reservation_ip" "$reservation_hostname"
                else
                    # Keep the empty hostname field so dnsmasq parses "infinite" as the lease time.
                    printf 'dhcp-host=%s,%s,,infinite\n' "$reservation_mac" "$reservation_ip"
                fi
                break
            done
        done
    } > "$DNSMASQ_FILE"
    chmod 600 "$DNSMASQ_FILE"
}

configure_network_manager() {
    command -v nmcli >/dev/null 2>&1 || return 0
    mkdir -p /etc/NetworkManager/conf.d
    local unmanaged iface
    if [[ "$NETWORK_MODE" == "bridge" ]]; then
        unmanaged="interface-name:$WIFI_IF;interface-name:$UPLINK_IF;interface-name:$BRIDGE_IF"
        nmcli device set "$UPLINK_IF" managed no >/dev/null 2>&1 || true
    else
        unmanaged="interface-name:${SEGMENT_IFACES[0]}"
        for iface in "${SEGMENT_IFACES[@]:1}"; do
            unmanaged+=";interface-name:$iface"
        done
    fi
    cat > /etc/NetworkManager/conf.d/90-enra-unmanaged.conf <<EOF
[keyfile]
unmanaged-devices=$unmanaged
EOF
    nmcli general reload >/dev/null 2>&1 || true
    if [[ "$NETWORK_MODE" == "bridge" ]]; then
        nmcli device set "$WIFI_IF" managed no >/dev/null 2>&1 || true
    else
        for iface in "${SEGMENT_IFACES[@]}"; do
            nmcli device set "$iface" managed no >/dev/null 2>&1 || true
        done
    fi
}

configure_networkd_unmanaged() {
    systemctl is-active --quiet systemd-networkd.service || return 0
    mkdir -p /etc/systemd/network
    local iface
    local interfaces=()
    if [[ "$NETWORK_MODE" == "bridge" ]]; then
        interfaces=("$WIFI_IF" "$UPLINK_IF" "$BRIDGE_IF")
    else
        interfaces=("${SEGMENT_IFACES[@]}")
    fi
    for iface in "${interfaces[@]}"; do
        cat > "/etc/systemd/network/00-enra-$iface.network" <<EOF
[Match]
Name=$iface

[Link]
Unmanaged=yes
EOF
    done
    networkctl reload
    for iface in "${interfaces[@]}"; do
        networkctl reconfigure "$iface" >/dev/null 2>&1 || true
    done
}
install_services() {
    local hostapd_bin="" dnsmasq_bin update_source
    if [[ "$ACCESS_MODE" == "wifi" ]]; then
        hostapd_bin="$(command -v hostapd 2>/dev/null || true)"
        [[ -n "$hostapd_bin" ]] || die "hostapd is required for Wi-Fi access-point mode."
    fi
    dnsmasq_bin="$(command -v dnsmasq 2>/dev/null || true)"
    if [[ "$(readlink -f "$SELF_PATH")" != "$INSTALLED_SCRIPT" ]]; then
        install -D -m 0755 "$SELF_PATH" "$INSTALLED_SCRIPT"
    fi
    update_source="$(dirname "$SELF_PATH")/update.sh"
    if [[ -f "$update_source" && "$(readlink -f "$update_source")" != "$UPDATE_SCRIPT" ]]; then
        install -D -m 0755 "$update_source" "$UPDATE_SCRIPT"
    fi
    cat > /etc/systemd/system/enra-devices.service <<'EOF'
[Unit]
Description=ENRA bring up detected network interfaces
Wants=network-pre.target systemd-udev-settle.service
After=network-pre.target systemd-udev-settle.service NetworkManager.service systemd-networkd.service
Before=enra-network.service

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/local/sbin/enra devices-up

[Install]
WantedBy=multi-user.target
EOF
    cat > /etc/systemd/system/enra-hotplug@.service <<'EOF'
[Unit]
Description=ENRA automatic network segment for %I

[Service]
Type=oneshot
ExecStart=/usr/local/sbin/enra hotplug-add %I
EOF
    cat > /etc/systemd/system/enra-hotplug-scan.service <<'EOF'
[Unit]
Description=ENRA scan for unassigned Ethernet interfaces
Wants=enra-network.service
After=enra-network.service enra-dnsmasq.service

[Service]
Type=oneshot
RemainAfterExit=yes
ExecCondition=/usr/local/sbin/enra preflight
ExecStart=/usr/local/sbin/enra hotplug-scan

[Install]
WantedBy=multi-user.target
EOF
    install -d -m 0755 /etc/udev/rules.d
    cat > /etc/udev/rules.d/90-enra-hotplug.rules <<'EOF'
ACTION=="add", SUBSYSTEM=="net", KERNEL!="lo", TAG+="systemd", ENV{SYSTEMD_WANTS}+="enra-hotplug@%k.service"
EOF
    udevadm control --reload-rules 2>/dev/null || true
    cat > /etc/systemd/system/enra-link-monitor.service <<'EOF'
[Unit]
Description=ENRA monitor for network adapter and carrier changes
Wants=network-pre.target
After=network-pre.target systemd-udevd.service enra-devices.service enra-network.service enra-dnsmasq.service

[Service]
Type=simple
ExecStart=/usr/local/sbin/enra monitor-links
Restart=always
RestartSec=2

[Install]
WantedBy=multi-user.target
EOF
    cat > /etc/systemd/system/enra-network.service <<'EOF'
[Unit]
Description=ENRA network configuration
Requires=enra-devices.service
Wants=network-pre.target
After=enra-devices.service network-pre.target NetworkManager.service systemd-networkd.service
Before=enra-dnsmasq.service

[Service]
Type=oneshot
RemainAfterExit=yes
ExecCondition=/usr/local/sbin/enra preflight
ExecStart=/usr/local/sbin/enra network-up
ExecStop=/usr/local/sbin/enra network-down

[Install]
WantedBy=multi-user.target
EOF
    if [[ "$ACCESS_MODE" == "wifi" ]]; then
        cat > /etc/systemd/system/enra-ap.service <<EOF
[Unit]
Description=ENRA wireless access point
Wants=enra-network.service
After=enra-network.service
StartLimitIntervalSec=60
StartLimitBurst=3

[Service]
Type=simple
ExecCondition=/usr/local/sbin/enra preflight
ExecStartPre=/usr/local/sbin/enra driver-load
ExecStart=$hostapd_bin $HOSTAPD_FILE
Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF
    else
        systemctl disable --now enra-ap.service >/dev/null 2>&1 || true
        rm -f /etc/systemd/system/enra-ap.service
    fi
    if [[ "$NETWORK_MODE" == "routed" ]]; then
        [[ -n "$dnsmasq_bin" ]] || die "dnsmasq binary was not installed."
        cat > /etc/systemd/system/enra-dnsmasq.service <<EOF
[Unit]
Description=ENRA DHCP and DNS service
Wants=enra-network.service
After=enra-network.service

[Service]
Type=simple
ExecCondition=/usr/local/sbin/enra preflight
ExecStart=$dnsmasq_bin --no-daemon --conf-file=$DNSMASQ_FILE --pid-file=/run/enra-dnsmasq.pid
Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF
    fi
    systemctl daemon-reload
    udevadm control --reload-rules 2>/dev/null || true
}

setup_full() {
    require_root setup
    require_systemd
    detect_platform
    print_banner
    install_packages base
    PREVIOUS_NETWORK_MODE=""
    PREVIOUS_BRIDGE_UPLINK_IF=""
    PREVIOUS_BRIDGE_ADDRESSES=()
    PREVIOUS_SEGMENT_IFACES=()
    PREVIOUS_SEGMENT_GATEWAYS=()
    PREVIOUS_SEGMENT_PREFIXES=()
    PREVIOUS_SEGMENT_NETWORKS=()
    if [[ -r "$CONFIG_FILE" ]]; then
        load_config
        PREVIOUS_NETWORK_MODE="$NETWORK_MODE"
        if [[ "$NETWORK_MODE" == "bridge" ]]; then
            PREVIOUS_BRIDGE_UPLINK_IF="$UPLINK_IF"
            PREVIOUS_BRIDGE_ADDRESSES=("${BRIDGE_ADDRESSES[@]}")
        elif [[ "$NETWORK_MODE" == "routed" ]]; then
            PREVIOUS_SEGMENT_IFACES=("${SEGMENT_IFACES[@]}")
            PREVIOUS_SEGMENT_GATEWAYS=("${SEGMENT_GATEWAYS[@]}")
            PREVIOUS_SEGMENT_PREFIXES=("${SEGMENT_PREFIXES[@]}")
            PREVIOUS_SEGMENT_NETWORKS=("${SEGMENT_NETWORKS[@]}")
        fi
    fi
    command -v ip >/dev/null 2>&1 || die "iproute2 is required."
    choose_access_mode
    if [[ "$ACCESS_MODE" == "wifi" ]]; then
        install_packages wifi
        command -v iw >/dev/null 2>&1 || die "iw is required for Wi-Fi access-point mode."
        command -v hostapd >/dev/null 2>&1 || die "hostapd is required for Wi-Fi access-point mode."
        local usb_list
        usb_list="$(lsusb 2>/dev/null || true)"
        if discover_driver "$usb_list"; then
            :
        else
            local driver_result=$?
            if [[ "$driver_result" -eq 2 ]]; then
                warn "ENRA setup paused because a kernel update is required. Reboot and run './enra.sh setup' again."
            else
                warn "ENRA Wi-Fi setup is not configured. Choose wired Ethernet mode or resolve the wireless interface."
            fi
            return 0
        fi
        choose_wireless_interface
        choose_network_mode
        configure_interfaces
    else
        configure_wired_interfaces
    fi
    if [[ "$NETWORK_MODE" == "routed" ]]; then
        install_packages routed
        if systemctl is-active --quiet dnsmasq.service; then
            die "dnsmasq.service became active during package installation. Stop and inspect that service before running ENRA routed mode."
        fi
    fi
    if [[ "$ACCESS_MODE" == "wifi" ]]; then
        configure_radio
        configure_security
    fi
    release_previous_bridge_for_routed_mode
    write_configuration
    configure_network_manager
    configure_networkd_unmanaged
    install_services
    # ENRA owns these units; the AP unit exists only in Wi-Fi access mode.
    systemctl unmask enra-devices.service enra-network.service enra-hotplug-scan.service enra-link-monitor.service
    if [[ "$ACCESS_MODE" == "wifi" ]]; then systemctl unmask enra-ap.service; fi
    if [[ "$NETWORK_MODE" == "routed" ]]; then systemctl unmask enra-dnsmasq.service; fi
    systemctl daemon-reload
    log "Enabling ENRA services..."
    local -a enable_units=(enra-devices.service enra-network.service enra-hotplug-scan.service enra-link-monitor.service)
    if [[ "$ACCESS_MODE" == "wifi" ]]; then enable_units+=(enra-ap.service); else
        systemctl disable --now enra-ap.service >/dev/null 2>&1 || true
    fi
    if [[ "$NETWORK_MODE" == "routed" ]]; then enable_units+=(enra-dnsmasq.service); else
        systemctl disable enra-dnsmasq.service >/dev/null 2>&1 || true
    fi
    systemctl enable "${enable_units[@]}"
    log "Bringing detected network interfaces up..."
    systemctl restart enra-devices.service || die "Could not bring network interfaces up. Check journalctl -u enra-devices.service."
    log "Starting ENRA network service..."
    systemctl restart enra-network.service || die "Network setup failed. Check journalctl -u enra-network.service."
    if [[ "$ACCESS_MODE" == "wifi" ]]; then
        log "Starting ENRA access point service..."
        systemctl reset-failed enra-ap.service 2>/dev/null || true
        systemctl restart enra-ap.service || {
            journalctl -u enra-ap.service -n 60 --no-pager || true
            die "ENRA could not start hostapd. The AP-mode compatibility test or the driver startup failed."
        }
        if ! wait_for_ap_mode "$WIFI_IF"; then
            journalctl -u enra-ap.service -n 60 --no-pager || true
            die "hostapd started without putting $WIFI_IF into AP mode. Setup was stopped instead of reporting a false success."
        fi
    fi
    if [[ "$NETWORK_MODE" == "routed" ]]; then
        log "Starting ENRA DHCP/DNS service..."
        systemctl restart enra-dnsmasq.service || {
            journalctl -u enra-dnsmasq.service -n 60 --no-pager || true
            die "ENRA DHCP/DNS service failed."
        }
    fi
    mkdir -p /run/enra
    touch "$READY_MARKER"
    systemctl start enra-link-monitor.service || warn "ENRA link monitor could not start; manual service recovery will still work."
    log "Scanning for additional Ethernet interfaces..."
    systemctl restart enra-hotplug-scan.service ||
        warn "Automatic NIC scan failed. Inspect journalctl -u enra-hotplug-scan.service."
    success "ENRA setup completed."
    printf 'Network mode: %s\nAccess mode: %s\nUpstream: %s\n' "$NETWORK_MODE" "$ACCESS_MODE" "$UPLINK_IF"
    if [[ "$ACCESS_MODE" == "wifi" ]]; then
        printf 'Wireless interface: %s\nSSID: %s\nBand/channel: %s GHz / %s\nSecurity: %s\n' "$WIFI_IF" "$SSID" "$BAND" "$CHANNEL" "$SECURITY"
        printf '\nConnect your devices to "%s" with the Wi-Fi password you entered during setup.\n' "$SSID"
        if [[ "$NETWORK_MODE" == "bridge" ]]; then
            printf 'Your existing router continues to provide IP addresses and network access.\n'
        else
            printf 'ENRA provides device addresses and routing for the Wi-Fi network (%s).\n' "$AP_NETWORK"
        fi
    else
        printf '\nNo Wi-Fi radio is used. Connect client devices to the configured Ethernet LAN port(s).\n'
        printf 'ENRA provides DHCP, DNS, IPv4 routing, NAT and segment isolation on those ports.\n'
    fi
    printf 'Run "sudo enra status" to check ENRA, or "sudo enra logs" when something is not working.\n'
    if [[ "$NETWORK_MODE" == "routed" ]]; then
        printf 'Routed segments: %s\n' "${#SEGMENT_IFACES[@]}"
        local i
        for ((i = 0; i < ${#SEGMENT_IFACES[@]}; i++)); do
            printf '  %s: %s -> %s (%s)\n' "${SEGMENT_NAMES[$i]}" "${SEGMENT_IFACES[$i]}" \
                "${SEGMENT_GATEWAYS[$i]}" "${SEGMENT_NETWORKS[$i]}"
        done
    fi
    printf 'ENRA services: enra-devices.service, enra-network.service'
    [[ "$ACCESS_MODE" != "wifi" ]] || printf ', enra-ap.service'
    [[ "$NETWORK_MODE" != "routed" ]] || printf ', enra-dnsmasq.service'
    printf '\nRun "enra status" to inspect service health.\n'
}


devices_up() {
    require_root devices-up
    load_config

    case "${AUTO_UP_INTERFACES,,}" in
        true|yes|1|on) ;;
        *) log "Automatic interface bring-up is disabled in $CONFIG_FILE."; return 0 ;;
    esac

    local path iface excluded_iface skip count=0
    local -a excluded_ifaces=()
    read -r -a excluded_ifaces <<< "${AUTO_UP_EXCLUDE//,/ }"
    for path in /sys/class/net/*; do
        [[ -d "$path" ]] || continue
        iface="${path##*/}"
        [[ "$iface" == "lo" || "$iface" == "$BRIDGE_IF" ]] && continue
        [[ -e "$path/device" || -e "$path/phy80211" ]] || continue

        skip=no
        for excluded_iface in "${excluded_ifaces[@]}"; do
            if [[ "$iface" == "$excluded_iface" ]]; then
                skip=yes
                break
            fi
        done
        if [[ "$skip" == "yes" ]]; then
            log "Skipping excluded interface: $iface"
            continue
        fi

        if ip link set dev "$iface" up; then
            success "Interface is up: $iface"
            count=$((count + 1))
        else
            warn "Could not bring interface up: $iface"
        fi
    done

    log "Automatic interface bring-up completed ($count interface(s) processed)."
}

next_segment_network() {
    python3 - "${SEGMENT_NETWORKS[@]}" <<'PY'
import ipaddress
import subprocess
import sys

used = [ipaddress.IPv4Network(value) for value in sys.argv[1:]]
routes = subprocess.run(
    ["ip", "-4", "route", "show", "table", "all"],
    check=True,
    capture_output=True,
    text=True,
).stdout

for line in routes.splitlines():
    fields = line.split()
    if not fields:
        continue
    destination = fields[0]
    if destination == "default":
        continue
    try:
        used.append(ipaddress.IPv4Network(destination, strict=False))
    except ValueError:
        continue

addresses = subprocess.run(
    ["ip", "-4", "-o", "address", "show", "scope", "global"],
    check=True,
    capture_output=True,
    text=True,
).stdout

for line in addresses.splitlines():
    fields = line.split()
    if len(fields) < 4:
        continue
    try:
        used.append(ipaddress.IPv4Interface(fields[3]).network)
    except ValueError:
        continue

pools = (
    ((10, second, third) for second in range(60, 255) for third in range(256)),
    ((172, second, third) for second in range(16, 32) for third in range(256)),
    ((192, 168, third) for third in range(256)),
)

for pool in pools:
    for first, second, third in pool:
        candidate = ipaddress.IPv4Network(f"{first}.{second}.{third}.0/24")
        if not any(candidate.overlaps(network) for network in used):
            print(candidate.with_prefixlen)
            raise SystemExit(0)

raise SystemExit("No unused /24 subnet remains in ENRA's automatic private IPv4 ranges.")
PY
}

interface_is_excluded() {
    local requested="$1" excluded
    local -a excluded_ifaces=()
    read -r -a excluded_ifaces <<< "${AUTO_UP_EXCLUDE//,/ }"
    for excluded in "${excluded_ifaces[@]}"; do
        [[ "$requested" != "$excluded" ]] || return 0
    done
    return 1
}

hotplug_add() (
    require_root hotplug-add
    require_systemd
    [[ "$#" -eq 1 ]] || die "Usage: sudo enra hotplug-add <interface>"
    local iface="$1" path index gateway prefix network dhcp_start dhcp_end mac old_iface
    local config_backup dnsmasq_backup force="${ENRA_FORCE_HOTPLUG:-no}"

    install -d -m 0755 /run/lock
    exec 9>/run/lock/enra-hotplug.lock
    flock -w 60 9 || die "Timed out waiting for another ENRA interface update."

    load_config
    resolve_wired_segment_interfaces || return 0
    if [[ "$force" != "yes" ]]; then
        if ! systemctl is-active --quiet enra-link-monitor.service; then
            log "ENRA is stopped; ignoring automatic interface event."
            return 0
        fi
        if ! systemctl is-active --quiet enra-network.service; then
            log "ENRA network service is not active; ignoring non-core interface event."
            return 0
        fi
        case "${AUTO_ADD_INTERFACES,,}" in
            true|yes|1|on) ;;
            *) log "Automatic NIC integration is disabled in $CONFIG_FILE."; return 0 ;;
        esac
    fi
    if [[ "$iface" == "$WIFI_IF" || "$iface" == "$UPLINK_IF" ]]; then
        if [[ "$force" == "yes" ]]; then
            die "$iface is already assigned as a core ENRA interface."
        fi
        log "Skipping core ENRA interface: $iface"
        return 0
    fi
    if [[ "$NETWORK_MODE" != "routed" ]]; then
        log "Automatic NIC integration is only enabled in routed mode. Bridge mode remains unchanged."
        return 0
    fi

    [[ "$iface" =~ ^[[:alnum:]_.:-]{1,15}$ ]] || {
        warn "Ignoring unsupported interface name: $iface"
        return 0
    }
    path="/sys/class/net/$iface"
    [[ -d "$path" && -e "$path/device" ]] || return 0
    [[ "$iface" != "$WIFI_IF" && "$iface" != "$UPLINK_IF" ]] || return 0
    [[ "$(cat "$path/type" 2>/dev/null || echo 0)" == "1" ]] || return 0
    if iw dev 2>/dev/null | awk '$1 == "Interface" {print $2}' | grep -Fxq "$iface"; then
        return 0
    fi

    mac="$(interface_mac "$iface" 2>/dev/null || true)"
    local first_ethernet_index=1
    [[ "$ACCESS_MODE" != "wired" ]] || first_ethernet_index=0
    for ((index = first_ethernet_index; index < ${#SEGMENT_IFACES[@]}; index++)); do
        old_iface="${SEGMENT_IFACES[$index]}"
        if [[ "$old_iface" != "$iface" && ! -d "/sys/class/net/$old_iface" && -n "$mac" && "$mac" == "${SEGMENT_MACS[$index]:-}" ]]; then
            log "Restoring saved Ethernet segment ${SEGMENT_NAMES[$index]} on reconnected adapter $iface."
            config_backup="$(mktemp "$CONFIG_DIR/.enra.conf.backup.XXXXXX")"
            dnsmasq_backup="$(mktemp "$CONFIG_DIR/.dnsmasq.conf.backup.XXXXXX")"
            cp -a "$CONFIG_FILE" "$config_backup"
            cp -a "$DNSMASQ_FILE" "$dnsmasq_backup"
            SEGMENT_IFACES[$index]="$iface"
            rebind_upstream_access_interface "$old_iface" "$iface"
            SEGMENT_MACS[$index]="$mac"

            if ! save_main_config || ! write_dnsmasq_config || ! ip link set dev "$iface" up; then
                cp -a "$config_backup" "$CONFIG_FILE"
                cp -a "$dnsmasq_backup" "$DNSMASQ_FILE"
                rm -f "$config_backup" "$dnsmasq_backup"
                die "Could not restore saved segment $old_iface on $iface. Previous configuration restored."
            fi

            rm -f "/etc/systemd/network/00-enra-$old_iface.network"
            configure_network_manager
            configure_networkd_unmanaged
            if ! systemctl restart enra-network.service || ! systemctl restart enra-dnsmasq.service; then
                warn "Applying the restored Ethernet segment failed. Rolling back."
                cp -a "$config_backup" "$CONFIG_FILE"
                cp -a "$dnsmasq_backup" "$DNSMASQ_FILE"
                load_config
                configure_network_manager
                configure_networkd_unmanaged
                systemctl restart enra-network.service || warn "Network rollback failed; inspect ENRA logs."
                systemctl restart enra-dnsmasq.service || warn "DHCP/DNS rollback failed; inspect ENRA logs."
                rm -f "$config_backup" "$dnsmasq_backup"
                die "Could not restore saved segment on $iface. Previous configuration restored."
            fi

            rm -f "$config_backup" "$dnsmasq_backup"
            success "Restored ${SEGMENT_NAMES[$index]} on $iface using its saved subnet ${SEGMENT_NETWORKS[$index]}."
            return 0
        fi
    done

    if [[ "$force" != "yes" ]] && interface_is_excluded "$iface"; then
        log "Skipping excluded interface: $iface"
        return 0
    fi

    for ((index = 0; index < ${#SEGMENT_IFACES[@]}; index++)); do
        if [[ "$iface" == "${SEGMENT_IFACES[$index]}" ]]; then
            if [[ -n "${SEGMENT_MACS[$index]:-}" && "$mac" != "${SEGMENT_MACS[$index]}" ]]; then
                warn "Refusing to bind $iface to ${SEGMENT_NAMES[$index]}: its MAC does not match the saved adapter ${SEGMENT_MACS[$index]}."
                return 0
            fi
            if [[ -n "$mac" && "$mac" != "${SEGMENT_MACS[$index]:-}" ]]; then
                SEGMENT_MACS[$index]="$mac"
                save_main_config
            fi
            if ip -4 -o address show dev "$iface" 2>/dev/null |
                awk '{print $4}' | grep -Fxq "${SEGMENT_GATEWAYS[$index]}/${SEGMENT_PREFIXES[$index]}"; then
                return 0
            fi
            log "Reactivating configured ENRA segment on $iface."
            ip link set dev "$iface" up || die "Could not bring $iface up."
            systemctl restart enra-network.service ||
                die "Could not restore ENRA networking for $iface."
            systemctl restart enra-dnsmasq.service ||
                die "Could not restore ENRA DHCP/DNS for $iface."
            return 0
        fi
    done

    local max_segments=33
    [[ "$ACCESS_MODE" != "wired" ]] || max_segments=32
    if (( ${#SEGMENT_IFACES[@]} >= max_segments )); then
        warn "ENRA already has its maximum of $max_segments routed segments. Skipping $iface."
        return 0
    fi
    [[ ! -L "$path/master" ]] || {
        warn "Skipping $iface because it already belongs to a bridge or master."
        return 0
    }
    if ip route show default | grep -Eq "(^|[[:space:]])dev[[:space:]]+$iface([[:space:]]|$)" ||
       ip -6 route show default | grep -Eq "(^|[[:space:]])dev[[:space:]]+$iface([[:space:]]|$)"; then
        warn "Skipping $iface because it carries a default route."
        return 0
    fi
    if ip -o address show dev "$iface" scope global 2>/dev/null | grep -q .; then
        warn "Skipping $iface because it already has a global IP address. Remove its existing network profile before ENRA claims it."
        return 0
    fi
    if grep -RqsE "^[[:space:]]*(auto|allow-hotplug|iface)[[:space:]]+$iface([[:space:]]|$)" \
        /etc/network/interfaces /etc/network/interfaces.d 2>/dev/null; then
        warn "Skipping $iface because it has an ifupdown configuration."
        return 0
    fi

    network="$(next_segment_network)" || die "Could not allocate an unused subnet for $iface."
    gateway="${network%.*}.1"
    prefix="${network##*/}"
    dhcp_start="${network%.*}.50"
    dhcp_end="${network%.*}.200"
    index="${#SEGMENT_IFACES[@]}"
    SEGMENT_IFACES+=("$iface")
    SEGMENT_MACS+=("$(interface_mac "$iface" 2>/dev/null || true)")
    if [[ "$ACCESS_MODE" == "wired" ]]; then
        SEGMENT_NAMES+=("Ethernet $((index + 1))")
    else
        SEGMENT_NAMES+=("Ethernet $index")
    fi
    SEGMENT_GATEWAYS+=("$gateway")
    SEGMENT_PREFIXES+=("$prefix")
    SEGMENT_NETWORKS+=("$network")
    SEGMENT_DHCP_STARTS+=("$dhcp_start")
    SEGMENT_DHCP_ENDS+=("$dhcp_end")

    config_backup="$(mktemp "$CONFIG_DIR/.enra.conf.backup.XXXXXX")"
    dnsmasq_backup="$(mktemp "$CONFIG_DIR/.dnsmasq.conf.backup.XXXXXX")"
    cp -a "$CONFIG_FILE" "$config_backup"
    cp -a "$DNSMASQ_FILE" "$dnsmasq_backup"

    if ! save_main_config || ! write_dnsmasq_config; then
        cp -a "$config_backup" "$CONFIG_FILE"
        cp -a "$dnsmasq_backup" "$DNSMASQ_FILE"
        rm -f "$config_backup" "$dnsmasq_backup"
        die "Could not save the new segment configuration. Previous configuration restored."
    fi

    configure_network_manager
    configure_networkd_unmanaged
    if ! ip link set dev "$iface" up; then
        cp -a "$config_backup" "$CONFIG_FILE"
        cp -a "$dnsmasq_backup" "$DNSMASQ_FILE"
        load_config
        configure_network_manager
        configure_networkd_unmanaged
        rm -f "$config_backup" "$dnsmasq_backup"
        die "Could not bring $iface up. Previous configuration restored."
    fi

    if ! systemctl restart enra-network.service ||
       ! systemctl restart enra-dnsmasq.service; then
        warn "Applying $iface failed. Restoring the previous ENRA configuration."
        cp -a "$config_backup" "$CONFIG_FILE"
        cp -a "$dnsmasq_backup" "$DNSMASQ_FILE"
        load_config
        configure_network_manager
        configure_networkd_unmanaged
        systemctl restart enra-network.service || warn "Network rollback failed; inspect ENRA logs."
        systemctl restart enra-dnsmasq.service || warn "DHCP/DNS rollback failed; inspect ENRA logs."
        rm -f "$config_backup" "$dnsmasq_backup"
        die "Automatic integration of $iface failed. Previous configuration restored."
    fi

    rm -f "$config_backup" "$dnsmasq_backup"
    success "Automatically added $iface as ${SEGMENT_NAMES[$index]}."
    printf 'Gateway: %s/%s\nSubnet: %s\nDHCP: %s - %s\n' \
        "$gateway" "$prefix" "$network" "$dhcp_start" "$dhcp_end"
)

scan_new_interfaces() {
    require_root hotplug-scan
    load_config
    case "${AUTO_ADD_INTERFACES,,}" in
        true|yes|1|on) ;;
        *) log "Automatic NIC integration is disabled in $CONFIG_FILE."; return 0 ;;
    esac
    [[ "$NETWORK_MODE" == "routed" ]] || {
        log "Automatic NIC integration is only enabled in routed mode."
        return 0
    }

    local path iface
    for path in /sys/class/net/*; do
        [[ -d "$path" ]] || continue
        iface="${path##*/}"
        hotplug_add "$iface"
    done
}

configured_interfaces_ready() {
    resolve_configured_interfaces
}

preflight() {
    require_root preflight
    load_config
    configured_interfaces_ready || return 1
}

reconcile() (
    require_root reconcile
    require_systemd
    [[ -r "$CONFIG_FILE" ]] || return 0

    install -d -m 0755 /run/lock
    exec 8>/run/lock/enra-reconcile.lock
    flock -n 8 || return 0

    load_config
    ENRA_INTERFACE_REBOUND=no
    if ! configured_interfaces_ready; then
        rm -f "$READY_MARKER"
        warn "ENRA is degraded: a configured LAN interface is unavailable. Stopping only dependent ENRA services."
        systemctl stop enra-hotplug-scan.service enra-dnsmasq.service enra-ap.service enra-network.service 2>/dev/null || true
        return 0
    fi

    if [[ "$NETWORK_MODE" == "bridge" ]] && ip link show dev "$UPLINK_IF" >/dev/null 2>&1; then
        if [[ ! -d "/sys/class/net/$BRIDGE_IF/bridge" || ! -L "/sys/class/net/$UPLINK_IF/master" ]]; then
            ENRA_INTERFACE_REBOUND=yes
            log "Bridge uplink $UPLINK_IF is not attached to $BRIDGE_IF; scheduling bridge recovery."
        fi
    fi

    local restart_stack=no
    if [[ ! -f "$READY_MARKER" || "$ENRA_INTERFACE_REBOUND" == "yes" ]]; then
        restart_stack=yes
    fi

    systemctl start enra-devices.service || warn "Could not start ENRA device bring-up service."

    if [[ "$ACCESS_MODE" == "wired" ]]; then
        systemctl reset-failed enra-network.service enra-dnsmasq.service enra-hotplug-scan.service 2>/dev/null || true
        if [[ "$restart_stack" == "yes" ]] && systemctl is-active --quiet enra-network.service; then
            systemctl restart enra-network.service || {
                rm -f "$READY_MARKER"
                warn "ENRA wired network configuration could not restart. Inspect 'enra logs'."
                return 0
            }
        elif ! systemctl is-active --quiet enra-network.service; then
            systemctl start enra-network.service || {
                rm -f "$READY_MARKER"
                warn "ENRA wired network configuration could not start. Inspect 'enra logs'."
                return 0
            }
        fi
        if [[ "$NETWORK_MODE" == "routed" ]]; then
            if [[ "$restart_stack" == "yes" ]] && systemctl is-active --quiet enra-dnsmasq.service; then
                systemctl restart enra-dnsmasq.service || warn "ENRA DHCP/DNS could not restart after a wired interface change."
            elif ! systemctl is-active --quiet enra-dnsmasq.service; then
                systemctl start enra-dnsmasq.service || warn "ENRA DHCP/DNS could not start. Inspect 'enra logs'."
            fi
        fi
        mkdir -p /run/enra
        touch "$READY_MARKER"
        if ! systemctl is-active --quiet enra-hotplug-scan.service; then
            systemctl start enra-hotplug-scan.service || warn "ENRA NIC integration scan could not start."
        fi
        if [[ -n "$UPLINK_IF" && -r "/sys/class/net/$UPLINK_IF/carrier" &&
              "$(cat "/sys/class/net/$UPLINK_IF/carrier" 2>/dev/null || echo 0)" != "1" ]]; then
            warn "Upstream Ethernet link is down. Wired ENRA segments remain available locally."
        fi
        return 0
    fi

    ip link set dev "$WIFI_IF" up || {
        rm -f "$READY_MARKER"
        warn "Could not bring Wi-Fi interface $WIFI_IF up. Waiting for the next device event."
        return 0
    }

    systemctl reset-failed enra-network.service enra-dnsmasq.service enra-hotplug-scan.service 2>/dev/null || true
    if [[ "$ENRA_INTERFACE_REBOUND" == "yes" ]]; then
        systemctl reset-failed enra-ap.service 2>/dev/null || true
    fi
    if [[ "$restart_stack" == "yes" ]] && systemctl is-active --quiet enra-network.service; then
        systemctl restart enra-network.service || {
            rm -f "$READY_MARKER"
            warn "ENRA network configuration could not restart after an adapter change. Inspect 'enra logs'."
            return 0
        }
    elif ! systemctl is-active --quiet enra-network.service; then
        systemctl start enra-network.service || {
            rm -f "$READY_MARKER"
            warn "ENRA network configuration could not start. Inspect 'enra logs'."
            return 0
        }
    fi
    if [[ "$restart_stack" == "yes" ]] && systemctl is-active --quiet enra-ap.service; then
        systemctl restart enra-ap.service || {
            rm -f "$READY_MARKER"
            warn "ENRA access point could not restart after an adapter change. Inspect 'enra logs'."
            return 0
        }
    elif ! systemctl is-active --quiet enra-ap.service; then
        if systemctl is-failed --quiet enra-ap.service; then
            rm -f "$READY_MARKER"
            warn "ENRA access point is in a failed state. Automatic retries are paused to prevent a restart loop. Fix the driver/interface issue, then run 'sudo enra start' to retry manually."
            return 0
        fi
        systemctl start enra-ap.service || {
            rm -f "$READY_MARKER"
            warn "ENRA access point could not start. Inspect 'enra logs'."
            return 0
        }
    fi
    if ! wait_for_ap_mode "$WIFI_IF"; then
        rm -f "$READY_MARKER"
        warn "ENRA hostapd is not operating in AP mode on $WIFI_IF. Automatic startup is paused; inspect 'enra logs'."
        return 0
    fi
    if [[ "$NETWORK_MODE" == "routed" ]]; then
        if [[ "$restart_stack" == "yes" ]] && systemctl is-active --quiet enra-dnsmasq.service; then
            systemctl restart enra-dnsmasq.service || warn "ENRA DHCP/DNS could not restart after an adapter change."
        elif ! systemctl is-active --quiet enra-dnsmasq.service; then
            systemctl start enra-dnsmasq.service || warn "ENRA DHCP/DNS could not start. Inspect 'enra logs'."
        fi
    fi
    mkdir -p /run/enra
    touch "$READY_MARKER"
    if ! systemctl is-active --quiet enra-hotplug-scan.service; then
        systemctl start enra-hotplug-scan.service || warn "ENRA NIC integration scan could not start."
    fi

    if [[ -n "$UPLINK_IF" && ! -r "/sys/class/net/$UPLINK_IF/carrier" ]]; then
        warn "Upstream interface $UPLINK_IF has no readable carrier state."
    elif [[ -n "$UPLINK_IF" && "$(cat "/sys/class/net/$UPLINK_IF/carrier" 2>/dev/null || echo 0)" != "1" ]]; then
        warn "Upstream Ethernet link is down. ENRA remains available locally and will use the uplink when carrier returns."
    fi
)

monitor_links() {
    require_root monitor-links
    require_systemd
    command -v ip >/dev/null 2>&1 || die "iproute2 is required for link monitoring."
    log "Monitoring Linux link events for adapter hotplug and Ethernet carrier changes."
    while true; do
        ip monitor link 2>/dev/null | while IFS= read -r event; do
            [[ -n "$event" ]] || continue
            sleep 1
            "$INSTALLED_SCRIPT" reconcile || warn "ENRA reconciliation failed after a network link event."
        done
        warn "The kernel link-event monitor stopped. Reconnecting in two seconds."
        sleep 2
    done
}


check_missing_segments() {
    [[ "$NETWORK_MODE" == "routed" ]] || return 0

    local i iface
    for ((i = 0; i < ${#SEGMENT_IFACES[@]}; i++)); do
        iface="${SEGMENT_IFACES[$i]}"
        if [[ ! -d "/sys/class/net/$iface" ]]; then
            if [[ "$iface" == "$WIFI_IF" ]]; then
                die "Configured Wi-Fi interface is missing: $iface"
            fi
            warn "Configured Ethernet segment $iface is currently absent. Its subnet is reserved and will be restored when the NIC returns."
        fi
    done
}

network_up() {
    require_root network-up
    load_config
    configured_interfaces_ready || die "ENRA cannot configure networking until a configured LAN interface is available."
    check_missing_segments
    if [[ "$NETWORK_MODE" == "bridge" ]]; then
        ip link show dev "$WIFI_IF" >/dev/null 2>&1 || die "Wireless interface not found: $WIFI_IF"
        ip link set dev "$WIFI_IF" up
        [[ -d "/sys/class/net/$BRIDGE_IF/bridge" ]] || ip link add name "$BRIDGE_IF" type bridge stp_state 0
        if ip link show dev "$UPLINK_IF" >/dev/null 2>&1 && [[ -L "/sys/class/net/$UPLINK_IF/master" ]]; then
            local master
            master="$(basename "$(readlink -f "/sys/class/net/$UPLINK_IF/master")")"
            [[ "$master" == "$BRIDGE_IF" ]] || die "$UPLINK_IF is already attached to $master."
        fi
        ip link set dev "$BRIDGE_IF" up
        if ip link show dev "$UPLINK_IF" >/dev/null 2>&1; then
            move_global_addresses "$UPLINK_IF" "$BRIDGE_IF" ||
                die "Could not move the uplink IP addresses from $UPLINK_IF to $BRIDGE_IF."
        else
            warn "Bridge Ethernet uplink $UPLINK_IF is absent. Keeping the Wi-Fi access point and bridge running without its wired backhaul."
        fi
        apply_saved_bridge_addresses ||
            die "Could not restore the saved IP addresses on $BRIDGE_IF."
        if ip link show dev "$UPLINK_IF" >/dev/null 2>&1; then
            [[ -L "/sys/class/net/$UPLINK_IF/master" ]] ||
                ip link set dev "$UPLINK_IF" master "$BRIDGE_IF"
            ip link set dev "$UPLINK_IF" up
        fi
        return 0
    fi

    local i j iface segment_if_set="" segment_network_set="" separator=""
    local anti_spoof_rules="" anti_spoof_separator="" inter_segment_rule="" inter_segment_separator=""
    local upstream_access_rules="" access_nft_rule=""
    local pair from_iface to_iface from_index to_index
    local access_rule access_source access_iface access_destination access_protocol access_port access_index
    for ((i = 0; i < ${#SEGMENT_IFACES[@]}; i++)); do
        iface="${SEGMENT_IFACES[$i]}"
        if [[ ! -d "/sys/class/net/$iface" ]]; then
            [[ "$iface" != "$WIFI_IF" ]] || die "Wireless interface not found: $WIFI_IF"
            continue
        fi
        ip link set dev "$iface" up
        remove_dynamic_addresses "$iface" ||
            die "Could not release dynamic addresses from $iface before assigning its ENRA subnet."
        remove_ipv4_link_local_address "$iface" ||
            die "Could not remove stale IPv4 link-local address from $iface."
        ip address replace "${SEGMENT_GATEWAYS[$i]}/${SEGMENT_PREFIXES[$i]}" dev "$iface"
        segment_if_set+="$separator\"$iface\""
        segment_network_set+="$separator${SEGMENT_NETWORKS[$i]}"
        anti_spoof_rules+="$anti_spoof_separator"'iifname "'"$iface"'" meta nfproto ipv4 ip saddr != '"${SEGMENT_NETWORKS[$i]}"' drop'
        anti_spoof_separator=$'\n        '
        separator=", "
    done

    if [[ "$ALLOW_INTER_SEGMENT_TRAFFIC" == "true" ]]; then
        inter_segment_rule="iifname { $segment_if_set } oifname { $segment_if_set } meta nfproto ipv4 accept"
    else
        for pair in "${SEGMENT_ALLOW_PAIRS[@]}"; do
            IFS='|' read -r from_iface to_iface <<< "$pair"
            from_index=-1
            to_index=-1
            for ((j = 0; j < ${#SEGMENT_IFACES[@]}; j++)); do
                [[ "${SEGMENT_IFACES[$j]}" != "$from_iface" ]] || from_index="$j"
                [[ "${SEGMENT_IFACES[$j]}" != "$to_iface" ]] || to_index="$j"
            done
            if (( from_index < 0 || to_index < 0 )) ||
               [[ ! "$from_iface" =~ ^[[:alnum:]_.:-]{1,15}$ ]] ||
               [[ ! "$to_iface" =~ ^[[:alnum:]_.:-]{1,15}$ ]] ||
               [[ "$from_iface" == "$to_iface" ]]; then
                warn "Skipping invalid or stale inter-segment rule: $pair"
                continue
            fi
            inter_segment_rule+="${inter_segment_separator}iifname \"$from_iface\" oifname \"$to_iface\" meta nfproto ipv4 ip saddr ${SEGMENT_NETWORKS[$from_index]} ip daddr ${SEGMENT_NETWORKS[$to_index]} accept"
            inter_segment_separator=$'\n        '
            inter_segment_rule+="${inter_segment_separator}iifname \"$to_iface\" oifname \"$from_iface\" meta nfproto ipv4 ip saddr ${SEGMENT_NETWORKS[$to_index]} ip daddr ${SEGMENT_NETWORKS[$from_index]} accept"
            inter_segment_separator=$'\n        '
        done
    fi

    for access_rule in "${UPSTREAM_ACCESS_RULES[@]}"; do
        IFS='|' read -r access_source access_iface access_destination access_protocol access_port <<< "$access_rule"
        access_index=-1
        for ((j = 0; j < ${#SEGMENT_IFACES[@]}; j++)); do
            [[ "${SEGMENT_IFACES[$j]}" != "$access_iface" ]] || access_index="$j"
        done
        if (( access_index < 0 )) ||
           [[ ! "$access_source" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]] ||
           [[ ! "$access_destination" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]]; then
            warn "Skipping invalid or stale upstream access rule: $access_rule"
            continue
        fi
        if ! python3 - "$access_source" "$access_destination" "${SEGMENT_NETWORKS[$access_index]}" "${SEGMENT_GATEWAYS[$access_index]}" "$access_protocol" "$access_port" <<'PY'
import ipaddress, sys
try:
    source = ipaddress.IPv4Address(sys.argv[1])
    destination = ipaddress.IPv4Address(sys.argv[2])
    network = ipaddress.IPv4Network(sys.argv[3], strict=False)
    gateway = ipaddress.IPv4Address(sys.argv[4])
    protocol = sys.argv[5]
    port = sys.argv[6]
    if source.is_multicast or source.is_unspecified or source.is_loopback or source.is_link_local:
        raise ValueError("invalid upstream source")
    if destination not in network or destination in (network.network_address, network.broadcast_address, gateway):
        raise ValueError("destination is not a usable host on the configured segment")
    if protocol in ("tcp", "udp"):
        if not port.isdecimal() or not 1 <= int(port) <= 65535:
            raise ValueError("invalid destination port")
    elif protocol == "icmp":
        if port != "-":
            raise ValueError("ICMP rules do not use a port")
    else:
        raise ValueError("unsupported protocol")
except ValueError as error:
    raise SystemExit(str(error))
PY
        then
            warn "Skipping invalid upstream access rule: $access_rule"
            continue
        fi

        case "$access_protocol" in
            tcp|udp)
                access_nft_rule="iifname \"$UPLINK_IF\" oifname \"$access_iface\" ip saddr $access_source ip daddr $access_destination $access_protocol dport $access_port ct state { new, established } accept"
                ;;
            icmp)
                access_nft_rule="iifname \"$UPLINK_IF\" oifname \"$access_iface\" ip saddr $access_source ip daddr $access_destination ip protocol icmp icmp type echo-request ct state { new, established } accept"
                ;;
        esac
        if [[ -n "$upstream_access_rules" ]]; then
            upstream_access_rules+=" "
        fi
        upstream_access_rules+="$access_nft_rule"
        access_nft_rule=""
    done

    install -d -m 700 /run/enra
    if [[ ! -f /run/enra/ip_forward.previous ]]; then
        sysctl -n net.ipv4.ip_forward > /run/enra/ip_forward.previous
        chmod 600 /run/enra/ip_forward.previous
    fi
    sysctl -w net.ipv4.ip_forward=1 >/dev/null

    if nft list table inet enra >/dev/null 2>&1; then
        [[ -f /run/enra/nft-table-owned ]] ||
            die "The nftables table inet enra already exists and is not owned by this ENRA instance. Inspect it before continuing."
        nft delete table inet enra
        rm -f /run/enra/nft-table-owned
    fi

    nft -f - <<EOF
table inet enra {
    chain forward {
        type filter hook forward priority filter; policy accept;
        $anti_spoof_rules
        iifname { $segment_if_set } oifname "$UPLINK_IF" meta nfproto ipv4 accept
        $inter_segment_rule
        $upstream_access_rules
        iifname "$UPLINK_IF" oifname { $segment_if_set } meta nfproto ipv4 ct state { established, related } ct direction reply accept
        iifname { $segment_if_set } drop
        oifname { $segment_if_set } drop
    }
    chain postrouting {
        type nat hook postrouting priority srcnat; policy accept;
        oifname "$UPLINK_IF" ip saddr { $segment_network_set } masquerade
    }
}
EOF
    touch /run/enra/nft-table-owned
    chmod 600 /run/enra/nft-table-owned
}

network_down() {
    require_root network-down
    load_config
    if [[ "$NETWORK_MODE" == "bridge" ]]; then
        if [[ -L "/sys/class/net/$UPLINK_IF/master" ]]; then
            ip link set dev "$UPLINK_IF" nomaster || true
        fi
        if [[ -d "/sys/class/net/$BRIDGE_IF/bridge" ]]; then
            if ip link show dev "$UPLINK_IF" >/dev/null 2>&1; then
                move_global_addresses "$BRIDGE_IF" "$UPLINK_IF" ||
                    warn "Could not restore all bridge IP addresses to $UPLINK_IF while stopping ENRA."
            fi
            ip link set dev "$BRIDGE_IF" down || true
            ip link delete dev "$BRIDGE_IF" type bridge || true
        fi
    else
        if [[ -f /run/enra/nft-table-owned ]]; then
            nft list table inet enra >/dev/null 2>&1 && nft delete table inet enra || true
            rm -f /run/enra/nft-table-owned
        fi
        local iface i
        for ((i = 0; i < ${#SEGMENT_IFACES[@]}; i++)); do
            iface="${SEGMENT_IFACES[$i]}"
            ip address del "${SEGMENT_GATEWAYS[$i]}/${SEGMENT_PREFIXES[$i]}" dev "$iface" 2>/dev/null || true
        done
        if [[ -f /run/enra/ip_forward.previous ]]; then
            local previous_forward
            previous_forward="$(cat /run/enra/ip_forward.previous)"
            if [[ "$previous_forward" == "0" || "$previous_forward" == "1" ]]; then
                sysctl -w "net.ipv4.ip_forward=$previous_forward" >/dev/null || true
            fi
            rm -f /run/enra/ip_forward.previous
        fi
    fi
}

release_previous_bridge_for_routed_mode() {
    [[ "$PREVIOUS_NETWORK_MODE" == "bridge" && "$NETWORK_MODE" == "routed" ]] || return 0

    local previous_iface="$PREVIOUS_BRIDGE_UPLINK_IF"
    local segment_iface address family previous_iface_is_segment=no master

    [[ -n "$previous_iface" ]] || die "The previous bridge uplink is not recorded."
    [[ -d "/sys/class/net/$previous_iface" ]] || die "The previous bridge adapter $previous_iface is missing. Reconnect it before switching to routed mode."

    for segment_iface in "${SEGMENT_IFACES[@]}"; do
        if [[ "$segment_iface" == "$previous_iface" ]]; then
            previous_iface_is_segment=yes
            break
        fi
    done

    log "Releasing the previous bridge before applying routed networking."
    systemctl stop enra-link-monitor.service enra-ap.service enra-dnsmasq.service 2>/dev/null || true
    systemctl stop enra-network.service ||
        die "Could not stop the previous ENRA bridge. Inspect: journalctl -u enra-network.service -n 60 --no-pager"

    # Handle a bridge left behind when its network service was already inactive.
    if [[ -d "/sys/class/net/$BRIDGE_IF/bridge" ]]; then
        if [[ -L "/sys/class/net/$previous_iface/master" ]]; then
            master="$(basename "$(readlink -f "/sys/class/net/$previous_iface/master")")"
            [[ "$master" == "$BRIDGE_IF" ]] ||
                die "$previous_iface is attached to unexpected master $master."
            ip link set dev "$previous_iface" nomaster ||
                die "Could not detach $previous_iface from $BRIDGE_IF."
        fi
        move_global_addresses "$BRIDGE_IF" "$previous_iface" ||
            die "Could not move the previous bridge addresses back to $previous_iface."
        ip link set dev "$BRIDGE_IF" down ||
            die "Could not bring down the previous ENRA bridge."
        ip link delete dev "$BRIDGE_IF" type bridge ||
            die "Could not remove the previous ENRA bridge."
    fi

    if [[ "$previous_iface_is_segment" == "yes" ]]; then
        for address in "${PREVIOUS_BRIDGE_ADDRESSES[@]}"; do
            if [[ "$address" == *:* ]]; then
                family="-6"
            else
                family="-4"
            fi
            ip "$family" address del "$address" dev "$previous_iface" 2>/dev/null || true
        done
        if ip -o address show dev "$previous_iface" scope global 2>/dev/null | grep -q .; then
            die "$previous_iface still has a global IP address. Remove it before using the adapter as a routed segment."
        fi
    fi

    [[ ! -L "/sys/class/net/$previous_iface/master" ]] ||
        die "$previous_iface is still attached to a bridge/master."
    success "Previous bridge released. Routed networking can now use its Ethernet adapter."
}
driver_load() {
    require_root driver-load
    load_config
    if command -v rfkill >/dev/null 2>&1; then
        rfkill unblock wifi >/dev/null 2>&1 || true
    fi
    if [[ -n "$DRIVER_MODULE" ]]; then modprobe "$DRIVER_MODULE"; fi
    local remaining=20
    while (( remaining > 0 )); do
        iw dev | awk '$1 == "Interface" {print $2}' | grep -Fxq "$WIFI_IF" && return 0
        remaining=$((remaining - 1))
        sleep 1
    done
    die "Wireless interface $WIFI_IF did not appear."
}

arp_scan_interface() {
    local iface="$1" network="$2" source_ip="$3" dhcp_start="$4" dhcp_end="$5" target="$6"
    python3 - "$iface" "$network" "$source_ip" "$dhcp_start" "$dhcp_end" "$target" <<'PY'
import ipaddress
import select
import socket
import struct
import sys
import time

iface, network_text, source_text, dhcp_start_text, dhcp_end_text, target_text = sys.argv[1:]
try:
    network = ipaddress.IPv4Network(network_text, strict=False)
    source = ipaddress.IPv4Address(source_text)
    source_mac = bytes.fromhex(open(f"/sys/class/net/{iface}/address", encoding="ascii").read().strip().replace(":", ""))
    if len(source_mac) != 6:
        raise ValueError(f"Invalid MAC address on {iface}")
    if target_text:
        targets = [ipaddress.IPv4Address(target_text)]
    elif network.num_addresses <= 4096:
        targets = list(network.hosts())
    else:
        first = ipaddress.IPv4Address(dhcp_start_text)
        last = ipaddress.IPv4Address(dhcp_end_text)
        if first not in network or last not in network or first > last:
            raise ValueError(f"{network} is too large to scan safely and its DHCP range is invalid")
        print(f"Subnet {network} is large; scanning its configured DHCP pool only.", file=sys.stderr)
        targets = [ipaddress.IPv4Address(value) for value in range(int(first), int(last) + 1)]
except (OSError, ValueError) as error:
    print(f"ARP scan on {iface}: {error}", file=sys.stderr)
    raise SystemExit(1)

targets = [address for address in targets if address != source]
if not targets:
    raise SystemExit(0)

ethernet_broadcast = b"\xff" * 6
zero_mac = b"\x00" * 6
ethertype_arp = b"\x08\x06"
arp_socket = None
try:
    arp_socket = socket.socket(socket.AF_PACKET, socket.SOCK_RAW, socket.htons(0x0806))
    arp_socket.bind((iface, socket.htons(0x0806)))
    for address in targets:
        arp_payload = struct.pack(
            "!HHBBH6s4s6s4s",
            1, 0x0800, 6, 4, 1, source_mac, source.packed, zero_mac, address.packed
        )
        arp_socket.send(ethernet_broadcast + source_mac + ethertype_arp + arp_payload)

    found = {}
    deadline = time.monotonic() + 1.5
    while True:
        remaining = deadline - time.monotonic()
        if remaining <= 0:
            break
        readable, _, _ = select.select([arp_socket], [], [], remaining)
        if not readable:
            break
        packet = arp_socket.recv(2048)
        if len(packet) < 42 or packet[12:14] != ethertype_arp:
            continue
        try:
            hardware, protocol, hardware_len, protocol_len, operation, sender_mac, sender_ip, target_mac, target_ip = struct.unpack(
                "!HHBBH6s4s6s4s", packet[14:42]
            )
        except struct.error:
            continue
        if hardware != 1 or protocol != 0x0800 or hardware_len != 6 or protocol_len != 4 or operation != 2:
            continue
        if target_mac != source_mac or target_ip != source.packed:
            continue
        address = ipaddress.IPv4Address(sender_ip)
        if target_text and str(address) != target_text:
            continue
        if not target_text and address not in network:
            continue
        mac = ":".join(f"{part:02x}" for part in sender_mac)
        found[str(address)] = mac

    for address, mac in sorted(found.items(), key=lambda item: ipaddress.IPv4Address(item[0])):
        print(address, mac, "REACHABLE")
except OSError as error:
    print(f"ARP scan on {iface} failed: {error}", file=sys.stderr)
    raise SystemExit(1)
finally:
    if arp_socket is not None:
        arp_socket.close()
PY
}

devices() {
    [[ -f "$CONFIG_FILE" ]] || die "ENRA is not configured. Run: sudo enra setup"
    load_config
    [[ "$NETWORK_MODE" == "routed" ]] || die "Device inventory is currently available in Routed mode."
    local scan_mode=no scan_target="" now iface ip_addr mac state expiry lease_mac lease_ip lease_host i
    local -A device_macs=() device_hosts=() device_states=() device_ifaces=()
    if [[ "${1:-}" == "scan" ]]; then
        scan_mode=yes
        scan_target="${2:-}"
        [[ "$#" -le 2 ]] || die "Usage: sudo enra devices scan [IPv4-address]"
        if [[ -n "$scan_target" ]]; then
            python3 -c 'import ipaddress,sys; ipaddress.IPv4Address(sys.argv[1])' "$scan_target" >/dev/null 2>&1 ||
                die "Invalid IPv4 scan target: $scan_target"
        fi
        require_root devices-scan
    elif [[ "$#" -gt 0 ]]; then
        die "Usage: sudo enra devices [scan [IPv4-address]]"
    fi
    now="$(date +%s)"
    if [[ -r "$DNSMASQ_LEASE_FILE" ]]; then
        while read -r expiry lease_mac lease_ip lease_host _; do
            [[ -n "${lease_ip:-}" ]] || continue
            [[ "$expiry" == "0" || "$expiry" -gt "$now" ]] || continue
            device_macs["$lease_ip"]="$lease_mac"
            device_hosts["$lease_ip"]="${lease_host:-(unknown)}"
            device_ifaces["$lease_ip"]="$(ip -4 route get "$lease_ip" 2>/dev/null | awk '{for (i=1;i<=NF;i++) if ($i=="dev") {print $(i+1); exit}}')"
            device_ifaces["$lease_ip"]="${device_ifaces[$lease_ip]:-unknown}"
        done < "$DNSMASQ_LEASE_FILE"
    fi
    for ((i = 0; i < ${#SEGMENT_IFACES[@]}; i++)); do
        iface="${SEGMENT_IFACES[$i]}"
        while read -r ip_addr mac state; do
            [[ -n "${ip_addr:-}" && "${mac:-}" == *:* ]] || continue
            device_macs["$ip_addr"]="$mac"
            device_states["$ip_addr"]="${state:-UNKNOWN}"
            device_ifaces["$ip_addr"]="$iface"
        done < <(ip neigh show dev "$iface" 2>/dev/null | awk '{mac=""; for (i=1;i<=NF;i++) if ($i=="lladdr") mac=$(i+1); if (mac!="") print $1,mac,$NF}' || true)

        if [[ "$scan_mode" == "yes" ]]; then
            log "ARP scan on $iface (${SEGMENT_NETWORKS[$i]})."
            while read -r ip_addr mac state; do
                [[ -n "${ip_addr:-}" && "$mac" == *:* ]] || continue
                device_macs["$ip_addr"]="$mac"
                device_states["$ip_addr"]="${state:-REACHABLE}"
                device_ifaces["$ip_addr"]="$iface"
            done < <(arp_scan_interface "$iface" "${SEGMENT_NETWORKS[$i]}" "${SEGMENT_GATEWAYS[$i]}" "${SEGMENT_DHCP_STARTS[$i]}" "${SEGMENT_DHCP_ENDS[$i]}" "$scan_target" || true)
        fi
    done
    printf '%-16s %-18s %-22s %-14s %-16s\n' "IP ADDRESS" "MAC ADDRESS" "HOSTNAME" "SEGMENT" "NEIGHBOUR STATE"
    printf '%-16s %-18s %-22s %-14s %-16s\n' "----------------" "------------------" "----------------------" "--------------" "----------------"
    local -a addresses=()
    for ip_addr in "${!device_macs[@]}"; do addresses+=("$ip_addr"); done
    if (( ${#addresses[@]} == 0 )); then
        if [[ "$scan_mode" == "yes" ]]; then
            log "No devices replied to ARP on the configured ENRA segments."
        else
            log "No DHCP leases or neighbour entries found yet. Run 'sudo enra devices scan' to actively discover connected devices."
        fi
        return 0
    fi
    while IFS= read -r ip_addr; do
        [[ -n "$ip_addr" ]] || continue
        printf '%-16s %-18s %-22.22s %-14s %-16s\n' \
            "$ip_addr" "${device_macs[$ip_addr]:-unknown}" "${device_hosts[$ip_addr]:-(unknown)}" \
            "${device_ifaces[$ip_addr]:-unknown}" "${device_states[$ip_addr]:-LEASED}"
    done < <(printf '%s\n' "${addresses[@]}" | sort -V)
    printf '\n'
    if [[ "$scan_mode" == "yes" ]]; then
        log "ARP scan complete. A reply confirms the device is present on the reported segment."
    else
        log "Lease data is not proof that a device is currently online. Neighbour state is shown when available."
        log "Run 'sudo enra devices scan [IPv4-address]' to actively discover devices, including devices using an old static address."
    fi
}


service_report() {
    local label="$1" unit="$2" active enabled
    active="$(systemctl is-active "$unit" 2>/dev/null || true)"
    enabled="$(systemctl is-enabled "$unit" 2>/dev/null || true)"
    printf '  %-26s %-12s (startup: %s)\n' "$label" "${active:-not-found}" "${enabled:-not-found}"
}


status() {
    local iface operstate carrier i
    local -a status_ifaces=()
    print_banner
    [[ -f "$CONFIG_FILE" ]] || die "ENRA is not configured. Run: sudo enra setup"
    load_config
    printf 'Network mode: %s\nAccess mode: %s\nUpstream: %s\nInter-segment traffic: %s\n' \
        "$NETWORK_MODE" "$ACCESS_MODE" "$UPLINK_IF" "$ALLOW_INTER_SEGMENT_TRAFFIC"

    if [[ "$ACCESS_MODE" == "wifi" ]]; then
        printf 'Wireless interface: %s\nSSID: %s\nBand/channel: %s GHz / %s\nSecurity: %s\n\n' \
            "$WIFI_IF" "$SSID" "$BAND" "$CHANNEL" "$SECURITY"
        status_ifaces=("$WIFI_IF" "$UPLINK_IF")
    else
        printf 'Wireless interface: not used (wired-only mode)\n\n'
        status_ifaces=("$UPLINK_IF" "${SEGMENT_IFACES[@]}")
    fi

    if [[ "$NETWORK_MODE" == "routed" ]]; then
        printf 'Routed network segments:\n'
        for ((i = 0; i < ${#SEGMENT_IFACES[@]}; i++)); do
            printf '  %-16s %-12s gateway %-18s subnet %s\n' \
                "${SEGMENT_NAMES[$i]}" "${SEGMENT_IFACES[$i]}" \
                "${SEGMENT_GATEWAYS[$i]}" "${SEGMENT_NETWORKS[$i]}"
            printf '    DHCP: %s - %s\n' "${SEGMENT_DHCP_STARTS[$i]}" "${SEGMENT_DHCP_ENDS[$i]}"
        done
        printf 'Upstream DNS: %s\n\n' "$DNS_UPSTREAM"
    fi

    printf 'ENRA-managed services (active state and boot setting):\n'
    service_report "Device bring-up" enra-devices.service
    service_report "Link monitor" enra-link-monitor.service
    service_report "NIC integration scan" enra-hotplug-scan.service
    service_report "Network" enra-network.service
    if [[ "$ACCESS_MODE" == "wifi" ]]; then service_report "Access point (hostapd)" enra-ap.service; fi
    if [[ "$NETWORK_MODE" == "routed" ]]; then service_report "DHCP/DNS (dnsmasq)" enra-dnsmasq.service; fi

    printf '\nConfigured interface availability:\n'
    for iface in "${status_ifaces[@]}"; do
        [[ -n "$iface" ]] || continue
        if ! ip link show dev "$iface" >/dev/null 2>&1; then
            printf '  [MISSING] %s\n' "$iface"
            continue
        fi
        operstate="$(cat "/sys/class/net/$iface/operstate" 2>/dev/null || printf 'unknown')"
        carrier="$(cat "/sys/class/net/$iface/carrier" 2>/dev/null || printf 'unknown')"
        if [[ "$ACCESS_MODE" == "wifi" && "$iface" == "$WIFI_IF" ]]; then
            printf '  [PRESENT] %s (wireless, state: %s)\n' "$iface" "$operstate"
        elif [[ "$carrier" == "1" ]]; then
            printf '  [PRESENT] %s (Ethernet carrier: connected, state: %s)\n' "$iface" "$operstate"
        elif [[ "$carrier" == "0" ]]; then
            printf '  [PRESENT] %s (Ethernet carrier: disconnected; cable unplugged)\n' "$iface"
        else
            printf '  [PRESENT] %s (Ethernet carrier: %s, state: %s)\n' "$iface" "$carrier" "$operstate"
        fi
    done
    printf '\nNetwork addresses:\n'; ip -br addr || true
    if [[ "$ACCESS_MODE" == "wifi" ]]; then printf '\nWireless interface state:\n'; iw dev || true; fi
    printf '\nENRA logs:\n'; journalctl -u enra-link-monitor.service -u enra-network.service -u enra-ap.service -u enra-dnsmasq.service -n 30 --no-pager || true

    if [[ "$ACCESS_MODE" == "wifi" ]]; then
        printf '\nNote: ENRA uses its own enra-ap.service and (in routed mode) enra-dnsmasq.service.\n'
    else
        printf '\nNote: Wired-only mode does not use hostapd or a wireless adapter.\n'
    fi
    printf 'ENRA uses its own enra-dnsmasq.service; the distribution dnsmasq.service is not used.\n'
}
validate_check() {
    case "$1" in
        pass) printf '  [PASS] %s\n' "$2" ;;
        warn) printf '  [WARN] %s\n' "$2" ;;
        fail) printf '  [FAIL] %s\n' "$2"; VALIDATE_FAILURES=$((VALIDATE_FAILURES + 1)) ;;
    esac
}

validate_service() {
    local label="$1" unit="$2" active enabled
    if [[ "${ENRA_RUNTIME_READY:-yes}" != "yes" && "$unit" != "enra-devices.service" && "$unit" != "enra-link-monitor.service" ]]; then
        validate_check warn "$label service state is not evaluated until required interfaces return."
        return
    fi
    if ! systemctl cat "$unit" >/dev/null 2>&1; then
        validate_check fail "$label unit is missing: $unit"
        return
    fi
    active="$(systemctl is-active "$unit" 2>/dev/null || true)"
    enabled="$(systemctl is-enabled "$unit" 2>/dev/null || true)"
    if [[ "$active" == "active" ]]; then
        validate_check pass "$label service is active."
    else
        validate_check fail "$label service is ${active:-unknown}. Inspect: journalctl -u $unit -n 60 --no-pager"
    fi
    case "$enabled" in
        enabled|enabled-runtime) validate_check pass "$label service is enabled at boot." ;;
        *) validate_check fail "$label service is not enabled at boot (state: ${enabled:-unknown})." ;;
    esac
}


validate() {
    require_root validate
    require_systemd
    VALIDATE_FAILURES=0
    print_banner
    printf 'ENRA configuration validation\n\n'

    if [[ ! -r "$CONFIG_FILE" ]]; then
        validate_check fail "Configuration file is missing or unreadable: $CONFIG_FILE"
        printf '\nValidation result: FAIL - %s issue(s).\n' "$VALIDATE_FAILURES"
        return 1
    fi

    load_config
    local item i
    local -a required_items=(NETWORK_MODE ACCESS_MODE UPLINK_IF)
    local -a required_commands=(ip systemctl)
    if [[ "$ACCESS_MODE" == "wifi" ]]; then
        required_items+=(WIFI_IF SSID SSID_HEX COUNTRY_CODE BAND CHANNEL SECURITY)
        required_commands+=(iw hostapd)
    fi
    for item in "${required_items[@]}"; do
        [[ -n "${!item:-}" ]] &&
            validate_check pass "Configuration value $item is present." ||
            validate_check fail "Configuration value $item is missing."
    done

    case "$NETWORK_MODE" in
        bridge|routed) validate_check pass "Network mode is $NETWORK_MODE." ;;
        *) validate_check fail "Invalid network mode: ${NETWORK_MODE:-unset}." ;;
    esac

    if [[ "$ALLOW_INTER_SEGMENT_TRAFFIC" == "true" ]]; then
        validate_check pass "Inter-segment traffic is enabled."
    else
        validate_check pass "Inter-segment traffic is disabled (segments remain isolated)."
    fi

    for item in "${required_commands[@]}"; do
        command -v "$item" >/dev/null 2>&1 &&
            validate_check pass "Required command found: $item." ||
            validate_check fail "Required command is missing: $item."
    done

    if [[ "$ACCESS_MODE" == "wifi" ]]; then
        if [[ -n "$WIFI_IF" ]] && ip link show dev "$WIFI_IF" >/dev/null 2>&1; then
            validate_check pass "Wireless interface exists: $WIFI_IF."
            supports_ap_mode "$WIFI_IF" &&
                validate_check pass "$WIFI_IF advertises AP mode." ||
                validate_check fail "$WIFI_IF does not advertise AP mode."
            if iw dev "$WIFI_IF" info 2>/dev/null | grep -qE '^[[:space:]]*type AP$'; then
                validate_check pass "$WIFI_IF is operating in AP mode."
            else
                validate_check warn "$WIFI_IF is not currently in AP mode. Check enra-ap.service."
            fi
        else
            validate_check fail "Wireless interface is missing: ${WIFI_IF:-unset}."
        fi
    else
        validate_check pass "Wired-only access selected; no Wi-Fi adapter is required."
    fi

    if [[ -n "$UPLINK_IF" ]] && ip link show dev "$UPLINK_IF" >/dev/null 2>&1; then
        validate_check pass "Upstream interface exists: $UPLINK_IF."
        if [[ -r "/sys/class/net/$UPLINK_IF/carrier" && "$(cat "/sys/class/net/$UPLINK_IF/carrier" 2>/dev/null || echo 0)" != "1" ]]; then
            validate_check warn "Upstream Ethernet cable is disconnected; local ENRA services can remain active."
        fi
    elif [[ "$NETWORK_MODE" == "routed" ]]; then
        validate_check warn "Upstream interface is currently absent: ${UPLINK_IF:-unset}. Routed clients will have no upstream access until it returns."
    else
        validate_check warn "Bridge uplink interface is missing: ${UPLINK_IF:-unset}. The Wi-Fi access point remains available without wired backhaul."
    fi

    if [[ "$ACCESS_MODE" == "wifi" ]]; then
        [[ -s "$HOSTAPD_FILE" ]] &&
            validate_check pass "ENRA hostapd configuration exists." ||
            validate_check fail "ENRA hostapd configuration is missing or empty: $HOSTAPD_FILE"
    fi

    ENRA_RUNTIME_READY=yes
    configured_interfaces_ready || ENRA_RUNTIME_READY=no

    if [[ "$NETWORK_MODE" == "routed" ]]; then
        local segment_count="${#SEGMENT_IFACES[@]}"
        (( segment_count > 0 )) &&
            validate_check pass "Configured routed segments: $segment_count." ||
            validate_check fail "No routed network segments are configured."

        local segment_arrays_valid=yes array_length
        for array_length in \
            "${#SEGMENT_MACS[@]}" \
            "${#SEGMENT_NAMES[@]}" \
            "${#SEGMENT_GATEWAYS[@]}" \
            "${#SEGMENT_PREFIXES[@]}" \
            "${#SEGMENT_NETWORKS[@]}" \
            "${#SEGMENT_DHCP_STARTS[@]}" \
            "${#SEGMENT_DHCP_ENDS[@]}"; do
            if (( segment_count != array_length )); then
                validate_check fail "Routed segment configuration arrays have different lengths."
                segment_arrays_valid=no
                break
            fi
        done

        if [[ "$segment_arrays_valid" == "yes" ]]; then
        for ((i = 0; i < segment_count; i++)); do
            if ip link show dev "${SEGMENT_IFACES[$i]}" >/dev/null 2>&1; then
                validate_check pass "Segment ${SEGMENT_NAMES[$i]} interface exists: ${SEGMENT_IFACES[$i]}."
                if [[ "$ENRA_RUNTIME_READY" != "yes" ]]; then
                    validate_check warn "Segment ${SEGMENT_NAMES[$i]} gateway assignment is not evaluated until required interfaces return."
                elif ip -4 -o address show dev "${SEGMENT_IFACES[$i]}" 2>/dev/null |
                    awk '{print $4}' | grep -Fxq "${SEGMENT_GATEWAYS[$i]}/${SEGMENT_PREFIXES[$i]}"; then
                    validate_check pass "Segment ${SEGMENT_NAMES[$i]} gateway ${SEGMENT_GATEWAYS[$i]}/${SEGMENT_PREFIXES[$i]} is assigned."
                else
                    validate_check fail "Segment ${SEGMENT_NAMES[$i]} gateway is not assigned to ${SEGMENT_IFACES[$i]}."
                fi
            elif [[ "${SEGMENT_IFACES[$i]}" == "$WIFI_IF" ]]; then
                validate_check warn "Wi-Fi segment interface check is covered by the missing wireless-interface check above."
            else
                validate_check warn "Ethernet segment ${SEGMENT_NAMES[$i]} is temporarily absent; its saved subnet is reserved until the NIC returns."
            fi
            [[ -n "${SEGMENT_NETWORKS[$i]}" && -n "${SEGMENT_DHCP_STARTS[$i]}" && -n "${SEGMENT_DHCP_ENDS[$i]}" ]] &&
                validate_check pass "Segment ${SEGMENT_NAMES[$i]} has a network and DHCP range." ||
                validate_check fail "Segment ${SEGMENT_NAMES[$i]} has incomplete network settings."
        done
        fi

        if command -v dnsmasq >/dev/null 2>&1; then
            validate_check pass "dnsmasq executable is installed."
            if [[ -s "$DNSMASQ_FILE" ]] && dnsmasq --test --conf-file="$DNSMASQ_FILE" >/dev/null 2>&1; then
                validate_check pass "ENRA dnsmasq configuration passes its syntax check."
            else
                validate_check fail "ENRA dnsmasq configuration is missing or invalid: $DNSMASQ_FILE"
            fi
        else
            validate_check fail "dnsmasq executable is missing (Debian package: dnsmasq-base)."
        fi

        if [[ "$ENRA_RUNTIME_READY" == "yes" ]]; then
            [[ "$(sysctl -n net.ipv4.ip_forward 2>/dev/null || echo 0)" == "1" ]] &&
                validate_check pass "IPv4 forwarding is enabled." ||
                validate_check fail "IPv4 forwarding is disabled."

            nft list table inet enra >/dev/null 2>&1 &&
                validate_check pass "ENRA nftables table is loaded." ||
                validate_check fail "ENRA nftables table is missing. Check enra-network.service."
        else
            validate_check warn "Forwarding and firewall checks skipped because a required interface is missing."
        fi

        local firewall_rules expected_spoof_rule
        if [[ "$ENRA_RUNTIME_READY" != "yes" ]]; then
            :
        elif firewall_rules="$(nft list chain inet enra forward 2>/dev/null)"; then
            for ((i = 0; i < segment_count; i++)); do
                [[ -d "/sys/class/net/${SEGMENT_IFACES[$i]}" ]] || continue
                expected_spoof_rule="iifname \"${SEGMENT_IFACES[$i]}\" ip saddr != ${SEGMENT_NETWORKS[$i]} drop"
                if grep -Fq -- "$expected_spoof_rule" <<< "$firewall_rules"; then
                    validate_check pass "IPv4 source validation is active on ${SEGMENT_IFACES[$i]}."
                else
                    validate_check fail "IPv4 source validation is missing on ${SEGMENT_IFACES[$i]}."
                fi
            done
        else
            validate_check fail "ENRA nftables forward chain is missing or unreadable."
        fi

        if [[ -n "$UPLINK_IF" ]] && ip route show default dev "$UPLINK_IF" 2>/dev/null | grep -q .; then
            validate_check pass "Default route uses upstream interface $UPLINK_IF."
        else
            validate_check warn "No default route currently uses $UPLINK_IF; routed clients may not have internet access."
        fi
    elif [[ "$NETWORK_MODE" == "bridge" ]]; then
        if [[ "$ENRA_RUNTIME_READY" != "yes" ]]; then
            validate_check warn "Bridge state is not evaluated until the Wi-Fi adapter returns."
        elif ip link show dev "$BRIDGE_IF" >/dev/null 2>&1; then
            validate_check pass "ENRA bridge exists: $BRIDGE_IF."
        else
            validate_check fail "ENRA bridge is missing: $BRIDGE_IF."
        fi
    fi

    printf '\nENRA-managed services:\n'
    validate_service "Device bring-up" enra-devices.service
    validate_service "Link monitor" enra-link-monitor.service
    validate_service "NIC integration scan" enra-hotplug-scan.service
    validate_service "Network" enra-network.service
    if [[ "$ACCESS_MODE" == "wifi" ]]; then validate_service "Access point" enra-ap.service; fi
    if [[ "$NETWORK_MODE" == "routed" ]]; then
        validate_service "DHCP/DNS" enra-dnsmasq.service
    fi

    printf '\nValidation result: '
    if (( VALIDATE_FAILURES == 0 )); then
        printf 'PASS - no blocking issues found.\n'
        return 0
    fi
    printf 'FAIL - %s issue(s) need attention.\n' "$VALIDATE_FAILURES"
    printf 'Run "enra logs" for ENRA service logs.\n'
    return 1
}
logs() { journalctl -u enra-link-monitor.service -u enra-devices.service -u enra-hotplug-scan.service -u enra-network.service -u enra-ap.service -u enra-dnsmasq.service -n 120 --no-pager; }
start() {
    require_root start
    require_systemd
    load_config
    install_services
    systemctl daemon-reload
    if [[ "$ACCESS_MODE" == "wifi" ]]; then systemctl reset-failed enra-ap.service 2>/dev/null || true; fi
    udevadm control --reload-rules 2>/dev/null || true
    systemctl start enra-devices.service
    systemctl start enra-link-monitor.service
    reconcile
}
stop() {
    require_root stop
    systemctl stop enra-link-monitor.service 'enra-hotplug@*.service' enra-hotplug-scan.service enra-dnsmasq.service enra-ap.service enra-network.service 2>/dev/null || true
    rm -f /run/enra/wifi-ready /run/enra/network-ready
}

remove_segment() {
    require_root remove-segment
    require_systemd
    [[ "$#" -eq 1 ]] || die "Usage: sudo enra remove-segment <ethernet-interface>"
    load_config
    [[ "$NETWORK_MODE" == "routed" ]] || die "Segment removal is only available in routed mode."
    systemctl is-active --quiet enra-network.service ||
        die "ENRA networking is stopped. Start ENRA before removing a segment."

    local iface="$1" index=-1 i excluded found=no answer pair pair_from pair_to
    local config_backup dnsmasq_backup expected_address
    local -a excluded_ifaces=() remaining_pairs=() remaining_reservations=()
    local access_rule access_iface
    local -a remaining_access_rules=()
    for ((i = 0; i < ${#SEGMENT_IFACES[@]}; i++)); do
        if [[ "${SEGMENT_IFACES[$i]}" == "$iface" ]]; then
            index="$i"
            break
        fi
    done
    local first_removable=1
    [[ "$ACCESS_MODE" != "wired" ]] || first_removable=0
    (( index >= first_removable )) ||
        die "$iface is not a removable segment in the current access mode."
    (( ${#SEGMENT_IFACES[@]} > 1 )) || die "At least one routed LAN segment must remain configured."

    read -r -p "Remove routed segment $iface and exclude it from automatic discovery? [y/N] " answer
    [[ "${answer:-}" =~ ^[Yy]$ ]] || {
        log "Segment removal cancelled."
        return 0
    }

    mkdir -p "$CONFIG_DIR"
    config_backup="$(mktemp "$CONFIG_DIR/.enra.conf.backup.XXXXXX")"
    dnsmasq_backup="$(mktemp "$CONFIG_DIR/.dnsmasq.conf.backup.XXXXXX")"
    cp -a "$CONFIG_FILE" "$config_backup"
    cp -a "$DNSMASQ_FILE" "$dnsmasq_backup"
    expected_address="${SEGMENT_GATEWAYS[$index]}/${SEGMENT_PREFIXES[$index]}"

    SEGMENT_IFACES=("${SEGMENT_IFACES[@]:0:index}" "${SEGMENT_IFACES[@]:$((index + 1))}")
    SEGMENT_MACS=("${SEGMENT_MACS[@]:0:index}" "${SEGMENT_MACS[@]:$((index + 1))}")
    SEGMENT_NAMES=("${SEGMENT_NAMES[@]:0:index}" "${SEGMENT_NAMES[@]:$((index + 1))}")
    SEGMENT_GATEWAYS=("${SEGMENT_GATEWAYS[@]:0:index}" "${SEGMENT_GATEWAYS[@]:$((index + 1))}")
    SEGMENT_PREFIXES=("${SEGMENT_PREFIXES[@]:0:index}" "${SEGMENT_PREFIXES[@]:$((index + 1))}")
    SEGMENT_NETWORKS=("${SEGMENT_NETWORKS[@]:0:index}" "${SEGMENT_NETWORKS[@]:$((index + 1))}")
    SEGMENT_DHCP_STARTS=("${SEGMENT_DHCP_STARTS[@]:0:index}" "${SEGMENT_DHCP_STARTS[@]:$((index + 1))}")
    SEGMENT_DHCP_ENDS=("${SEGMENT_DHCP_ENDS[@]:0:index}" "${SEGMENT_DHCP_ENDS[@]:$((index + 1))}")

    for pair in "${SEGMENT_ALLOW_PAIRS[@]}"; do
        IFS='|' read -r pair_from pair_to <<< "$pair"
        if [[ "$pair_from" != "$iface" && "$pair_to" != "$iface" ]]; then
            remaining_pairs+=("$pair")
        fi
    done
    SEGMENT_ALLOW_PAIRS=("${remaining_pairs[@]}")

    for access_rule in "${UPSTREAM_ACCESS_RULES[@]}"; do
        IFS='|' read -r _ access_iface <<< "$access_rule"
        [[ "$access_iface" != "$iface" ]] && remaining_access_rules+=("$access_rule")
    done
    UPSTREAM_ACCESS_RULES=("${remaining_access_rules[@]}")

    local reservation reservation_iface
    for reservation in "${DHCP_RESERVATIONS[@]}"; do
        IFS='|' read -r reservation_iface _ <<< "$reservation"
        [[ "$reservation_iface" != "$iface" ]] && remaining_reservations+=("$reservation")
    done
    DHCP_RESERVATIONS=("${remaining_reservations[@]}")

    SEGMENT_NAMES=()
    if [[ "$ACCESS_MODE" == "wifi" ]]; then
        SEGMENT_NAMES=("Wi-Fi")
        for ((i = 1; i < ${#SEGMENT_IFACES[@]}; i++)); do SEGMENT_NAMES+=("Ethernet $i"); done
    else
        for ((i = 0; i < ${#SEGMENT_IFACES[@]}; i++)); do SEGMENT_NAMES+=("Ethernet $((i + 1))"); done
    fi

    read -r -a excluded_ifaces <<< "${AUTO_UP_EXCLUDE//,/ }"
    for excluded in "${excluded_ifaces[@]}"; do
        [[ "$excluded" != "$iface" ]] || found=yes
    done
    if [[ "$found" == "no" ]]; then
        excluded_ifaces+=("$iface")
    fi
    AUTO_UP_EXCLUDE="${excluded_ifaces[*]}"

    if ! save_main_config || ! write_dnsmasq_config; then
        cp -a "$config_backup" "$CONFIG_FILE"
        cp -a "$dnsmasq_backup" "$DNSMASQ_FILE"
        rm -f "$config_backup" "$dnsmasq_backup"
        die "Could not save the segment removal. Previous configuration restored."
    fi

    if [[ -d "/sys/class/net/$iface" ]] &&
       ip -4 -o address show dev "$iface" 2>/dev/null |
           awk '{print $4}' | grep -Fxq "$expected_address"; then
        if ! ip address del "$expected_address" dev "$iface"; then
            cp -a "$config_backup" "$CONFIG_FILE"
            cp -a "$dnsmasq_backup" "$DNSMASQ_FILE"
            rm -f "$config_backup" "$dnsmasq_backup"
            die "Could not remove ENRA address $expected_address from $iface. Previous configuration restored."
        fi
    fi

    rm -f "/etc/systemd/network/00-enra-$iface.network"
    configure_network_manager
    configure_networkd_unmanaged
    if command -v nmcli >/dev/null 2>&1; then
        nmcli device set "$iface" managed yes >/dev/null 2>&1 || true
    fi
    if systemctl is-active --quiet systemd-networkd.service 2>/dev/null; then
        networkctl reload >/dev/null 2>&1 || true
        networkctl reconfigure "$iface" >/dev/null 2>&1 || true
    fi

    if ! systemctl restart enra-network.service ||
       ! systemctl restart enra-dnsmasq.service; then
        warn "Applying segment removal failed. Restoring the previous ENRA configuration."
        cp -a "$config_backup" "$CONFIG_FILE"
        cp -a "$dnsmasq_backup" "$DNSMASQ_FILE"
        load_config
        configure_network_manager
        configure_networkd_unmanaged
        systemctl restart enra-network.service || warn "Network rollback failed; inspect ENRA logs."
        systemctl restart enra-dnsmasq.service || warn "DHCP/DNS rollback failed; inspect ENRA logs."
        rm -f "$config_backup" "$dnsmasq_backup"
        die "Segment removal failed. The previous ENRA configuration was restored."
    fi

    rm -f "$config_backup" "$dnsmasq_backup"
    success "Removed Ethernet segment $iface."
    log "$iface was added to AUTO_UP_EXCLUDE to prevent automatic re-addition."
}
disable_services() {
    local -a units=()
    local unit
    for unit in enra-link-monitor.service enra-hotplug-scan.service enra-dnsmasq.service enra-ap.service enra-network.service enra-devices.service; do
        if systemctl cat "$unit" >/dev/null 2>&1; then
            units+=("$unit")
        fi
    done
    rm -f /etc/udev/rules.d/90-enra-hotplug.rules
    udevadm control --reload-rules 2>/dev/null || true
    systemctl stop 'enra-hotplug@*.service' "${units[@]}" 2>/dev/null || true
    rm -f /run/enra/wifi-ready /run/enra/network-ready
    if (("${#units[@]}" > 0)); then
        systemctl disable "${units[@]}" >/dev/null || true
    fi
}

disable() {
    require_root disable
    require_systemd
    disable_services
    success "ENRA services disabled and stopped."
    warn "Configuration and installed files were retained. Run 'sudo enra enable' to restore startup and hotplug handling."
}
enable() {
    require_root enable
    refresh
}
uninstall() {
    require_root uninstall
    require_systemd
    local answer path iface
    local -a networkd_ifaces=()
    for path in /etc/systemd/network/00-enra-*.network; do
        [[ -f "$path" ]] || continue
        iface="${path##*/00-enra-}"
        iface="${iface%.network}"
        networkd_ifaces+=("$iface")
    done
    read -r -p "Remove ENRA services, configuration, and installed commands? [y/N] " answer
    [[ "$answer" =~ ^[Yy]$ ]] || {
        log "Uninstall cancelled."
        return 0
    }

    disable_services
    rm -f /etc/systemd/system/enra-devices.service \
        /etc/systemd/system/enra-hotplug@.service \
        /etc/systemd/system/enra-hotplug-scan.service \
        /etc/systemd/system/enra-network.service \
        /etc/systemd/system/enra-ap.service \
        /etc/systemd/system/enra-dnsmasq.service \
        /etc/systemd/system/enra-link-monitor.service
    rm -f /etc/NetworkManager/conf.d/90-enra-unmanaged.conf
    rm -f /etc/systemd/network/00-enra-*.network
    rm -rf "$CONFIG_DIR" /run/enra
    rm -f /run/enra-dnsmasq.pid /run/lock/enra-hotplug.lock
    rm -f "$INSTALLED_SCRIPT" "$UPDATE_SCRIPT"

    if command -v nmcli >/dev/null 2>&1; then
        nmcli general reload >/dev/null 2>&1 || true
    fi
    if systemctl is-active --quiet systemd-networkd.service 2>/dev/null; then
        networkctl reload >/dev/null 2>&1 || true
        for iface in "${networkd_ifaces[@]}"; do
            networkctl reconfigure "$iface" >/dev/null 2>&1 || true
        done
    fi
    systemctl daemon-reload
    udevadm control --reload-rules 2>/dev/null || true
    success "ENRA services, configuration and installed commands were removed."
    warn "Any separately installed Wi-Fi DKMS driver was left intact."
}
config() {
    require_root config
    [[ -r "$CONFIG_FILE" ]] || die "ENRA is not configured. Run: sudo enra setup"

    local action="${1:-edit}" editor backup
    case "$action" in
        show)
            cat "$CONFIG_FILE"
            ;;
        path)
            printf '%s\n' "$CONFIG_FILE"
            ;;
        edit)
            backup="$CONFIG_FILE.$(date +%Y%m%d%H%M%S).bak"
            cp -a "$CONFIG_FILE" "$backup"

            if [[ -n "${VISUAL:-${EDITOR:-}}" ]]; then
                read -r -a editor <<< "${VISUAL:-${EDITOR:-}}"
                command -v "${editor[0]}" >/dev/null 2>&1 || die "Configured editor was not found: ${editor[0]}"
                "${editor[@]}" "$CONFIG_FILE"
            elif command -v nano >/dev/null 2>&1; then
                nano "$CONFIG_FILE"
            elif command -v vi >/dev/null 2>&1; then
                vi "$CONFIG_FILE"
            else
                die "No terminal editor found. Set EDITOR or install nano/vi."
            fi

            if ! bash -n "$CONFIG_FILE"; then
                cp -a "$backup" "$CONFIG_FILE"
                die "Invalid shell syntax. The previous configuration was restored from $backup."
            fi
            chmod 600 "$CONFIG_FILE"
            success "Configuration saved. Backup: $backup"
            warn "Generated hostapd/DNS settings are separate files. Rerun 'sudo enra setup' to rebuild the network configuration."
            ;;
        *)
            die "Usage: sudo enra /config [edit|show|path]"
            ;;
    esac
}
refresh() {
    require_root refresh
    require_systemd
    load_config
    if [[ "$ACCESS_MODE" == "wifi" ]]; then
        command -v hostapd >/dev/null 2>&1 || die "hostapd is missing. Run sudo enra setup."
    fi
    if [[ "$NETWORK_MODE" == "routed" ]]; then
        command -v dnsmasq >/dev/null 2>&1 || die "dnsmasq is missing. Run sudo enra setup."
    fi

    install_services
    systemctl unmask enra-devices.service enra-network.service enra-hotplug-scan.service enra-link-monitor.service
    if [[ "$ACCESS_MODE" == "wifi" ]]; then
        systemctl unmask enra-ap.service
    else
        systemctl disable --now enra-ap.service >/dev/null 2>&1 || true
    fi
    if [[ "$NETWORK_MODE" == "routed" ]]; then systemctl unmask enra-dnsmasq.service; fi
    systemctl daemon-reload
    local -a enable_units=(enra-devices.service enra-network.service enra-hotplug-scan.service enra-link-monitor.service)
    if [[ "$ACCESS_MODE" == "wifi" ]]; then enable_units+=(enra-ap.service); fi
    if [[ "$NETWORK_MODE" == "routed" ]]; then enable_units+=(enra-dnsmasq.service); fi
    systemctl enable "${enable_units[@]}"
    if [[ "$NETWORK_MODE" != "routed" ]]; then systemctl disable enra-dnsmasq.service >/dev/null 2>&1 || true; fi
    systemctl restart enra-devices.service
    if ! configured_interfaces_ready; then
        rm -f "$READY_MARKER"
        systemctl stop enra-hotplug-scan.service enra-dnsmasq.service enra-ap.service enra-network.service 2>/dev/null || true
        warn "ENRA files and systemd units were updated, but networking is waiting for a configured LAN interface."
        warn "Connect or restore the configured Ethernet network interface. The link monitor will start ENRA automatically when it appears."
        systemctl start enra-link-monitor.service
        return 0
    fi
    systemctl restart enra-network.service
    if [[ "$ACCESS_MODE" == "wifi" ]]; then
        systemctl reset-failed enra-ap.service 2>/dev/null || true
        systemctl restart enra-ap.service
        wait_for_ap_mode "$WIFI_IF" ||
            die "ENRA hostapd did not put $WIFI_IF into AP mode. Inspect: journalctl -u enra-ap.service -n 60 --no-pager"
    fi
    if [[ "$NETWORK_MODE" == "routed" ]]; then systemctl restart enra-dnsmasq.service; fi
    mkdir -p /run/enra
    touch "$READY_MARKER"
    systemctl start enra-link-monitor.service
    systemctl restart enra-hotplug-scan.service ||
        warn "Automatic NIC scan failed. Inspect journalctl -u enra-hotplug-scan.service."
    success "ENRA service definitions refreshed and services restarted."
}
update() {
    require_root update
    [[ -x "$UPDATE_SCRIPT" ]] || die "Update helper is missing. Run sudo ./install.sh or sudo ./update.sh from the ENRA repository."
    exec "$UPDATE_SCRIPT"
}
setup_hostname() {
    require_root setup-hostname
    command -v hostnamectl >/dev/null 2>&1 || die "hostnamectl is required to change the system hostname."

    local current target
    current="$(hostnamectl --static 2>/dev/null || hostname)"
    target="${1:-}"
    if [[ -z "$target" ]]; then
        read -r -p "New system hostname [$current]: " target
        target="${target:-$current}"
    fi
    [[ "$target" =~ ^[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?$ ]] ||
        die "Hostname must be 1-63 characters, start and end with a letter or number, and contain only letters, numbers or hyphens."
    [[ "$target" != "$current" ]] || {
        log "Hostname is already $current."
        return 0
    }

    hostnamectl set-hostname "$target" ||
        die "Could not set the system hostname to $target."
    success "System hostname changed from $current to $target."
    warn "This changes the Linux host's system hostname. It does not rename DHCP clients or change network interfaces."
}

setup_interface() (
    require_root setup-interface
    require_systemd
    [[ "$#" -eq 1 ]] || die "Usage: sudo enra setup interface <ethernet-interface>"
    load_config
    [[ "$NETWORK_MODE" == "routed" ]] ||
        die "Adding an ENRA-managed Ethernet segment requires Routed mode."
    local iface="$1" index
    [[ "$iface" =~ ^[[:alnum:]_.:-]{1,15}$ ]] || die "Invalid Linux interface name: $iface"
    ip link show dev "$iface" >/dev/null 2>&1 || die "Interface does not exist: $iface"
    [[ -e "/sys/class/net/$iface/device" ]] || die "$iface is not a hardware-backed Ethernet interface."
    [[ "$(cat "/sys/class/net/$iface/type" 2>/dev/null || echo 0)" == "1" ]] ||
        die "$iface is not an Ethernet interface."
    if iw dev 2>/dev/null | awk '$1 == "Interface" {print $2}' | grep -Fxq "$iface"; then
        die "$iface is a Wi-Fi interface. Use the Wi-Fi setup command instead."
    fi
    for ((index = 0; index < ${#SEGMENT_IFACES[@]}; index++)); do
        if [[ "$iface" == "${SEGMENT_IFACES[$index]}" ]]; then
            printf '%s is already configured as %s (%s).\n' "$iface" "${SEGMENT_NAMES[$index]}" "${SEGMENT_NETWORKS[$index]}"
            return 0
        fi
    done

    log "Adding $iface as a managed routed segment. Existing segments will be retained."
    ENRA_FORCE_HOTPLUG=yes "$SELF_PATH" hotplug-add "$iface"
    load_config
    for ((index = 0; index < ${#SEGMENT_IFACES[@]}; index++)); do
        if [[ "$iface" == "${SEGMENT_IFACES[$index]}" ]]; then
            success "Added $iface as ${SEGMENT_NAMES[$index]}."
            printf 'Gateway: %s/%s\nSubnet: %s\nDHCP: %s-%s\n' \
                "${SEGMENT_GATEWAYS[$index]}" "${SEGMENT_PREFIXES[$index]}" \
                "${SEGMENT_NETWORKS[$index]}" "${SEGMENT_DHCP_STARTS[$index]}" "${SEGMENT_DHCP_ENDS[$index]}"
            return 0
        fi
    done
    die "ENRA did not add $iface. Review the warnings above and run 'sudo enra logs'."
)

setup_segment() {
    local action="${1:-help}"
    shift || true
    case "$action" in
        add) setup_interface "$@" ;;
        remove) remove_segment "$@" ;;
        list)
            require_root setup-segment-list
            load_config
            [[ "$NETWORK_MODE" == "routed" ]] || die "Routed segments are only available in Routed mode."
            local i
            for ((i = 0; i < ${#SEGMENT_IFACES[@]}; i++)); do
                printf '%-16s %-12s %-18s %s\n' \
                    "${SEGMENT_IFACES[$i]}" "${SEGMENT_NAMES[$i]}" \
                    "${SEGMENT_GATEWAYS[$i]}" "${SEGMENT_NETWORKS[$i]}"
            done
            ;;
        *)
            printf 'Usage: sudo enra setup segment <add|remove|list> [interface]\n'
            return 2
            ;;
    esac
}

save_firewall_config() {
    local backup
    backup="$(mktemp "$CONFIG_DIR/.enra-firewall.backup.XXXXXX")"
    cp -a "$CONFIG_FILE" "$backup"
    if ! save_main_config; then
        cp -a "$backup" "$CONFIG_FILE"
        rm -f "$backup"
        die "Could not save ENRA firewall settings. Previous configuration restored."
    fi
    if systemctl is-active --quiet enra-network.service; then
        if ! systemctl restart enra-network.service; then
            warn "Firewall update failed. Restoring the previous policy."
            cp -a "$backup" "$CONFIG_FILE"
            load_config
            systemctl restart enra-network.service ||
                warn "Firewall rollback failed. Inspect 'sudo enra logs' and 'sudo nft list table inet enra'."
            rm -f "$backup"
            die "Firewall update failed. Previous configuration was restored where possible."
        fi
    fi
    rm -f "$backup"
}

setup_firewall() {
    require_root setup-firewall
    require_systemd
    load_config
    [[ "$NETWORK_MODE" == "routed" ]] || die "Segment firewall controls require Routed mode."
    local action="${1:-status}" first="${2:-}" second="${3:-}" pair tmp i found=no
    local iface configured existing
    local -a updated_pairs=()

    case "$action" in
        status)
            printf 'Global inter-segment access: %s\n' "$ALLOW_INTER_SEGMENT_TRAFFIC"
            if [[ "$ALLOW_INTER_SEGMENT_TRAFFIC" == "true" ]]; then
                printf 'All routed segments can communicate with one another.\n'
            elif (( ${#SEGMENT_ALLOW_PAIRS[@]} == 0 )); then
                printf 'No inter-segment communication is allowed.\n'
            else
                printf 'Allowed bidirectional segment pairs:\n'
                for pair in "${SEGMENT_ALLOW_PAIRS[@]}"; do printf '  %s\n' "$pair"; done
            fi
            ;;
        allow|deny)
            [[ "$#" -eq 3 ]] || die "Usage: sudo enra setup firewall $action <interface-a> <interface-b>"
            [[ "$first" =~ ^[[:alnum:]_.:-]{1,15}$ && "$second" =~ ^[[:alnum:]_.:-]{1,15}$ ]] ||
                die "Invalid interface name."
            [[ "$first" != "$second" ]] || die "Choose two different segments."
            for iface in "$first" "$second"; do
                found=no
                for configured in "${SEGMENT_IFACES[@]}"; do
                    [[ "$configured" != "$iface" ]] || found=yes
                done
                [[ "$found" == "yes" ]] || die "$iface is not a configured ENRA segment."
            done
            if [[ "$first" > "$second" ]]; then tmp="$first"; first="$second"; second="$tmp"; fi
            pair="$first|$second"
            if [[ "$action" == "allow" ]]; then
                ALLOW_INTER_SEGMENT_TRAFFIC=false
                found=no
                for existing in "${SEGMENT_ALLOW_PAIRS[@]}"; do
                    [[ "$existing" != "$pair" ]] || found=yes
                done
                [[ "$found" == "yes" ]] || SEGMENT_ALLOW_PAIRS+=("$pair")
                save_firewall_config
                success "Allowed bidirectional traffic between $first and $second."
            else
                [[ "$ALLOW_INTER_SEGMENT_TRAFFIC" != "true" ]] ||
                    die "Global allow-all is active. Run 'sudo enra setup firewall restrict' first."
                for existing in "${SEGMENT_ALLOW_PAIRS[@]}"; do
                    [[ "$existing" == "$pair" ]] || updated_pairs+=("$existing")
                done
                SEGMENT_ALLOW_PAIRS=("${updated_pairs[@]}")
                save_firewall_config
                success "Removed the allow rule between $first and $second."
            fi
            ;;
        allow-all)
            ALLOW_INTER_SEGMENT_TRAFFIC=true
            save_firewall_config
            success "All routed segments can now communicate with each other."
            ;;
        restrict)
            ALLOW_INTER_SEGMENT_TRAFFIC=false
            save_firewall_config
            success "Allow-list mode enabled. Only explicitly allowed segment pairs can communicate."
            ;;
        isolate)
            ALLOW_INTER_SEGMENT_TRAFFIC=false
            SEGMENT_ALLOW_PAIRS=()
            save_firewall_config
            success "All routed segments are isolated from one another."
            ;;
        *)
            printf 'Usage:\n'
            printf '  sudo enra setup firewall status\n'
            printf '  sudo enra setup firewall allow <interface-a> <interface-b>\n'
            printf '  sudo enra setup firewall deny <interface-a> <interface-b>\n'
            printf '  sudo enra setup firewall restrict|allow-all|isolate\n'
            return 2
            ;;
    esac
}

rebind_upstream_access_interface() {
    local old_iface="$1" new_iface="$2" access_rule source iface destination protocol port
    local -a updated_rules=()
    [[ -n "$old_iface" && -n "$new_iface" && "$old_iface" != "$new_iface" ]] || return 0
    for access_rule in "${UPSTREAM_ACCESS_RULES[@]}"; do
        IFS='|' read -r source iface destination protocol port <<< "$access_rule"
        [[ "$iface" != "$old_iface" ]] || iface="$new_iface"
        updated_rules+=("$source|$iface|$destination|$protocol|$port")
    done
    UPSTREAM_ACCESS_RULES=("${updated_rules[@]}")
}

save_access_config() {
    local backup
    backup="$(mktemp "$CONFIG_DIR/.enra-access.backup.XXXXXX")"
    cp -a "$CONFIG_FILE" "$backup"
    if ! save_main_config; then
        cp -a "$backup" "$CONFIG_FILE"
        rm -f "$backup"
        die "Could not save upstream access rules. Previous configuration restored."
    fi
    if systemctl is-active --quiet enra-network.service; then
        if ! systemctl restart enra-network.service; then
            warn "Applying upstream access rules failed. Restoring the previous policy."
            cp -a "$backup" "$CONFIG_FILE"
            load_config
            systemctl restart enra-network.service ||
                warn "Firewall rollback failed. Inspect 'sudo enra logs' and 'sudo nft list table inet enra'."
            rm -f "$backup"
            die "Upstream access update failed. Previous configuration was restored where possible."
        fi
    fi
    rm -f "$backup"
}

setup_access() {
    require_root setup-access
    require_systemd
    load_config
    [[ "$NETWORK_MODE" == "routed" ]] || die "Upstream device access rules require Routed mode."
    local action="${1:-list}" source="" iface="" destination="" protocol="" port="-" access_rule existing route_iface found=no segment_index=-1 i description
    local -a updated_rules=()
    shift || true
    case "$action" in
        list)
            [[ "$#" -eq 0 ]] || die "Usage: sudo enra setup access list"
            printf '%-16s %-14s %-16s %-8s %s\n' "SOURCE IP" "SEGMENT" "DESTINATION" "PROTOCOL" "PORT"
            for access_rule in "${UPSTREAM_ACCESS_RULES[@]}"; do
                IFS='|' read -r source iface destination protocol port <<< "$access_rule"
                printf '%-16s %-14s %-16s %-8s %s\n' "$source" "$iface" "$destination" "$protocol" "${port:--}"
            done
            (( ${#UPSTREAM_ACCESS_RULES[@]} > 0 )) || log "No upstream device access rules configured."
            ;;
        allow|remove|deny)
            source="${1:-}" iface="${2:-}" destination="${3:-}" protocol="${4:-}"
            protocol="${protocol,,}"
            [[ -n "$source" && -n "$iface" && -n "$destination" && -n "$protocol" ]] ||
                die "Usage: sudo enra setup access allow <source-ip> <segment-interface> <destination-ip> <tcp|udp> <port> | icmp"
            case "$protocol" in
                tcp|udp)
                    [[ "$#" -eq 5 ]] || die "TCP/UDP rules require a destination port."
                    port="${5:-}"
                    [[ "$port" =~ ^[0-9]+$ ]] && (( 10#$port >= 1 && 10#$port <= 65535 )) ||
                        die "Destination port must be between 1 and 65535."
                    port="$((10#$port))"
                    ;;
                icmp)
                    [[ "$#" -eq 4 ]] || die "ICMP rules do not take a port."
                    port="-"
                    ;;
                *)
                    die "Protocol must be tcp, udp or icmp."
                    ;;
            esac
            if ! python3 - "$source" <<'PY'
import ipaddress, sys
try:
    address = ipaddress.IPv4Address(sys.argv[1])
    if address.is_multicast or address.is_unspecified or address.is_loopback or address.is_link_local:
        raise ValueError()
except ValueError:
    raise SystemExit(1)
PY
            then
                die "Source must be a usable unicast IPv4 address."
            fi
            [[ "$iface" =~ ^[[:alnum:]_.:-]{1,15}$ ]] || die "Invalid segment interface: $iface"
            for ((i = 0; i < ${#SEGMENT_IFACES[@]}; i++)); do
                if [[ "$iface" == "${SEGMENT_IFACES[$i]}" ]]; then found=yes; segment_index="$i"; fi
            done
            [[ "$found" == "yes" ]] || die "$iface is not a configured ENRA segment."
            if ! python3 - "$destination" "${SEGMENT_NETWORKS[$segment_index]}" "${SEGMENT_GATEWAYS[$segment_index]}" <<'PY'
import ipaddress, sys
try:
    destination = ipaddress.IPv4Address(sys.argv[1])
    network = ipaddress.IPv4Network(sys.argv[2], strict=False)
    gateway = ipaddress.IPv4Address(sys.argv[3])
    if destination not in network or destination in (network.network_address, network.broadcast_address, gateway):
        raise ValueError()
except ValueError:
    raise SystemExit(1)
PY
            then
                die "Destination must be a usable host address inside the selected ENRA segment."
            fi
            route_iface="$(ip -4 route get "$source" 2>/dev/null | awk '{for (i=1;i<=NF;i++) if ($i=="dev") {print $(i+1); exit}}')"
            [[ "$route_iface" == "$UPLINK_IF" ]] ||
                die "$source is not reachable through ENRA's upstream interface ($UPLINK_IF)."
            access_rule="$source|$iface|$destination|$protocol|$port"
            if [[ "$action" == "allow" ]]; then
                for existing in "${UPSTREAM_ACCESS_RULES[@]}"; do
                    [[ "$existing" != "$access_rule" ]] || die "This upstream access rule already exists."
                done
                UPSTREAM_ACCESS_RULES+=("$access_rule")
                save_access_config
                description="$protocol"
                [[ "$port" == "-" ]] || description+="/$port"
                success "Allowed $source to reach $destination on $iface using $description."
            else
                found=no
                for existing in "${UPSTREAM_ACCESS_RULES[@]}"; do
                    if [[ "$existing" == "$access_rule" ]]; then found=yes; else updated_rules+=("$existing"); fi
                done
                [[ "$found" == "yes" ]] || die "No matching upstream access rule exists."
                UPSTREAM_ACCESS_RULES=("${updated_rules[@]}")
                save_access_config
                success "Removed upstream access rule for $source to $destination ($protocol $port)."
            fi
            ;;
        *)
            printf 'Usage:\n'
            printf '  sudo enra setup access list\n'
            printf '  sudo enra setup access allow <source-ip> <segment-interface> <destination-ip> <tcp|udp> <port>\n'
            printf '  sudo enra setup access allow <source-ip> <segment-interface> <destination-ip> icmp\n'
            printf '  sudo enra setup access remove <source-ip> <segment-interface> <destination-ip> <tcp|udp> <port> | icmp\n'
            return 2
            ;;
    esac
}

setup_dhcp() {
    require_root setup-dhcp
    require_systemd
    load_config
    [[ "$NETWORK_MODE" == "routed" ]] || die "DHCP reservations require Routed mode."
    local action="${1:-list}" iface="${2:-}" mac="${3:-}" address="${4:-}" hostname="${5:--}"
    local reservation old_iface old_mac old_ip old_hostname found=no
    local -a updated=()
    case "$action" in
        list)
            printf '%-14s %-18s %-16s %s\n' "SEGMENT" "MAC ADDRESS" "IP ADDRESS" "HOSTNAME"
            for reservation in "${DHCP_RESERVATIONS[@]}"; do
                IFS='|' read -r old_iface old_mac old_ip old_hostname <<< "$reservation"
                printf '%-14s %-18s %-16s %s\n' "$old_iface" "$old_mac" "$old_ip" "${old_hostname:--}"
            done
            (( ${#DHCP_RESERVATIONS[@]} > 0 )) || log "No DHCP reservations configured."
            ;;
        reserve)
            [[ "$#" -ge 4 && "$#" -le 5 ]] || die "Usage: sudo enra setup dhcp reserve <segment-interface> <MAC> <IPv4> [hostname]"
            found=no
            local segment_index=-1 i
            for ((i = 0; i < ${#SEGMENT_IFACES[@]}; i++)); do
                if [[ "$iface" == "${SEGMENT_IFACES[$i]}" ]]; then found=yes; segment_index="$i"; fi
            done
            [[ "$found" == "yes" ]] || die "$iface is not a configured ENRA segment. Run: sudo enra setup segment list"
            mac="${mac,,}"
            [[ "$mac" =~ ^([[:xdigit:]]{2}:){5}[[:xdigit:]]{2}$ ]] || die "Invalid MAC address: $mac"
            python3 -c 'import ipaddress,sys; ipaddress.IPv4Address(sys.argv[1])' "$address" >/dev/null 2>&1 ||
                die "Invalid IPv4 address: $address"
            python3 -c 'import ipaddress,sys; n=ipaddress.ip_network(sys.argv[1], strict=False); a=ipaddress.ip_address(sys.argv[2]); sys.exit(0 if a in n and a != n.network_address and a != n.broadcast_address else 1)' "${SEGMENT_NETWORKS[$segment_index]}" "$address" ||
                die "$address is not a usable address inside ${SEGMENT_NETWORKS[$segment_index]}."
            [[ "$address" != "${SEGMENT_GATEWAYS[$segment_index]}" ]] || die "$address is the segment gateway and cannot be reserved."
            [[ "$hostname" == "-" || "$hostname" =~ ^[A-Za-z0-9]([A-Za-z0-9.-]{0,61}[A-Za-z0-9])?$ ]] ||
                die "Invalid hostname. Use letters, numbers, dots and hyphens."
            for reservation in "${DHCP_RESERVATIONS[@]}"; do
                IFS='|' read -r old_iface old_mac old_ip old_hostname <<< "$reservation"
                [[ "$old_mac" != "$mac" ]] || die "$mac already has a DHCP reservation ($old_ip on $old_iface). Remove it first."
                [[ "$old_ip" != "$address" ]] || die "$address is already reserved for $old_mac."
            done
            local config_backup dns_backup
            config_backup="$(mktemp "$CONFIG_DIR/.enra-dhcp.backup.XXXXXX")"
            dns_backup="$(mktemp "$CONFIG_DIR/.dnsmasq.backup.XXXXXX")"
            cp -a "$CONFIG_FILE" "$config_backup"
            cp -a "$DNSMASQ_FILE" "$dns_backup"
            DHCP_RESERVATIONS+=("$iface|$mac|$address|$hostname")
            if ! save_main_config || ! write_dnsmasq_config || ! dnsmasq --test --conf-file="$DNSMASQ_FILE" >/dev/null 2>&1 || ! systemctl restart enra-dnsmasq.service; then
                cp -a "$config_backup" "$CONFIG_FILE"
                cp -a "$dns_backup" "$DNSMASQ_FILE"
                systemctl restart enra-dnsmasq.service >/dev/null 2>&1 || true
                rm -f "$config_backup" "$dns_backup"
                die "DHCP reservation failed. Previous configuration was restored."
            fi
            rm -f "$config_backup" "$dns_backup"
            success "Reserved $address for $mac on $iface."
            ;;
        remove)
            [[ "$#" -eq 2 ]] || die "Usage: sudo enra setup dhcp remove <MAC>"
            mac="${iface,,}"
            [[ "$mac" =~ ^([[:xdigit:]]{2}:){5}[[:xdigit:]]{2}$ ]] || die "Invalid MAC address: $mac"
            for reservation in "${DHCP_RESERVATIONS[@]}"; do
                IFS='|' read -r old_iface old_mac old_ip old_hostname <<< "$reservation"
                if [[ "$old_mac" == "$mac" ]]; then found=yes; else updated+=("$reservation"); fi
            done
            [[ "$found" == "yes" ]] || die "No DHCP reservation found for $mac."
            local config_backup dns_backup
            config_backup="$(mktemp "$CONFIG_DIR/.enra-dhcp.backup.XXXXXX")"
            dns_backup="$(mktemp "$CONFIG_DIR/.dnsmasq.backup.XXXXXX")"
            cp -a "$CONFIG_FILE" "$config_backup"
            cp -a "$DNSMASQ_FILE" "$dns_backup"
            DHCP_RESERVATIONS=("${updated[@]}")
            if ! save_main_config || ! write_dnsmasq_config || ! dnsmasq --test --conf-file="$DNSMASQ_FILE" >/dev/null 2>&1 || ! systemctl restart enra-dnsmasq.service; then
                cp -a "$config_backup" "$CONFIG_FILE"
                cp -a "$dns_backup" "$DNSMASQ_FILE"
                systemctl restart enra-dnsmasq.service >/dev/null 2>&1 || true
                rm -f "$config_backup" "$dns_backup"
                die "Removing DHCP reservation failed. Previous configuration was restored."
            fi
            rm -f "$config_backup" "$dns_backup"
            success "Removed DHCP reservation for $mac."
            ;;
        *)
            printf 'Usage:\n  sudo enra setup dhcp list\n  sudo enra setup dhcp reserve <segment> <MAC> <IPv4> [hostname]\n  sudo enra setup dhcp remove <MAC>\n'
            return 2
            ;;
    esac
}


setup_wifi() {
    require_root setup-wifi
    require_systemd
    load_config
    [[ "$ACCESS_MODE" == "wifi" ]] || die "Wi-Fi settings are unavailable in wired-only mode. Run 'sudo enra setup' to switch access modes."
    configure_radio
    configure_security
    write_configuration
    systemctl restart enra-ap.service ||
        die "Could not restart the ENRA access point. Inspect 'sudo enra logs'."
    wait_for_ap_mode "$WIFI_IF" ||
        die "hostapd did not return $WIFI_IF to AP mode. Inspect 'sudo enra logs'."
    success "Wi-Fi settings updated. Network segments and their IP ranges were left unchanged."
}

setup_dns() {
    require_root setup-dns
    require_systemd
    load_config
    [[ "$NETWORK_MODE" == "routed" ]] || die "DNS settings for routed clients require Routed mode."
    local server="${1:-}"
    if [[ -z "$server" ]]; then
        read -r -p "Upstream DNS server [$DNS_UPSTREAM]: " server
        server="${server:-$DNS_UPSTREAM}"
    fi
    python3 -c 'import ipaddress,sys; ipaddress.IPv4Address(sys.argv[1])' "$server" >/dev/null 2>&1 ||
        die "Enter a valid IPv4 DNS server address."
    local config_backup dns_backup
    config_backup="$(mktemp "$CONFIG_DIR/.enra-dns.backup.XXXXXX")"
    dns_backup="$(mktemp "$CONFIG_DIR/.dnsmasq.backup.XXXXXX")"
    cp -a "$CONFIG_FILE" "$config_backup"
    cp -a "$DNSMASQ_FILE" "$dns_backup"
    DNS_UPSTREAM="$server"
    if ! save_main_config || ! write_dnsmasq_config || ! systemctl restart enra-dnsmasq.service; then
        cp -a "$config_backup" "$CONFIG_FILE"
        cp -a "$dns_backup" "$DNSMASQ_FILE"
        systemctl restart enra-dnsmasq.service >/dev/null 2>&1 || true
        rm -f "$config_backup" "$dns_backup"
        die "DNS update failed. Previous configuration was restored."
    fi
    rm -f "$config_backup" "$dns_backup"
    success "ENRA upstream DNS changed to $server. Network segments were left unchanged."
}

setup() {
    local action="${1:-full}"
    shift || true
    case "$action" in
        full|wizard) setup_full ;;
        hostname) setup_hostname "$@" ;;
        interface) setup_interface "$@" ;;
        segment) setup_segment "$@" ;;
        firewall) setup_firewall "$@" ;;
        access) setup_access "$@" ;;
        wifi) setup_wifi ;;
        dns) setup_dns "$@" ;;
        dhcp) setup_dhcp "$@" ;;
        *)
            if [[ "$#" -eq 0 ]] && ip link show dev "$action" >/dev/null 2>&1; then
                setup_interface "$action"
            else
                printf 'Unknown setup target: %s\n' "$action" >&2
                printf 'Use: sudo enra setup [full|hostname|interface|segment|firewall|access|wifi|dns|dhcp]\n' >&2
                return 2
            fi
            ;;
    esac
}

usage() {
    cat <<'EOF'
ENRA - espress0's Network Routing Architecture

Usage:
  sudo enra setup                         Run the full interactive setup wizard
  sudo enra setup hostname [name]         Change the Linux host hostname
  sudo enra setup interface <iface>       Add one Ethernet interface as a routed segment
  sudo enra setup <iface>                 Shortcut for adding a routed Ethernet segment
  sudo enra setup segment <add|remove|list> [iface]
  sudo enra setup firewall <action>       Manage inter-segment access rules
  sudo enra setup access <action>         Manage upstream-to-device access rules
  sudo enra setup wifi                    Reconfigure Wi-Fi without changing segments
  sudo enra setup dns [IPv4]              Change the DNS resolver for routed clients
  sudo enra setup dhcp <list|reserve|remove> Manage static DHCP reservations
  sudo enra devices                       Show connected and recently leased devices
  sudo enra devices scan [IPv4-address]   Actively scan ENRA LANs using ARP
  sudo enra doctor                        Run configuration and service diagnostics
  sudo enra help                          Show this help
  sudo enra status      Show configuration and service health
  sudo enra /validate   Check configuration, interfaces, firewall and services
  sudo enra preflight   Check whether required interfaces are available
  sudo enra ap-check    Verify that the Wi-Fi driver can switch into AP mode
  sudo enra reconcile   Reconcile ENRA services with currently connected hardware
  sudo enra /config     Edit the main ENRA configuration
  sudo enra /config show  Print the main ENRA configuration
  sudo enra update      Download and install the latest GitHub version
  sudo enra start       Start ENRA services
  sudo enra stop        Stop ENRA services for the current session
  sudo enra disable     Stop services and disable boot/hotplug startup
  sudo enra enable      Re-enable services and boot/hotplug startup
  sudo enra uninstall   Remove ENRA (asks for confirmation)
  sudo enra remove-segment <iface> Remove an Ethernet segment safely
  sudo enra logs        Show ENRA service logs

Automatic interfaces:
  ENRA monitors adapter hotplug and Ethernet carrier changes automatically.
  WIFI_MAC and UPLINK_MAC identify adapters across interface renames.
  Set AUTO_DISCOVER_WIFI=false to require the originally selected Wi-Fi adapter.
  ENRA brings up detected hardware-backed network interfaces at boot.
  Set AUTO_UP_INTERFACES=false in /etc/enra/enra.conf to disable link bring-up.
  Set AUTO_ADD_INTERFACES=false to disable automatic routed NIC integration.
  Set AUTO_UP_EXCLUDE="ens38 wlan1" to leave selected interfaces untouched.
  Automatic segment integration is routed-mode only and requires an unconfigured
  Ethernet NIC with no existing IP, master or default route.
  ENRA assigns a free /24 subnet, DHCP, NAT and segment isolation.

Network modes:
  bridge              Bridge Wi-Fi clients to an existing LAN/router
  routed              Create isolated IPv4 segments with DHCP and NAT

Security:
  WPA3-Personal       SAE with required PMF
  WPA2-Personal       PSK with AES/CCMP
  Transition          WPA2/WPA3 mixed authentication

Supported package families: Debian/Ubuntu, Fedora/RHEL, Arch and openSUSE.
systemd and a wireless driver with AP-mode support are required.
EOF
}

if [[ "${ENRA_SOURCE_ONLY:-false}" != "true" ]]; then
SELF_PATH="$(readlink -f "$0")"
ACTION="${1:-help}"
case "$ACTION" in
    setup) setup "${@:2}" ;;
    status) status ;;
    devices) devices "${@:2}" ;;
    doctor) validate ;;
    dhcp) setup_dhcp "${@:2}" ;;

    preflight) preflight ;;
    reconcile) reconcile ;;
    monitor-links) monitor_links ;;
    validate|/validate) validate ;;
    config|/config) config "${@:2}" ;;
    update) update ;;
    refresh) refresh ;;
    logs) logs ;;
    start) start ;;
    stop) stop ;;
    disable) disable ;;
    enable) enable ;;
    uninstall) uninstall ;;
    remove-segment) remove_segment "${@:2}" ;;
    devices-up) devices_up ;;
    hotplug-add) hotplug_add "${@:2}" ;;
    hotplug-scan) scan_new_interfaces ;;
    network-up) network_up ;;
    network-down) network_down ;;
    driver-load) driver_load ;;
    ap-check)
        require_root ap-check
        load_config
        check_ap_mode "$WIFI_IF"
        ;;
    help|-h|--help) usage ;;
    *) usage; die "Unknown command: $ACTION" ;;
esac
fi
\n        '
    done

    install -d -m 700 /run/enra
    if [[ ! -f /run/enra/ip_forward.previous ]]; then
        sysctl -n net.ipv4.ip_forward > /run/enra/ip_forward.previous
        chmod 600 /run/enra/ip_forward.previous
    fi
    sysctl -w net.ipv4.ip_forward=1 >/dev/null

    if nft list table inet enra >/dev/null 2>&1; then
        [[ -f /run/enra/nft-table-owned ]] ||
            die "The nftables table inet enra already exists and is not owned by this ENRA instance. Inspect it before continuing."
        nft delete table inet enra
        rm -f /run/enra/nft-table-owned
    fi

    nft -f - <<EOF
table inet enra {
    chain forward {
        type filter hook forward priority filter; policy accept;
        $anti_spoof_rules
        iifname { $segment_if_set } oifname "$UPLINK_IF" meta nfproto ipv4 accept
        $inter_segment_rule
        iifname "$UPLINK_IF" oifname { $segment_if_set } meta nfproto ipv4 ct state { established, related } ct direction reply accept
        iifname { $segment_if_set } drop
        oifname { $segment_if_set } drop
    }
    chain postrouting {
        type nat hook postrouting priority srcnat; policy accept;
        oifname "$UPLINK_IF" ip saddr { $segment_network_set } masquerade
    }
}
EOF
    touch /run/enra/nft-table-owned
    chmod 600 /run/enra/nft-table-owned
}

network_down() {
    require_root network-down
    load_config
    if [[ "$NETWORK_MODE" == "bridge" ]]; then
        if [[ -L "/sys/class/net/$UPLINK_IF/master" ]]; then
            ip link set dev "$UPLINK_IF" nomaster || true
        fi
        if [[ -d "/sys/class/net/$BRIDGE_IF/bridge" ]]; then
            if ip link show dev "$UPLINK_IF" >/dev/null 2>&1; then
                move_global_addresses "$BRIDGE_IF" "$UPLINK_IF" ||
                    warn "Could not restore all bridge IP addresses to $UPLINK_IF while stopping ENRA."
            fi
            ip link set dev "$BRIDGE_IF" down || true
            ip link delete dev "$BRIDGE_IF" type bridge || true
        fi
    else
        if [[ -f /run/enra/nft-table-owned ]]; then
            nft list table inet enra >/dev/null 2>&1 && nft delete table inet enra || true
            rm -f /run/enra/nft-table-owned
        fi
        local iface i
        for ((i = 0; i < ${#SEGMENT_IFACES[@]}; i++)); do
            iface="${SEGMENT_IFACES[$i]}"
            ip address del "${SEGMENT_GATEWAYS[$i]}/${SEGMENT_PREFIXES[$i]}" dev "$iface" 2>/dev/null || true
        done
        if [[ -f /run/enra/ip_forward.previous ]]; then
            local previous_forward
            previous_forward="$(cat /run/enra/ip_forward.previous)"
            if [[ "$previous_forward" == "0" || "$previous_forward" == "1" ]]; then
                sysctl -w "net.ipv4.ip_forward=$previous_forward" >/dev/null || true
            fi
            rm -f /run/enra/ip_forward.previous
        fi
    fi
}

release_previous_bridge_for_routed_mode() {
    [[ "$PREVIOUS_NETWORK_MODE" == "bridge" && "$NETWORK_MODE" == "routed" ]] || return 0

    local previous_iface="$PREVIOUS_BRIDGE_UPLINK_IF"
    local segment_iface address family previous_iface_is_segment=no master

    [[ -n "$previous_iface" ]] || die "The previous bridge uplink is not recorded."
    [[ -d "/sys/class/net/$previous_iface" ]] || die "The previous bridge adapter $previous_iface is missing. Reconnect it before switching to routed mode."

    for segment_iface in "${SEGMENT_IFACES[@]}"; do
        if [[ "$segment_iface" == "$previous_iface" ]]; then
            previous_iface_is_segment=yes
            break
        fi
    done

    log "Releasing the previous bridge before applying routed networking."
    systemctl stop enra-link-monitor.service enra-ap.service enra-dnsmasq.service 2>/dev/null || true
    systemctl stop enra-network.service ||
        die "Could not stop the previous ENRA bridge. Inspect: journalctl -u enra-network.service -n 60 --no-pager"

    # Handle a bridge left behind when its network service was already inactive.
    if [[ -d "/sys/class/net/$BRIDGE_IF/bridge" ]]; then
        if [[ -L "/sys/class/net/$previous_iface/master" ]]; then
            master="$(basename "$(readlink -f "/sys/class/net/$previous_iface/master")")"
            [[ "$master" == "$BRIDGE_IF" ]] ||
                die "$previous_iface is attached to unexpected master $master."
            ip link set dev "$previous_iface" nomaster ||
                die "Could not detach $previous_iface from $BRIDGE_IF."
        fi
        move_global_addresses "$BRIDGE_IF" "$previous_iface" ||
            die "Could not move the previous bridge addresses back to $previous_iface."
        ip link set dev "$BRIDGE_IF" down ||
            die "Could not bring down the previous ENRA bridge."
        ip link delete dev "$BRIDGE_IF" type bridge ||
            die "Could not remove the previous ENRA bridge."
    fi

    if [[ "$previous_iface_is_segment" == "yes" ]]; then
        for address in "${PREVIOUS_BRIDGE_ADDRESSES[@]}"; do
            if [[ "$address" == *:* ]]; then
                family="-6"
            else
                family="-4"
            fi
            ip "$family" address del "$address" dev "$previous_iface" 2>/dev/null || true
        done
        if ip -o address show dev "$previous_iface" scope global 2>/dev/null | grep -q .; then
            die "$previous_iface still has a global IP address. Remove it before using the adapter as a routed segment."
        fi
    fi

    [[ ! -L "/sys/class/net/$previous_iface/master" ]] ||
        die "$previous_iface is still attached to a bridge/master."
    success "Previous bridge released. Routed networking can now use its Ethernet adapter."
}
driver_load() {
    require_root driver-load
    load_config
    if command -v rfkill >/dev/null 2>&1; then
        rfkill unblock wifi >/dev/null 2>&1 || true
    fi
    if [[ -n "$DRIVER_MODULE" ]]; then modprobe "$DRIVER_MODULE"; fi
    local remaining=20
    while (( remaining > 0 )); do
        iw dev | awk '$1 == "Interface" {print $2}' | grep -Fxq "$WIFI_IF" && return 0
        remaining=$((remaining - 1))
        sleep 1
    done
    die "Wireless interface $WIFI_IF did not appear."
}

arp_scan_interface() {
    local iface="$1" network="$2" source_ip="$3" dhcp_start="$4" dhcp_end="$5" target="$6"
    python3 - "$iface" "$network" "$source_ip" "$dhcp_start" "$dhcp_end" "$target" <<'PY'
import ipaddress
import select
import socket
import struct
import sys
import time

iface, network_text, source_text, dhcp_start_text, dhcp_end_text, target_text = sys.argv[1:]
try:
    network = ipaddress.IPv4Network(network_text, strict=False)
    source = ipaddress.IPv4Address(source_text)
    source_mac = bytes.fromhex(open(f"/sys/class/net/{iface}/address", encoding="ascii").read().strip().replace(":", ""))
    if len(source_mac) != 6:
        raise ValueError(f"Invalid MAC address on {iface}")
    if target_text:
        targets = [ipaddress.IPv4Address(target_text)]
    elif network.num_addresses <= 4096:
        targets = list(network.hosts())
    else:
        first = ipaddress.IPv4Address(dhcp_start_text)
        last = ipaddress.IPv4Address(dhcp_end_text)
        if first not in network or last not in network or first > last:
            raise ValueError(f"{network} is too large to scan safely and its DHCP range is invalid")
        print(f"Subnet {network} is large; scanning its configured DHCP pool only.", file=sys.stderr)
        targets = [ipaddress.IPv4Address(value) for value in range(int(first), int(last) + 1)]
except (OSError, ValueError) as error:
    print(f"ARP scan on {iface}: {error}", file=sys.stderr)
    raise SystemExit(1)

targets = [address for address in targets if address != source]
if not targets:
    raise SystemExit(0)

ethernet_broadcast = b"\xff" * 6
zero_mac = b"\x00" * 6
ethertype_arp = b"\x08\x06"
arp_socket = None
try:
    arp_socket = socket.socket(socket.AF_PACKET, socket.SOCK_RAW, socket.htons(0x0806))
    arp_socket.bind((iface, socket.htons(0x0806)))
    for address in targets:
        arp_payload = struct.pack(
            "!HHBBH6s4s6s4s",
            1, 0x0800, 6, 4, 1, source_mac, source.packed, zero_mac, address.packed
        )
        arp_socket.send(ethernet_broadcast + source_mac + ethertype_arp + arp_payload)

    found = {}
    deadline = time.monotonic() + 1.5
    while True:
        remaining = deadline - time.monotonic()
        if remaining <= 0:
            break
        readable, _, _ = select.select([arp_socket], [], [], remaining)
        if not readable:
            break
        packet = arp_socket.recv(2048)
        if len(packet) < 42 or packet[12:14] != ethertype_arp:
            continue
        try:
            hardware, protocol, hardware_len, protocol_len, operation, sender_mac, sender_ip, target_mac, target_ip = struct.unpack(
                "!HHBBH6s4s6s4s", packet[14:42]
            )
        except struct.error:
            continue
        if hardware != 1 or protocol != 0x0800 or hardware_len != 6 or protocol_len != 4 or operation != 2:
            continue
        if target_mac != source_mac or target_ip != source.packed:
            continue
        address = ipaddress.IPv4Address(sender_ip)
        if target_text and str(address) != target_text:
            continue
        if not target_text and address not in network:
            continue
        mac = ":".join(f"{part:02x}" for part in sender_mac)
        found[str(address)] = mac

    for address, mac in sorted(found.items(), key=lambda item: ipaddress.IPv4Address(item[0])):
        print(address, mac, "REACHABLE")
except OSError as error:
    print(f"ARP scan on {iface} failed: {error}", file=sys.stderr)
    raise SystemExit(1)
finally:
    if arp_socket is not None:
        arp_socket.close()
PY
}

devices() {
    [[ -f "$CONFIG_FILE" ]] || die "ENRA is not configured. Run: sudo enra setup"
    load_config
    [[ "$NETWORK_MODE" == "routed" ]] || die "Device inventory is currently available in Routed mode."
    local scan_mode=no scan_target="" now iface ip_addr mac state expiry lease_mac lease_ip lease_host i
    local -A device_macs=() device_hosts=() device_states=() device_ifaces=()
    if [[ "${1:-}" == "scan" ]]; then
        scan_mode=yes
        scan_target="${2:-}"
        [[ "$#" -le 2 ]] || die "Usage: sudo enra devices scan [IPv4-address]"
        if [[ -n "$scan_target" ]]; then
            python3 -c 'import ipaddress,sys; ipaddress.IPv4Address(sys.argv[1])' "$scan_target" >/dev/null 2>&1 ||
                die "Invalid IPv4 scan target: $scan_target"
        fi
        require_root devices-scan
    elif [[ "$#" -gt 0 ]]; then
        die "Usage: sudo enra devices [scan [IPv4-address]]"
    fi
    now="$(date +%s)"
    if [[ -r "$DNSMASQ_LEASE_FILE" ]]; then
        while read -r expiry lease_mac lease_ip lease_host _; do
            [[ -n "${lease_ip:-}" ]] || continue
            [[ "$expiry" == "0" || "$expiry" -gt "$now" ]] || continue
            device_macs["$lease_ip"]="$lease_mac"
            device_hosts["$lease_ip"]="${lease_host:-(unknown)}"
            device_ifaces["$lease_ip"]="$(ip -4 route get "$lease_ip" 2>/dev/null | awk '{for (i=1;i<=NF;i++) if ($i=="dev") {print $(i+1); exit}}')"
            device_ifaces["$lease_ip"]="${device_ifaces[$lease_ip]:-unknown}"
        done < "$DNSMASQ_LEASE_FILE"
    fi
    for ((i = 0; i < ${#SEGMENT_IFACES[@]}; i++)); do
        iface="${SEGMENT_IFACES[$i]}"
        while read -r ip_addr mac state; do
            [[ -n "${ip_addr:-}" && "${mac:-}" == *:* ]] || continue
            device_macs["$ip_addr"]="$mac"
            device_states["$ip_addr"]="${state:-UNKNOWN}"
            device_ifaces["$ip_addr"]="$iface"
        done < <(ip neigh show dev "$iface" 2>/dev/null | awk '{mac=""; for (i=1;i<=NF;i++) if ($i=="lladdr") mac=$(i+1); if (mac!="") print $1,mac,$NF}' || true)

        if [[ "$scan_mode" == "yes" ]]; then
            log "ARP scan on $iface (${SEGMENT_NETWORKS[$i]})."
            while read -r ip_addr mac state; do
                [[ -n "${ip_addr:-}" && "$mac" == *:* ]] || continue
                device_macs["$ip_addr"]="$mac"
                device_states["$ip_addr"]="${state:-REACHABLE}"
                device_ifaces["$ip_addr"]="$iface"
            done < <(arp_scan_interface "$iface" "${SEGMENT_NETWORKS[$i]}" "${SEGMENT_GATEWAYS[$i]}" "${SEGMENT_DHCP_STARTS[$i]}" "${SEGMENT_DHCP_ENDS[$i]}" "$scan_target" || true)
        fi
    done
    printf '%-16s %-18s %-22s %-14s %-16s\n' "IP ADDRESS" "MAC ADDRESS" "HOSTNAME" "SEGMENT" "NEIGHBOUR STATE"
    printf '%-16s %-18s %-22s %-14s %-16s\n' "----------------" "------------------" "----------------------" "--------------" "----------------"
    local -a addresses=()
    for ip_addr in "${!device_macs[@]}"; do addresses+=("$ip_addr"); done
    if (( ${#addresses[@]} == 0 )); then
        if [[ "$scan_mode" == "yes" ]]; then
            log "No devices replied to ARP on the configured ENRA segments."
        else
            log "No DHCP leases or neighbour entries found yet. Run 'sudo enra devices scan' to actively discover connected devices."
        fi
        return 0
    fi
    while IFS= read -r ip_addr; do
        [[ -n "$ip_addr" ]] || continue
        printf '%-16s %-18s %-22.22s %-14s %-16s\n' \
            "$ip_addr" "${device_macs[$ip_addr]:-unknown}" "${device_hosts[$ip_addr]:-(unknown)}" \
            "${device_ifaces[$ip_addr]:-unknown}" "${device_states[$ip_addr]:-LEASED}"
    done < <(printf '%s\n' "${addresses[@]}" | sort -V)
    printf '\n'
    if [[ "$scan_mode" == "yes" ]]; then
        log "ARP scan complete. A reply confirms the device is present on the reported segment."
    else
        log "Lease data is not proof that a device is currently online. Neighbour state is shown when available."
        log "Run 'sudo enra devices scan [IPv4-address]' to actively discover devices, including devices using an old static address."
    fi
}


service_report() {
    local label="$1" unit="$2" active enabled
    active="$(systemctl is-active "$unit" 2>/dev/null || true)"
    enabled="$(systemctl is-enabled "$unit" 2>/dev/null || true)"
    printf '  %-26s %-12s (startup: %s)\n' "$label" "${active:-not-found}" "${enabled:-not-found}"
}


status() {
    local iface operstate carrier i
    local -a status_ifaces=()
    print_banner
    [[ -f "$CONFIG_FILE" ]] || die "ENRA is not configured. Run: sudo enra setup"
    load_config
    printf 'Network mode: %s\nAccess mode: %s\nUpstream: %s\nInter-segment traffic: %s\n' \
        "$NETWORK_MODE" "$ACCESS_MODE" "$UPLINK_IF" "$ALLOW_INTER_SEGMENT_TRAFFIC"

    if [[ "$ACCESS_MODE" == "wifi" ]]; then
        printf 'Wireless interface: %s\nSSID: %s\nBand/channel: %s GHz / %s\nSecurity: %s\n\n' \
            "$WIFI_IF" "$SSID" "$BAND" "$CHANNEL" "$SECURITY"
        status_ifaces=("$WIFI_IF" "$UPLINK_IF")
    else
        printf 'Wireless interface: not used (wired-only mode)\n\n'
        status_ifaces=("$UPLINK_IF" "${SEGMENT_IFACES[@]}")
    fi

    if [[ "$NETWORK_MODE" == "routed" ]]; then
        printf 'Routed network segments:\n'
        for ((i = 0; i < ${#SEGMENT_IFACES[@]}; i++)); do
            printf '  %-16s %-12s gateway %-18s subnet %s\n' \
                "${SEGMENT_NAMES[$i]}" "${SEGMENT_IFACES[$i]}" \
                "${SEGMENT_GATEWAYS[$i]}" "${SEGMENT_NETWORKS[$i]}"
            printf '    DHCP: %s - %s\n' "${SEGMENT_DHCP_STARTS[$i]}" "${SEGMENT_DHCP_ENDS[$i]}"
        done
        printf 'Upstream DNS: %s\n\n' "$DNS_UPSTREAM"
    fi

    printf 'ENRA-managed services (active state and boot setting):\n'
    service_report "Device bring-up" enra-devices.service
    service_report "Link monitor" enra-link-monitor.service
    service_report "NIC integration scan" enra-hotplug-scan.service
    service_report "Network" enra-network.service
    if [[ "$ACCESS_MODE" == "wifi" ]]; then service_report "Access point (hostapd)" enra-ap.service; fi
    if [[ "$NETWORK_MODE" == "routed" ]]; then service_report "DHCP/DNS (dnsmasq)" enra-dnsmasq.service; fi

    printf '\nConfigured interface availability:\n'
    for iface in "${status_ifaces[@]}"; do
        [[ -n "$iface" ]] || continue
        if ! ip link show dev "$iface" >/dev/null 2>&1; then
            printf '  [MISSING] %s\n' "$iface"
            continue
        fi
        operstate="$(cat "/sys/class/net/$iface/operstate" 2>/dev/null || printf 'unknown')"
        carrier="$(cat "/sys/class/net/$iface/carrier" 2>/dev/null || printf 'unknown')"
        if [[ "$ACCESS_MODE" == "wifi" && "$iface" == "$WIFI_IF" ]]; then
            printf '  [PRESENT] %s (wireless, state: %s)\n' "$iface" "$operstate"
        elif [[ "$carrier" == "1" ]]; then
            printf '  [PRESENT] %s (Ethernet carrier: connected, state: %s)\n' "$iface" "$operstate"
        elif [[ "$carrier" == "0" ]]; then
            printf '  [PRESENT] %s (Ethernet carrier: disconnected; cable unplugged)\n' "$iface"
        else
            printf '  [PRESENT] %s (Ethernet carrier: %s, state: %s)\n' "$iface" "$carrier" "$operstate"
        fi
    done
    printf '\nNetwork addresses:\n'; ip -br addr || true
    if [[ "$ACCESS_MODE" == "wifi" ]]; then printf '\nWireless interface state:\n'; iw dev || true; fi
    printf '\nENRA logs:\n'; journalctl -u enra-link-monitor.service -u enra-network.service -u enra-ap.service -u enra-dnsmasq.service -n 30 --no-pager || true

    if [[ "$ACCESS_MODE" == "wifi" ]]; then
        printf '\nNote: ENRA uses its own enra-ap.service and (in routed mode) enra-dnsmasq.service.\n'
    else
        printf '\nNote: Wired-only mode does not use hostapd or a wireless adapter.\n'
    fi
    printf 'ENRA uses its own enra-dnsmasq.service; the distribution dnsmasq.service is not used.\n'
}
validate_check() {
    case "$1" in
        pass) printf '  [PASS] %s\n' "$2" ;;
        warn) printf '  [WARN] %s\n' "$2" ;;
        fail) printf '  [FAIL] %s\n' "$2"; VALIDATE_FAILURES=$((VALIDATE_FAILURES + 1)) ;;
    esac
}

validate_service() {
    local label="$1" unit="$2" active enabled
    if [[ "${ENRA_RUNTIME_READY:-yes}" != "yes" && "$unit" != "enra-devices.service" && "$unit" != "enra-link-monitor.service" ]]; then
        validate_check warn "$label service state is not evaluated until required interfaces return."
        return
    fi
    if ! systemctl cat "$unit" >/dev/null 2>&1; then
        validate_check fail "$label unit is missing: $unit"
        return
    fi
    active="$(systemctl is-active "$unit" 2>/dev/null || true)"
    enabled="$(systemctl is-enabled "$unit" 2>/dev/null || true)"
    if [[ "$active" == "active" ]]; then
        validate_check pass "$label service is active."
    else
        validate_check fail "$label service is ${active:-unknown}. Inspect: journalctl -u $unit -n 60 --no-pager"
    fi
    case "$enabled" in
        enabled|enabled-runtime) validate_check pass "$label service is enabled at boot." ;;
        *) validate_check fail "$label service is not enabled at boot (state: ${enabled:-unknown})." ;;
    esac
}


validate() {
    require_root validate
    require_systemd
    VALIDATE_FAILURES=0
    print_banner
    printf 'ENRA configuration validation\n\n'

    if [[ ! -r "$CONFIG_FILE" ]]; then
        validate_check fail "Configuration file is missing or unreadable: $CONFIG_FILE"
        printf '\nValidation result: FAIL - %s issue(s).\n' "$VALIDATE_FAILURES"
        return 1
    fi

    load_config
    local item i
    local -a required_items=(NETWORK_MODE ACCESS_MODE UPLINK_IF)
    local -a required_commands=(ip systemctl)
    if [[ "$ACCESS_MODE" == "wifi" ]]; then
        required_items+=(WIFI_IF SSID SSID_HEX COUNTRY_CODE BAND CHANNEL SECURITY)
        required_commands+=(iw hostapd)
    fi
    for item in "${required_items[@]}"; do
        [[ -n "${!item:-}" ]] &&
            validate_check pass "Configuration value $item is present." ||
            validate_check fail "Configuration value $item is missing."
    done

    case "$NETWORK_MODE" in
        bridge|routed) validate_check pass "Network mode is $NETWORK_MODE." ;;
        *) validate_check fail "Invalid network mode: ${NETWORK_MODE:-unset}." ;;
    esac

    if [[ "$ALLOW_INTER_SEGMENT_TRAFFIC" == "true" ]]; then
        validate_check pass "Inter-segment traffic is enabled."
    else
        validate_check pass "Inter-segment traffic is disabled (segments remain isolated)."
    fi

    for item in "${required_commands[@]}"; do
        command -v "$item" >/dev/null 2>&1 &&
            validate_check pass "Required command found: $item." ||
            validate_check fail "Required command is missing: $item."
    done

    if [[ "$ACCESS_MODE" == "wifi" ]]; then
        if [[ -n "$WIFI_IF" ]] && ip link show dev "$WIFI_IF" >/dev/null 2>&1; then
            validate_check pass "Wireless interface exists: $WIFI_IF."
            supports_ap_mode "$WIFI_IF" &&
                validate_check pass "$WIFI_IF advertises AP mode." ||
                validate_check fail "$WIFI_IF does not advertise AP mode."
            if iw dev "$WIFI_IF" info 2>/dev/null | grep -qE '^[[:space:]]*type AP$'; then
                validate_check pass "$WIFI_IF is operating in AP mode."
            else
                validate_check warn "$WIFI_IF is not currently in AP mode. Check enra-ap.service."
            fi
        else
            validate_check fail "Wireless interface is missing: ${WIFI_IF:-unset}."
        fi
    else
        validate_check pass "Wired-only access selected; no Wi-Fi adapter is required."
    fi

    if [[ -n "$UPLINK_IF" ]] && ip link show dev "$UPLINK_IF" >/dev/null 2>&1; then
        validate_check pass "Upstream interface exists: $UPLINK_IF."
        if [[ -r "/sys/class/net/$UPLINK_IF/carrier" && "$(cat "/sys/class/net/$UPLINK_IF/carrier" 2>/dev/null || echo 0)" != "1" ]]; then
            validate_check warn "Upstream Ethernet cable is disconnected; local ENRA services can remain active."
        fi
    elif [[ "$NETWORK_MODE" == "routed" ]]; then
        validate_check warn "Upstream interface is currently absent: ${UPLINK_IF:-unset}. Routed clients will have no upstream access until it returns."
    else
        validate_check warn "Bridge uplink interface is missing: ${UPLINK_IF:-unset}. The Wi-Fi access point remains available without wired backhaul."
    fi

    if [[ "$ACCESS_MODE" == "wifi" ]]; then
        [[ -s "$HOSTAPD_FILE" ]] &&
            validate_check pass "ENRA hostapd configuration exists." ||
            validate_check fail "ENRA hostapd configuration is missing or empty: $HOSTAPD_FILE"
    fi

    ENRA_RUNTIME_READY=yes
    configured_interfaces_ready || ENRA_RUNTIME_READY=no

    if [[ "$NETWORK_MODE" == "routed" ]]; then
        local segment_count="${#SEGMENT_IFACES[@]}"
        (( segment_count > 0 )) &&
            validate_check pass "Configured routed segments: $segment_count." ||
            validate_check fail "No routed network segments are configured."

        local segment_arrays_valid=yes array_length
        for array_length in \
            "${#SEGMENT_MACS[@]}" \
            "${#SEGMENT_NAMES[@]}" \
            "${#SEGMENT_GATEWAYS[@]}" \
            "${#SEGMENT_PREFIXES[@]}" \
            "${#SEGMENT_NETWORKS[@]}" \
            "${#SEGMENT_DHCP_STARTS[@]}" \
            "${#SEGMENT_DHCP_ENDS[@]}"; do
            if (( segment_count != array_length )); then
                validate_check fail "Routed segment configuration arrays have different lengths."
                segment_arrays_valid=no
                break
            fi
        done

        if [[ "$segment_arrays_valid" == "yes" ]]; then
        for ((i = 0; i < segment_count; i++)); do
            if ip link show dev "${SEGMENT_IFACES[$i]}" >/dev/null 2>&1; then
                validate_check pass "Segment ${SEGMENT_NAMES[$i]} interface exists: ${SEGMENT_IFACES[$i]}."
                if [[ "$ENRA_RUNTIME_READY" != "yes" ]]; then
                    validate_check warn "Segment ${SEGMENT_NAMES[$i]} gateway assignment is not evaluated until required interfaces return."
                elif ip -4 -o address show dev "${SEGMENT_IFACES[$i]}" 2>/dev/null |
                    awk '{print $4}' | grep -Fxq "${SEGMENT_GATEWAYS[$i]}/${SEGMENT_PREFIXES[$i]}"; then
                    validate_check pass "Segment ${SEGMENT_NAMES[$i]} gateway ${SEGMENT_GATEWAYS[$i]}/${SEGMENT_PREFIXES[$i]} is assigned."
                else
                    validate_check fail "Segment ${SEGMENT_NAMES[$i]} gateway is not assigned to ${SEGMENT_IFACES[$i]}."
                fi
            elif [[ "${SEGMENT_IFACES[$i]}" == "$WIFI_IF" ]]; then
                validate_check warn "Wi-Fi segment interface check is covered by the missing wireless-interface check above."
            else
                validate_check warn "Ethernet segment ${SEGMENT_NAMES[$i]} is temporarily absent; its saved subnet is reserved until the NIC returns."
            fi
            [[ -n "${SEGMENT_NETWORKS[$i]}" && -n "${SEGMENT_DHCP_STARTS[$i]}" && -n "${SEGMENT_DHCP_ENDS[$i]}" ]] &&
                validate_check pass "Segment ${SEGMENT_NAMES[$i]} has a network and DHCP range." ||
                validate_check fail "Segment ${SEGMENT_NAMES[$i]} has incomplete network settings."
        done
        fi

        if command -v dnsmasq >/dev/null 2>&1; then
            validate_check pass "dnsmasq executable is installed."
            if [[ -s "$DNSMASQ_FILE" ]] && dnsmasq --test --conf-file="$DNSMASQ_FILE" >/dev/null 2>&1; then
                validate_check pass "ENRA dnsmasq configuration passes its syntax check."
            else
                validate_check fail "ENRA dnsmasq configuration is missing or invalid: $DNSMASQ_FILE"
            fi
        else
            validate_check fail "dnsmasq executable is missing (Debian package: dnsmasq-base)."
        fi

        if [[ "$ENRA_RUNTIME_READY" == "yes" ]]; then
            [[ "$(sysctl -n net.ipv4.ip_forward 2>/dev/null || echo 0)" == "1" ]] &&
                validate_check pass "IPv4 forwarding is enabled." ||
                validate_check fail "IPv4 forwarding is disabled."

            nft list table inet enra >/dev/null 2>&1 &&
                validate_check pass "ENRA nftables table is loaded." ||
                validate_check fail "ENRA nftables table is missing. Check enra-network.service."
        else
            validate_check warn "Forwarding and firewall checks skipped because a required interface is missing."
        fi

        local firewall_rules expected_spoof_rule
        if [[ "$ENRA_RUNTIME_READY" != "yes" ]]; then
            :
        elif firewall_rules="$(nft list chain inet enra forward 2>/dev/null)"; then
            for ((i = 0; i < segment_count; i++)); do
                [[ -d "/sys/class/net/${SEGMENT_IFACES[$i]}" ]] || continue
                expected_spoof_rule="iifname \"${SEGMENT_IFACES[$i]}\" ip saddr != ${SEGMENT_NETWORKS[$i]} drop"
                if grep -Fq -- "$expected_spoof_rule" <<< "$firewall_rules"; then
                    validate_check pass "IPv4 source validation is active on ${SEGMENT_IFACES[$i]}."
                else
                    validate_check fail "IPv4 source validation is missing on ${SEGMENT_IFACES[$i]}."
                fi
            done
        else
            validate_check fail "ENRA nftables forward chain is missing or unreadable."
        fi

        if [[ -n "$UPLINK_IF" ]] && ip route show default dev "$UPLINK_IF" 2>/dev/null | grep -q .; then
            validate_check pass "Default route uses upstream interface $UPLINK_IF."
        else
            validate_check warn "No default route currently uses $UPLINK_IF; routed clients may not have internet access."
        fi
    elif [[ "$NETWORK_MODE" == "bridge" ]]; then
        if [[ "$ENRA_RUNTIME_READY" != "yes" ]]; then
            validate_check warn "Bridge state is not evaluated until the Wi-Fi adapter returns."
        elif ip link show dev "$BRIDGE_IF" >/dev/null 2>&1; then
            validate_check pass "ENRA bridge exists: $BRIDGE_IF."
        else
            validate_check fail "ENRA bridge is missing: $BRIDGE_IF."
        fi
    fi

    printf '\nENRA-managed services:\n'
    validate_service "Device bring-up" enra-devices.service
    validate_service "Link monitor" enra-link-monitor.service
    validate_service "NIC integration scan" enra-hotplug-scan.service
    validate_service "Network" enra-network.service
    if [[ "$ACCESS_MODE" == "wifi" ]]; then validate_service "Access point" enra-ap.service; fi
    if [[ "$NETWORK_MODE" == "routed" ]]; then
        validate_service "DHCP/DNS" enra-dnsmasq.service
    fi

    printf '\nValidation result: '
    if (( VALIDATE_FAILURES == 0 )); then
        printf 'PASS - no blocking issues found.\n'
        return 0
    fi
    printf 'FAIL - %s issue(s) need attention.\n' "$VALIDATE_FAILURES"
    printf 'Run "enra logs" for ENRA service logs.\n'
    return 1
}
logs() { journalctl -u enra-link-monitor.service -u enra-devices.service -u enra-hotplug-scan.service -u enra-network.service -u enra-ap.service -u enra-dnsmasq.service -n 120 --no-pager; }
start() {
    require_root start
    require_systemd
    load_config
    install_services
    systemctl daemon-reload
    if [[ "$ACCESS_MODE" == "wifi" ]]; then systemctl reset-failed enra-ap.service 2>/dev/null || true; fi
    udevadm control --reload-rules 2>/dev/null || true
    systemctl start enra-devices.service
    systemctl start enra-link-monitor.service
    reconcile
}
stop() {
    require_root stop
    systemctl stop enra-link-monitor.service 'enra-hotplug@*.service' enra-hotplug-scan.service enra-dnsmasq.service enra-ap.service enra-network.service 2>/dev/null || true
    rm -f /run/enra/wifi-ready /run/enra/network-ready
}

remove_segment() {
    require_root remove-segment
    require_systemd
    [[ "$#" -eq 1 ]] || die "Usage: sudo enra remove-segment <ethernet-interface>"
    load_config
    [[ "$NETWORK_MODE" == "routed" ]] || die "Segment removal is only available in routed mode."
    systemctl is-active --quiet enra-network.service ||
        die "ENRA networking is stopped. Start ENRA before removing a segment."

    local iface="$1" index=-1 i excluded found=no answer pair pair_from pair_to
    local config_backup dnsmasq_backup expected_address
    local -a excluded_ifaces=() remaining_pairs=() remaining_reservations=()
    for ((i = 0; i < ${#SEGMENT_IFACES[@]}; i++)); do
        if [[ "${SEGMENT_IFACES[$i]}" == "$iface" ]]; then
            index="$i"
            break
        fi
    done
    local first_removable=1
    [[ "$ACCESS_MODE" != "wired" ]] || first_removable=0
    (( index >= first_removable )) ||
        die "$iface is not a removable segment in the current access mode."
    (( ${#SEGMENT_IFACES[@]} > 1 )) || die "At least one routed LAN segment must remain configured."

    read -r -p "Remove routed segment $iface and exclude it from automatic discovery? [y/N] " answer
    [[ "${answer:-}" =~ ^[Yy]$ ]] || {
        log "Segment removal cancelled."
        return 0
    }

    mkdir -p "$CONFIG_DIR"
    config_backup="$(mktemp "$CONFIG_DIR/.enra.conf.backup.XXXXXX")"
    dnsmasq_backup="$(mktemp "$CONFIG_DIR/.dnsmasq.conf.backup.XXXXXX")"
    cp -a "$CONFIG_FILE" "$config_backup"
    cp -a "$DNSMASQ_FILE" "$dnsmasq_backup"
    expected_address="${SEGMENT_GATEWAYS[$index]}/${SEGMENT_PREFIXES[$index]}"

    SEGMENT_IFACES=("${SEGMENT_IFACES[@]:0:index}" "${SEGMENT_IFACES[@]:$((index + 1))}")
    SEGMENT_MACS=("${SEGMENT_MACS[@]:0:index}" "${SEGMENT_MACS[@]:$((index + 1))}")
    SEGMENT_NAMES=("${SEGMENT_NAMES[@]:0:index}" "${SEGMENT_NAMES[@]:$((index + 1))}")
    SEGMENT_GATEWAYS=("${SEGMENT_GATEWAYS[@]:0:index}" "${SEGMENT_GATEWAYS[@]:$((index + 1))}")
    SEGMENT_PREFIXES=("${SEGMENT_PREFIXES[@]:0:index}" "${SEGMENT_PREFIXES[@]:$((index + 1))}")
    SEGMENT_NETWORKS=("${SEGMENT_NETWORKS[@]:0:index}" "${SEGMENT_NETWORKS[@]:$((index + 1))}")
    SEGMENT_DHCP_STARTS=("${SEGMENT_DHCP_STARTS[@]:0:index}" "${SEGMENT_DHCP_STARTS[@]:$((index + 1))}")
    SEGMENT_DHCP_ENDS=("${SEGMENT_DHCP_ENDS[@]:0:index}" "${SEGMENT_DHCP_ENDS[@]:$((index + 1))}")

    for pair in "${SEGMENT_ALLOW_PAIRS[@]}"; do
        IFS='|' read -r pair_from pair_to <<< "$pair"
        if [[ "$pair_from" != "$iface" && "$pair_to" != "$iface" ]]; then
            remaining_pairs+=("$pair")
        fi
    done
    SEGMENT_ALLOW_PAIRS=("${remaining_pairs[@]}")

    local reservation reservation_iface
    for reservation in "${DHCP_RESERVATIONS[@]}"; do
        IFS='|' read -r reservation_iface _ <<< "$reservation"
        [[ "$reservation_iface" != "$iface" ]] && remaining_reservations+=("$reservation")
    done
    DHCP_RESERVATIONS=("${remaining_reservations[@]}")

    SEGMENT_NAMES=()
    if [[ "$ACCESS_MODE" == "wifi" ]]; then
        SEGMENT_NAMES=("Wi-Fi")
        for ((i = 1; i < ${#SEGMENT_IFACES[@]}; i++)); do SEGMENT_NAMES+=("Ethernet $i"); done
    else
        for ((i = 0; i < ${#SEGMENT_IFACES[@]}; i++)); do SEGMENT_NAMES+=("Ethernet $((i + 1))"); done
    fi

    read -r -a excluded_ifaces <<< "${AUTO_UP_EXCLUDE//,/ }"
    for excluded in "${excluded_ifaces[@]}"; do
        [[ "$excluded" != "$iface" ]] || found=yes
    done
    if [[ "$found" == "no" ]]; then
        excluded_ifaces+=("$iface")
    fi
    AUTO_UP_EXCLUDE="${excluded_ifaces[*]}"

    if ! save_main_config || ! write_dnsmasq_config; then
        cp -a "$config_backup" "$CONFIG_FILE"
        cp -a "$dnsmasq_backup" "$DNSMASQ_FILE"
        rm -f "$config_backup" "$dnsmasq_backup"
        die "Could not save the segment removal. Previous configuration restored."
    fi

    if [[ -d "/sys/class/net/$iface" ]] &&
       ip -4 -o address show dev "$iface" 2>/dev/null |
           awk '{print $4}' | grep -Fxq "$expected_address"; then
        if ! ip address del "$expected_address" dev "$iface"; then
            cp -a "$config_backup" "$CONFIG_FILE"
            cp -a "$dnsmasq_backup" "$DNSMASQ_FILE"
            rm -f "$config_backup" "$dnsmasq_backup"
            die "Could not remove ENRA address $expected_address from $iface. Previous configuration restored."
        fi
    fi

    rm -f "/etc/systemd/network/00-enra-$iface.network"
    configure_network_manager
    configure_networkd_unmanaged
    if command -v nmcli >/dev/null 2>&1; then
        nmcli device set "$iface" managed yes >/dev/null 2>&1 || true
    fi
    if systemctl is-active --quiet systemd-networkd.service 2>/dev/null; then
        networkctl reload >/dev/null 2>&1 || true
        networkctl reconfigure "$iface" >/dev/null 2>&1 || true
    fi

    if ! systemctl restart enra-network.service ||
       ! systemctl restart enra-dnsmasq.service; then
        warn "Applying segment removal failed. Restoring the previous ENRA configuration."
        cp -a "$config_backup" "$CONFIG_FILE"
        cp -a "$dnsmasq_backup" "$DNSMASQ_FILE"
        load_config
        configure_network_manager
        configure_networkd_unmanaged
        systemctl restart enra-network.service || warn "Network rollback failed; inspect ENRA logs."
        systemctl restart enra-dnsmasq.service || warn "DHCP/DNS rollback failed; inspect ENRA logs."
        rm -f "$config_backup" "$dnsmasq_backup"
        die "Segment removal failed. The previous ENRA configuration was restored."
    fi

    rm -f "$config_backup" "$dnsmasq_backup"
    success "Removed Ethernet segment $iface."
    log "$iface was added to AUTO_UP_EXCLUDE to prevent automatic re-addition."
}
disable_services() {
    local -a units=()
    local unit
    for unit in enra-link-monitor.service enra-hotplug-scan.service enra-dnsmasq.service enra-ap.service enra-network.service enra-devices.service; do
        if systemctl cat "$unit" >/dev/null 2>&1; then
            units+=("$unit")
        fi
    done
    rm -f /etc/udev/rules.d/90-enra-hotplug.rules
    udevadm control --reload-rules 2>/dev/null || true
    systemctl stop 'enra-hotplug@*.service' "${units[@]}" 2>/dev/null || true
    rm -f /run/enra/wifi-ready /run/enra/network-ready
    if (("${#units[@]}" > 0)); then
        systemctl disable "${units[@]}" >/dev/null || true
    fi
}

disable() {
    require_root disable
    require_systemd
    disable_services
    success "ENRA services disabled and stopped."
    warn "Configuration and installed files were retained. Run 'sudo enra enable' to restore startup and hotplug handling."
}
enable() {
    require_root enable
    refresh
}
uninstall() {
    require_root uninstall
    require_systemd
    local answer path iface
    local -a networkd_ifaces=()
    for path in /etc/systemd/network/00-enra-*.network; do
        [[ -f "$path" ]] || continue
        iface="${path##*/00-enra-}"
        iface="${iface%.network}"
        networkd_ifaces+=("$iface")
    done
    read -r -p "Remove ENRA services, configuration, and installed commands? [y/N] " answer
    [[ "$answer" =~ ^[Yy]$ ]] || {
        log "Uninstall cancelled."
        return 0
    }

    disable_services
    rm -f /etc/systemd/system/enra-devices.service \
        /etc/systemd/system/enra-hotplug@.service \
        /etc/systemd/system/enra-hotplug-scan.service \
        /etc/systemd/system/enra-network.service \
        /etc/systemd/system/enra-ap.service \
        /etc/systemd/system/enra-dnsmasq.service \
        /etc/systemd/system/enra-link-monitor.service
    rm -f /etc/NetworkManager/conf.d/90-enra-unmanaged.conf
    rm -f /etc/systemd/network/00-enra-*.network
    rm -rf "$CONFIG_DIR" /run/enra
    rm -f /run/enra-dnsmasq.pid /run/lock/enra-hotplug.lock
    rm -f "$INSTALLED_SCRIPT" "$UPDATE_SCRIPT"

    if command -v nmcli >/dev/null 2>&1; then
        nmcli general reload >/dev/null 2>&1 || true
    fi
    if systemctl is-active --quiet systemd-networkd.service 2>/dev/null; then
        networkctl reload >/dev/null 2>&1 || true
        for iface in "${networkd_ifaces[@]}"; do
            networkctl reconfigure "$iface" >/dev/null 2>&1 || true
        done
    fi
    systemctl daemon-reload
    udevadm control --reload-rules 2>/dev/null || true
    success "ENRA services, configuration and installed commands were removed."
    warn "Any separately installed Wi-Fi DKMS driver was left intact."
}
config() {
    require_root config
    [[ -r "$CONFIG_FILE" ]] || die "ENRA is not configured. Run: sudo enra setup"

    local action="${1:-edit}" editor backup
    case "$action" in
        show)
            cat "$CONFIG_FILE"
            ;;
        path)
            printf '%s\n' "$CONFIG_FILE"
            ;;
        edit)
            backup="$CONFIG_FILE.$(date +%Y%m%d%H%M%S).bak"
            cp -a "$CONFIG_FILE" "$backup"

            if [[ -n "${VISUAL:-${EDITOR:-}}" ]]; then
                read -r -a editor <<< "${VISUAL:-${EDITOR:-}}"
                command -v "${editor[0]}" >/dev/null 2>&1 || die "Configured editor was not found: ${editor[0]}"
                "${editor[@]}" "$CONFIG_FILE"
            elif command -v nano >/dev/null 2>&1; then
                nano "$CONFIG_FILE"
            elif command -v vi >/dev/null 2>&1; then
                vi "$CONFIG_FILE"
            else
                die "No terminal editor found. Set EDITOR or install nano/vi."
            fi

            if ! bash -n "$CONFIG_FILE"; then
                cp -a "$backup" "$CONFIG_FILE"
                die "Invalid shell syntax. The previous configuration was restored from $backup."
            fi
            chmod 600 "$CONFIG_FILE"
            success "Configuration saved. Backup: $backup"
            warn "Generated hostapd/DNS settings are separate files. Rerun 'sudo enra setup' to rebuild the network configuration."
            ;;
        *)
            die "Usage: sudo enra /config [edit|show|path]"
            ;;
    esac
}
refresh() {
    require_root refresh
    require_systemd
    load_config
    if [[ "$ACCESS_MODE" == "wifi" ]]; then
        command -v hostapd >/dev/null 2>&1 || die "hostapd is missing. Run sudo enra setup."
    fi
    if [[ "$NETWORK_MODE" == "routed" ]]; then
        command -v dnsmasq >/dev/null 2>&1 || die "dnsmasq is missing. Run sudo enra setup."
    fi

    install_services
    systemctl unmask enra-devices.service enra-network.service enra-hotplug-scan.service enra-link-monitor.service
    if [[ "$ACCESS_MODE" == "wifi" ]]; then
        systemctl unmask enra-ap.service
    else
        systemctl disable --now enra-ap.service >/dev/null 2>&1 || true
    fi
    if [[ "$NETWORK_MODE" == "routed" ]]; then systemctl unmask enra-dnsmasq.service; fi
    systemctl daemon-reload
    local -a enable_units=(enra-devices.service enra-network.service enra-hotplug-scan.service enra-link-monitor.service)
    if [[ "$ACCESS_MODE" == "wifi" ]]; then enable_units+=(enra-ap.service); fi
    if [[ "$NETWORK_MODE" == "routed" ]]; then enable_units+=(enra-dnsmasq.service); fi
    systemctl enable "${enable_units[@]}"
    if [[ "$NETWORK_MODE" != "routed" ]]; then systemctl disable enra-dnsmasq.service >/dev/null 2>&1 || true; fi
    systemctl restart enra-devices.service
    if ! configured_interfaces_ready; then
        rm -f "$READY_MARKER"
        systemctl stop enra-hotplug-scan.service enra-dnsmasq.service enra-ap.service enra-network.service 2>/dev/null || true
        warn "ENRA files and systemd units were updated, but networking is waiting for a configured LAN interface."
        warn "Connect or restore the configured Ethernet network interface. The link monitor will start ENRA automatically when it appears."
        systemctl start enra-link-monitor.service
        return 0
    fi
    systemctl restart enra-network.service
    if [[ "$ACCESS_MODE" == "wifi" ]]; then
        systemctl reset-failed enra-ap.service 2>/dev/null || true
        systemctl restart enra-ap.service
        wait_for_ap_mode "$WIFI_IF" ||
            die "ENRA hostapd did not put $WIFI_IF into AP mode. Inspect: journalctl -u enra-ap.service -n 60 --no-pager"
    fi
    if [[ "$NETWORK_MODE" == "routed" ]]; then systemctl restart enra-dnsmasq.service; fi
    mkdir -p /run/enra
    touch "$READY_MARKER"
    systemctl start enra-link-monitor.service
    systemctl restart enra-hotplug-scan.service ||
        warn "Automatic NIC scan failed. Inspect journalctl -u enra-hotplug-scan.service."
    success "ENRA service definitions refreshed and services restarted."
}
update() {
    require_root update
    [[ -x "$UPDATE_SCRIPT" ]] || die "Update helper is missing. Run sudo ./install.sh or sudo ./update.sh from the ENRA repository."
    exec "$UPDATE_SCRIPT"
}
setup_hostname() {
    require_root setup-hostname
    command -v hostnamectl >/dev/null 2>&1 || die "hostnamectl is required to change the system hostname."

    local current target
    current="$(hostnamectl --static 2>/dev/null || hostname)"
    target="${1:-}"
    if [[ -z "$target" ]]; then
        read -r -p "New system hostname [$current]: " target
        target="${target:-$current}"
    fi
    [[ "$target" =~ ^[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?$ ]] ||
        die "Hostname must be 1-63 characters, start and end with a letter or number, and contain only letters, numbers or hyphens."
    [[ "$target" != "$current" ]] || {
        log "Hostname is already $current."
        return 0
    }

    hostnamectl set-hostname "$target" ||
        die "Could not set the system hostname to $target."
    success "System hostname changed from $current to $target."
    warn "This changes the Linux host's system hostname. It does not rename DHCP clients or change network interfaces."
}

setup_interface() (
    require_root setup-interface
    require_systemd
    [[ "$#" -eq 1 ]] || die "Usage: sudo enra setup interface <ethernet-interface>"
    load_config
    [[ "$NETWORK_MODE" == "routed" ]] ||
        die "Adding an ENRA-managed Ethernet segment requires Routed mode."
    local iface="$1" index
    [[ "$iface" =~ ^[[:alnum:]_.:-]{1,15}$ ]] || die "Invalid Linux interface name: $iface"
    ip link show dev "$iface" >/dev/null 2>&1 || die "Interface does not exist: $iface"
    [[ -e "/sys/class/net/$iface/device" ]] || die "$iface is not a hardware-backed Ethernet interface."
    [[ "$(cat "/sys/class/net/$iface/type" 2>/dev/null || echo 0)" == "1" ]] ||
        die "$iface is not an Ethernet interface."
    if iw dev 2>/dev/null | awk '$1 == "Interface" {print $2}' | grep -Fxq "$iface"; then
        die "$iface is a Wi-Fi interface. Use the Wi-Fi setup command instead."
    fi
    for ((index = 0; index < ${#SEGMENT_IFACES[@]}; index++)); do
        if [[ "$iface" == "${SEGMENT_IFACES[$index]}" ]]; then
            printf '%s is already configured as %s (%s).\n' "$iface" "${SEGMENT_NAMES[$index]}" "${SEGMENT_NETWORKS[$index]}"
            return 0
        fi
    done

    log "Adding $iface as a managed routed segment. Existing segments will be retained."
    ENRA_FORCE_HOTPLUG=yes "$SELF_PATH" hotplug-add "$iface"
    load_config
    for ((index = 0; index < ${#SEGMENT_IFACES[@]}; index++)); do
        if [[ "$iface" == "${SEGMENT_IFACES[$index]}" ]]; then
            success "Added $iface as ${SEGMENT_NAMES[$index]}."
            printf 'Gateway: %s/%s\nSubnet: %s\nDHCP: %s-%s\n' \
                "${SEGMENT_GATEWAYS[$index]}" "${SEGMENT_PREFIXES[$index]}" \
                "${SEGMENT_NETWORKS[$index]}" "${SEGMENT_DHCP_STARTS[$index]}" "${SEGMENT_DHCP_ENDS[$index]}"
            return 0
        fi
    done
    die "ENRA did not add $iface. Review the warnings above and run 'sudo enra logs'."
)

setup_segment() {
    local action="${1:-help}"
    shift || true
    case "$action" in
        add) setup_interface "$@" ;;
        remove) remove_segment "$@" ;;
        list)
            require_root setup-segment-list
            load_config
            [[ "$NETWORK_MODE" == "routed" ]] || die "Routed segments are only available in Routed mode."
            local i
            for ((i = 0; i < ${#SEGMENT_IFACES[@]}; i++)); do
                printf '%-16s %-12s %-18s %s\n' \
                    "${SEGMENT_IFACES[$i]}" "${SEGMENT_NAMES[$i]}" \
                    "${SEGMENT_GATEWAYS[$i]}" "${SEGMENT_NETWORKS[$i]}"
            done
            ;;
        *)
            printf 'Usage: sudo enra setup segment <add|remove|list> [interface]\n'
            return 2
            ;;
    esac
}

save_firewall_config() {
    local backup
    backup="$(mktemp "$CONFIG_DIR/.enra-firewall.backup.XXXXXX")"
    cp -a "$CONFIG_FILE" "$backup"
    if ! save_main_config; then
        cp -a "$backup" "$CONFIG_FILE"
        rm -f "$backup"
        die "Could not save ENRA firewall settings. Previous configuration restored."
    fi
    if systemctl is-active --quiet enra-network.service; then
        if ! systemctl restart enra-network.service; then
            warn "Firewall update failed. Restoring the previous policy."
            cp -a "$backup" "$CONFIG_FILE"
            load_config
            systemctl restart enra-network.service ||
                warn "Firewall rollback failed. Inspect 'sudo enra logs' and 'sudo nft list table inet enra'."
            rm -f "$backup"
            die "Firewall update failed. Previous configuration was restored where possible."
        fi
    fi
    rm -f "$backup"
}

setup_firewall() {
    require_root setup-firewall
    require_systemd
    load_config
    [[ "$NETWORK_MODE" == "routed" ]] || die "Segment firewall controls require Routed mode."
    local action="${1:-status}" first="${2:-}" second="${3:-}" pair tmp i found=no
    local iface configured existing
    local -a updated_pairs=()

    case "$action" in
        status)
            printf 'Global inter-segment access: %s\n' "$ALLOW_INTER_SEGMENT_TRAFFIC"
            if [[ "$ALLOW_INTER_SEGMENT_TRAFFIC" == "true" ]]; then
                printf 'All routed segments can communicate with one another.\n'
            elif (( ${#SEGMENT_ALLOW_PAIRS[@]} == 0 )); then
                printf 'No inter-segment communication is allowed.\n'
            else
                printf 'Allowed bidirectional segment pairs:\n'
                for pair in "${SEGMENT_ALLOW_PAIRS[@]}"; do printf '  %s\n' "$pair"; done
            fi
            ;;
        allow|deny)
            [[ "$#" -eq 3 ]] || die "Usage: sudo enra setup firewall $action <interface-a> <interface-b>"
            [[ "$first" =~ ^[[:alnum:]_.:-]{1,15}$ && "$second" =~ ^[[:alnum:]_.:-]{1,15}$ ]] ||
                die "Invalid interface name."
            [[ "$first" != "$second" ]] || die "Choose two different segments."
            for iface in "$first" "$second"; do
                found=no
                for configured in "${SEGMENT_IFACES[@]}"; do
                    [[ "$configured" != "$iface" ]] || found=yes
                done
                [[ "$found" == "yes" ]] || die "$iface is not a configured ENRA segment."
            done
            if [[ "$first" > "$second" ]]; then tmp="$first"; first="$second"; second="$tmp"; fi
            pair="$first|$second"
            if [[ "$action" == "allow" ]]; then
                ALLOW_INTER_SEGMENT_TRAFFIC=false
                found=no
                for existing in "${SEGMENT_ALLOW_PAIRS[@]}"; do
                    [[ "$existing" != "$pair" ]] || found=yes
                done
                [[ "$found" == "yes" ]] || SEGMENT_ALLOW_PAIRS+=("$pair")
                save_firewall_config
                success "Allowed bidirectional traffic between $first and $second."
            else
                [[ "$ALLOW_INTER_SEGMENT_TRAFFIC" != "true" ]] ||
                    die "Global allow-all is active. Run 'sudo enra setup firewall restrict' first."
                for existing in "${SEGMENT_ALLOW_PAIRS[@]}"; do
                    [[ "$existing" == "$pair" ]] || updated_pairs+=("$existing")
                done
                SEGMENT_ALLOW_PAIRS=("${updated_pairs[@]}")
                save_firewall_config
                success "Removed the allow rule between $first and $second."
            fi
            ;;
        allow-all)
            ALLOW_INTER_SEGMENT_TRAFFIC=true
            save_firewall_config
            success "All routed segments can now communicate with each other."
            ;;
        restrict)
            ALLOW_INTER_SEGMENT_TRAFFIC=false
            save_firewall_config
            success "Allow-list mode enabled. Only explicitly allowed segment pairs can communicate."
            ;;
        isolate)
            ALLOW_INTER_SEGMENT_TRAFFIC=false
            SEGMENT_ALLOW_PAIRS=()
            save_firewall_config
            success "All routed segments are isolated from one another."
            ;;
        *)
            printf 'Usage:\n'
            printf '  sudo enra setup firewall status\n'
            printf '  sudo enra setup firewall allow <interface-a> <interface-b>\n'
            printf '  sudo enra setup firewall deny <interface-a> <interface-b>\n'
            printf '  sudo enra setup firewall restrict|allow-all|isolate\n'
            return 2
            ;;
    esac
}

setup_dhcp() {
    require_root setup-dhcp
    require_systemd
    load_config
    [[ "$NETWORK_MODE" == "routed" ]] || die "DHCP reservations require Routed mode."
    local action="${1:-list}" iface="${2:-}" mac="${3:-}" address="${4:-}" hostname="${5:--}"
    local reservation old_iface old_mac old_ip old_hostname found=no
    local -a updated=()
    case "$action" in
        list)
            printf '%-14s %-18s %-16s %s\n' "SEGMENT" "MAC ADDRESS" "IP ADDRESS" "HOSTNAME"
            for reservation in "${DHCP_RESERVATIONS[@]}"; do
                IFS='|' read -r old_iface old_mac old_ip old_hostname <<< "$reservation"
                printf '%-14s %-18s %-16s %s\n' "$old_iface" "$old_mac" "$old_ip" "${old_hostname:--}"
            done
            (( ${#DHCP_RESERVATIONS[@]} > 0 )) || log "No DHCP reservations configured."
            ;;
        reserve)
            [[ "$#" -ge 4 && "$#" -le 5 ]] || die "Usage: sudo enra setup dhcp reserve <segment-interface> <MAC> <IPv4> [hostname]"
            found=no
            local segment_index=-1 i
            for ((i = 0; i < ${#SEGMENT_IFACES[@]}; i++)); do
                if [[ "$iface" == "${SEGMENT_IFACES[$i]}" ]]; then found=yes; segment_index="$i"; fi
            done
            [[ "$found" == "yes" ]] || die "$iface is not a configured ENRA segment. Run: sudo enra setup segment list"
            mac="${mac,,}"
            [[ "$mac" =~ ^([[:xdigit:]]{2}:){5}[[:xdigit:]]{2}$ ]] || die "Invalid MAC address: $mac"
            python3 -c 'import ipaddress,sys; ipaddress.IPv4Address(sys.argv[1])' "$address" >/dev/null 2>&1 ||
                die "Invalid IPv4 address: $address"
            python3 -c 'import ipaddress,sys; n=ipaddress.ip_network(sys.argv[1], strict=False); a=ipaddress.ip_address(sys.argv[2]); sys.exit(0 if a in n and a != n.network_address and a != n.broadcast_address else 1)' "${SEGMENT_NETWORKS[$segment_index]}" "$address" ||
                die "$address is not a usable address inside ${SEGMENT_NETWORKS[$segment_index]}."
            [[ "$address" != "${SEGMENT_GATEWAYS[$segment_index]}" ]] || die "$address is the segment gateway and cannot be reserved."
            [[ "$hostname" == "-" || "$hostname" =~ ^[A-Za-z0-9]([A-Za-z0-9.-]{0,61}[A-Za-z0-9])?$ ]] ||
                die "Invalid hostname. Use letters, numbers, dots and hyphens."
            for reservation in "${DHCP_RESERVATIONS[@]}"; do
                IFS='|' read -r old_iface old_mac old_ip old_hostname <<< "$reservation"
                [[ "$old_mac" != "$mac" ]] || die "$mac already has a DHCP reservation ($old_ip on $old_iface). Remove it first."
                [[ "$old_ip" != "$address" ]] || die "$address is already reserved for $old_mac."
            done
            local config_backup dns_backup
            config_backup="$(mktemp "$CONFIG_DIR/.enra-dhcp.backup.XXXXXX")"
            dns_backup="$(mktemp "$CONFIG_DIR/.dnsmasq.backup.XXXXXX")"
            cp -a "$CONFIG_FILE" "$config_backup"
            cp -a "$DNSMASQ_FILE" "$dns_backup"
            DHCP_RESERVATIONS+=("$iface|$mac|$address|$hostname")
            if ! save_main_config || ! write_dnsmasq_config || ! dnsmasq --test --conf-file="$DNSMASQ_FILE" >/dev/null 2>&1 || ! systemctl restart enra-dnsmasq.service; then
                cp -a "$config_backup" "$CONFIG_FILE"
                cp -a "$dns_backup" "$DNSMASQ_FILE"
                systemctl restart enra-dnsmasq.service >/dev/null 2>&1 || true
                rm -f "$config_backup" "$dns_backup"
                die "DHCP reservation failed. Previous configuration was restored."
            fi
            rm -f "$config_backup" "$dns_backup"
            success "Reserved $address for $mac on $iface."
            ;;
        remove)
            [[ "$#" -eq 2 ]] || die "Usage: sudo enra setup dhcp remove <MAC>"
            mac="${iface,,}"
            [[ "$mac" =~ ^([[:xdigit:]]{2}:){5}[[:xdigit:]]{2}$ ]] || die "Invalid MAC address: $mac"
            for reservation in "${DHCP_RESERVATIONS[@]}"; do
                IFS='|' read -r old_iface old_mac old_ip old_hostname <<< "$reservation"
                if [[ "$old_mac" == "$mac" ]]; then found=yes; else updated+=("$reservation"); fi
            done
            [[ "$found" == "yes" ]] || die "No DHCP reservation found for $mac."
            local config_backup dns_backup
            config_backup="$(mktemp "$CONFIG_DIR/.enra-dhcp.backup.XXXXXX")"
            dns_backup="$(mktemp "$CONFIG_DIR/.dnsmasq.backup.XXXXXX")"
            cp -a "$CONFIG_FILE" "$config_backup"
            cp -a "$DNSMASQ_FILE" "$dns_backup"
            DHCP_RESERVATIONS=("${updated[@]}")
            if ! save_main_config || ! write_dnsmasq_config || ! dnsmasq --test --conf-file="$DNSMASQ_FILE" >/dev/null 2>&1 || ! systemctl restart enra-dnsmasq.service; then
                cp -a "$config_backup" "$CONFIG_FILE"
                cp -a "$dns_backup" "$DNSMASQ_FILE"
                systemctl restart enra-dnsmasq.service >/dev/null 2>&1 || true
                rm -f "$config_backup" "$dns_backup"
                die "Removing DHCP reservation failed. Previous configuration was restored."
            fi
            rm -f "$config_backup" "$dns_backup"
            success "Removed DHCP reservation for $mac."
            ;;
        *)
            printf 'Usage:\n  sudo enra setup dhcp list\n  sudo enra setup dhcp reserve <segment> <MAC> <IPv4> [hostname]\n  sudo enra setup dhcp remove <MAC>\n'
            return 2
            ;;
    esac
}


setup_wifi() {
    require_root setup-wifi
    require_systemd
    load_config
    [[ "$ACCESS_MODE" == "wifi" ]] || die "Wi-Fi settings are unavailable in wired-only mode. Run 'sudo enra setup' to switch access modes."
    configure_radio
    configure_security
    write_configuration
    systemctl restart enra-ap.service ||
        die "Could not restart the ENRA access point. Inspect 'sudo enra logs'."
    wait_for_ap_mode "$WIFI_IF" ||
        die "hostapd did not return $WIFI_IF to AP mode. Inspect 'sudo enra logs'."
    success "Wi-Fi settings updated. Network segments and their IP ranges were left unchanged."
}

setup_dns() {
    require_root setup-dns
    require_systemd
    load_config
    [[ "$NETWORK_MODE" == "routed" ]] || die "DNS settings for routed clients require Routed mode."
    local server="${1:-}"
    if [[ -z "$server" ]]; then
        read -r -p "Upstream DNS server [$DNS_UPSTREAM]: " server
        server="${server:-$DNS_UPSTREAM}"
    fi
    python3 -c 'import ipaddress,sys; ipaddress.IPv4Address(sys.argv[1])' "$server" >/dev/null 2>&1 ||
        die "Enter a valid IPv4 DNS server address."
    local config_backup dns_backup
    config_backup="$(mktemp "$CONFIG_DIR/.enra-dns.backup.XXXXXX")"
    dns_backup="$(mktemp "$CONFIG_DIR/.dnsmasq.backup.XXXXXX")"
    cp -a "$CONFIG_FILE" "$config_backup"
    cp -a "$DNSMASQ_FILE" "$dns_backup"
    DNS_UPSTREAM="$server"
    if ! save_main_config || ! write_dnsmasq_config || ! systemctl restart enra-dnsmasq.service; then
        cp -a "$config_backup" "$CONFIG_FILE"
        cp -a "$dns_backup" "$DNSMASQ_FILE"
        systemctl restart enra-dnsmasq.service >/dev/null 2>&1 || true
        rm -f "$config_backup" "$dns_backup"
        die "DNS update failed. Previous configuration was restored."
    fi
    rm -f "$config_backup" "$dns_backup"
    success "ENRA upstream DNS changed to $server. Network segments were left unchanged."
}

setup() {
    local action="${1:-full}"
    shift || true
    case "$action" in
        full|wizard) setup_full ;;
        hostname) setup_hostname "$@" ;;
        interface) setup_interface "$@" ;;
        segment) setup_segment "$@" ;;
        firewall) setup_firewall "$@" ;;
        wifi) setup_wifi ;;
        dns) setup_dns "$@" ;;
        dhcp) setup_dhcp "$@" ;;
        *)
            if [[ "$#" -eq 0 ]] && ip link show dev "$action" >/dev/null 2>&1; then
                setup_interface "$action"
            else
                printf 'Unknown setup target: %s\n' "$action" >&2
                printf 'Use: sudo enra setup [full|hostname|interface|segment|firewall|wifi|dns|dhcp]\n' >&2
                return 2
            fi
            ;;
    esac
}

usage() {
    cat <<'EOF'
ENRA - espress0's Network Routing Architecture

Usage:
  sudo enra setup                         Run the full interactive setup wizard
  sudo enra setup hostname [name]         Change the Linux host hostname
  sudo enra setup interface <iface>       Add one Ethernet interface as a routed segment
  sudo enra setup <iface>                 Shortcut for adding a routed Ethernet segment
  sudo enra setup segment <add|remove|list> [iface]
  sudo enra setup firewall <action>       Manage inter-segment access rules
  sudo enra setup wifi                    Reconfigure Wi-Fi without changing segments
  sudo enra setup dns [IPv4]              Change the DNS resolver for routed clients
  sudo enra setup dhcp <list|reserve|remove> Manage static DHCP reservations
  sudo enra devices                       Show connected and recently leased devices
  sudo enra devices scan [IPv4-address]   Actively scan ENRA LANs using ARP
  sudo enra doctor                        Run configuration and service diagnostics
  sudo enra help                          Show this help
  sudo enra status      Show configuration and service health
  sudo enra /validate   Check configuration, interfaces, firewall and services
  sudo enra preflight   Check whether required interfaces are available
  sudo enra ap-check    Verify that the Wi-Fi driver can switch into AP mode
  sudo enra reconcile   Reconcile ENRA services with currently connected hardware
  sudo enra /config     Edit the main ENRA configuration
  sudo enra /config show  Print the main ENRA configuration
  sudo enra update      Download and install the latest GitHub version
  sudo enra start       Start ENRA services
  sudo enra stop        Stop ENRA services for the current session
  sudo enra disable     Stop services and disable boot/hotplug startup
  sudo enra enable      Re-enable services and boot/hotplug startup
  sudo enra uninstall   Remove ENRA (asks for confirmation)
  sudo enra remove-segment <iface> Remove an Ethernet segment safely
  sudo enra logs        Show ENRA service logs

Automatic interfaces:
  ENRA monitors adapter hotplug and Ethernet carrier changes automatically.
  WIFI_MAC and UPLINK_MAC identify adapters across interface renames.
  Set AUTO_DISCOVER_WIFI=false to require the originally selected Wi-Fi adapter.
  ENRA brings up detected hardware-backed network interfaces at boot.
  Set AUTO_UP_INTERFACES=false in /etc/enra/enra.conf to disable link bring-up.
  Set AUTO_ADD_INTERFACES=false to disable automatic routed NIC integration.
  Set AUTO_UP_EXCLUDE="ens38 wlan1" to leave selected interfaces untouched.
  Automatic segment integration is routed-mode only and requires an unconfigured
  Ethernet NIC with no existing IP, master or default route.
  ENRA assigns a free /24 subnet, DHCP, NAT and segment isolation.

Network modes:
  bridge              Bridge Wi-Fi clients to an existing LAN/router
  routed              Create isolated IPv4 segments with DHCP and NAT

Security:
  WPA3-Personal       SAE with required PMF
  WPA2-Personal       PSK with AES/CCMP
  Transition          WPA2/WPA3 mixed authentication

Supported package families: Debian/Ubuntu, Fedora/RHEL, Arch and openSUSE.
systemd and a wireless driver with AP-mode support are required.
EOF
}

if [[ "${ENRA_SOURCE_ONLY:-false}" != "true" ]]; then
SELF_PATH="$(readlink -f "$0")"
ACTION="${1:-help}"
case "$ACTION" in
    setup) setup "${@:2}" ;;
    status) status ;;
    devices) devices "${@:2}" ;;
    doctor) validate ;;
    dhcp) setup_dhcp "${@:2}" ;;

    preflight) preflight ;;
    reconcile) reconcile ;;
    monitor-links) monitor_links ;;
    validate|/validate) validate ;;
    config|/config) config "${@:2}" ;;
    update) update ;;
    refresh) refresh ;;
    logs) logs ;;
    start) start ;;
    stop) stop ;;
    disable) disable ;;
    enable) enable ;;
    uninstall) uninstall ;;
    remove-segment) remove_segment "${@:2}" ;;
    devices-up) devices_up ;;
    hotplug-add) hotplug_add "${@:2}" ;;
    hotplug-scan) scan_new_interfaces ;;
    network-up) network_up ;;
    network-down) network_down ;;
    driver-load) driver_load ;;
    ap-check)
        require_root ap-check
        load_config
        check_ap_mode "$WIFI_IF"
        ;;
    help|-h|--help) usage ;;
    *) usage; die "Unknown command: $ACTION" ;;
esac
fi
\n        '
        fi
        upstream_access_rules+="$access_nft_rule"
        access_nft_rule=""
    done

    install -d -m 700 /run/enra
    if [[ ! -f /run/enra/ip_forward.previous ]]; then
        sysctl -n net.ipv4.ip_forward > /run/enra/ip_forward.previous
        chmod 600 /run/enra/ip_forward.previous
    fi
    sysctl -w net.ipv4.ip_forward=1 >/dev/null

    if nft list table inet enra >/dev/null 2>&1; then
        [[ -f /run/enra/nft-table-owned ]] ||
            die "The nftables table inet enra already exists and is not owned by this ENRA instance. Inspect it before continuing."
        nft delete table inet enra
        rm -f /run/enra/nft-table-owned
    fi

    nft -f - <<EOF
table inet enra {
    chain forward {
        type filter hook forward priority filter; policy accept;
        $anti_spoof_rules
        iifname { $segment_if_set } oifname "$UPLINK_IF" meta nfproto ipv4 accept
        $inter_segment_rule
        $upstream_access_rules
        iifname "$UPLINK_IF" oifname { $segment_if_set } meta nfproto ipv4 ct state { established, related } ct direction reply accept
        iifname { $segment_if_set } drop
        oifname { $segment_if_set } drop
    }
    chain postrouting {
        type nat hook postrouting priority srcnat; policy accept;
        oifname "$UPLINK_IF" ip saddr { $segment_network_set } masquerade
    }
}
EOF
    touch /run/enra/nft-table-owned
    chmod 600 /run/enra/nft-table-owned
}

network_down() {
    require_root network-down
    load_config
    if [[ "$NETWORK_MODE" == "bridge" ]]; then
        if [[ -L "/sys/class/net/$UPLINK_IF/master" ]]; then
            ip link set dev "$UPLINK_IF" nomaster || true
        fi
        if [[ -d "/sys/class/net/$BRIDGE_IF/bridge" ]]; then
            if ip link show dev "$UPLINK_IF" >/dev/null 2>&1; then
                move_global_addresses "$BRIDGE_IF" "$UPLINK_IF" ||
                    warn "Could not restore all bridge IP addresses to $UPLINK_IF while stopping ENRA."
            fi
            ip link set dev "$BRIDGE_IF" down || true
            ip link delete dev "$BRIDGE_IF" type bridge || true
        fi
    else
        if [[ -f /run/enra/nft-table-owned ]]; then
            nft list table inet enra >/dev/null 2>&1 && nft delete table inet enra || true
            rm -f /run/enra/nft-table-owned
        fi
        local iface i
        for ((i = 0; i < ${#SEGMENT_IFACES[@]}; i++)); do
            iface="${SEGMENT_IFACES[$i]}"
            ip address del "${SEGMENT_GATEWAYS[$i]}/${SEGMENT_PREFIXES[$i]}" dev "$iface" 2>/dev/null || true
        done
        if [[ -f /run/enra/ip_forward.previous ]]; then
            local previous_forward
            previous_forward="$(cat /run/enra/ip_forward.previous)"
            if [[ "$previous_forward" == "0" || "$previous_forward" == "1" ]]; then
                sysctl -w "net.ipv4.ip_forward=$previous_forward" >/dev/null || true
            fi
            rm -f /run/enra/ip_forward.previous
        fi
    fi
}

release_previous_bridge_for_routed_mode() {
    [[ "$PREVIOUS_NETWORK_MODE" == "bridge" && "$NETWORK_MODE" == "routed" ]] || return 0

    local previous_iface="$PREVIOUS_BRIDGE_UPLINK_IF"
    local segment_iface address family previous_iface_is_segment=no master

    [[ -n "$previous_iface" ]] || die "The previous bridge uplink is not recorded."
    [[ -d "/sys/class/net/$previous_iface" ]] || die "The previous bridge adapter $previous_iface is missing. Reconnect it before switching to routed mode."

    for segment_iface in "${SEGMENT_IFACES[@]}"; do
        if [[ "$segment_iface" == "$previous_iface" ]]; then
            previous_iface_is_segment=yes
            break
        fi
    done

    log "Releasing the previous bridge before applying routed networking."
    systemctl stop enra-link-monitor.service enra-ap.service enra-dnsmasq.service 2>/dev/null || true
    systemctl stop enra-network.service ||
        die "Could not stop the previous ENRA bridge. Inspect: journalctl -u enra-network.service -n 60 --no-pager"

    # Handle a bridge left behind when its network service was already inactive.
    if [[ -d "/sys/class/net/$BRIDGE_IF/bridge" ]]; then
        if [[ -L "/sys/class/net/$previous_iface/master" ]]; then
            master="$(basename "$(readlink -f "/sys/class/net/$previous_iface/master")")"
            [[ "$master" == "$BRIDGE_IF" ]] ||
                die "$previous_iface is attached to unexpected master $master."
            ip link set dev "$previous_iface" nomaster ||
                die "Could not detach $previous_iface from $BRIDGE_IF."
        fi
        move_global_addresses "$BRIDGE_IF" "$previous_iface" ||
            die "Could not move the previous bridge addresses back to $previous_iface."
        ip link set dev "$BRIDGE_IF" down ||
            die "Could not bring down the previous ENRA bridge."
        ip link delete dev "$BRIDGE_IF" type bridge ||
            die "Could not remove the previous ENRA bridge."
    fi

    if [[ "$previous_iface_is_segment" == "yes" ]]; then
        for address in "${PREVIOUS_BRIDGE_ADDRESSES[@]}"; do
            if [[ "$address" == *:* ]]; then
                family="-6"
            else
                family="-4"
            fi
            ip "$family" address del "$address" dev "$previous_iface" 2>/dev/null || true
        done
        if ip -o address show dev "$previous_iface" scope global 2>/dev/null | grep -q .; then
            die "$previous_iface still has a global IP address. Remove it before using the adapter as a routed segment."
        fi
    fi

    [[ ! -L "/sys/class/net/$previous_iface/master" ]] ||
        die "$previous_iface is still attached to a bridge/master."
    success "Previous bridge released. Routed networking can now use its Ethernet adapter."
}
driver_load() {
    require_root driver-load
    load_config
    if command -v rfkill >/dev/null 2>&1; then
        rfkill unblock wifi >/dev/null 2>&1 || true
    fi
    if [[ -n "$DRIVER_MODULE" ]]; then modprobe "$DRIVER_MODULE"; fi
    local remaining=20
    while (( remaining > 0 )); do
        iw dev | awk '$1 == "Interface" {print $2}' | grep -Fxq "$WIFI_IF" && return 0
        remaining=$((remaining - 1))
        sleep 1
    done
    die "Wireless interface $WIFI_IF did not appear."
}

arp_scan_interface() {
    local iface="$1" network="$2" source_ip="$3" dhcp_start="$4" dhcp_end="$5" target="$6"
    python3 - "$iface" "$network" "$source_ip" "$dhcp_start" "$dhcp_end" "$target" <<'PY'
import ipaddress
import select
import socket
import struct
import sys
import time

iface, network_text, source_text, dhcp_start_text, dhcp_end_text, target_text = sys.argv[1:]
try:
    network = ipaddress.IPv4Network(network_text, strict=False)
    source = ipaddress.IPv4Address(source_text)
    source_mac = bytes.fromhex(open(f"/sys/class/net/{iface}/address", encoding="ascii").read().strip().replace(":", ""))
    if len(source_mac) != 6:
        raise ValueError(f"Invalid MAC address on {iface}")
    if target_text:
        targets = [ipaddress.IPv4Address(target_text)]
    elif network.num_addresses <= 4096:
        targets = list(network.hosts())
    else:
        first = ipaddress.IPv4Address(dhcp_start_text)
        last = ipaddress.IPv4Address(dhcp_end_text)
        if first not in network or last not in network or first > last:
            raise ValueError(f"{network} is too large to scan safely and its DHCP range is invalid")
        print(f"Subnet {network} is large; scanning its configured DHCP pool only.", file=sys.stderr)
        targets = [ipaddress.IPv4Address(value) for value in range(int(first), int(last) + 1)]
except (OSError, ValueError) as error:
    print(f"ARP scan on {iface}: {error}", file=sys.stderr)
    raise SystemExit(1)

targets = [address for address in targets if address != source]
if not targets:
    raise SystemExit(0)

ethernet_broadcast = b"\xff" * 6
zero_mac = b"\x00" * 6
ethertype_arp = b"\x08\x06"
arp_socket = None
try:
    arp_socket = socket.socket(socket.AF_PACKET, socket.SOCK_RAW, socket.htons(0x0806))
    arp_socket.bind((iface, socket.htons(0x0806)))
    for address in targets:
        arp_payload = struct.pack(
            "!HHBBH6s4s6s4s",
            1, 0x0800, 6, 4, 1, source_mac, source.packed, zero_mac, address.packed
        )
        arp_socket.send(ethernet_broadcast + source_mac + ethertype_arp + arp_payload)

    found = {}
    deadline = time.monotonic() + 1.5
    while True:
        remaining = deadline - time.monotonic()
        if remaining <= 0:
            break
        readable, _, _ = select.select([arp_socket], [], [], remaining)
        if not readable:
            break
        packet = arp_socket.recv(2048)
        if len(packet) < 42 or packet[12:14] != ethertype_arp:
            continue
        try:
            hardware, protocol, hardware_len, protocol_len, operation, sender_mac, sender_ip, target_mac, target_ip = struct.unpack(
                "!HHBBH6s4s6s4s", packet[14:42]
            )
        except struct.error:
            continue
        if hardware != 1 or protocol != 0x0800 or hardware_len != 6 or protocol_len != 4 or operation != 2:
            continue
        if target_mac != source_mac or target_ip != source.packed:
            continue
        address = ipaddress.IPv4Address(sender_ip)
        if target_text and str(address) != target_text:
            continue
        if not target_text and address not in network:
            continue
        mac = ":".join(f"{part:02x}" for part in sender_mac)
        found[str(address)] = mac

    for address, mac in sorted(found.items(), key=lambda item: ipaddress.IPv4Address(item[0])):
        print(address, mac, "REACHABLE")
except OSError as error:
    print(f"ARP scan on {iface} failed: {error}", file=sys.stderr)
    raise SystemExit(1)
finally:
    if arp_socket is not None:
        arp_socket.close()
PY
}

devices() {
    [[ -f "$CONFIG_FILE" ]] || die "ENRA is not configured. Run: sudo enra setup"
    load_config
    [[ "$NETWORK_MODE" == "routed" ]] || die "Device inventory is currently available in Routed mode."
    local scan_mode=no scan_target="" now iface ip_addr mac state expiry lease_mac lease_ip lease_host i
    local -A device_macs=() device_hosts=() device_states=() device_ifaces=()
    if [[ "${1:-}" == "scan" ]]; then
        scan_mode=yes
        scan_target="${2:-}"
        [[ "$#" -le 2 ]] || die "Usage: sudo enra devices scan [IPv4-address]"
        if [[ -n "$scan_target" ]]; then
            python3 -c 'import ipaddress,sys; ipaddress.IPv4Address(sys.argv[1])' "$scan_target" >/dev/null 2>&1 ||
                die "Invalid IPv4 scan target: $scan_target"
        fi
        require_root devices-scan
    elif [[ "$#" -gt 0 ]]; then
        die "Usage: sudo enra devices [scan [IPv4-address]]"
    fi
    now="$(date +%s)"
    if [[ -r "$DNSMASQ_LEASE_FILE" ]]; then
        while read -r expiry lease_mac lease_ip lease_host _; do
            [[ -n "${lease_ip:-}" ]] || continue
            [[ "$expiry" == "0" || "$expiry" -gt "$now" ]] || continue
            device_macs["$lease_ip"]="$lease_mac"
            device_hosts["$lease_ip"]="${lease_host:-(unknown)}"
            device_ifaces["$lease_ip"]="$(ip -4 route get "$lease_ip" 2>/dev/null | awk '{for (i=1;i<=NF;i++) if ($i=="dev") {print $(i+1); exit}}')"
            device_ifaces["$lease_ip"]="${device_ifaces[$lease_ip]:-unknown}"
        done < "$DNSMASQ_LEASE_FILE"
    fi
    for ((i = 0; i < ${#SEGMENT_IFACES[@]}; i++)); do
        iface="${SEGMENT_IFACES[$i]}"
        while read -r ip_addr mac state; do
            [[ -n "${ip_addr:-}" && "${mac:-}" == *:* ]] || continue
            device_macs["$ip_addr"]="$mac"
            device_states["$ip_addr"]="${state:-UNKNOWN}"
            device_ifaces["$ip_addr"]="$iface"
        done < <(ip neigh show dev "$iface" 2>/dev/null | awk '{mac=""; for (i=1;i<=NF;i++) if ($i=="lladdr") mac=$(i+1); if (mac!="") print $1,mac,$NF}' || true)

        if [[ "$scan_mode" == "yes" ]]; then
            log "ARP scan on $iface (${SEGMENT_NETWORKS[$i]})."
            while read -r ip_addr mac state; do
                [[ -n "${ip_addr:-}" && "$mac" == *:* ]] || continue
                device_macs["$ip_addr"]="$mac"
                device_states["$ip_addr"]="${state:-REACHABLE}"
                device_ifaces["$ip_addr"]="$iface"
            done < <(arp_scan_interface "$iface" "${SEGMENT_NETWORKS[$i]}" "${SEGMENT_GATEWAYS[$i]}" "${SEGMENT_DHCP_STARTS[$i]}" "${SEGMENT_DHCP_ENDS[$i]}" "$scan_target" || true)
        fi
    done
    printf '%-16s %-18s %-22s %-14s %-16s\n' "IP ADDRESS" "MAC ADDRESS" "HOSTNAME" "SEGMENT" "NEIGHBOUR STATE"
    printf '%-16s %-18s %-22s %-14s %-16s\n' "----------------" "------------------" "----------------------" "--------------" "----------------"
    local -a addresses=()
    for ip_addr in "${!device_macs[@]}"; do addresses+=("$ip_addr"); done
    if (( ${#addresses[@]} == 0 )); then
        if [[ "$scan_mode" == "yes" ]]; then
            log "No devices replied to ARP on the configured ENRA segments."
        else
            log "No DHCP leases or neighbour entries found yet. Run 'sudo enra devices scan' to actively discover connected devices."
        fi
        return 0
    fi
    while IFS= read -r ip_addr; do
        [[ -n "$ip_addr" ]] || continue
        printf '%-16s %-18s %-22.22s %-14s %-16s\n' \
            "$ip_addr" "${device_macs[$ip_addr]:-unknown}" "${device_hosts[$ip_addr]:-(unknown)}" \
            "${device_ifaces[$ip_addr]:-unknown}" "${device_states[$ip_addr]:-LEASED}"
    done < <(printf '%s\n' "${addresses[@]}" | sort -V)
    printf '\n'
    if [[ "$scan_mode" == "yes" ]]; then
        log "ARP scan complete. A reply confirms the device is present on the reported segment."
    else
        log "Lease data is not proof that a device is currently online. Neighbour state is shown when available."
        log "Run 'sudo enra devices scan [IPv4-address]' to actively discover devices, including devices using an old static address."
    fi
}


service_report() {
    local label="$1" unit="$2" active enabled
    active="$(systemctl is-active "$unit" 2>/dev/null || true)"
    enabled="$(systemctl is-enabled "$unit" 2>/dev/null || true)"
    printf '  %-26s %-12s (startup: %s)\n' "$label" "${active:-not-found}" "${enabled:-not-found}"
}


status() {
    local iface operstate carrier i
    local -a status_ifaces=()
    print_banner
    [[ -f "$CONFIG_FILE" ]] || die "ENRA is not configured. Run: sudo enra setup"
    load_config
    printf 'Network mode: %s\nAccess mode: %s\nUpstream: %s\nInter-segment traffic: %s\n' \
        "$NETWORK_MODE" "$ACCESS_MODE" "$UPLINK_IF" "$ALLOW_INTER_SEGMENT_TRAFFIC"

    if [[ "$ACCESS_MODE" == "wifi" ]]; then
        printf 'Wireless interface: %s\nSSID: %s\nBand/channel: %s GHz / %s\nSecurity: %s\n\n' \
            "$WIFI_IF" "$SSID" "$BAND" "$CHANNEL" "$SECURITY"
        status_ifaces=("$WIFI_IF" "$UPLINK_IF")
    else
        printf 'Wireless interface: not used (wired-only mode)\n\n'
        status_ifaces=("$UPLINK_IF" "${SEGMENT_IFACES[@]}")
    fi

    if [[ "$NETWORK_MODE" == "routed" ]]; then
        printf 'Routed network segments:\n'
        for ((i = 0; i < ${#SEGMENT_IFACES[@]}; i++)); do
            printf '  %-16s %-12s gateway %-18s subnet %s\n' \
                "${SEGMENT_NAMES[$i]}" "${SEGMENT_IFACES[$i]}" \
                "${SEGMENT_GATEWAYS[$i]}" "${SEGMENT_NETWORKS[$i]}"
            printf '    DHCP: %s - %s\n' "${SEGMENT_DHCP_STARTS[$i]}" "${SEGMENT_DHCP_ENDS[$i]}"
        done
        printf 'Upstream DNS: %s\n\n' "$DNS_UPSTREAM"
    fi

    printf 'ENRA-managed services (active state and boot setting):\n'
    service_report "Device bring-up" enra-devices.service
    service_report "Link monitor" enra-link-monitor.service
    service_report "NIC integration scan" enra-hotplug-scan.service
    service_report "Network" enra-network.service
    if [[ "$ACCESS_MODE" == "wifi" ]]; then service_report "Access point (hostapd)" enra-ap.service; fi
    if [[ "$NETWORK_MODE" == "routed" ]]; then service_report "DHCP/DNS (dnsmasq)" enra-dnsmasq.service; fi

    printf '\nConfigured interface availability:\n'
    for iface in "${status_ifaces[@]}"; do
        [[ -n "$iface" ]] || continue
        if ! ip link show dev "$iface" >/dev/null 2>&1; then
            printf '  [MISSING] %s\n' "$iface"
            continue
        fi
        operstate="$(cat "/sys/class/net/$iface/operstate" 2>/dev/null || printf 'unknown')"
        carrier="$(cat "/sys/class/net/$iface/carrier" 2>/dev/null || printf 'unknown')"
        if [[ "$ACCESS_MODE" == "wifi" && "$iface" == "$WIFI_IF" ]]; then
            printf '  [PRESENT] %s (wireless, state: %s)\n' "$iface" "$operstate"
        elif [[ "$carrier" == "1" ]]; then
            printf '  [PRESENT] %s (Ethernet carrier: connected, state: %s)\n' "$iface" "$operstate"
        elif [[ "$carrier" == "0" ]]; then
            printf '  [PRESENT] %s (Ethernet carrier: disconnected; cable unplugged)\n' "$iface"
        else
            printf '  [PRESENT] %s (Ethernet carrier: %s, state: %s)\n' "$iface" "$carrier" "$operstate"
        fi
    done
    printf '\nNetwork addresses:\n'; ip -br addr || true
    if [[ "$ACCESS_MODE" == "wifi" ]]; then printf '\nWireless interface state:\n'; iw dev || true; fi
    printf '\nENRA logs:\n'; journalctl -u enra-link-monitor.service -u enra-network.service -u enra-ap.service -u enra-dnsmasq.service -n 30 --no-pager || true

    if [[ "$ACCESS_MODE" == "wifi" ]]; then
        printf '\nNote: ENRA uses its own enra-ap.service and (in routed mode) enra-dnsmasq.service.\n'
    else
        printf '\nNote: Wired-only mode does not use hostapd or a wireless adapter.\n'
    fi
    printf 'ENRA uses its own enra-dnsmasq.service; the distribution dnsmasq.service is not used.\n'
}
validate_check() {
    case "$1" in
        pass) printf '  [PASS] %s\n' "$2" ;;
        warn) printf '  [WARN] %s\n' "$2" ;;
        fail) printf '  [FAIL] %s\n' "$2"; VALIDATE_FAILURES=$((VALIDATE_FAILURES + 1)) ;;
    esac
}

validate_service() {
    local label="$1" unit="$2" active enabled
    if [[ "${ENRA_RUNTIME_READY:-yes}" != "yes" && "$unit" != "enra-devices.service" && "$unit" != "enra-link-monitor.service" ]]; then
        validate_check warn "$label service state is not evaluated until required interfaces return."
        return
    fi
    if ! systemctl cat "$unit" >/dev/null 2>&1; then
        validate_check fail "$label unit is missing: $unit"
        return
    fi
    active="$(systemctl is-active "$unit" 2>/dev/null || true)"
    enabled="$(systemctl is-enabled "$unit" 2>/dev/null || true)"
    if [[ "$active" == "active" ]]; then
        validate_check pass "$label service is active."
    else
        validate_check fail "$label service is ${active:-unknown}. Inspect: journalctl -u $unit -n 60 --no-pager"
    fi
    case "$enabled" in
        enabled|enabled-runtime) validate_check pass "$label service is enabled at boot." ;;
        *) validate_check fail "$label service is not enabled at boot (state: ${enabled:-unknown})." ;;
    esac
}


validate() {
    require_root validate
    require_systemd
    VALIDATE_FAILURES=0
    print_banner
    printf 'ENRA configuration validation\n\n'

    if [[ ! -r "$CONFIG_FILE" ]]; then
        validate_check fail "Configuration file is missing or unreadable: $CONFIG_FILE"
        printf '\nValidation result: FAIL - %s issue(s).\n' "$VALIDATE_FAILURES"
        return 1
    fi

    load_config
    local item i
    local -a required_items=(NETWORK_MODE ACCESS_MODE UPLINK_IF)
    local -a required_commands=(ip systemctl)
    if [[ "$ACCESS_MODE" == "wifi" ]]; then
        required_items+=(WIFI_IF SSID SSID_HEX COUNTRY_CODE BAND CHANNEL SECURITY)
        required_commands+=(iw hostapd)
    fi
    for item in "${required_items[@]}"; do
        [[ -n "${!item:-}" ]] &&
            validate_check pass "Configuration value $item is present." ||
            validate_check fail "Configuration value $item is missing."
    done

    case "$NETWORK_MODE" in
        bridge|routed) validate_check pass "Network mode is $NETWORK_MODE." ;;
        *) validate_check fail "Invalid network mode: ${NETWORK_MODE:-unset}." ;;
    esac

    if [[ "$ALLOW_INTER_SEGMENT_TRAFFIC" == "true" ]]; then
        validate_check pass "Inter-segment traffic is enabled."
    else
        validate_check pass "Inter-segment traffic is disabled (segments remain isolated)."
    fi

    for item in "${required_commands[@]}"; do
        command -v "$item" >/dev/null 2>&1 &&
            validate_check pass "Required command found: $item." ||
            validate_check fail "Required command is missing: $item."
    done

    if [[ "$ACCESS_MODE" == "wifi" ]]; then
        if [[ -n "$WIFI_IF" ]] && ip link show dev "$WIFI_IF" >/dev/null 2>&1; then
            validate_check pass "Wireless interface exists: $WIFI_IF."
            supports_ap_mode "$WIFI_IF" &&
                validate_check pass "$WIFI_IF advertises AP mode." ||
                validate_check fail "$WIFI_IF does not advertise AP mode."
            if iw dev "$WIFI_IF" info 2>/dev/null | grep -qE '^[[:space:]]*type AP$'; then
                validate_check pass "$WIFI_IF is operating in AP mode."
            else
                validate_check warn "$WIFI_IF is not currently in AP mode. Check enra-ap.service."
            fi
        else
            validate_check fail "Wireless interface is missing: ${WIFI_IF:-unset}."
        fi
    else
        validate_check pass "Wired-only access selected; no Wi-Fi adapter is required."
    fi

    if [[ -n "$UPLINK_IF" ]] && ip link show dev "$UPLINK_IF" >/dev/null 2>&1; then
        validate_check pass "Upstream interface exists: $UPLINK_IF."
        if [[ -r "/sys/class/net/$UPLINK_IF/carrier" && "$(cat "/sys/class/net/$UPLINK_IF/carrier" 2>/dev/null || echo 0)" != "1" ]]; then
            validate_check warn "Upstream Ethernet cable is disconnected; local ENRA services can remain active."
        fi
    elif [[ "$NETWORK_MODE" == "routed" ]]; then
        validate_check warn "Upstream interface is currently absent: ${UPLINK_IF:-unset}. Routed clients will have no upstream access until it returns."
    else
        validate_check warn "Bridge uplink interface is missing: ${UPLINK_IF:-unset}. The Wi-Fi access point remains available without wired backhaul."
    fi

    if [[ "$ACCESS_MODE" == "wifi" ]]; then
        [[ -s "$HOSTAPD_FILE" ]] &&
            validate_check pass "ENRA hostapd configuration exists." ||
            validate_check fail "ENRA hostapd configuration is missing or empty: $HOSTAPD_FILE"
    fi

    ENRA_RUNTIME_READY=yes
    configured_interfaces_ready || ENRA_RUNTIME_READY=no

    if [[ "$NETWORK_MODE" == "routed" ]]; then
        local segment_count="${#SEGMENT_IFACES[@]}"
        (( segment_count > 0 )) &&
            validate_check pass "Configured routed segments: $segment_count." ||
            validate_check fail "No routed network segments are configured."

        local segment_arrays_valid=yes array_length
        for array_length in \
            "${#SEGMENT_MACS[@]}" \
            "${#SEGMENT_NAMES[@]}" \
            "${#SEGMENT_GATEWAYS[@]}" \
            "${#SEGMENT_PREFIXES[@]}" \
            "${#SEGMENT_NETWORKS[@]}" \
            "${#SEGMENT_DHCP_STARTS[@]}" \
            "${#SEGMENT_DHCP_ENDS[@]}"; do
            if (( segment_count != array_length )); then
                validate_check fail "Routed segment configuration arrays have different lengths."
                segment_arrays_valid=no
                break
            fi
        done

        if [[ "$segment_arrays_valid" == "yes" ]]; then
        for ((i = 0; i < segment_count; i++)); do
            if ip link show dev "${SEGMENT_IFACES[$i]}" >/dev/null 2>&1; then
                validate_check pass "Segment ${SEGMENT_NAMES[$i]} interface exists: ${SEGMENT_IFACES[$i]}."
                if [[ "$ENRA_RUNTIME_READY" != "yes" ]]; then
                    validate_check warn "Segment ${SEGMENT_NAMES[$i]} gateway assignment is not evaluated until required interfaces return."
                elif ip -4 -o address show dev "${SEGMENT_IFACES[$i]}" 2>/dev/null |
                    awk '{print $4}' | grep -Fxq "${SEGMENT_GATEWAYS[$i]}/${SEGMENT_PREFIXES[$i]}"; then
                    validate_check pass "Segment ${SEGMENT_NAMES[$i]} gateway ${SEGMENT_GATEWAYS[$i]}/${SEGMENT_PREFIXES[$i]} is assigned."
                else
                    validate_check fail "Segment ${SEGMENT_NAMES[$i]} gateway is not assigned to ${SEGMENT_IFACES[$i]}."
                fi
            elif [[ "${SEGMENT_IFACES[$i]}" == "$WIFI_IF" ]]; then
                validate_check warn "Wi-Fi segment interface check is covered by the missing wireless-interface check above."
            else
                validate_check warn "Ethernet segment ${SEGMENT_NAMES[$i]} is temporarily absent; its saved subnet is reserved until the NIC returns."
            fi
            [[ -n "${SEGMENT_NETWORKS[$i]}" && -n "${SEGMENT_DHCP_STARTS[$i]}" && -n "${SEGMENT_DHCP_ENDS[$i]}" ]] &&
                validate_check pass "Segment ${SEGMENT_NAMES[$i]} has a network and DHCP range." ||
                validate_check fail "Segment ${SEGMENT_NAMES[$i]} has incomplete network settings."
        done
        fi

        if command -v dnsmasq >/dev/null 2>&1; then
            validate_check pass "dnsmasq executable is installed."
            if [[ -s "$DNSMASQ_FILE" ]] && dnsmasq --test --conf-file="$DNSMASQ_FILE" >/dev/null 2>&1; then
                validate_check pass "ENRA dnsmasq configuration passes its syntax check."
            else
                validate_check fail "ENRA dnsmasq configuration is missing or invalid: $DNSMASQ_FILE"
            fi
        else
            validate_check fail "dnsmasq executable is missing (Debian package: dnsmasq-base)."
        fi

        if [[ "$ENRA_RUNTIME_READY" == "yes" ]]; then
            [[ "$(sysctl -n net.ipv4.ip_forward 2>/dev/null || echo 0)" == "1" ]] &&
                validate_check pass "IPv4 forwarding is enabled." ||
                validate_check fail "IPv4 forwarding is disabled."

            nft list table inet enra >/dev/null 2>&1 &&
                validate_check pass "ENRA nftables table is loaded." ||
                validate_check fail "ENRA nftables table is missing. Check enra-network.service."
        else
            validate_check warn "Forwarding and firewall checks skipped because a required interface is missing."
        fi

        local firewall_rules expected_spoof_rule
        if [[ "$ENRA_RUNTIME_READY" != "yes" ]]; then
            :
        elif firewall_rules="$(nft list chain inet enra forward 2>/dev/null)"; then
            for ((i = 0; i < segment_count; i++)); do
                [[ -d "/sys/class/net/${SEGMENT_IFACES[$i]}" ]] || continue
                expected_spoof_rule="iifname \"${SEGMENT_IFACES[$i]}\" ip saddr != ${SEGMENT_NETWORKS[$i]} drop"
                if grep -Fq -- "$expected_spoof_rule" <<< "$firewall_rules"; then
                    validate_check pass "IPv4 source validation is active on ${SEGMENT_IFACES[$i]}."
                else
                    validate_check fail "IPv4 source validation is missing on ${SEGMENT_IFACES[$i]}."
                fi
            done
        else
            validate_check fail "ENRA nftables forward chain is missing or unreadable."
        fi

        if [[ -n "$UPLINK_IF" ]] && ip route show default dev "$UPLINK_IF" 2>/dev/null | grep -q .; then
            validate_check pass "Default route uses upstream interface $UPLINK_IF."
        else
            validate_check warn "No default route currently uses $UPLINK_IF; routed clients may not have internet access."
        fi
    elif [[ "$NETWORK_MODE" == "bridge" ]]; then
        if [[ "$ENRA_RUNTIME_READY" != "yes" ]]; then
            validate_check warn "Bridge state is not evaluated until the Wi-Fi adapter returns."
        elif ip link show dev "$BRIDGE_IF" >/dev/null 2>&1; then
            validate_check pass "ENRA bridge exists: $BRIDGE_IF."
        else
            validate_check fail "ENRA bridge is missing: $BRIDGE_IF."
        fi
    fi

    printf '\nENRA-managed services:\n'
    validate_service "Device bring-up" enra-devices.service
    validate_service "Link monitor" enra-link-monitor.service
    validate_service "NIC integration scan" enra-hotplug-scan.service
    validate_service "Network" enra-network.service
    if [[ "$ACCESS_MODE" == "wifi" ]]; then validate_service "Access point" enra-ap.service; fi
    if [[ "$NETWORK_MODE" == "routed" ]]; then
        validate_service "DHCP/DNS" enra-dnsmasq.service
    fi

    printf '\nValidation result: '
    if (( VALIDATE_FAILURES == 0 )); then
        printf 'PASS - no blocking issues found.\n'
        return 0
    fi
    printf 'FAIL - %s issue(s) need attention.\n' "$VALIDATE_FAILURES"
    printf 'Run "enra logs" for ENRA service logs.\n'
    return 1
}
logs() { journalctl -u enra-link-monitor.service -u enra-devices.service -u enra-hotplug-scan.service -u enra-network.service -u enra-ap.service -u enra-dnsmasq.service -n 120 --no-pager; }
start() {
    require_root start
    require_systemd
    load_config
    install_services
    systemctl daemon-reload
    if [[ "$ACCESS_MODE" == "wifi" ]]; then systemctl reset-failed enra-ap.service 2>/dev/null || true; fi
    udevadm control --reload-rules 2>/dev/null || true
    systemctl start enra-devices.service
    systemctl start enra-link-monitor.service
    reconcile
}
stop() {
    require_root stop
    systemctl stop enra-link-monitor.service 'enra-hotplug@*.service' enra-hotplug-scan.service enra-dnsmasq.service enra-ap.service enra-network.service 2>/dev/null || true
    rm -f /run/enra/wifi-ready /run/enra/network-ready
}

remove_segment() {
    require_root remove-segment
    require_systemd
    [[ "$#" -eq 1 ]] || die "Usage: sudo enra remove-segment <ethernet-interface>"
    load_config
    [[ "$NETWORK_MODE" == "routed" ]] || die "Segment removal is only available in routed mode."
    systemctl is-active --quiet enra-network.service ||
        die "ENRA networking is stopped. Start ENRA before removing a segment."

    local iface="$1" index=-1 i excluded found=no answer pair pair_from pair_to
    local config_backup dnsmasq_backup expected_address
    local -a excluded_ifaces=() remaining_pairs=() remaining_reservations=()
    local access_rule access_iface
    local -a remaining_access_rules=()
    for ((i = 0; i < ${#SEGMENT_IFACES[@]}; i++)); do
        if [[ "${SEGMENT_IFACES[$i]}" == "$iface" ]]; then
            index="$i"
            break
        fi
    done
    local first_removable=1
    [[ "$ACCESS_MODE" != "wired" ]] || first_removable=0
    (( index >= first_removable )) ||
        die "$iface is not a removable segment in the current access mode."
    (( ${#SEGMENT_IFACES[@]} > 1 )) || die "At least one routed LAN segment must remain configured."

    read -r -p "Remove routed segment $iface and exclude it from automatic discovery? [y/N] " answer
    [[ "${answer:-}" =~ ^[Yy]$ ]] || {
        log "Segment removal cancelled."
        return 0
    }

    mkdir -p "$CONFIG_DIR"
    config_backup="$(mktemp "$CONFIG_DIR/.enra.conf.backup.XXXXXX")"
    dnsmasq_backup="$(mktemp "$CONFIG_DIR/.dnsmasq.conf.backup.XXXXXX")"
    cp -a "$CONFIG_FILE" "$config_backup"
    cp -a "$DNSMASQ_FILE" "$dnsmasq_backup"
    expected_address="${SEGMENT_GATEWAYS[$index]}/${SEGMENT_PREFIXES[$index]}"

    SEGMENT_IFACES=("${SEGMENT_IFACES[@]:0:index}" "${SEGMENT_IFACES[@]:$((index + 1))}")
    SEGMENT_MACS=("${SEGMENT_MACS[@]:0:index}" "${SEGMENT_MACS[@]:$((index + 1))}")
    SEGMENT_NAMES=("${SEGMENT_NAMES[@]:0:index}" "${SEGMENT_NAMES[@]:$((index + 1))}")
    SEGMENT_GATEWAYS=("${SEGMENT_GATEWAYS[@]:0:index}" "${SEGMENT_GATEWAYS[@]:$((index + 1))}")
    SEGMENT_PREFIXES=("${SEGMENT_PREFIXES[@]:0:index}" "${SEGMENT_PREFIXES[@]:$((index + 1))}")
    SEGMENT_NETWORKS=("${SEGMENT_NETWORKS[@]:0:index}" "${SEGMENT_NETWORKS[@]:$((index + 1))}")
    SEGMENT_DHCP_STARTS=("${SEGMENT_DHCP_STARTS[@]:0:index}" "${SEGMENT_DHCP_STARTS[@]:$((index + 1))}")
    SEGMENT_DHCP_ENDS=("${SEGMENT_DHCP_ENDS[@]:0:index}" "${SEGMENT_DHCP_ENDS[@]:$((index + 1))}")

    for pair in "${SEGMENT_ALLOW_PAIRS[@]}"; do
        IFS='|' read -r pair_from pair_to <<< "$pair"
        if [[ "$pair_from" != "$iface" && "$pair_to" != "$iface" ]]; then
            remaining_pairs+=("$pair")
        fi
    done
    SEGMENT_ALLOW_PAIRS=("${remaining_pairs[@]}")

    for access_rule in "${UPSTREAM_ACCESS_RULES[@]}"; do
        IFS='|' read -r _ access_iface <<< "$access_rule"
        [[ "$access_iface" != "$iface" ]] && remaining_access_rules+=("$access_rule")
    done
    UPSTREAM_ACCESS_RULES=("${remaining_access_rules[@]}")

    local reservation reservation_iface
    for reservation in "${DHCP_RESERVATIONS[@]}"; do
        IFS='|' read -r reservation_iface _ <<< "$reservation"
        [[ "$reservation_iface" != "$iface" ]] && remaining_reservations+=("$reservation")
    done
    DHCP_RESERVATIONS=("${remaining_reservations[@]}")

    SEGMENT_NAMES=()
    if [[ "$ACCESS_MODE" == "wifi" ]]; then
        SEGMENT_NAMES=("Wi-Fi")
        for ((i = 1; i < ${#SEGMENT_IFACES[@]}; i++)); do SEGMENT_NAMES+=("Ethernet $i"); done
    else
        for ((i = 0; i < ${#SEGMENT_IFACES[@]}; i++)); do SEGMENT_NAMES+=("Ethernet $((i + 1))"); done
    fi

    read -r -a excluded_ifaces <<< "${AUTO_UP_EXCLUDE//,/ }"
    for excluded in "${excluded_ifaces[@]}"; do
        [[ "$excluded" != "$iface" ]] || found=yes
    done
    if [[ "$found" == "no" ]]; then
        excluded_ifaces+=("$iface")
    fi
    AUTO_UP_EXCLUDE="${excluded_ifaces[*]}"

    if ! save_main_config || ! write_dnsmasq_config; then
        cp -a "$config_backup" "$CONFIG_FILE"
        cp -a "$dnsmasq_backup" "$DNSMASQ_FILE"
        rm -f "$config_backup" "$dnsmasq_backup"
        die "Could not save the segment removal. Previous configuration restored."
    fi

    if [[ -d "/sys/class/net/$iface" ]] &&
       ip -4 -o address show dev "$iface" 2>/dev/null |
           awk '{print $4}' | grep -Fxq "$expected_address"; then
        if ! ip address del "$expected_address" dev "$iface"; then
            cp -a "$config_backup" "$CONFIG_FILE"
            cp -a "$dnsmasq_backup" "$DNSMASQ_FILE"
            rm -f "$config_backup" "$dnsmasq_backup"
            die "Could not remove ENRA address $expected_address from $iface. Previous configuration restored."
        fi
    fi

    rm -f "/etc/systemd/network/00-enra-$iface.network"
    configure_network_manager
    configure_networkd_unmanaged
    if command -v nmcli >/dev/null 2>&1; then
        nmcli device set "$iface" managed yes >/dev/null 2>&1 || true
    fi
    if systemctl is-active --quiet systemd-networkd.service 2>/dev/null; then
        networkctl reload >/dev/null 2>&1 || true
        networkctl reconfigure "$iface" >/dev/null 2>&1 || true
    fi

    if ! systemctl restart enra-network.service ||
       ! systemctl restart enra-dnsmasq.service; then
        warn "Applying segment removal failed. Restoring the previous ENRA configuration."
        cp -a "$config_backup" "$CONFIG_FILE"
        cp -a "$dnsmasq_backup" "$DNSMASQ_FILE"
        load_config
        configure_network_manager
        configure_networkd_unmanaged
        systemctl restart enra-network.service || warn "Network rollback failed; inspect ENRA logs."
        systemctl restart enra-dnsmasq.service || warn "DHCP/DNS rollback failed; inspect ENRA logs."
        rm -f "$config_backup" "$dnsmasq_backup"
        die "Segment removal failed. The previous ENRA configuration was restored."
    fi

    rm -f "$config_backup" "$dnsmasq_backup"
    success "Removed Ethernet segment $iface."
    log "$iface was added to AUTO_UP_EXCLUDE to prevent automatic re-addition."
}
disable_services() {
    local -a units=()
    local unit
    for unit in enra-link-monitor.service enra-hotplug-scan.service enra-dnsmasq.service enra-ap.service enra-network.service enra-devices.service; do
        if systemctl cat "$unit" >/dev/null 2>&1; then
            units+=("$unit")
        fi
    done
    rm -f /etc/udev/rules.d/90-enra-hotplug.rules
    udevadm control --reload-rules 2>/dev/null || true
    systemctl stop 'enra-hotplug@*.service' "${units[@]}" 2>/dev/null || true
    rm -f /run/enra/wifi-ready /run/enra/network-ready
    if (("${#units[@]}" > 0)); then
        systemctl disable "${units[@]}" >/dev/null || true
    fi
}

disable() {
    require_root disable
    require_systemd
    disable_services
    success "ENRA services disabled and stopped."
    warn "Configuration and installed files were retained. Run 'sudo enra enable' to restore startup and hotplug handling."
}
enable() {
    require_root enable
    refresh
}
uninstall() {
    require_root uninstall
    require_systemd
    local answer path iface
    local -a networkd_ifaces=()
    for path in /etc/systemd/network/00-enra-*.network; do
        [[ -f "$path" ]] || continue
        iface="${path##*/00-enra-}"
        iface="${iface%.network}"
        networkd_ifaces+=("$iface")
    done
    read -r -p "Remove ENRA services, configuration, and installed commands? [y/N] " answer
    [[ "$answer" =~ ^[Yy]$ ]] || {
        log "Uninstall cancelled."
        return 0
    }

    disable_services
    rm -f /etc/systemd/system/enra-devices.service \
        /etc/systemd/system/enra-hotplug@.service \
        /etc/systemd/system/enra-hotplug-scan.service \
        /etc/systemd/system/enra-network.service \
        /etc/systemd/system/enra-ap.service \
        /etc/systemd/system/enra-dnsmasq.service \
        /etc/systemd/system/enra-link-monitor.service
    rm -f /etc/NetworkManager/conf.d/90-enra-unmanaged.conf
    rm -f /etc/systemd/network/00-enra-*.network
    rm -rf "$CONFIG_DIR" /run/enra
    rm -f /run/enra-dnsmasq.pid /run/lock/enra-hotplug.lock
    rm -f "$INSTALLED_SCRIPT" "$UPDATE_SCRIPT"

    if command -v nmcli >/dev/null 2>&1; then
        nmcli general reload >/dev/null 2>&1 || true
    fi
    if systemctl is-active --quiet systemd-networkd.service 2>/dev/null; then
        networkctl reload >/dev/null 2>&1 || true
        for iface in "${networkd_ifaces[@]}"; do
            networkctl reconfigure "$iface" >/dev/null 2>&1 || true
        done
    fi
    systemctl daemon-reload
    udevadm control --reload-rules 2>/dev/null || true
    success "ENRA services, configuration and installed commands were removed."
    warn "Any separately installed Wi-Fi DKMS driver was left intact."
}
config() {
    require_root config
    [[ -r "$CONFIG_FILE" ]] || die "ENRA is not configured. Run: sudo enra setup"

    local action="${1:-edit}" editor backup
    case "$action" in
        show)
            cat "$CONFIG_FILE"
            ;;
        path)
            printf '%s\n' "$CONFIG_FILE"
            ;;
        edit)
            backup="$CONFIG_FILE.$(date +%Y%m%d%H%M%S).bak"
            cp -a "$CONFIG_FILE" "$backup"

            if [[ -n "${VISUAL:-${EDITOR:-}}" ]]; then
                read -r -a editor <<< "${VISUAL:-${EDITOR:-}}"
                command -v "${editor[0]}" >/dev/null 2>&1 || die "Configured editor was not found: ${editor[0]}"
                "${editor[@]}" "$CONFIG_FILE"
            elif command -v nano >/dev/null 2>&1; then
                nano "$CONFIG_FILE"
            elif command -v vi >/dev/null 2>&1; then
                vi "$CONFIG_FILE"
            else
                die "No terminal editor found. Set EDITOR or install nano/vi."
            fi

            if ! bash -n "$CONFIG_FILE"; then
                cp -a "$backup" "$CONFIG_FILE"
                die "Invalid shell syntax. The previous configuration was restored from $backup."
            fi
            chmod 600 "$CONFIG_FILE"
            success "Configuration saved. Backup: $backup"
            warn "Generated hostapd/DNS settings are separate files. Rerun 'sudo enra setup' to rebuild the network configuration."
            ;;
        *)
            die "Usage: sudo enra /config [edit|show|path]"
            ;;
    esac
}
refresh() {
    require_root refresh
    require_systemd
    load_config
    if [[ "$ACCESS_MODE" == "wifi" ]]; then
        command -v hostapd >/dev/null 2>&1 || die "hostapd is missing. Run sudo enra setup."
    fi
    if [[ "$NETWORK_MODE" == "routed" ]]; then
        command -v dnsmasq >/dev/null 2>&1 || die "dnsmasq is missing. Run sudo enra setup."
    fi

    install_services
    systemctl unmask enra-devices.service enra-network.service enra-hotplug-scan.service enra-link-monitor.service
    if [[ "$ACCESS_MODE" == "wifi" ]]; then
        systemctl unmask enra-ap.service
    else
        systemctl disable --now enra-ap.service >/dev/null 2>&1 || true
    fi
    if [[ "$NETWORK_MODE" == "routed" ]]; then systemctl unmask enra-dnsmasq.service; fi
    systemctl daemon-reload
    local -a enable_units=(enra-devices.service enra-network.service enra-hotplug-scan.service enra-link-monitor.service)
    if [[ "$ACCESS_MODE" == "wifi" ]]; then enable_units+=(enra-ap.service); fi
    if [[ "$NETWORK_MODE" == "routed" ]]; then enable_units+=(enra-dnsmasq.service); fi
    systemctl enable "${enable_units[@]}"
    if [[ "$NETWORK_MODE" != "routed" ]]; then systemctl disable enra-dnsmasq.service >/dev/null 2>&1 || true; fi
    systemctl restart enra-devices.service
    if ! configured_interfaces_ready; then
        rm -f "$READY_MARKER"
        systemctl stop enra-hotplug-scan.service enra-dnsmasq.service enra-ap.service enra-network.service 2>/dev/null || true
        warn "ENRA files and systemd units were updated, but networking is waiting for a configured LAN interface."
        warn "Connect or restore the configured Ethernet network interface. The link monitor will start ENRA automatically when it appears."
        systemctl start enra-link-monitor.service
        return 0
    fi
    systemctl restart enra-network.service
    if [[ "$ACCESS_MODE" == "wifi" ]]; then
        systemctl reset-failed enra-ap.service 2>/dev/null || true
        systemctl restart enra-ap.service
        wait_for_ap_mode "$WIFI_IF" ||
            die "ENRA hostapd did not put $WIFI_IF into AP mode. Inspect: journalctl -u enra-ap.service -n 60 --no-pager"
    fi
    if [[ "$NETWORK_MODE" == "routed" ]]; then systemctl restart enra-dnsmasq.service; fi
    mkdir -p /run/enra
    touch "$READY_MARKER"
    systemctl start enra-link-monitor.service
    systemctl restart enra-hotplug-scan.service ||
        warn "Automatic NIC scan failed. Inspect journalctl -u enra-hotplug-scan.service."
    success "ENRA service definitions refreshed and services restarted."
}
update() {
    require_root update
    [[ -x "$UPDATE_SCRIPT" ]] || die "Update helper is missing. Run sudo ./install.sh or sudo ./update.sh from the ENRA repository."
    exec "$UPDATE_SCRIPT"
}
setup_hostname() {
    require_root setup-hostname
    command -v hostnamectl >/dev/null 2>&1 || die "hostnamectl is required to change the system hostname."

    local current target
    current="$(hostnamectl --static 2>/dev/null || hostname)"
    target="${1:-}"
    if [[ -z "$target" ]]; then
        read -r -p "New system hostname [$current]: " target
        target="${target:-$current}"
    fi
    [[ "$target" =~ ^[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?$ ]] ||
        die "Hostname must be 1-63 characters, start and end with a letter or number, and contain only letters, numbers or hyphens."
    [[ "$target" != "$current" ]] || {
        log "Hostname is already $current."
        return 0
    }

    hostnamectl set-hostname "$target" ||
        die "Could not set the system hostname to $target."
    success "System hostname changed from $current to $target."
    warn "This changes the Linux host's system hostname. It does not rename DHCP clients or change network interfaces."
}

setup_interface() (
    require_root setup-interface
    require_systemd
    [[ "$#" -eq 1 ]] || die "Usage: sudo enra setup interface <ethernet-interface>"
    load_config
    [[ "$NETWORK_MODE" == "routed" ]] ||
        die "Adding an ENRA-managed Ethernet segment requires Routed mode."
    local iface="$1" index
    [[ "$iface" =~ ^[[:alnum:]_.:-]{1,15}$ ]] || die "Invalid Linux interface name: $iface"
    ip link show dev "$iface" >/dev/null 2>&1 || die "Interface does not exist: $iface"
    [[ -e "/sys/class/net/$iface/device" ]] || die "$iface is not a hardware-backed Ethernet interface."
    [[ "$(cat "/sys/class/net/$iface/type" 2>/dev/null || echo 0)" == "1" ]] ||
        die "$iface is not an Ethernet interface."
    if iw dev 2>/dev/null | awk '$1 == "Interface" {print $2}' | grep -Fxq "$iface"; then
        die "$iface is a Wi-Fi interface. Use the Wi-Fi setup command instead."
    fi
    for ((index = 0; index < ${#SEGMENT_IFACES[@]}; index++)); do
        if [[ "$iface" == "${SEGMENT_IFACES[$index]}" ]]; then
            printf '%s is already configured as %s (%s).\n' "$iface" "${SEGMENT_NAMES[$index]}" "${SEGMENT_NETWORKS[$index]}"
            return 0
        fi
    done

    log "Adding $iface as a managed routed segment. Existing segments will be retained."
    ENRA_FORCE_HOTPLUG=yes "$SELF_PATH" hotplug-add "$iface"
    load_config
    for ((index = 0; index < ${#SEGMENT_IFACES[@]}; index++)); do
        if [[ "$iface" == "${SEGMENT_IFACES[$index]}" ]]; then
            success "Added $iface as ${SEGMENT_NAMES[$index]}."
            printf 'Gateway: %s/%s\nSubnet: %s\nDHCP: %s-%s\n' \
                "${SEGMENT_GATEWAYS[$index]}" "${SEGMENT_PREFIXES[$index]}" \
                "${SEGMENT_NETWORKS[$index]}" "${SEGMENT_DHCP_STARTS[$index]}" "${SEGMENT_DHCP_ENDS[$index]}"
            return 0
        fi
    done
    die "ENRA did not add $iface. Review the warnings above and run 'sudo enra logs'."
)

setup_segment() {
    local action="${1:-help}"
    shift || true
    case "$action" in
        add) setup_interface "$@" ;;
        remove) remove_segment "$@" ;;
        list)
            require_root setup-segment-list
            load_config
            [[ "$NETWORK_MODE" == "routed" ]] || die "Routed segments are only available in Routed mode."
            local i
            for ((i = 0; i < ${#SEGMENT_IFACES[@]}; i++)); do
                printf '%-16s %-12s %-18s %s\n' \
                    "${SEGMENT_IFACES[$i]}" "${SEGMENT_NAMES[$i]}" \
                    "${SEGMENT_GATEWAYS[$i]}" "${SEGMENT_NETWORKS[$i]}"
            done
            ;;
        *)
            printf 'Usage: sudo enra setup segment <add|remove|list> [interface]\n'
            return 2
            ;;
    esac
}

save_firewall_config() {
    local backup
    backup="$(mktemp "$CONFIG_DIR/.enra-firewall.backup.XXXXXX")"
    cp -a "$CONFIG_FILE" "$backup"
    if ! save_main_config; then
        cp -a "$backup" "$CONFIG_FILE"
        rm -f "$backup"
        die "Could not save ENRA firewall settings. Previous configuration restored."
    fi
    if systemctl is-active --quiet enra-network.service; then
        if ! systemctl restart enra-network.service; then
            warn "Firewall update failed. Restoring the previous policy."
            cp -a "$backup" "$CONFIG_FILE"
            load_config
            systemctl restart enra-network.service ||
                warn "Firewall rollback failed. Inspect 'sudo enra logs' and 'sudo nft list table inet enra'."
            rm -f "$backup"
            die "Firewall update failed. Previous configuration was restored where possible."
        fi
    fi
    rm -f "$backup"
}

setup_firewall() {
    require_root setup-firewall
    require_systemd
    load_config
    [[ "$NETWORK_MODE" == "routed" ]] || die "Segment firewall controls require Routed mode."
    local action="${1:-status}" first="${2:-}" second="${3:-}" pair tmp i found=no
    local iface configured existing
    local -a updated_pairs=()

    case "$action" in
        status)
            printf 'Global inter-segment access: %s\n' "$ALLOW_INTER_SEGMENT_TRAFFIC"
            if [[ "$ALLOW_INTER_SEGMENT_TRAFFIC" == "true" ]]; then
                printf 'All routed segments can communicate with one another.\n'
            elif (( ${#SEGMENT_ALLOW_PAIRS[@]} == 0 )); then
                printf 'No inter-segment communication is allowed.\n'
            else
                printf 'Allowed bidirectional segment pairs:\n'
                for pair in "${SEGMENT_ALLOW_PAIRS[@]}"; do printf '  %s\n' "$pair"; done
            fi
            ;;
        allow|deny)
            [[ "$#" -eq 3 ]] || die "Usage: sudo enra setup firewall $action <interface-a> <interface-b>"
            [[ "$first" =~ ^[[:alnum:]_.:-]{1,15}$ && "$second" =~ ^[[:alnum:]_.:-]{1,15}$ ]] ||
                die "Invalid interface name."
            [[ "$first" != "$second" ]] || die "Choose two different segments."
            for iface in "$first" "$second"; do
                found=no
                for configured in "${SEGMENT_IFACES[@]}"; do
                    [[ "$configured" != "$iface" ]] || found=yes
                done
                [[ "$found" == "yes" ]] || die "$iface is not a configured ENRA segment."
            done
            if [[ "$first" > "$second" ]]; then tmp="$first"; first="$second"; second="$tmp"; fi
            pair="$first|$second"
            if [[ "$action" == "allow" ]]; then
                ALLOW_INTER_SEGMENT_TRAFFIC=false
                found=no
                for existing in "${SEGMENT_ALLOW_PAIRS[@]}"; do
                    [[ "$existing" != "$pair" ]] || found=yes
                done
                [[ "$found" == "yes" ]] || SEGMENT_ALLOW_PAIRS+=("$pair")
                save_firewall_config
                success "Allowed bidirectional traffic between $first and $second."
            else
                [[ "$ALLOW_INTER_SEGMENT_TRAFFIC" != "true" ]] ||
                    die "Global allow-all is active. Run 'sudo enra setup firewall restrict' first."
                for existing in "${SEGMENT_ALLOW_PAIRS[@]}"; do
                    [[ "$existing" == "$pair" ]] || updated_pairs+=("$existing")
                done
                SEGMENT_ALLOW_PAIRS=("${updated_pairs[@]}")
                save_firewall_config
                success "Removed the allow rule between $first and $second."
            fi
            ;;
        allow-all)
            ALLOW_INTER_SEGMENT_TRAFFIC=true
            save_firewall_config
            success "All routed segments can now communicate with each other."
            ;;
        restrict)
            ALLOW_INTER_SEGMENT_TRAFFIC=false
            save_firewall_config
            success "Allow-list mode enabled. Only explicitly allowed segment pairs can communicate."
            ;;
        isolate)
            ALLOW_INTER_SEGMENT_TRAFFIC=false
            SEGMENT_ALLOW_PAIRS=()
            save_firewall_config
            success "All routed segments are isolated from one another."
            ;;
        *)
            printf 'Usage:\n'
            printf '  sudo enra setup firewall status\n'
            printf '  sudo enra setup firewall allow <interface-a> <interface-b>\n'
            printf '  sudo enra setup firewall deny <interface-a> <interface-b>\n'
            printf '  sudo enra setup firewall restrict|allow-all|isolate\n'
            return 2
            ;;
    esac
}

rebind_upstream_access_interface() {
    local old_iface="$1" new_iface="$2" access_rule source iface destination protocol port
    local -a updated_rules=()
    [[ -n "$old_iface" && -n "$new_iface" && "$old_iface" != "$new_iface" ]] || return 0
    for access_rule in "${UPSTREAM_ACCESS_RULES[@]}"; do
        IFS='|' read -r source iface destination protocol port <<< "$access_rule"
        [[ "$iface" != "$old_iface" ]] || iface="$new_iface"
        updated_rules+=("$source|$iface|$destination|$protocol|$port")
    done
    UPSTREAM_ACCESS_RULES=("${updated_rules[@]}")
}

save_access_config() {
    local backup
    backup="$(mktemp "$CONFIG_DIR/.enra-access.backup.XXXXXX")"
    cp -a "$CONFIG_FILE" "$backup"
    if ! save_main_config; then
        cp -a "$backup" "$CONFIG_FILE"
        rm -f "$backup"
        die "Could not save upstream access rules. Previous configuration restored."
    fi
    if systemctl is-active --quiet enra-network.service; then
        if ! systemctl restart enra-network.service; then
            warn "Applying upstream access rules failed. Restoring the previous policy."
            cp -a "$backup" "$CONFIG_FILE"
            load_config
            systemctl restart enra-network.service ||
                warn "Firewall rollback failed. Inspect 'sudo enra logs' and 'sudo nft list table inet enra'."
            rm -f "$backup"
            die "Upstream access update failed. Previous configuration was restored where possible."
        fi
    fi
    rm -f "$backup"
}

setup_access() {
    require_root setup-access
    require_systemd
    load_config
    [[ "$NETWORK_MODE" == "routed" ]] || die "Upstream device access rules require Routed mode."
    local action="${1:-list}" source="" iface="" destination="" protocol="" port="-" access_rule existing route_iface found=no segment_index=-1 i description
    local -a updated_rules=()
    shift || true
    case "$action" in
        list)
            [[ "$#" -eq 0 ]] || die "Usage: sudo enra setup access list"
            printf '%-16s %-14s %-16s %-8s %s\n' "SOURCE IP" "SEGMENT" "DESTINATION" "PROTOCOL" "PORT"
            for access_rule in "${UPSTREAM_ACCESS_RULES[@]}"; do
                IFS='|' read -r source iface destination protocol port <<< "$access_rule"
                printf '%-16s %-14s %-16s %-8s %s\n' "$source" "$iface" "$destination" "$protocol" "${port:--}"
            done
            (( ${#UPSTREAM_ACCESS_RULES[@]} > 0 )) || log "No upstream device access rules configured."
            ;;
        allow|remove|deny)
            source="${1:-}" iface="${2:-}" destination="${3:-}" protocol="${4:-}"
            protocol="${protocol,,}"
            [[ -n "$source" && -n "$iface" && -n "$destination" && -n "$protocol" ]] ||
                die "Usage: sudo enra setup access allow <source-ip> <segment-interface> <destination-ip> <tcp|udp> <port> | icmp"
            case "$protocol" in
                tcp|udp)
                    [[ "$#" -eq 5 ]] || die "TCP/UDP rules require a destination port."
                    port="${5:-}"
                    [[ "$port" =~ ^[0-9]+$ ]] && (( 10#$port >= 1 && 10#$port <= 65535 )) ||
                        die "Destination port must be between 1 and 65535."
                    port="$((10#$port))"
                    ;;
                icmp)
                    [[ "$#" -eq 4 ]] || die "ICMP rules do not take a port."
                    port="-"
                    ;;
                *)
                    die "Protocol must be tcp, udp or icmp."
                    ;;
            esac
            if ! python3 - "$source" <<'PY'
import ipaddress, sys
try:
    address = ipaddress.IPv4Address(sys.argv[1])
    if address.is_multicast or address.is_unspecified or address.is_loopback or address.is_link_local:
        raise ValueError()
except ValueError:
    raise SystemExit(1)
PY
            then
                die "Source must be a usable unicast IPv4 address."
            fi
            [[ "$iface" =~ ^[[:alnum:]_.:-]{1,15}$ ]] || die "Invalid segment interface: $iface"
            for ((i = 0; i < ${#SEGMENT_IFACES[@]}; i++)); do
                if [[ "$iface" == "${SEGMENT_IFACES[$i]}" ]]; then found=yes; segment_index="$i"; fi
            done
            [[ "$found" == "yes" ]] || die "$iface is not a configured ENRA segment."
            if ! python3 - "$destination" "${SEGMENT_NETWORKS[$segment_index]}" "${SEGMENT_GATEWAYS[$segment_index]}" <<'PY'
import ipaddress, sys
try:
    destination = ipaddress.IPv4Address(sys.argv[1])
    network = ipaddress.IPv4Network(sys.argv[2], strict=False)
    gateway = ipaddress.IPv4Address(sys.argv[3])
    if destination not in network or destination in (network.network_address, network.broadcast_address, gateway):
        raise ValueError()
except ValueError:
    raise SystemExit(1)
PY
            then
                die "Destination must be a usable host address inside the selected ENRA segment."
            fi
            route_iface="$(ip -4 route get "$source" 2>/dev/null | awk '{for (i=1;i<=NF;i++) if ($i=="dev") {print $(i+1); exit}}')"
            [[ "$route_iface" == "$UPLINK_IF" ]] ||
                die "$source is not reachable through ENRA's upstream interface ($UPLINK_IF)."
            access_rule="$source|$iface|$destination|$protocol|$port"
            if [[ "$action" == "allow" ]]; then
                for existing in "${UPSTREAM_ACCESS_RULES[@]}"; do
                    [[ "$existing" != "$access_rule" ]] || die "This upstream access rule already exists."
                done
                UPSTREAM_ACCESS_RULES+=("$access_rule")
                save_access_config
                description="$protocol"
                [[ "$port" == "-" ]] || description+="/$port"
                success "Allowed $source to reach $destination on $iface using $description."
            else
                found=no
                for existing in "${UPSTREAM_ACCESS_RULES[@]}"; do
                    if [[ "$existing" == "$access_rule" ]]; then found=yes; else updated_rules+=("$existing"); fi
                done
                [[ "$found" == "yes" ]] || die "No matching upstream access rule exists."
                UPSTREAM_ACCESS_RULES=("${updated_rules[@]}")
                save_access_config
                success "Removed upstream access rule for $source to $destination ($protocol $port)."
            fi
            ;;
        *)
            printf 'Usage:\n'
            printf '  sudo enra setup access list\n'
            printf '  sudo enra setup access allow <source-ip> <segment-interface> <destination-ip> <tcp|udp> <port>\n'
            printf '  sudo enra setup access allow <source-ip> <segment-interface> <destination-ip> icmp\n'
            printf '  sudo enra setup access remove <source-ip> <segment-interface> <destination-ip> <tcp|udp> <port> | icmp\n'
            return 2
            ;;
    esac
}

setup_dhcp() {
    require_root setup-dhcp
    require_systemd
    load_config
    [[ "$NETWORK_MODE" == "routed" ]] || die "DHCP reservations require Routed mode."
    local action="${1:-list}" iface="${2:-}" mac="${3:-}" address="${4:-}" hostname="${5:--}"
    local reservation old_iface old_mac old_ip old_hostname found=no
    local -a updated=()
    case "$action" in
        list)
            printf '%-14s %-18s %-16s %s\n' "SEGMENT" "MAC ADDRESS" "IP ADDRESS" "HOSTNAME"
            for reservation in "${DHCP_RESERVATIONS[@]}"; do
                IFS='|' read -r old_iface old_mac old_ip old_hostname <<< "$reservation"
                printf '%-14s %-18s %-16s %s\n' "$old_iface" "$old_mac" "$old_ip" "${old_hostname:--}"
            done
            (( ${#DHCP_RESERVATIONS[@]} > 0 )) || log "No DHCP reservations configured."
            ;;
        reserve)
            [[ "$#" -ge 4 && "$#" -le 5 ]] || die "Usage: sudo enra setup dhcp reserve <segment-interface> <MAC> <IPv4> [hostname]"
            found=no
            local segment_index=-1 i
            for ((i = 0; i < ${#SEGMENT_IFACES[@]}; i++)); do
                if [[ "$iface" == "${SEGMENT_IFACES[$i]}" ]]; then found=yes; segment_index="$i"; fi
            done
            [[ "$found" == "yes" ]] || die "$iface is not a configured ENRA segment. Run: sudo enra setup segment list"
            mac="${mac,,}"
            [[ "$mac" =~ ^([[:xdigit:]]{2}:){5}[[:xdigit:]]{2}$ ]] || die "Invalid MAC address: $mac"
            python3 -c 'import ipaddress,sys; ipaddress.IPv4Address(sys.argv[1])' "$address" >/dev/null 2>&1 ||
                die "Invalid IPv4 address: $address"
            python3 -c 'import ipaddress,sys; n=ipaddress.ip_network(sys.argv[1], strict=False); a=ipaddress.ip_address(sys.argv[2]); sys.exit(0 if a in n and a != n.network_address and a != n.broadcast_address else 1)' "${SEGMENT_NETWORKS[$segment_index]}" "$address" ||
                die "$address is not a usable address inside ${SEGMENT_NETWORKS[$segment_index]}."
            [[ "$address" != "${SEGMENT_GATEWAYS[$segment_index]}" ]] || die "$address is the segment gateway and cannot be reserved."
            [[ "$hostname" == "-" || "$hostname" =~ ^[A-Za-z0-9]([A-Za-z0-9.-]{0,61}[A-Za-z0-9])?$ ]] ||
                die "Invalid hostname. Use letters, numbers, dots and hyphens."
            for reservation in "${DHCP_RESERVATIONS[@]}"; do
                IFS='|' read -r old_iface old_mac old_ip old_hostname <<< "$reservation"
                [[ "$old_mac" != "$mac" ]] || die "$mac already has a DHCP reservation ($old_ip on $old_iface). Remove it first."
                [[ "$old_ip" != "$address" ]] || die "$address is already reserved for $old_mac."
            done
            local config_backup dns_backup
            config_backup="$(mktemp "$CONFIG_DIR/.enra-dhcp.backup.XXXXXX")"
            dns_backup="$(mktemp "$CONFIG_DIR/.dnsmasq.backup.XXXXXX")"
            cp -a "$CONFIG_FILE" "$config_backup"
            cp -a "$DNSMASQ_FILE" "$dns_backup"
            DHCP_RESERVATIONS+=("$iface|$mac|$address|$hostname")
            if ! save_main_config || ! write_dnsmasq_config || ! dnsmasq --test --conf-file="$DNSMASQ_FILE" >/dev/null 2>&1 || ! systemctl restart enra-dnsmasq.service; then
                cp -a "$config_backup" "$CONFIG_FILE"
                cp -a "$dns_backup" "$DNSMASQ_FILE"
                systemctl restart enra-dnsmasq.service >/dev/null 2>&1 || true
                rm -f "$config_backup" "$dns_backup"
                die "DHCP reservation failed. Previous configuration was restored."
            fi
            rm -f "$config_backup" "$dns_backup"
            success "Reserved $address for $mac on $iface."
            ;;
        remove)
            [[ "$#" -eq 2 ]] || die "Usage: sudo enra setup dhcp remove <MAC>"
            mac="${iface,,}"
            [[ "$mac" =~ ^([[:xdigit:]]{2}:){5}[[:xdigit:]]{2}$ ]] || die "Invalid MAC address: $mac"
            for reservation in "${DHCP_RESERVATIONS[@]}"; do
                IFS='|' read -r old_iface old_mac old_ip old_hostname <<< "$reservation"
                if [[ "$old_mac" == "$mac" ]]; then found=yes; else updated+=("$reservation"); fi
            done
            [[ "$found" == "yes" ]] || die "No DHCP reservation found for $mac."
            local config_backup dns_backup
            config_backup="$(mktemp "$CONFIG_DIR/.enra-dhcp.backup.XXXXXX")"
            dns_backup="$(mktemp "$CONFIG_DIR/.dnsmasq.backup.XXXXXX")"
            cp -a "$CONFIG_FILE" "$config_backup"
            cp -a "$DNSMASQ_FILE" "$dns_backup"
            DHCP_RESERVATIONS=("${updated[@]}")
            if ! save_main_config || ! write_dnsmasq_config || ! dnsmasq --test --conf-file="$DNSMASQ_FILE" >/dev/null 2>&1 || ! systemctl restart enra-dnsmasq.service; then
                cp -a "$config_backup" "$CONFIG_FILE"
                cp -a "$dns_backup" "$DNSMASQ_FILE"
                systemctl restart enra-dnsmasq.service >/dev/null 2>&1 || true
                rm -f "$config_backup" "$dns_backup"
                die "Removing DHCP reservation failed. Previous configuration was restored."
            fi
            rm -f "$config_backup" "$dns_backup"
            success "Removed DHCP reservation for $mac."
            ;;
        *)
            printf 'Usage:\n  sudo enra setup dhcp list\n  sudo enra setup dhcp reserve <segment> <MAC> <IPv4> [hostname]\n  sudo enra setup dhcp remove <MAC>\n'
            return 2
            ;;
    esac
}


setup_wifi() {
    require_root setup-wifi
    require_systemd
    load_config
    [[ "$ACCESS_MODE" == "wifi" ]] || die "Wi-Fi settings are unavailable in wired-only mode. Run 'sudo enra setup' to switch access modes."
    configure_radio
    configure_security
    write_configuration
    systemctl restart enra-ap.service ||
        die "Could not restart the ENRA access point. Inspect 'sudo enra logs'."
    wait_for_ap_mode "$WIFI_IF" ||
        die "hostapd did not return $WIFI_IF to AP mode. Inspect 'sudo enra logs'."
    success "Wi-Fi settings updated. Network segments and their IP ranges were left unchanged."
}

setup_dns() {
    require_root setup-dns
    require_systemd
    load_config
    [[ "$NETWORK_MODE" == "routed" ]] || die "DNS settings for routed clients require Routed mode."
    local server="${1:-}"
    if [[ -z "$server" ]]; then
        read -r -p "Upstream DNS server [$DNS_UPSTREAM]: " server
        server="${server:-$DNS_UPSTREAM}"
    fi
    python3 -c 'import ipaddress,sys; ipaddress.IPv4Address(sys.argv[1])' "$server" >/dev/null 2>&1 ||
        die "Enter a valid IPv4 DNS server address."
    local config_backup dns_backup
    config_backup="$(mktemp "$CONFIG_DIR/.enra-dns.backup.XXXXXX")"
    dns_backup="$(mktemp "$CONFIG_DIR/.dnsmasq.backup.XXXXXX")"
    cp -a "$CONFIG_FILE" "$config_backup"
    cp -a "$DNSMASQ_FILE" "$dns_backup"
    DNS_UPSTREAM="$server"
    if ! save_main_config || ! write_dnsmasq_config || ! systemctl restart enra-dnsmasq.service; then
        cp -a "$config_backup" "$CONFIG_FILE"
        cp -a "$dns_backup" "$DNSMASQ_FILE"
        systemctl restart enra-dnsmasq.service >/dev/null 2>&1 || true
        rm -f "$config_backup" "$dns_backup"
        die "DNS update failed. Previous configuration was restored."
    fi
    rm -f "$config_backup" "$dns_backup"
    success "ENRA upstream DNS changed to $server. Network segments were left unchanged."
}

setup() {
    local action="${1:-full}"
    shift || true
    case "$action" in
        full|wizard) setup_full ;;
        hostname) setup_hostname "$@" ;;
        interface) setup_interface "$@" ;;
        segment) setup_segment "$@" ;;
        firewall) setup_firewall "$@" ;;
        access) setup_access "$@" ;;
        wifi) setup_wifi ;;
        dns) setup_dns "$@" ;;
        dhcp) setup_dhcp "$@" ;;
        *)
            if [[ "$#" -eq 0 ]] && ip link show dev "$action" >/dev/null 2>&1; then
                setup_interface "$action"
            else
                printf 'Unknown setup target: %s\n' "$action" >&2
                printf 'Use: sudo enra setup [full|hostname|interface|segment|firewall|access|wifi|dns|dhcp]\n' >&2
                return 2
            fi
            ;;
    esac
}

usage() {
    cat <<'EOF'
ENRA - espress0's Network Routing Architecture

Usage:
  sudo enra setup                         Run the full interactive setup wizard
  sudo enra setup hostname [name]         Change the Linux host hostname
  sudo enra setup interface <iface>       Add one Ethernet interface as a routed segment
  sudo enra setup <iface>                 Shortcut for adding a routed Ethernet segment
  sudo enra setup segment <add|remove|list> [iface]
  sudo enra setup firewall <action>       Manage inter-segment access rules
  sudo enra setup access <action>         Manage upstream-to-device access rules
  sudo enra setup wifi                    Reconfigure Wi-Fi without changing segments
  sudo enra setup dns [IPv4]              Change the DNS resolver for routed clients
  sudo enra setup dhcp <list|reserve|remove> Manage static DHCP reservations
  sudo enra devices                       Show connected and recently leased devices
  sudo enra devices scan [IPv4-address]   Actively scan ENRA LANs using ARP
  sudo enra doctor                        Run configuration and service diagnostics
  sudo enra help                          Show this help
  sudo enra status      Show configuration and service health
  sudo enra /validate   Check configuration, interfaces, firewall and services
  sudo enra preflight   Check whether required interfaces are available
  sudo enra ap-check    Verify that the Wi-Fi driver can switch into AP mode
  sudo enra reconcile   Reconcile ENRA services with currently connected hardware
  sudo enra /config     Edit the main ENRA configuration
  sudo enra /config show  Print the main ENRA configuration
  sudo enra update      Download and install the latest GitHub version
  sudo enra start       Start ENRA services
  sudo enra stop        Stop ENRA services for the current session
  sudo enra disable     Stop services and disable boot/hotplug startup
  sudo enra enable      Re-enable services and boot/hotplug startup
  sudo enra uninstall   Remove ENRA (asks for confirmation)
  sudo enra remove-segment <iface> Remove an Ethernet segment safely
  sudo enra logs        Show ENRA service logs

Automatic interfaces:
  ENRA monitors adapter hotplug and Ethernet carrier changes automatically.
  WIFI_MAC and UPLINK_MAC identify adapters across interface renames.
  Set AUTO_DISCOVER_WIFI=false to require the originally selected Wi-Fi adapter.
  ENRA brings up detected hardware-backed network interfaces at boot.
  Set AUTO_UP_INTERFACES=false in /etc/enra/enra.conf to disable link bring-up.
  Set AUTO_ADD_INTERFACES=false to disable automatic routed NIC integration.
  Set AUTO_UP_EXCLUDE="ens38 wlan1" to leave selected interfaces untouched.
  Automatic segment integration is routed-mode only and requires an unconfigured
  Ethernet NIC with no existing IP, master or default route.
  ENRA assigns a free /24 subnet, DHCP, NAT and segment isolation.

Network modes:
  bridge              Bridge Wi-Fi clients to an existing LAN/router
  routed              Create isolated IPv4 segments with DHCP and NAT

Security:
  WPA3-Personal       SAE with required PMF
  WPA2-Personal       PSK with AES/CCMP
  Transition          WPA2/WPA3 mixed authentication

Supported package families: Debian/Ubuntu, Fedora/RHEL, Arch and openSUSE.
systemd and a wireless driver with AP-mode support are required.
EOF
}

if [[ "${ENRA_SOURCE_ONLY:-false}" != "true" ]]; then
SELF_PATH="$(readlink -f "$0")"
ACTION="${1:-help}"
case "$ACTION" in
    setup) setup "${@:2}" ;;
    status) status ;;
    devices) devices "${@:2}" ;;
    doctor) validate ;;
    dhcp) setup_dhcp "${@:2}" ;;

    preflight) preflight ;;
    reconcile) reconcile ;;
    monitor-links) monitor_links ;;
    validate|/validate) validate ;;
    config|/config) config "${@:2}" ;;
    update) update ;;
    refresh) refresh ;;
    logs) logs ;;
    start) start ;;
    stop) stop ;;
    disable) disable ;;
    enable) enable ;;
    uninstall) uninstall ;;
    remove-segment) remove_segment "${@:2}" ;;
    devices-up) devices_up ;;
    hotplug-add) hotplug_add "${@:2}" ;;
    hotplug-scan) scan_new_interfaces ;;
    network-up) network_up ;;
    network-down) network_down ;;
    driver-load) driver_load ;;
    ap-check)
        require_root ap-check
        load_config
        check_ap_mode "$WIFI_IF"
        ;;
    help|-h|--help) usage ;;
    *) usage; die "Unknown command: $ACTION" ;;
esac
fi
\n        '
    done

    install -d -m 700 /run/enra
    if [[ ! -f /run/enra/ip_forward.previous ]]; then
        sysctl -n net.ipv4.ip_forward > /run/enra/ip_forward.previous
        chmod 600 /run/enra/ip_forward.previous
    fi
    sysctl -w net.ipv4.ip_forward=1 >/dev/null

    if nft list table inet enra >/dev/null 2>&1; then
        [[ -f /run/enra/nft-table-owned ]] ||
            die "The nftables table inet enra already exists and is not owned by this ENRA instance. Inspect it before continuing."
        nft delete table inet enra
        rm -f /run/enra/nft-table-owned
    fi

    nft -f - <<EOF
table inet enra {
    chain forward {
        type filter hook forward priority filter; policy accept;
        $anti_spoof_rules
        iifname { $segment_if_set } oifname "$UPLINK_IF" meta nfproto ipv4 accept
        $inter_segment_rule
        iifname "$UPLINK_IF" oifname { $segment_if_set } meta nfproto ipv4 ct state { established, related } ct direction reply accept
        iifname { $segment_if_set } drop
        oifname { $segment_if_set } drop
    }
    chain postrouting {
        type nat hook postrouting priority srcnat; policy accept;
        oifname "$UPLINK_IF" ip saddr { $segment_network_set } masquerade
    }
}
EOF
    touch /run/enra/nft-table-owned
    chmod 600 /run/enra/nft-table-owned
}

network_down() {
    require_root network-down
    load_config
    if [[ "$NETWORK_MODE" == "bridge" ]]; then
        if [[ -L "/sys/class/net/$UPLINK_IF/master" ]]; then
            ip link set dev "$UPLINK_IF" nomaster || true
        fi
        if [[ -d "/sys/class/net/$BRIDGE_IF/bridge" ]]; then
            if ip link show dev "$UPLINK_IF" >/dev/null 2>&1; then
                move_global_addresses "$BRIDGE_IF" "$UPLINK_IF" ||
                    warn "Could not restore all bridge IP addresses to $UPLINK_IF while stopping ENRA."
            fi
            ip link set dev "$BRIDGE_IF" down || true
            ip link delete dev "$BRIDGE_IF" type bridge || true
        fi
    else
        if [[ -f /run/enra/nft-table-owned ]]; then
            nft list table inet enra >/dev/null 2>&1 && nft delete table inet enra || true
            rm -f /run/enra/nft-table-owned
        fi
        local iface i
        for ((i = 0; i < ${#SEGMENT_IFACES[@]}; i++)); do
            iface="${SEGMENT_IFACES[$i]}"
            ip address del "${SEGMENT_GATEWAYS[$i]}/${SEGMENT_PREFIXES[$i]}" dev "$iface" 2>/dev/null || true
        done
        if [[ -f /run/enra/ip_forward.previous ]]; then
            local previous_forward
            previous_forward="$(cat /run/enra/ip_forward.previous)"
            if [[ "$previous_forward" == "0" || "$previous_forward" == "1" ]]; then
                sysctl -w "net.ipv4.ip_forward=$previous_forward" >/dev/null || true
            fi
            rm -f /run/enra/ip_forward.previous
        fi
    fi
}

release_previous_bridge_for_routed_mode() {
    [[ "$PREVIOUS_NETWORK_MODE" == "bridge" && "$NETWORK_MODE" == "routed" ]] || return 0

    local previous_iface="$PREVIOUS_BRIDGE_UPLINK_IF"
    local segment_iface address family previous_iface_is_segment=no master

    [[ -n "$previous_iface" ]] || die "The previous bridge uplink is not recorded."
    [[ -d "/sys/class/net/$previous_iface" ]] || die "The previous bridge adapter $previous_iface is missing. Reconnect it before switching to routed mode."

    for segment_iface in "${SEGMENT_IFACES[@]}"; do
        if [[ "$segment_iface" == "$previous_iface" ]]; then
            previous_iface_is_segment=yes
            break
        fi
    done

    log "Releasing the previous bridge before applying routed networking."
    systemctl stop enra-link-monitor.service enra-ap.service enra-dnsmasq.service 2>/dev/null || true
    systemctl stop enra-network.service ||
        die "Could not stop the previous ENRA bridge. Inspect: journalctl -u enra-network.service -n 60 --no-pager"

    # Handle a bridge left behind when its network service was already inactive.
    if [[ -d "/sys/class/net/$BRIDGE_IF/bridge" ]]; then
        if [[ -L "/sys/class/net/$previous_iface/master" ]]; then
            master="$(basename "$(readlink -f "/sys/class/net/$previous_iface/master")")"
            [[ "$master" == "$BRIDGE_IF" ]] ||
                die "$previous_iface is attached to unexpected master $master."
            ip link set dev "$previous_iface" nomaster ||
                die "Could not detach $previous_iface from $BRIDGE_IF."
        fi
        move_global_addresses "$BRIDGE_IF" "$previous_iface" ||
            die "Could not move the previous bridge addresses back to $previous_iface."
        ip link set dev "$BRIDGE_IF" down ||
            die "Could not bring down the previous ENRA bridge."
        ip link delete dev "$BRIDGE_IF" type bridge ||
            die "Could not remove the previous ENRA bridge."
    fi

    if [[ "$previous_iface_is_segment" == "yes" ]]; then
        for address in "${PREVIOUS_BRIDGE_ADDRESSES[@]}"; do
            if [[ "$address" == *:* ]]; then
                family="-6"
            else
                family="-4"
            fi
            ip "$family" address del "$address" dev "$previous_iface" 2>/dev/null || true
        done
        if ip -o address show dev "$previous_iface" scope global 2>/dev/null | grep -q .; then
            die "$previous_iface still has a global IP address. Remove it before using the adapter as a routed segment."
        fi
    fi

    [[ ! -L "/sys/class/net/$previous_iface/master" ]] ||
        die "$previous_iface is still attached to a bridge/master."
    success "Previous bridge released. Routed networking can now use its Ethernet adapter."
}
driver_load() {
    require_root driver-load
    load_config
    if command -v rfkill >/dev/null 2>&1; then
        rfkill unblock wifi >/dev/null 2>&1 || true
    fi
    if [[ -n "$DRIVER_MODULE" ]]; then modprobe "$DRIVER_MODULE"; fi
    local remaining=20
    while (( remaining > 0 )); do
        iw dev | awk '$1 == "Interface" {print $2}' | grep -Fxq "$WIFI_IF" && return 0
        remaining=$((remaining - 1))
        sleep 1
    done
    die "Wireless interface $WIFI_IF did not appear."
}

arp_scan_interface() {
    local iface="$1" network="$2" source_ip="$3" dhcp_start="$4" dhcp_end="$5" target="$6"
    python3 - "$iface" "$network" "$source_ip" "$dhcp_start" "$dhcp_end" "$target" <<'PY'
import ipaddress
import select
import socket
import struct
import sys
import time

iface, network_text, source_text, dhcp_start_text, dhcp_end_text, target_text = sys.argv[1:]
try:
    network = ipaddress.IPv4Network(network_text, strict=False)
    source = ipaddress.IPv4Address(source_text)
    source_mac = bytes.fromhex(open(f"/sys/class/net/{iface}/address", encoding="ascii").read().strip().replace(":", ""))
    if len(source_mac) != 6:
        raise ValueError(f"Invalid MAC address on {iface}")
    if target_text:
        targets = [ipaddress.IPv4Address(target_text)]
    elif network.num_addresses <= 4096:
        targets = list(network.hosts())
    else:
        first = ipaddress.IPv4Address(dhcp_start_text)
        last = ipaddress.IPv4Address(dhcp_end_text)
        if first not in network or last not in network or first > last:
            raise ValueError(f"{network} is too large to scan safely and its DHCP range is invalid")
        print(f"Subnet {network} is large; scanning its configured DHCP pool only.", file=sys.stderr)
        targets = [ipaddress.IPv4Address(value) for value in range(int(first), int(last) + 1)]
except (OSError, ValueError) as error:
    print(f"ARP scan on {iface}: {error}", file=sys.stderr)
    raise SystemExit(1)

targets = [address for address in targets if address != source]
if not targets:
    raise SystemExit(0)

ethernet_broadcast = b"\xff" * 6
zero_mac = b"\x00" * 6
ethertype_arp = b"\x08\x06"
arp_socket = None
try:
    arp_socket = socket.socket(socket.AF_PACKET, socket.SOCK_RAW, socket.htons(0x0806))
    arp_socket.bind((iface, socket.htons(0x0806)))
    for address in targets:
        arp_payload = struct.pack(
            "!HHBBH6s4s6s4s",
            1, 0x0800, 6, 4, 1, source_mac, source.packed, zero_mac, address.packed
        )
        arp_socket.send(ethernet_broadcast + source_mac + ethertype_arp + arp_payload)

    found = {}
    deadline = time.monotonic() + 1.5
    while True:
        remaining = deadline - time.monotonic()
        if remaining <= 0:
            break
        readable, _, _ = select.select([arp_socket], [], [], remaining)
        if not readable:
            break
        packet = arp_socket.recv(2048)
        if len(packet) < 42 or packet[12:14] != ethertype_arp:
            continue
        try:
            hardware, protocol, hardware_len, protocol_len, operation, sender_mac, sender_ip, target_mac, target_ip = struct.unpack(
                "!HHBBH6s4s6s4s", packet[14:42]
            )
        except struct.error:
            continue
        if hardware != 1 or protocol != 0x0800 or hardware_len != 6 or protocol_len != 4 or operation != 2:
            continue
        if target_mac != source_mac or target_ip != source.packed:
            continue
        address = ipaddress.IPv4Address(sender_ip)
        if target_text and str(address) != target_text:
            continue
        if not target_text and address not in network:
            continue
        mac = ":".join(f"{part:02x}" for part in sender_mac)
        found[str(address)] = mac

    for address, mac in sorted(found.items(), key=lambda item: ipaddress.IPv4Address(item[0])):
        print(address, mac, "REACHABLE")
except OSError as error:
    print(f"ARP scan on {iface} failed: {error}", file=sys.stderr)
    raise SystemExit(1)
finally:
    if arp_socket is not None:
        arp_socket.close()
PY
}

devices() {
    [[ -f "$CONFIG_FILE" ]] || die "ENRA is not configured. Run: sudo enra setup"
    load_config
    [[ "$NETWORK_MODE" == "routed" ]] || die "Device inventory is currently available in Routed mode."
    local scan_mode=no scan_target="" now iface ip_addr mac state expiry lease_mac lease_ip lease_host i
    local -A device_macs=() device_hosts=() device_states=() device_ifaces=()
    if [[ "${1:-}" == "scan" ]]; then
        scan_mode=yes
        scan_target="${2:-}"
        [[ "$#" -le 2 ]] || die "Usage: sudo enra devices scan [IPv4-address]"
        if [[ -n "$scan_target" ]]; then
            python3 -c 'import ipaddress,sys; ipaddress.IPv4Address(sys.argv[1])' "$scan_target" >/dev/null 2>&1 ||
                die "Invalid IPv4 scan target: $scan_target"
        fi
        require_root devices-scan
    elif [[ "$#" -gt 0 ]]; then
        die "Usage: sudo enra devices [scan [IPv4-address]]"
    fi
    now="$(date +%s)"
    if [[ -r "$DNSMASQ_LEASE_FILE" ]]; then
        while read -r expiry lease_mac lease_ip lease_host _; do
            [[ -n "${lease_ip:-}" ]] || continue
            [[ "$expiry" == "0" || "$expiry" -gt "$now" ]] || continue
            device_macs["$lease_ip"]="$lease_mac"
            device_hosts["$lease_ip"]="${lease_host:-(unknown)}"
            device_ifaces["$lease_ip"]="$(ip -4 route get "$lease_ip" 2>/dev/null | awk '{for (i=1;i<=NF;i++) if ($i=="dev") {print $(i+1); exit}}')"
            device_ifaces["$lease_ip"]="${device_ifaces[$lease_ip]:-unknown}"
        done < "$DNSMASQ_LEASE_FILE"
    fi
    for ((i = 0; i < ${#SEGMENT_IFACES[@]}; i++)); do
        iface="${SEGMENT_IFACES[$i]}"
        while read -r ip_addr mac state; do
            [[ -n "${ip_addr:-}" && "${mac:-}" == *:* ]] || continue
            device_macs["$ip_addr"]="$mac"
            device_states["$ip_addr"]="${state:-UNKNOWN}"
            device_ifaces["$ip_addr"]="$iface"
        done < <(ip neigh show dev "$iface" 2>/dev/null | awk '{mac=""; for (i=1;i<=NF;i++) if ($i=="lladdr") mac=$(i+1); if (mac!="") print $1,mac,$NF}' || true)

        if [[ "$scan_mode" == "yes" ]]; then
            log "ARP scan on $iface (${SEGMENT_NETWORKS[$i]})."
            while read -r ip_addr mac state; do
                [[ -n "${ip_addr:-}" && "$mac" == *:* ]] || continue
                device_macs["$ip_addr"]="$mac"
                device_states["$ip_addr"]="${state:-REACHABLE}"
                device_ifaces["$ip_addr"]="$iface"
            done < <(arp_scan_interface "$iface" "${SEGMENT_NETWORKS[$i]}" "${SEGMENT_GATEWAYS[$i]}" "${SEGMENT_DHCP_STARTS[$i]}" "${SEGMENT_DHCP_ENDS[$i]}" "$scan_target" || true)
        fi
    done
    printf '%-16s %-18s %-22s %-14s %-16s\n' "IP ADDRESS" "MAC ADDRESS" "HOSTNAME" "SEGMENT" "NEIGHBOUR STATE"
    printf '%-16s %-18s %-22s %-14s %-16s\n' "----------------" "------------------" "----------------------" "--------------" "----------------"
    local -a addresses=()
    for ip_addr in "${!device_macs[@]}"; do addresses+=("$ip_addr"); done
    if (( ${#addresses[@]} == 0 )); then
        if [[ "$scan_mode" == "yes" ]]; then
            log "No devices replied to ARP on the configured ENRA segments."
        else
            log "No DHCP leases or neighbour entries found yet. Run 'sudo enra devices scan' to actively discover connected devices."
        fi
        return 0
    fi
    while IFS= read -r ip_addr; do
        [[ -n "$ip_addr" ]] || continue
        printf '%-16s %-18s %-22.22s %-14s %-16s\n' \
            "$ip_addr" "${device_macs[$ip_addr]:-unknown}" "${device_hosts[$ip_addr]:-(unknown)}" \
            "${device_ifaces[$ip_addr]:-unknown}" "${device_states[$ip_addr]:-LEASED}"
    done < <(printf '%s\n' "${addresses[@]}" | sort -V)
    printf '\n'
    if [[ "$scan_mode" == "yes" ]]; then
        log "ARP scan complete. A reply confirms the device is present on the reported segment."
    else
        log "Lease data is not proof that a device is currently online. Neighbour state is shown when available."
        log "Run 'sudo enra devices scan [IPv4-address]' to actively discover devices, including devices using an old static address."
    fi
}


service_report() {
    local label="$1" unit="$2" active enabled
    active="$(systemctl is-active "$unit" 2>/dev/null || true)"
    enabled="$(systemctl is-enabled "$unit" 2>/dev/null || true)"
    printf '  %-26s %-12s (startup: %s)\n' "$label" "${active:-not-found}" "${enabled:-not-found}"
}


status() {
    local iface operstate carrier i
    local -a status_ifaces=()
    print_banner
    [[ -f "$CONFIG_FILE" ]] || die "ENRA is not configured. Run: sudo enra setup"
    load_config
    printf 'Network mode: %s\nAccess mode: %s\nUpstream: %s\nInter-segment traffic: %s\n' \
        "$NETWORK_MODE" "$ACCESS_MODE" "$UPLINK_IF" "$ALLOW_INTER_SEGMENT_TRAFFIC"

    if [[ "$ACCESS_MODE" == "wifi" ]]; then
        printf 'Wireless interface: %s\nSSID: %s\nBand/channel: %s GHz / %s\nSecurity: %s\n\n' \
            "$WIFI_IF" "$SSID" "$BAND" "$CHANNEL" "$SECURITY"
        status_ifaces=("$WIFI_IF" "$UPLINK_IF")
    else
        printf 'Wireless interface: not used (wired-only mode)\n\n'
        status_ifaces=("$UPLINK_IF" "${SEGMENT_IFACES[@]}")
    fi

    if [[ "$NETWORK_MODE" == "routed" ]]; then
        printf 'Routed network segments:\n'
        for ((i = 0; i < ${#SEGMENT_IFACES[@]}; i++)); do
            printf '  %-16s %-12s gateway %-18s subnet %s\n' \
                "${SEGMENT_NAMES[$i]}" "${SEGMENT_IFACES[$i]}" \
                "${SEGMENT_GATEWAYS[$i]}" "${SEGMENT_NETWORKS[$i]}"
            printf '    DHCP: %s - %s\n' "${SEGMENT_DHCP_STARTS[$i]}" "${SEGMENT_DHCP_ENDS[$i]}"
        done
        printf 'Upstream DNS: %s\n\n' "$DNS_UPSTREAM"
    fi

    printf 'ENRA-managed services (active state and boot setting):\n'
    service_report "Device bring-up" enra-devices.service
    service_report "Link monitor" enra-link-monitor.service
    service_report "NIC integration scan" enra-hotplug-scan.service
    service_report "Network" enra-network.service
    if [[ "$ACCESS_MODE" == "wifi" ]]; then service_report "Access point (hostapd)" enra-ap.service; fi
    if [[ "$NETWORK_MODE" == "routed" ]]; then service_report "DHCP/DNS (dnsmasq)" enra-dnsmasq.service; fi

    printf '\nConfigured interface availability:\n'
    for iface in "${status_ifaces[@]}"; do
        [[ -n "$iface" ]] || continue
        if ! ip link show dev "$iface" >/dev/null 2>&1; then
            printf '  [MISSING] %s\n' "$iface"
            continue
        fi
        operstate="$(cat "/sys/class/net/$iface/operstate" 2>/dev/null || printf 'unknown')"
        carrier="$(cat "/sys/class/net/$iface/carrier" 2>/dev/null || printf 'unknown')"
        if [[ "$ACCESS_MODE" == "wifi" && "$iface" == "$WIFI_IF" ]]; then
            printf '  [PRESENT] %s (wireless, state: %s)\n' "$iface" "$operstate"
        elif [[ "$carrier" == "1" ]]; then
            printf '  [PRESENT] %s (Ethernet carrier: connected, state: %s)\n' "$iface" "$operstate"
        elif [[ "$carrier" == "0" ]]; then
            printf '  [PRESENT] %s (Ethernet carrier: disconnected; cable unplugged)\n' "$iface"
        else
            printf '  [PRESENT] %s (Ethernet carrier: %s, state: %s)\n' "$iface" "$carrier" "$operstate"
        fi
    done
    printf '\nNetwork addresses:\n'; ip -br addr || true
    if [[ "$ACCESS_MODE" == "wifi" ]]; then printf '\nWireless interface state:\n'; iw dev || true; fi
    printf '\nENRA logs:\n'; journalctl -u enra-link-monitor.service -u enra-network.service -u enra-ap.service -u enra-dnsmasq.service -n 30 --no-pager || true

    if [[ "$ACCESS_MODE" == "wifi" ]]; then
        printf '\nNote: ENRA uses its own enra-ap.service and (in routed mode) enra-dnsmasq.service.\n'
    else
        printf '\nNote: Wired-only mode does not use hostapd or a wireless adapter.\n'
    fi
    printf 'ENRA uses its own enra-dnsmasq.service; the distribution dnsmasq.service is not used.\n'
}
validate_check() {
    case "$1" in
        pass) printf '  [PASS] %s\n' "$2" ;;
        warn) printf '  [WARN] %s\n' "$2" ;;
        fail) printf '  [FAIL] %s\n' "$2"; VALIDATE_FAILURES=$((VALIDATE_FAILURES + 1)) ;;
    esac
}

validate_service() {
    local label="$1" unit="$2" active enabled
    if [[ "${ENRA_RUNTIME_READY:-yes}" != "yes" && "$unit" != "enra-devices.service" && "$unit" != "enra-link-monitor.service" ]]; then
        validate_check warn "$label service state is not evaluated until required interfaces return."
        return
    fi
    if ! systemctl cat "$unit" >/dev/null 2>&1; then
        validate_check fail "$label unit is missing: $unit"
        return
    fi
    active="$(systemctl is-active "$unit" 2>/dev/null || true)"
    enabled="$(systemctl is-enabled "$unit" 2>/dev/null || true)"
    if [[ "$active" == "active" ]]; then
        validate_check pass "$label service is active."
    else
        validate_check fail "$label service is ${active:-unknown}. Inspect: journalctl -u $unit -n 60 --no-pager"
    fi
    case "$enabled" in
        enabled|enabled-runtime) validate_check pass "$label service is enabled at boot." ;;
        *) validate_check fail "$label service is not enabled at boot (state: ${enabled:-unknown})." ;;
    esac
}


validate() {
    require_root validate
    require_systemd
    VALIDATE_FAILURES=0
    print_banner
    printf 'ENRA configuration validation\n\n'

    if [[ ! -r "$CONFIG_FILE" ]]; then
        validate_check fail "Configuration file is missing or unreadable: $CONFIG_FILE"
        printf '\nValidation result: FAIL - %s issue(s).\n' "$VALIDATE_FAILURES"
        return 1
    fi

    load_config
    local item i
    local -a required_items=(NETWORK_MODE ACCESS_MODE UPLINK_IF)
    local -a required_commands=(ip systemctl)
    if [[ "$ACCESS_MODE" == "wifi" ]]; then
        required_items+=(WIFI_IF SSID SSID_HEX COUNTRY_CODE BAND CHANNEL SECURITY)
        required_commands+=(iw hostapd)
    fi
    for item in "${required_items[@]}"; do
        [[ -n "${!item:-}" ]] &&
            validate_check pass "Configuration value $item is present." ||
            validate_check fail "Configuration value $item is missing."
    done

    case "$NETWORK_MODE" in
        bridge|routed) validate_check pass "Network mode is $NETWORK_MODE." ;;
        *) validate_check fail "Invalid network mode: ${NETWORK_MODE:-unset}." ;;
    esac

    if [[ "$ALLOW_INTER_SEGMENT_TRAFFIC" == "true" ]]; then
        validate_check pass "Inter-segment traffic is enabled."
    else
        validate_check pass "Inter-segment traffic is disabled (segments remain isolated)."
    fi

    for item in "${required_commands[@]}"; do
        command -v "$item" >/dev/null 2>&1 &&
            validate_check pass "Required command found: $item." ||
            validate_check fail "Required command is missing: $item."
    done

    if [[ "$ACCESS_MODE" == "wifi" ]]; then
        if [[ -n "$WIFI_IF" ]] && ip link show dev "$WIFI_IF" >/dev/null 2>&1; then
            validate_check pass "Wireless interface exists: $WIFI_IF."
            supports_ap_mode "$WIFI_IF" &&
                validate_check pass "$WIFI_IF advertises AP mode." ||
                validate_check fail "$WIFI_IF does not advertise AP mode."
            if iw dev "$WIFI_IF" info 2>/dev/null | grep -qE '^[[:space:]]*type AP$'; then
                validate_check pass "$WIFI_IF is operating in AP mode."
            else
                validate_check warn "$WIFI_IF is not currently in AP mode. Check enra-ap.service."
            fi
        else
            validate_check fail "Wireless interface is missing: ${WIFI_IF:-unset}."
        fi
    else
        validate_check pass "Wired-only access selected; no Wi-Fi adapter is required."
    fi

    if [[ -n "$UPLINK_IF" ]] && ip link show dev "$UPLINK_IF" >/dev/null 2>&1; then
        validate_check pass "Upstream interface exists: $UPLINK_IF."
        if [[ -r "/sys/class/net/$UPLINK_IF/carrier" && "$(cat "/sys/class/net/$UPLINK_IF/carrier" 2>/dev/null || echo 0)" != "1" ]]; then
            validate_check warn "Upstream Ethernet cable is disconnected; local ENRA services can remain active."
        fi
    elif [[ "$NETWORK_MODE" == "routed" ]]; then
        validate_check warn "Upstream interface is currently absent: ${UPLINK_IF:-unset}. Routed clients will have no upstream access until it returns."
    else
        validate_check warn "Bridge uplink interface is missing: ${UPLINK_IF:-unset}. The Wi-Fi access point remains available without wired backhaul."
    fi

    if [[ "$ACCESS_MODE" == "wifi" ]]; then
        [[ -s "$HOSTAPD_FILE" ]] &&
            validate_check pass "ENRA hostapd configuration exists." ||
            validate_check fail "ENRA hostapd configuration is missing or empty: $HOSTAPD_FILE"
    fi

    ENRA_RUNTIME_READY=yes
    configured_interfaces_ready || ENRA_RUNTIME_READY=no

    if [[ "$NETWORK_MODE" == "routed" ]]; then
        local segment_count="${#SEGMENT_IFACES[@]}"
        (( segment_count > 0 )) &&
            validate_check pass "Configured routed segments: $segment_count." ||
            validate_check fail "No routed network segments are configured."

        local segment_arrays_valid=yes array_length
        for array_length in \
            "${#SEGMENT_MACS[@]}" \
            "${#SEGMENT_NAMES[@]}" \
            "${#SEGMENT_GATEWAYS[@]}" \
            "${#SEGMENT_PREFIXES[@]}" \
            "${#SEGMENT_NETWORKS[@]}" \
            "${#SEGMENT_DHCP_STARTS[@]}" \
            "${#SEGMENT_DHCP_ENDS[@]}"; do
            if (( segment_count != array_length )); then
                validate_check fail "Routed segment configuration arrays have different lengths."
                segment_arrays_valid=no
                break
            fi
        done

        if [[ "$segment_arrays_valid" == "yes" ]]; then
        for ((i = 0; i < segment_count; i++)); do
            if ip link show dev "${SEGMENT_IFACES[$i]}" >/dev/null 2>&1; then
                validate_check pass "Segment ${SEGMENT_NAMES[$i]} interface exists: ${SEGMENT_IFACES[$i]}."
                if [[ "$ENRA_RUNTIME_READY" != "yes" ]]; then
                    validate_check warn "Segment ${SEGMENT_NAMES[$i]} gateway assignment is not evaluated until required interfaces return."
                elif ip -4 -o address show dev "${SEGMENT_IFACES[$i]}" 2>/dev/null |
                    awk '{print $4}' | grep -Fxq "${SEGMENT_GATEWAYS[$i]}/${SEGMENT_PREFIXES[$i]}"; then
                    validate_check pass "Segment ${SEGMENT_NAMES[$i]} gateway ${SEGMENT_GATEWAYS[$i]}/${SEGMENT_PREFIXES[$i]} is assigned."
                else
                    validate_check fail "Segment ${SEGMENT_NAMES[$i]} gateway is not assigned to ${SEGMENT_IFACES[$i]}."
                fi
            elif [[ "${SEGMENT_IFACES[$i]}" == "$WIFI_IF" ]]; then
                validate_check warn "Wi-Fi segment interface check is covered by the missing wireless-interface check above."
            else
                validate_check warn "Ethernet segment ${SEGMENT_NAMES[$i]} is temporarily absent; its saved subnet is reserved until the NIC returns."
            fi
            [[ -n "${SEGMENT_NETWORKS[$i]}" && -n "${SEGMENT_DHCP_STARTS[$i]}" && -n "${SEGMENT_DHCP_ENDS[$i]}" ]] &&
                validate_check pass "Segment ${SEGMENT_NAMES[$i]} has a network and DHCP range." ||
                validate_check fail "Segment ${SEGMENT_NAMES[$i]} has incomplete network settings."
        done
        fi

        if command -v dnsmasq >/dev/null 2>&1; then
            validate_check pass "dnsmasq executable is installed."
            if [[ -s "$DNSMASQ_FILE" ]] && dnsmasq --test --conf-file="$DNSMASQ_FILE" >/dev/null 2>&1; then
                validate_check pass "ENRA dnsmasq configuration passes its syntax check."
            else
                validate_check fail "ENRA dnsmasq configuration is missing or invalid: $DNSMASQ_FILE"
            fi
        else
            validate_check fail "dnsmasq executable is missing (Debian package: dnsmasq-base)."
        fi

        if [[ "$ENRA_RUNTIME_READY" == "yes" ]]; then
            [[ "$(sysctl -n net.ipv4.ip_forward 2>/dev/null || echo 0)" == "1" ]] &&
                validate_check pass "IPv4 forwarding is enabled." ||
                validate_check fail "IPv4 forwarding is disabled."

            nft list table inet enra >/dev/null 2>&1 &&
                validate_check pass "ENRA nftables table is loaded." ||
                validate_check fail "ENRA nftables table is missing. Check enra-network.service."
        else
            validate_check warn "Forwarding and firewall checks skipped because a required interface is missing."
        fi

        local firewall_rules expected_spoof_rule
        if [[ "$ENRA_RUNTIME_READY" != "yes" ]]; then
            :
        elif firewall_rules="$(nft list chain inet enra forward 2>/dev/null)"; then
            for ((i = 0; i < segment_count; i++)); do
                [[ -d "/sys/class/net/${SEGMENT_IFACES[$i]}" ]] || continue
                expected_spoof_rule="iifname \"${SEGMENT_IFACES[$i]}\" ip saddr != ${SEGMENT_NETWORKS[$i]} drop"
                if grep -Fq -- "$expected_spoof_rule" <<< "$firewall_rules"; then
                    validate_check pass "IPv4 source validation is active on ${SEGMENT_IFACES[$i]}."
                else
                    validate_check fail "IPv4 source validation is missing on ${SEGMENT_IFACES[$i]}."
                fi
            done
        else
            validate_check fail "ENRA nftables forward chain is missing or unreadable."
        fi

        if [[ -n "$UPLINK_IF" ]] && ip route show default dev "$UPLINK_IF" 2>/dev/null | grep -q .; then
            validate_check pass "Default route uses upstream interface $UPLINK_IF."
        else
            validate_check warn "No default route currently uses $UPLINK_IF; routed clients may not have internet access."
        fi
    elif [[ "$NETWORK_MODE" == "bridge" ]]; then
        if [[ "$ENRA_RUNTIME_READY" != "yes" ]]; then
            validate_check warn "Bridge state is not evaluated until the Wi-Fi adapter returns."
        elif ip link show dev "$BRIDGE_IF" >/dev/null 2>&1; then
            validate_check pass "ENRA bridge exists: $BRIDGE_IF."
        else
            validate_check fail "ENRA bridge is missing: $BRIDGE_IF."
        fi
    fi

    printf '\nENRA-managed services:\n'
    validate_service "Device bring-up" enra-devices.service
    validate_service "Link monitor" enra-link-monitor.service
    validate_service "NIC integration scan" enra-hotplug-scan.service
    validate_service "Network" enra-network.service
    if [[ "$ACCESS_MODE" == "wifi" ]]; then validate_service "Access point" enra-ap.service; fi
    if [[ "$NETWORK_MODE" == "routed" ]]; then
        validate_service "DHCP/DNS" enra-dnsmasq.service
    fi

    printf '\nValidation result: '
    if (( VALIDATE_FAILURES == 0 )); then
        printf 'PASS - no blocking issues found.\n'
        return 0
    fi
    printf 'FAIL - %s issue(s) need attention.\n' "$VALIDATE_FAILURES"
    printf 'Run "enra logs" for ENRA service logs.\n'
    return 1
}
logs() { journalctl -u enra-link-monitor.service -u enra-devices.service -u enra-hotplug-scan.service -u enra-network.service -u enra-ap.service -u enra-dnsmasq.service -n 120 --no-pager; }
start() {
    require_root start
    require_systemd
    load_config
    install_services
    systemctl daemon-reload
    if [[ "$ACCESS_MODE" == "wifi" ]]; then systemctl reset-failed enra-ap.service 2>/dev/null || true; fi
    udevadm control --reload-rules 2>/dev/null || true
    systemctl start enra-devices.service
    systemctl start enra-link-monitor.service
    reconcile
}
stop() {
    require_root stop
    systemctl stop enra-link-monitor.service 'enra-hotplug@*.service' enra-hotplug-scan.service enra-dnsmasq.service enra-ap.service enra-network.service 2>/dev/null || true
    rm -f /run/enra/wifi-ready /run/enra/network-ready
}

remove_segment() {
    require_root remove-segment
    require_systemd
    [[ "$#" -eq 1 ]] || die "Usage: sudo enra remove-segment <ethernet-interface>"
    load_config
    [[ "$NETWORK_MODE" == "routed" ]] || die "Segment removal is only available in routed mode."
    systemctl is-active --quiet enra-network.service ||
        die "ENRA networking is stopped. Start ENRA before removing a segment."

    local iface="$1" index=-1 i excluded found=no answer pair pair_from pair_to
    local config_backup dnsmasq_backup expected_address
    local -a excluded_ifaces=() remaining_pairs=() remaining_reservations=()
    for ((i = 0; i < ${#SEGMENT_IFACES[@]}; i++)); do
        if [[ "${SEGMENT_IFACES[$i]}" == "$iface" ]]; then
            index="$i"
            break
        fi
    done
    local first_removable=1
    [[ "$ACCESS_MODE" != "wired" ]] || first_removable=0
    (( index >= first_removable )) ||
        die "$iface is not a removable segment in the current access mode."
    (( ${#SEGMENT_IFACES[@]} > 1 )) || die "At least one routed LAN segment must remain configured."

    read -r -p "Remove routed segment $iface and exclude it from automatic discovery? [y/N] " answer
    [[ "${answer:-}" =~ ^[Yy]$ ]] || {
        log "Segment removal cancelled."
        return 0
    }

    mkdir -p "$CONFIG_DIR"
    config_backup="$(mktemp "$CONFIG_DIR/.enra.conf.backup.XXXXXX")"
    dnsmasq_backup="$(mktemp "$CONFIG_DIR/.dnsmasq.conf.backup.XXXXXX")"
    cp -a "$CONFIG_FILE" "$config_backup"
    cp -a "$DNSMASQ_FILE" "$dnsmasq_backup"
    expected_address="${SEGMENT_GATEWAYS[$index]}/${SEGMENT_PREFIXES[$index]}"

    SEGMENT_IFACES=("${SEGMENT_IFACES[@]:0:index}" "${SEGMENT_IFACES[@]:$((index + 1))}")
    SEGMENT_MACS=("${SEGMENT_MACS[@]:0:index}" "${SEGMENT_MACS[@]:$((index + 1))}")
    SEGMENT_NAMES=("${SEGMENT_NAMES[@]:0:index}" "${SEGMENT_NAMES[@]:$((index + 1))}")
    SEGMENT_GATEWAYS=("${SEGMENT_GATEWAYS[@]:0:index}" "${SEGMENT_GATEWAYS[@]:$((index + 1))}")
    SEGMENT_PREFIXES=("${SEGMENT_PREFIXES[@]:0:index}" "${SEGMENT_PREFIXES[@]:$((index + 1))}")
    SEGMENT_NETWORKS=("${SEGMENT_NETWORKS[@]:0:index}" "${SEGMENT_NETWORKS[@]:$((index + 1))}")
    SEGMENT_DHCP_STARTS=("${SEGMENT_DHCP_STARTS[@]:0:index}" "${SEGMENT_DHCP_STARTS[@]:$((index + 1))}")
    SEGMENT_DHCP_ENDS=("${SEGMENT_DHCP_ENDS[@]:0:index}" "${SEGMENT_DHCP_ENDS[@]:$((index + 1))}")

    for pair in "${SEGMENT_ALLOW_PAIRS[@]}"; do
        IFS='|' read -r pair_from pair_to <<< "$pair"
        if [[ "$pair_from" != "$iface" && "$pair_to" != "$iface" ]]; then
            remaining_pairs+=("$pair")
        fi
    done
    SEGMENT_ALLOW_PAIRS=("${remaining_pairs[@]}")

    local reservation reservation_iface
    for reservation in "${DHCP_RESERVATIONS[@]}"; do
        IFS='|' read -r reservation_iface _ <<< "$reservation"
        [[ "$reservation_iface" != "$iface" ]] && remaining_reservations+=("$reservation")
    done
    DHCP_RESERVATIONS=("${remaining_reservations[@]}")

    SEGMENT_NAMES=()
    if [[ "$ACCESS_MODE" == "wifi" ]]; then
        SEGMENT_NAMES=("Wi-Fi")
        for ((i = 1; i < ${#SEGMENT_IFACES[@]}; i++)); do SEGMENT_NAMES+=("Ethernet $i"); done
    else
        for ((i = 0; i < ${#SEGMENT_IFACES[@]}; i++)); do SEGMENT_NAMES+=("Ethernet $((i + 1))"); done
    fi

    read -r -a excluded_ifaces <<< "${AUTO_UP_EXCLUDE//,/ }"
    for excluded in "${excluded_ifaces[@]}"; do
        [[ "$excluded" != "$iface" ]] || found=yes
    done
    if [[ "$found" == "no" ]]; then
        excluded_ifaces+=("$iface")
    fi
    AUTO_UP_EXCLUDE="${excluded_ifaces[*]}"

    if ! save_main_config || ! write_dnsmasq_config; then
        cp -a "$config_backup" "$CONFIG_FILE"
        cp -a "$dnsmasq_backup" "$DNSMASQ_FILE"
        rm -f "$config_backup" "$dnsmasq_backup"
        die "Could not save the segment removal. Previous configuration restored."
    fi

    if [[ -d "/sys/class/net/$iface" ]] &&
       ip -4 -o address show dev "$iface" 2>/dev/null |
           awk '{print $4}' | grep -Fxq "$expected_address"; then
        if ! ip address del "$expected_address" dev "$iface"; then
            cp -a "$config_backup" "$CONFIG_FILE"
            cp -a "$dnsmasq_backup" "$DNSMASQ_FILE"
            rm -f "$config_backup" "$dnsmasq_backup"
            die "Could not remove ENRA address $expected_address from $iface. Previous configuration restored."
        fi
    fi

    rm -f "/etc/systemd/network/00-enra-$iface.network"
    configure_network_manager
    configure_networkd_unmanaged
    if command -v nmcli >/dev/null 2>&1; then
        nmcli device set "$iface" managed yes >/dev/null 2>&1 || true
    fi
    if systemctl is-active --quiet systemd-networkd.service 2>/dev/null; then
        networkctl reload >/dev/null 2>&1 || true
        networkctl reconfigure "$iface" >/dev/null 2>&1 || true
    fi

    if ! systemctl restart enra-network.service ||
       ! systemctl restart enra-dnsmasq.service; then
        warn "Applying segment removal failed. Restoring the previous ENRA configuration."
        cp -a "$config_backup" "$CONFIG_FILE"
        cp -a "$dnsmasq_backup" "$DNSMASQ_FILE"
        load_config
        configure_network_manager
        configure_networkd_unmanaged
        systemctl restart enra-network.service || warn "Network rollback failed; inspect ENRA logs."
        systemctl restart enra-dnsmasq.service || warn "DHCP/DNS rollback failed; inspect ENRA logs."
        rm -f "$config_backup" "$dnsmasq_backup"
        die "Segment removal failed. The previous ENRA configuration was restored."
    fi

    rm -f "$config_backup" "$dnsmasq_backup"
    success "Removed Ethernet segment $iface."
    log "$iface was added to AUTO_UP_EXCLUDE to prevent automatic re-addition."
}
disable_services() {
    local -a units=()
    local unit
    for unit in enra-link-monitor.service enra-hotplug-scan.service enra-dnsmasq.service enra-ap.service enra-network.service enra-devices.service; do
        if systemctl cat "$unit" >/dev/null 2>&1; then
            units+=("$unit")
        fi
    done
    rm -f /etc/udev/rules.d/90-enra-hotplug.rules
    udevadm control --reload-rules 2>/dev/null || true
    systemctl stop 'enra-hotplug@*.service' "${units[@]}" 2>/dev/null || true
    rm -f /run/enra/wifi-ready /run/enra/network-ready
    if (("${#units[@]}" > 0)); then
        systemctl disable "${units[@]}" >/dev/null || true
    fi
}

disable() {
    require_root disable
    require_systemd
    disable_services
    success "ENRA services disabled and stopped."
    warn "Configuration and installed files were retained. Run 'sudo enra enable' to restore startup and hotplug handling."
}
enable() {
    require_root enable
    refresh
}
uninstall() {
    require_root uninstall
    require_systemd
    local answer path iface
    local -a networkd_ifaces=()
    for path in /etc/systemd/network/00-enra-*.network; do
        [[ -f "$path" ]] || continue
        iface="${path##*/00-enra-}"
        iface="${iface%.network}"
        networkd_ifaces+=("$iface")
    done
    read -r -p "Remove ENRA services, configuration, and installed commands? [y/N] " answer
    [[ "$answer" =~ ^[Yy]$ ]] || {
        log "Uninstall cancelled."
        return 0
    }

    disable_services
    rm -f /etc/systemd/system/enra-devices.service \
        /etc/systemd/system/enra-hotplug@.service \
        /etc/systemd/system/enra-hotplug-scan.service \
        /etc/systemd/system/enra-network.service \
        /etc/systemd/system/enra-ap.service \
        /etc/systemd/system/enra-dnsmasq.service \
        /etc/systemd/system/enra-link-monitor.service
    rm -f /etc/NetworkManager/conf.d/90-enra-unmanaged.conf
    rm -f /etc/systemd/network/00-enra-*.network
    rm -rf "$CONFIG_DIR" /run/enra
    rm -f /run/enra-dnsmasq.pid /run/lock/enra-hotplug.lock
    rm -f "$INSTALLED_SCRIPT" "$UPDATE_SCRIPT"

    if command -v nmcli >/dev/null 2>&1; then
        nmcli general reload >/dev/null 2>&1 || true
    fi
    if systemctl is-active --quiet systemd-networkd.service 2>/dev/null; then
        networkctl reload >/dev/null 2>&1 || true
        for iface in "${networkd_ifaces[@]}"; do
            networkctl reconfigure "$iface" >/dev/null 2>&1 || true
        done
    fi
    systemctl daemon-reload
    udevadm control --reload-rules 2>/dev/null || true
    success "ENRA services, configuration and installed commands were removed."
    warn "Any separately installed Wi-Fi DKMS driver was left intact."
}
config() {
    require_root config
    [[ -r "$CONFIG_FILE" ]] || die "ENRA is not configured. Run: sudo enra setup"

    local action="${1:-edit}" editor backup
    case "$action" in
        show)
            cat "$CONFIG_FILE"
            ;;
        path)
            printf '%s\n' "$CONFIG_FILE"
            ;;
        edit)
            backup="$CONFIG_FILE.$(date +%Y%m%d%H%M%S).bak"
            cp -a "$CONFIG_FILE" "$backup"

            if [[ -n "${VISUAL:-${EDITOR:-}}" ]]; then
                read -r -a editor <<< "${VISUAL:-${EDITOR:-}}"
                command -v "${editor[0]}" >/dev/null 2>&1 || die "Configured editor was not found: ${editor[0]}"
                "${editor[@]}" "$CONFIG_FILE"
            elif command -v nano >/dev/null 2>&1; then
                nano "$CONFIG_FILE"
            elif command -v vi >/dev/null 2>&1; then
                vi "$CONFIG_FILE"
            else
                die "No terminal editor found. Set EDITOR or install nano/vi."
            fi

            if ! bash -n "$CONFIG_FILE"; then
                cp -a "$backup" "$CONFIG_FILE"
                die "Invalid shell syntax. The previous configuration was restored from $backup."
            fi
            chmod 600 "$CONFIG_FILE"
            success "Configuration saved. Backup: $backup"
            warn "Generated hostapd/DNS settings are separate files. Rerun 'sudo enra setup' to rebuild the network configuration."
            ;;
        *)
            die "Usage: sudo enra /config [edit|show|path]"
            ;;
    esac
}
refresh() {
    require_root refresh
    require_systemd
    load_config
    if [[ "$ACCESS_MODE" == "wifi" ]]; then
        command -v hostapd >/dev/null 2>&1 || die "hostapd is missing. Run sudo enra setup."
    fi
    if [[ "$NETWORK_MODE" == "routed" ]]; then
        command -v dnsmasq >/dev/null 2>&1 || die "dnsmasq is missing. Run sudo enra setup."
    fi

    install_services
    systemctl unmask enra-devices.service enra-network.service enra-hotplug-scan.service enra-link-monitor.service
    if [[ "$ACCESS_MODE" == "wifi" ]]; then
        systemctl unmask enra-ap.service
    else
        systemctl disable --now enra-ap.service >/dev/null 2>&1 || true
    fi
    if [[ "$NETWORK_MODE" == "routed" ]]; then systemctl unmask enra-dnsmasq.service; fi
    systemctl daemon-reload
    local -a enable_units=(enra-devices.service enra-network.service enra-hotplug-scan.service enra-link-monitor.service)
    if [[ "$ACCESS_MODE" == "wifi" ]]; then enable_units+=(enra-ap.service); fi
    if [[ "$NETWORK_MODE" == "routed" ]]; then enable_units+=(enra-dnsmasq.service); fi
    systemctl enable "${enable_units[@]}"
    if [[ "$NETWORK_MODE" != "routed" ]]; then systemctl disable enra-dnsmasq.service >/dev/null 2>&1 || true; fi
    systemctl restart enra-devices.service
    if ! configured_interfaces_ready; then
        rm -f "$READY_MARKER"
        systemctl stop enra-hotplug-scan.service enra-dnsmasq.service enra-ap.service enra-network.service 2>/dev/null || true
        warn "ENRA files and systemd units were updated, but networking is waiting for a configured LAN interface."
        warn "Connect or restore the configured Ethernet network interface. The link monitor will start ENRA automatically when it appears."
        systemctl start enra-link-monitor.service
        return 0
    fi
    systemctl restart enra-network.service
    if [[ "$ACCESS_MODE" == "wifi" ]]; then
        systemctl reset-failed enra-ap.service 2>/dev/null || true
        systemctl restart enra-ap.service
        wait_for_ap_mode "$WIFI_IF" ||
            die "ENRA hostapd did not put $WIFI_IF into AP mode. Inspect: journalctl -u enra-ap.service -n 60 --no-pager"
    fi
    if [[ "$NETWORK_MODE" == "routed" ]]; then systemctl restart enra-dnsmasq.service; fi
    mkdir -p /run/enra
    touch "$READY_MARKER"
    systemctl start enra-link-monitor.service
    systemctl restart enra-hotplug-scan.service ||
        warn "Automatic NIC scan failed. Inspect journalctl -u enra-hotplug-scan.service."
    success "ENRA service definitions refreshed and services restarted."
}
update() {
    require_root update
    [[ -x "$UPDATE_SCRIPT" ]] || die "Update helper is missing. Run sudo ./install.sh or sudo ./update.sh from the ENRA repository."
    exec "$UPDATE_SCRIPT"
}
setup_hostname() {
    require_root setup-hostname
    command -v hostnamectl >/dev/null 2>&1 || die "hostnamectl is required to change the system hostname."

    local current target
    current="$(hostnamectl --static 2>/dev/null || hostname)"
    target="${1:-}"
    if [[ -z "$target" ]]; then
        read -r -p "New system hostname [$current]: " target
        target="${target:-$current}"
    fi
    [[ "$target" =~ ^[A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?$ ]] ||
        die "Hostname must be 1-63 characters, start and end with a letter or number, and contain only letters, numbers or hyphens."
    [[ "$target" != "$current" ]] || {
        log "Hostname is already $current."
        return 0
    }

    hostnamectl set-hostname "$target" ||
        die "Could not set the system hostname to $target."
    success "System hostname changed from $current to $target."
    warn "This changes the Linux host's system hostname. It does not rename DHCP clients or change network interfaces."
}

setup_interface() (
    require_root setup-interface
    require_systemd
    [[ "$#" -eq 1 ]] || die "Usage: sudo enra setup interface <ethernet-interface>"
    load_config
    [[ "$NETWORK_MODE" == "routed" ]] ||
        die "Adding an ENRA-managed Ethernet segment requires Routed mode."
    local iface="$1" index
    [[ "$iface" =~ ^[[:alnum:]_.:-]{1,15}$ ]] || die "Invalid Linux interface name: $iface"
    ip link show dev "$iface" >/dev/null 2>&1 || die "Interface does not exist: $iface"
    [[ -e "/sys/class/net/$iface/device" ]] || die "$iface is not a hardware-backed Ethernet interface."
    [[ "$(cat "/sys/class/net/$iface/type" 2>/dev/null || echo 0)" == "1" ]] ||
        die "$iface is not an Ethernet interface."
    if iw dev 2>/dev/null | awk '$1 == "Interface" {print $2}' | grep -Fxq "$iface"; then
        die "$iface is a Wi-Fi interface. Use the Wi-Fi setup command instead."
    fi
    for ((index = 0; index < ${#SEGMENT_IFACES[@]}; index++)); do
        if [[ "$iface" == "${SEGMENT_IFACES[$index]}" ]]; then
            printf '%s is already configured as %s (%s).\n' "$iface" "${SEGMENT_NAMES[$index]}" "${SEGMENT_NETWORKS[$index]}"
            return 0
        fi
    done

    log "Adding $iface as a managed routed segment. Existing segments will be retained."
    ENRA_FORCE_HOTPLUG=yes "$SELF_PATH" hotplug-add "$iface"
    load_config
    for ((index = 0; index < ${#SEGMENT_IFACES[@]}; index++)); do
        if [[ "$iface" == "${SEGMENT_IFACES[$index]}" ]]; then
            success "Added $iface as ${SEGMENT_NAMES[$index]}."
            printf 'Gateway: %s/%s\nSubnet: %s\nDHCP: %s-%s\n' \
                "${SEGMENT_GATEWAYS[$index]}" "${SEGMENT_PREFIXES[$index]}" \
                "${SEGMENT_NETWORKS[$index]}" "${SEGMENT_DHCP_STARTS[$index]}" "${SEGMENT_DHCP_ENDS[$index]}"
            return 0
        fi
    done
    die "ENRA did not add $iface. Review the warnings above and run 'sudo enra logs'."
)

setup_segment() {
    local action="${1:-help}"
    shift || true
    case "$action" in
        add) setup_interface "$@" ;;
        remove) remove_segment "$@" ;;
        list)
            require_root setup-segment-list
            load_config
            [[ "$NETWORK_MODE" == "routed" ]] || die "Routed segments are only available in Routed mode."
            local i
            for ((i = 0; i < ${#SEGMENT_IFACES[@]}; i++)); do
                printf '%-16s %-12s %-18s %s\n' \
                    "${SEGMENT_IFACES[$i]}" "${SEGMENT_NAMES[$i]}" \
                    "${SEGMENT_GATEWAYS[$i]}" "${SEGMENT_NETWORKS[$i]}"
            done
            ;;
        *)
            printf 'Usage: sudo enra setup segment <add|remove|list> [interface]\n'
            return 2
            ;;
    esac
}

save_firewall_config() {
    local backup
    backup="$(mktemp "$CONFIG_DIR/.enra-firewall.backup.XXXXXX")"
    cp -a "$CONFIG_FILE" "$backup"
    if ! save_main_config; then
        cp -a "$backup" "$CONFIG_FILE"
        rm -f "$backup"
        die "Could not save ENRA firewall settings. Previous configuration restored."
    fi
    if systemctl is-active --quiet enra-network.service; then
        if ! systemctl restart enra-network.service; then
            warn "Firewall update failed. Restoring the previous policy."
            cp -a "$backup" "$CONFIG_FILE"
            load_config
            systemctl restart enra-network.service ||
                warn "Firewall rollback failed. Inspect 'sudo enra logs' and 'sudo nft list table inet enra'."
            rm -f "$backup"
            die "Firewall update failed. Previous configuration was restored where possible."
        fi
    fi
    rm -f "$backup"
}

setup_firewall() {
    require_root setup-firewall
    require_systemd
    load_config
    [[ "$NETWORK_MODE" == "routed" ]] || die "Segment firewall controls require Routed mode."
    local action="${1:-status}" first="${2:-}" second="${3:-}" pair tmp i found=no
    local iface configured existing
    local -a updated_pairs=()

    case "$action" in
        status)
            printf 'Global inter-segment access: %s\n' "$ALLOW_INTER_SEGMENT_TRAFFIC"
            if [[ "$ALLOW_INTER_SEGMENT_TRAFFIC" == "true" ]]; then
                printf 'All routed segments can communicate with one another.\n'
            elif (( ${#SEGMENT_ALLOW_PAIRS[@]} == 0 )); then
                printf 'No inter-segment communication is allowed.\n'
            else
                printf 'Allowed bidirectional segment pairs:\n'
                for pair in "${SEGMENT_ALLOW_PAIRS[@]}"; do printf '  %s\n' "$pair"; done
            fi
            ;;
        allow|deny)
            [[ "$#" -eq 3 ]] || die "Usage: sudo enra setup firewall $action <interface-a> <interface-b>"
            [[ "$first" =~ ^[[:alnum:]_.:-]{1,15}$ && "$second" =~ ^[[:alnum:]_.:-]{1,15}$ ]] ||
                die "Invalid interface name."
            [[ "$first" != "$second" ]] || die "Choose two different segments."
            for iface in "$first" "$second"; do
                found=no
                for configured in "${SEGMENT_IFACES[@]}"; do
                    [[ "$configured" != "$iface" ]] || found=yes
                done
                [[ "$found" == "yes" ]] || die "$iface is not a configured ENRA segment."
            done
            if [[ "$first" > "$second" ]]; then tmp="$first"; first="$second"; second="$tmp"; fi
            pair="$first|$second"
            if [[ "$action" == "allow" ]]; then
                ALLOW_INTER_SEGMENT_TRAFFIC=false
                found=no
                for existing in "${SEGMENT_ALLOW_PAIRS[@]}"; do
                    [[ "$existing" != "$pair" ]] || found=yes
                done
                [[ "$found" == "yes" ]] || SEGMENT_ALLOW_PAIRS+=("$pair")
                save_firewall_config
                success "Allowed bidirectional traffic between $first and $second."
            else
                [[ "$ALLOW_INTER_SEGMENT_TRAFFIC" != "true" ]] ||
                    die "Global allow-all is active. Run 'sudo enra setup firewall restrict' first."
                for existing in "${SEGMENT_ALLOW_PAIRS[@]}"; do
                    [[ "$existing" == "$pair" ]] || updated_pairs+=("$existing")
                done
                SEGMENT_ALLOW_PAIRS=("${updated_pairs[@]}")
                save_firewall_config
                success "Removed the allow rule between $first and $second."
            fi
            ;;
        allow-all)
            ALLOW_INTER_SEGMENT_TRAFFIC=true
            save_firewall_config
            success "All routed segments can now communicate with each other."
            ;;
        restrict)
            ALLOW_INTER_SEGMENT_TRAFFIC=false
            save_firewall_config
            success "Allow-list mode enabled. Only explicitly allowed segment pairs can communicate."
            ;;
        isolate)
            ALLOW_INTER_SEGMENT_TRAFFIC=false
            SEGMENT_ALLOW_PAIRS=()
            save_firewall_config
            success "All routed segments are isolated from one another."
            ;;
        *)
            printf 'Usage:\n'
            printf '  sudo enra setup firewall status\n'
            printf '  sudo enra setup firewall allow <interface-a> <interface-b>\n'
            printf '  sudo enra setup firewall deny <interface-a> <interface-b>\n'
            printf '  sudo enra setup firewall restrict|allow-all|isolate\n'
            return 2
            ;;
    esac
}

setup_dhcp() {
    require_root setup-dhcp
    require_systemd
    load_config
    [[ "$NETWORK_MODE" == "routed" ]] || die "DHCP reservations require Routed mode."
    local action="${1:-list}" iface="${2:-}" mac="${3:-}" address="${4:-}" hostname="${5:--}"
    local reservation old_iface old_mac old_ip old_hostname found=no
    local -a updated=()
    case "$action" in
        list)
            printf '%-14s %-18s %-16s %s\n' "SEGMENT" "MAC ADDRESS" "IP ADDRESS" "HOSTNAME"
            for reservation in "${DHCP_RESERVATIONS[@]}"; do
                IFS='|' read -r old_iface old_mac old_ip old_hostname <<< "$reservation"
                printf '%-14s %-18s %-16s %s\n' "$old_iface" "$old_mac" "$old_ip" "${old_hostname:--}"
            done
            (( ${#DHCP_RESERVATIONS[@]} > 0 )) || log "No DHCP reservations configured."
            ;;
        reserve)
            [[ "$#" -ge 4 && "$#" -le 5 ]] || die "Usage: sudo enra setup dhcp reserve <segment-interface> <MAC> <IPv4> [hostname]"
            found=no
            local segment_index=-1 i
            for ((i = 0; i < ${#SEGMENT_IFACES[@]}; i++)); do
                if [[ "$iface" == "${SEGMENT_IFACES[$i]}" ]]; then found=yes; segment_index="$i"; fi
            done
            [[ "$found" == "yes" ]] || die "$iface is not a configured ENRA segment. Run: sudo enra setup segment list"
            mac="${mac,,}"
            [[ "$mac" =~ ^([[:xdigit:]]{2}:){5}[[:xdigit:]]{2}$ ]] || die "Invalid MAC address: $mac"
            python3 -c 'import ipaddress,sys; ipaddress.IPv4Address(sys.argv[1])' "$address" >/dev/null 2>&1 ||
                die "Invalid IPv4 address: $address"
            python3 -c 'import ipaddress,sys; n=ipaddress.ip_network(sys.argv[1], strict=False); a=ipaddress.ip_address(sys.argv[2]); sys.exit(0 if a in n and a != n.network_address and a != n.broadcast_address else 1)' "${SEGMENT_NETWORKS[$segment_index]}" "$address" ||
                die "$address is not a usable address inside ${SEGMENT_NETWORKS[$segment_index]}."
            [[ "$address" != "${SEGMENT_GATEWAYS[$segment_index]}" ]] || die "$address is the segment gateway and cannot be reserved."
            [[ "$hostname" == "-" || "$hostname" =~ ^[A-Za-z0-9]([A-Za-z0-9.-]{0,61}[A-Za-z0-9])?$ ]] ||
                die "Invalid hostname. Use letters, numbers, dots and hyphens."
            for reservation in "${DHCP_RESERVATIONS[@]}"; do
                IFS='|' read -r old_iface old_mac old_ip old_hostname <<< "$reservation"
                [[ "$old_mac" != "$mac" ]] || die "$mac already has a DHCP reservation ($old_ip on $old_iface). Remove it first."
                [[ "$old_ip" != "$address" ]] || die "$address is already reserved for $old_mac."
            done
            local config_backup dns_backup
            config_backup="$(mktemp "$CONFIG_DIR/.enra-dhcp.backup.XXXXXX")"
            dns_backup="$(mktemp "$CONFIG_DIR/.dnsmasq.backup.XXXXXX")"
            cp -a "$CONFIG_FILE" "$config_backup"
            cp -a "$DNSMASQ_FILE" "$dns_backup"
            DHCP_RESERVATIONS+=("$iface|$mac|$address|$hostname")
            if ! save_main_config || ! write_dnsmasq_config || ! dnsmasq --test --conf-file="$DNSMASQ_FILE" >/dev/null 2>&1 || ! systemctl restart enra-dnsmasq.service; then
                cp -a "$config_backup" "$CONFIG_FILE"
                cp -a "$dns_backup" "$DNSMASQ_FILE"
                systemctl restart enra-dnsmasq.service >/dev/null 2>&1 || true
                rm -f "$config_backup" "$dns_backup"
                die "DHCP reservation failed. Previous configuration was restored."
            fi
            rm -f "$config_backup" "$dns_backup"
            success "Reserved $address for $mac on $iface."
            ;;
        remove)
            [[ "$#" -eq 2 ]] || die "Usage: sudo enra setup dhcp remove <MAC>"
            mac="${iface,,}"
            [[ "$mac" =~ ^([[:xdigit:]]{2}:){5}[[:xdigit:]]{2}$ ]] || die "Invalid MAC address: $mac"
            for reservation in "${DHCP_RESERVATIONS[@]}"; do
                IFS='|' read -r old_iface old_mac old_ip old_hostname <<< "$reservation"
                if [[ "$old_mac" == "$mac" ]]; then found=yes; else updated+=("$reservation"); fi
            done
            [[ "$found" == "yes" ]] || die "No DHCP reservation found for $mac."
            local config_backup dns_backup
            config_backup="$(mktemp "$CONFIG_DIR/.enra-dhcp.backup.XXXXXX")"
            dns_backup="$(mktemp "$CONFIG_DIR/.dnsmasq.backup.XXXXXX")"
            cp -a "$CONFIG_FILE" "$config_backup"
            cp -a "$DNSMASQ_FILE" "$dns_backup"
            DHCP_RESERVATIONS=("${updated[@]}")
            if ! save_main_config || ! write_dnsmasq_config || ! dnsmasq --test --conf-file="$DNSMASQ_FILE" >/dev/null 2>&1 || ! systemctl restart enra-dnsmasq.service; then
                cp -a "$config_backup" "$CONFIG_FILE"
                cp -a "$dns_backup" "$DNSMASQ_FILE"
                systemctl restart enra-dnsmasq.service >/dev/null 2>&1 || true
                rm -f "$config_backup" "$dns_backup"
                die "Removing DHCP reservation failed. Previous configuration was restored."
            fi
            rm -f "$config_backup" "$dns_backup"
            success "Removed DHCP reservation for $mac."
            ;;
        *)
            printf 'Usage:\n  sudo enra setup dhcp list\n  sudo enra setup dhcp reserve <segment> <MAC> <IPv4> [hostname]\n  sudo enra setup dhcp remove <MAC>\n'
            return 2
            ;;
    esac
}


setup_wifi() {
    require_root setup-wifi
    require_systemd
    load_config
    [[ "$ACCESS_MODE" == "wifi" ]] || die "Wi-Fi settings are unavailable in wired-only mode. Run 'sudo enra setup' to switch access modes."
    configure_radio
    configure_security
    write_configuration
    systemctl restart enra-ap.service ||
        die "Could not restart the ENRA access point. Inspect 'sudo enra logs'."
    wait_for_ap_mode "$WIFI_IF" ||
        die "hostapd did not return $WIFI_IF to AP mode. Inspect 'sudo enra logs'."
    success "Wi-Fi settings updated. Network segments and their IP ranges were left unchanged."
}

setup_dns() {
    require_root setup-dns
    require_systemd
    load_config
    [[ "$NETWORK_MODE" == "routed" ]] || die "DNS settings for routed clients require Routed mode."
    local server="${1:-}"
    if [[ -z "$server" ]]; then
        read -r -p "Upstream DNS server [$DNS_UPSTREAM]: " server
        server="${server:-$DNS_UPSTREAM}"
    fi
    python3 -c 'import ipaddress,sys; ipaddress.IPv4Address(sys.argv[1])' "$server" >/dev/null 2>&1 ||
        die "Enter a valid IPv4 DNS server address."
    local config_backup dns_backup
    config_backup="$(mktemp "$CONFIG_DIR/.enra-dns.backup.XXXXXX")"
    dns_backup="$(mktemp "$CONFIG_DIR/.dnsmasq.backup.XXXXXX")"
    cp -a "$CONFIG_FILE" "$config_backup"
    cp -a "$DNSMASQ_FILE" "$dns_backup"
    DNS_UPSTREAM="$server"
    if ! save_main_config || ! write_dnsmasq_config || ! systemctl restart enra-dnsmasq.service; then
        cp -a "$config_backup" "$CONFIG_FILE"
        cp -a "$dns_backup" "$DNSMASQ_FILE"
        systemctl restart enra-dnsmasq.service >/dev/null 2>&1 || true
        rm -f "$config_backup" "$dns_backup"
        die "DNS update failed. Previous configuration was restored."
    fi
    rm -f "$config_backup" "$dns_backup"
    success "ENRA upstream DNS changed to $server. Network segments were left unchanged."
}

setup() {
    local action="${1:-full}"
    shift || true
    case "$action" in
        full|wizard) setup_full ;;
        hostname) setup_hostname "$@" ;;
        interface) setup_interface "$@" ;;
        segment) setup_segment "$@" ;;
        firewall) setup_firewall "$@" ;;
        wifi) setup_wifi ;;
        dns) setup_dns "$@" ;;
        dhcp) setup_dhcp "$@" ;;
        *)
            if [[ "$#" -eq 0 ]] && ip link show dev "$action" >/dev/null 2>&1; then
                setup_interface "$action"
            else
                printf 'Unknown setup target: %s\n' "$action" >&2
                printf 'Use: sudo enra setup [full|hostname|interface|segment|firewall|wifi|dns|dhcp]\n' >&2
                return 2
            fi
            ;;
    esac
}

usage() {
    cat <<'EOF'
ENRA - espress0's Network Routing Architecture

Usage:
  sudo enra setup                         Run the full interactive setup wizard
  sudo enra setup hostname [name]         Change the Linux host hostname
  sudo enra setup interface <iface>       Add one Ethernet interface as a routed segment
  sudo enra setup <iface>                 Shortcut for adding a routed Ethernet segment
  sudo enra setup segment <add|remove|list> [iface]
  sudo enra setup firewall <action>       Manage inter-segment access rules
  sudo enra setup wifi                    Reconfigure Wi-Fi without changing segments
  sudo enra setup dns [IPv4]              Change the DNS resolver for routed clients
  sudo enra setup dhcp <list|reserve|remove> Manage static DHCP reservations
  sudo enra devices                       Show connected and recently leased devices
  sudo enra devices scan [IPv4-address]   Actively scan ENRA LANs using ARP
  sudo enra doctor                        Run configuration and service diagnostics
  sudo enra help                          Show this help
  sudo enra status      Show configuration and service health
  sudo enra /validate   Check configuration, interfaces, firewall and services
  sudo enra preflight   Check whether required interfaces are available
  sudo enra ap-check    Verify that the Wi-Fi driver can switch into AP mode
  sudo enra reconcile   Reconcile ENRA services with currently connected hardware
  sudo enra /config     Edit the main ENRA configuration
  sudo enra /config show  Print the main ENRA configuration
  sudo enra update      Download and install the latest GitHub version
  sudo enra start       Start ENRA services
  sudo enra stop        Stop ENRA services for the current session
  sudo enra disable     Stop services and disable boot/hotplug startup
  sudo enra enable      Re-enable services and boot/hotplug startup
  sudo enra uninstall   Remove ENRA (asks for confirmation)
  sudo enra remove-segment <iface> Remove an Ethernet segment safely
  sudo enra logs        Show ENRA service logs

Automatic interfaces:
  ENRA monitors adapter hotplug and Ethernet carrier changes automatically.
  WIFI_MAC and UPLINK_MAC identify adapters across interface renames.
  Set AUTO_DISCOVER_WIFI=false to require the originally selected Wi-Fi adapter.
  ENRA brings up detected hardware-backed network interfaces at boot.
  Set AUTO_UP_INTERFACES=false in /etc/enra/enra.conf to disable link bring-up.
  Set AUTO_ADD_INTERFACES=false to disable automatic routed NIC integration.
  Set AUTO_UP_EXCLUDE="ens38 wlan1" to leave selected interfaces untouched.
  Automatic segment integration is routed-mode only and requires an unconfigured
  Ethernet NIC with no existing IP, master or default route.
  ENRA assigns a free /24 subnet, DHCP, NAT and segment isolation.

Network modes:
  bridge              Bridge Wi-Fi clients to an existing LAN/router
  routed              Create isolated IPv4 segments with DHCP and NAT

Security:
  WPA3-Personal       SAE with required PMF
  WPA2-Personal       PSK with AES/CCMP
  Transition          WPA2/WPA3 mixed authentication

Supported package families: Debian/Ubuntu, Fedora/RHEL, Arch and openSUSE.
systemd and a wireless driver with AP-mode support are required.
EOF
}

if [[ "${ENRA_SOURCE_ONLY:-false}" != "true" ]]; then
SELF_PATH="$(readlink -f "$0")"
ACTION="${1:-help}"
case "$ACTION" in
    setup) setup "${@:2}" ;;
    status) status ;;
    devices) devices "${@:2}" ;;
    doctor) validate ;;
    dhcp) setup_dhcp "${@:2}" ;;

    preflight) preflight ;;
    reconcile) reconcile ;;
    monitor-links) monitor_links ;;
    validate|/validate) validate ;;
    config|/config) config "${@:2}" ;;
    update) update ;;
    refresh) refresh ;;
    logs) logs ;;
    start) start ;;
    stop) stop ;;
    disable) disable ;;
    enable) enable ;;
    uninstall) uninstall ;;
    remove-segment) remove_segment "${@:2}" ;;
    devices-up) devices_up ;;
    hotplug-add) hotplug_add "${@:2}" ;;
    hotplug-scan) scan_new_interfaces ;;
    network-up) network_up ;;
    network-down) network_down ;;
    driver-load) driver_load ;;
    ap-check)
        require_root ap-check
        load_config
        check_ap_mode "$WIFI_IF"
        ;;
    help|-h|--help) usage ;;
    *) usage; die "Unknown command: $ACTION" ;;
esac
fi
