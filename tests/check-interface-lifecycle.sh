#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
ENRA_SCRIPT="$ROOT_DIR/enra.sh"

require_rule() {
    local description="$1" pattern="$2"
    if grep -Fq -- "$pattern" "$ENRA_SCRIPT"; then
        printf '[PASS] %s\n' "$description"
    else
        printf '[FAIL] %s\n' "$description" >&2
        exit 1
    fi
}

require_rule "Wi-Fi adapter MAC identity is persisted" 'WIFI_MAC=%q'
require_rule "Ethernet uplink MAC identity is persisted" 'UPLINK_MAC=%q'
require_rule "Routed Ethernet segment MAC identities are persisted" 'write_config_array SEGMENT_MACS "${SEGMENT_MACS[@]}"'
require_rule "Wi-Fi interface selection verifies AP capability" 'supports_ap_mode "$iface"'
require_rule "A single unambiguous AP adapter can be discovered automatically" 'if (( count == 1 )); then'
require_rule "Ambiguous Wi-Fi adapter discovery never guesses" 'Multiple AP-capable Wi-Fi interfaces were detected'
require_rule "Wi-Fi adapters are rebound using saved MAC identity" 'if [[ "$mac" == "$WIFI_MAC" ]]; then'
require_rule "Ethernet and Wi-Fi uplinks are rebound using saved MAC identity" 'if [[ -n "$mac" && "$mac" == "$UPLINK_MAC" ]]; then'
require_rule "Existing upstream names are checked against saved MAC identity" 'Configured upstream interface name $UPLINK_IF now belongs to a different adapter'
require_rule "A missing saved upstream adapter is not replaced by an unrelated NIC" "Refusing to claim a different adapter; run 'enra setup' to choose a replacement."
require_rule "Wired-only segments resolve saved adapter identities before startup" 'resolve_wired_segment_interfaces || wifi_ready=no'
require_rule "Wired segments refuse an interface name reused by different hardware" 'Refusing to use $old_iface for ${SEGMENT_NAMES[$i]}'
require_rule "Wired hotplug handling validates configured adapter identities first" 'resolve_wired_segment_interfaces || return 0'
require_rule "Wired segment recovery rebuilds DHCP/DNS bindings" 'write_dnsmasq_config || { warn "Could not update DHCP/DNS bindings after wired LAN adapter recovery.'
require_rule "Replaced interface names are returned to NetworkManager" 'release_interface_to_network_manager "$old_iface"'
require_rule "Renamed routed Ethernet adapters restore their saved segment" 'Restoring saved Ethernet segment'
require_rule "Saved Ethernet segment matching uses the saved MAC" '"$mac" == "${SEGMENT_MACS[$index]:-}"'
require_rule "Linux link events are monitored continuously" 'ip monitor link'
require_rule "Link events invoke ENRA reconciliation" '"$INSTALLED_SCRIPT" reconcile'
require_rule "A missing bridge uplink does not tear down the local AP" 'Keeping the Wi-Fi access point and bridge running without its wired backhaul.'
require_rule "Ethernet carrier loss is reported without stopping routed Wi-Fi" 'Upstream Ethernet link is down. ENRA remains available locally and will use the uplink when carrier returns.'
require_rule "AP and DHCP services are wanted, not hard-required by network service" 'Wants=enra-network.service'
require_rule "Link monitor is installed as an ENRA systemd unit" 'Description=ENRA monitor for network adapter and carrier changes'
require_rule "Saved Wi-Fi driver module is loaded during adapter discovery" 'modprobe "$DRIVER_MODULE" >/dev/null 2>&1'
require_rule "Bridge uplink is reattached after an adapter returns" 'Bridge uplink $UPLINK_IF is not attached to $BRIDGE_IF; scheduling bridge recovery.'
require_rule "Routed segment MAC migration is persisted for legacy configs" 'Migrated routed segment adapter identities into the ENRA configuration.'
require_rule "Manual stop clears both runtime recovery markers" 'rm -f /run/enra/wifi-ready /run/enra/network-ready'
require_rule "Wired-only reconciliation starts routed networking without the AP service" 'if [[ "$ACCESS_MODE" == "wired" ]]; then'
require_rule "Wired-only mode does not require the AP service" 'if [[ "$ACCESS_MODE" == "wifi" ]]; then'
require_rule "AP capability check delegates actual mode switching to hostapd" 'hostapd performs the actual switch to AP mode during startup.'
require_rule "The ENRA AP service does not run a manual interface mode-switch preflight" 'ExecStart=$hostapd_bin $HOSTAPD_FILE'
require_rule "AP service start attempts are rate limited" 'StartLimitBurst=3'
require_rule "AP service failure is not reset on every link event" 'if [[ "$ENRA_INTERFACE_REBOUND" == "yes" ]]; then'
require_rule "Failed AP service is not retried on every reconciliation event" 'Automatic retries are paused to prevent a restart loop'
require_rule "Setup verifies the interface actually reached AP mode" 'wait_for_ap_mode "$WIFI_IF"'
require_rule "Bridge setup captures existing static interface addresses" 'capture_bridge_addresses "$iface"'
require_rule "Dynamic bridge addresses are rejected instead of persisted as static leases" 'dynamically assigned global IP address'
require_rule "Bridge addresses are saved in the persistent ENRA configuration" 'write_config_array BRIDGE_ADDRESSES'
require_rule "Bridge startup moves uplink addresses to br-enra" 'move_global_addresses "$UPLINK_IF" "$BRIDGE_IF"'
require_rule "Bridge shutdown restores addresses to the uplink" 'move_global_addresses "$BRIDGE_IF" "$UPLINK_IF"'
require_rule "Routed segment validation distinguishes dynamic addresses from static addresses" 'validate_routed_port_addresses "$iface"'
require_rule "Dynamic routed addresses are removed before the ENRA gateway is assigned" 'remove_dynamic_addresses "$iface"'
require_rule "Routed setup removes stale IPv4 link-local addresses before assigning its gateway" 'remove_ipv4_link_local_address "$iface"'
require_rule "IPv4 link-local cleanup deletes only 169.254/16 addresses" '[[ "$address" == 169.254.* ]] || continue'

printf 'ENRA interface lifecycle contract checks passed.\n'

if grep -Fq 'ExecStartPre=/usr/local/sbin/enra ap-check' "$ENRA_SCRIPT"; then
    printf '[FAIL] AP capability check must not change the interface before hostapd starts.\n' >&2
    exit 1
fi
printf '[PASS] AP service has no intrusive manual mode-switch preflight.\n'
