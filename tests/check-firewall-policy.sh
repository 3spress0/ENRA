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

reject_rule() {
    local description="$1" pattern="$2"
    if grep -Fq -- "$pattern" "$ENRA_SCRIPT"; then
        printf '[FAIL] %s\n' "$description" >&2
        exit 1
    else
        printf '[PASS] %s\n' "$description"
    fi
}

require_rule "Per-interface IPv4 source validation exists" 'ip saddr != '
require_rule "Validator matches nftables normalized IPv4 source rules" 'expected_spoof_rule="iifname \"${SEGMENT_IFACES[$i]}\" ip saddr != ${SEGMENT_NETWORKS[$i]} drop"'
require_rule "Segment-to-uplink forwarding is IPv4-only" 'iifname { $segment_if_set } oifname "$UPLINK_IF" meta nfproto ipv4 accept'
require_rule "Inter-segment forwarding is explicitly IPv4-only" 'inter_segment_rule="iifname { $segment_if_set } oifname { $segment_if_set } meta nfproto ipv4 accept"'
require_rule "Trusted upstream forwarding is limited to directly connected IPv4 subnets" 'upstream_segment_rule="iifname \\"$UPLINK_IF\\" oifname { $segment_if_set } ip saddr { $upstream_network_set } meta nfproto ipv4 accept"'
require_rule "Trusted upstream IPv4 subnets are derived from the configured uplink" 'ip -o -4 address show dev "$UPLINK_IF" scope global'
require_rule "Explicit pair allow rules constrain both source and destination networks" 'ip saddr ${SEGMENT_NETWORKS[$from_index]} ip daddr ${SEGMENT_NETWORKS[$to_index]} accept'
require_rule "Pair allow rules include the reverse direction" 'inter_segment_rule+="${inter_segment_separator}iifname \"$to_iface\" oifname \"$from_iface\"'
require_rule "Segment allow-list is persisted in the main configuration" 'write_config_array SEGMENT_ALLOW_PAIRS "${SEGMENT_ALLOW_PAIRS[@]}"'
require_rule "Firewall supports a focused segment-pair allow command" 'allow|deny)'
require_rule "Firewall supports global isolation" 'isolate)'
require_rule "Removing a segment also removes its obsolete firewall pairs" 'SEGMENT_ALLOW_PAIRS=("${remaining_pairs[@]}")'
require_rule "Upstream device access rules are persisted in the main configuration" 'write_config_array UPSTREAM_ACCESS_RULES "${UPSTREAM_ACCESS_RULES[@]}"'
require_rule "Upstream device TCP/UDP rules match the source, destination, interface and port" 'ip daddr $access_destination $access_protocol dport $access_port ct state { new, established } accept'
require_rule "Upstream device ICMP rules are limited to echo requests" 'ip protocol icmp icmp type echo-request ct state { new, established } accept'
require_rule "Upstream device access rules are checked against the selected segment" 'destination not in network'
require_rule "Upstream device access source must route through ENRA uplink" 'route_iface="$(ip -4 route get "$source"'
require_rule "Removing a segment also removes its upstream access rules" 'UPSTREAM_ACCESS_RULES=("${remaining_access_rules[@]}")'
require_rule "Renamed routed segments retain their upstream access rules" 'rebind_upstream_access_interface "$old_iface" "$candidate"'
require_rule "Focused upstream access command is exposed" 'access) setup_access "$@" ;;'
require_rule "The setup help documents upstream device access rules" 'sudo enra setup access <action>'
require_rule "Upstream return traffic requires reply direction" 'ct state { established, related } ct direction reply accept'
require_rule "Forwarding from untrusted interfaces into segments is dropped" 'oifname { $segment_if_set } drop'
require_rule "Broad upstream access supersedes per-device exception generation" 'if [[ "$ALLOW_UPSTREAM_SEGMENT_TRAFFIC" != "true" ]]; then'
require_rule "Firewall supports a separate trusted-upstream isolation command" 'isolate-upstream)'
require_rule "Forwarding from segments to unauthorized interfaces is dropped" 'iifname { $segment_if_set } drop'
reject_rule "No broad established-traffic accept bypasses segment isolation" 'ct state established,related accept'
require_rule "Older configurations default inter-segment routing to disabled" 'ALLOW_INTER_SEGMENT_TRAFFIC="${ALLOW_INTER_SEGMENT_TRAFFIC:-false}"'
require_rule "Older configurations default broad upstream access to disabled" 'ALLOW_UPSTREAM_SEGMENT_TRAFFIC="${ALLOW_UPSTREAM_SEGMENT_TRAFFIC:-false}"'
require_rule "Global allow-all enables upstream and inter-segment access" 'ALLOW_UPSTREAM_SEGMENT_TRAFFIC=true'
require_rule "Restricted mode disables broad upstream access" 'ALLOW_UPSTREAM_SEGMENT_TRAFFIC=false'
require_rule "Disable, enable and uninstall commands are exposed" 'uninstall) uninstall ;;'
require_rule "Ethernet segment removal command is exposed" 'remove-segment) remove_segment "${@:2}" ;;'
require_rule "Removed segments are excluded from automatic discovery" 'AUTO_UP_EXCLUDE="${excluded_ifaces[*]}"'
require_rule "Validator inspects the active forwarding chain" 'nft list chain inet enra forward'
require_rule "Hotplug does not restart a stopped network service" 'if ! systemctl is-active --quiet enra-network.service; then'
require_rule "Automatic NIC scans skip the configured Wi-Fi and upstream interfaces" 'log "Skipping core ENRA interface: $iface"'
require_rule "Explicit interface additions still reject a core ENRA interface" 'if [[ "$force" == "yes" ]]; then'
require_rule "Network services preflight configured interfaces before startup" 'ExecCondition=/usr/local/sbin/enra preflight'
require_rule "Dependent network services use Wants to avoid failure cascades" 'Wants=enra-network.service'
require_rule "Adapter hotplug and cable carrier events are observed through netlink" 'ip monitor link'
require_rule "Validation skips dependent firewall checks while core interfaces are missing" 'Forwarding and firewall checks skipped because a required interface is missing.'

hotplug_unit="$(sed -n '/Description=ENRA automatic network segment/,/\[Service\]/p' "$ENRA_SCRIPT")"
if grep -Fq 'Requires=' <<< "$hotplug_unit"; then
    printf '[FAIL] Hotplug unit must not force-start ENRA networking\n' >&2
    exit 1
fi
printf '[PASS] Hotplug unit does not force-start ENRA networking\n'

printf 'Firewall policy checks passed. Packet-level behaviour still requires integration testing.\n'
