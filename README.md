# ENRA

[![Validate ENRA](https://github.com/3spress0/ENRA/actions/workflows/validate.yml/badge.svg)](https://github.com/3spress0/ENRA/actions/workflows/validate.yml)
[![License: CC0-1.0](https://img.shields.io/badge/license-CC0--1.0-lightgrey.svg)](LICENSE)
[![Version](https://img.shields.io/badge/version-0.11.1-blue.svg)](https://github.com/3spress0/ENRA)
[![Platform: Linux](https://img.shields.io/badge/platform-Linux-important.svg?logo=linux&logoColor=white)](#requirements)
[![Shell: Bash](https://img.shields.io/badge/shell-Bash-4EAA25.svg?logo=gnubash&logoColor=white)](enra.sh)

```text
   ▄▄▄▄▄▄▄▄▄▄     ▄▄▄▄▄▄▄▄▄▄       ▄▄▄▄▄▄▄▄▄▄       ▄▄▄▄▄▄▄▄▄▄
░▄▄ ▀▐████▀▀   ░▄▄ ▀▐████▀▀ ▄▄░ ░▄▄ ▀▀▐███▀▀ ▄▄░ ░▄▄ ▀▀▐███▀▀ ▄▄░
░██▀        ░░ ░██▀        ███░ ░██░░       ▄▐█░ ░██░░       ▄▐█░
░██▌ ░░░░░░░░░ ░██▌ ░░░░░░ ██▌░ ░██▒░ ░░░░ ░███░ ░██▒░ ░░░░ ░███░
░██▀ ░░░░░░░░░ ░██▀ ░░░░░░ ▐█▌░ ░██▓░ ░░░░  ▐██░ ░██▓░ ░░░░  ▐██░
░▒▀ ▄▄▄▄▄▄▄▄   ░▒▀  ░░░░░░  ▀█░ ░▀▀ ▄▄▄▄▄▄▄▄ ▀▀░ ░▀▀ ▄▄▄▄▄▄▄▄ ▀▀░
   █▓▓█▓█████░    ░░░░░░░░░░       █▓▓█▓█████       █▓▓█▓█████
░▄▄            ░▄▄  ░░░░░░  ▄█░ ░█▄          ▄▄░ ░█▄          ▄▄░
░██▌ ░░░░░░░░░ ░██▌ ░░░░░░ ▄██░ ░▓▌▄ ░░░░░ ░▀██░ ░▓▌▄ ░░░░░ ░▀██░
░██▌ ░░░░░░░░░ ░██▌ ░░░░░░ ███░ ░███ ░░░░░ ░▐██░ ░███ ░░░░░ ░▐██░
░██▓        ░░ ░██▓ ░░░░░░ ▀██░ ░█▀█ ░░░░░ ░▀█▀░ ░█▀█ ░░░░░ ░▀█▀░
░▒▀░▄▄▄███▄▄   ░▒▀  ░░░░░░  ▀▐░ ░█▀  ░░░░░   ▀ ░ ░█▀  ░░░░░   ▀ ░
```

**espress0's Network Routing Architecture**  
`Version 0.11.2` | Linux network infrastructure

ENRA turns a compatible Linux computer — a spare PC, mini PC, server or virtual machine — into a configurable router and Wi-Fi hotspot (access point) through a guided setup wizard, without hand-writing hostapd, dnsmasq or nftables configuration. It supports Wi-Fi access-point mode as well as wired-only Ethernet networks; wired-only mode does not require a wireless adapter. ENRA discovers network adapters, configures DHCP, DNS, NAT, routing, firewall isolation and the required systemd services, and recovers when a network interface or cable is temporarily disconnected.

**Features at a glance**

- Wi-Fi access point with WPA3-Personal, WPA2-Personal and WPA2/WPA3 transition security.
- Bridge mode (extend an existing LAN) or routed mode (isolated, firewalled IPv4 segments with their own DHCP, DNS and NAT).
- Wired-only router mode for machines without a Wi-Fi radio.
- Up to 32 routed Ethernet segments with per-segment gateways, DHCP ranges and inter-segment firewall policies.
- Static DHCP reservations, device discovery (`enra devices`), ARP scanning and live inter-segment traffic monitoring.
- Hardware recovery by MAC address, persistent link monitoring and hotplug support.
- Runs on systemd Linux distributions using APT (Debian, Ubuntu), DNF (Fedora, RHEL, Rocky Linux, AlmaLinux), Pacman (Arch Linux, Manjaro, EndeavourOS) or Zypper (openSUSE).

![ENRA guided setup wizard demo](docs/assets/setup-wizard.gif)

*Guided setup wizard: Wi-Fi access point with one additional routed Ethernet segment.*

## Get started

Open a terminal on the Linux system that will run ENRA and execute:

```bash
curl -fsSL https://raw.githubusercontent.com/3spress0/ENRA/main/install.sh | sudo bash
```

The installer downloads ENRA, installs its dependencies and launches the guided setup when an interactive terminal is available. You do not need to clone the repository or edit configuration files.

The setup wizard helps you:

1. Choose Wi-Fi access-point mode or wired-only Ethernet mode.
2. Choose whether ENRA should extend an existing LAN or create routed network segments.
3. Select the upstream and downstream network adapters.
4. Configure Wi-Fi settings when using wireless access.
5. Apply the configuration and start ENRA.

Press Enter to accept the recommended defaults. Routed mode is the default because it creates a separate network behind the upstream connection. Choose Bridge explicitly when you only want an additional access point on an existing LAN. Keep a copy of the Wi-Fi password: ENRA stores it in a root-only configuration file and does not display it again after setup.

To install without starting the wizard, run the installer with `--install-only`:

```bash
sudo ./install.sh --install-only
sudo enra setup
```

When the installer is piped into a non-interactive shell, it installs ENRA without starting the wizard. Start setup later with `sudo enra setup`.

## Requirements

- A systemd-based Linux distribution using APT, DNF, Pacman or Zypper.
- A Wi-Fi adapter and Linux driver capable of access-point mode when using Wi-Fi access. ENRA checks nl80211 capabilities and recognizes the upstream 8821au DKMS driver as provisional; hostapd must still successfully start the access point.
- For wired-only mode, at least two Ethernet interfaces: one upstream connection and one dedicated LAN interface. Additional LAN interfaces create additional isolated segments.
- An internet connection during installation.
- Root privileges to install packages and configure networking.
- A separate wired adapter for bridge mode, or an upstream network connection for routed mode.

ENRA supports these package families:

| Package manager | Distribution families |
|---|---|
| APT | Debian, Ubuntu and derivatives |
| DNF | Fedora, RHEL, Rocky Linux, AlmaLinux and derivatives |
| Pacman | Arch Linux, Manjaro, EndeavourOS and derivatives |
| Zypper | openSUSE |

This is package-manager support, not a guarantee that every distribution release, kernel or adapter has been tested. The Wi-Fi chipset, driver and firmware must support AP mode. WPA3 additionally requires compatible hostapd, driver, firmware and client devices.

Non-systemd distributions, OpenWrt, BSD, Windows and macOS are not supported by this installer.

## Choose a network mode

The setup wizard first asks how devices will connect to ENRA. Choose Wi-Fi when ENRA should broadcast a wireless network. Choose Wired-only when devices will connect through Ethernet and no Wi-Fi radio is available. Wired-only mode uses Routed networking and requires a separate upstream interface plus at least one dedicated downstream LAN interface. Virtual Ethernet adapters in a VM are valid interfaces, provided the hypervisor connects them to the intended networks. Wired-only mode does not broadcast Wi-Fi.

The network-mode choice then determines how connected devices reach the upstream network.

| Mode | What ENRA does | Choose it when |
|---|---|---|
| **Bridge** | Adds Wi-Fi to an existing Ethernet LAN. Your current router or firewall continues to provide DHCP, DNS, routing and network policy. | You want an additional wireless access point on the same network. |
| **Routed** | Creates separate IPv4 networks and provides DHCP, routing, NAT and firewall isolation. | You want wireless clients, wired clients or both on separate networks behind your existing router. This is the default mode. |

To change an existing installation from Bridge to Routed, run `sudo enra setup` and select Routed. ENRA now releases the previous bridge before reusing its Ethernet adapter as a routed segment. Running `sudo enra update` updates ENRA files and services but deliberately preserves the stored network mode; it does not switch an existing installation by itself.

### Bridge mode

```text
Wi-Fi clients
     |
  ENRA access point
     |
    br-enra
     |
Dedicated Ethernet adapter
     |
Existing router / firewall
(DHCP, DNS, routing and policy)
```

Bridge mode requires a dedicated wired adapter connected to the LAN you want to extend. ENRA protects the adapter carrying the Linux host's current default route. Do not choose the computer's only management or internet connection as the bridge port.

When the selected adapter has static global IPv4 or IPv6 addresses, ENRA moves those addresses to `br-enra` and stores them in its configuration so they are restored on startup. Stopping ENRA moves the addresses back to the wired adapter. Interfaces with dynamically assigned DHCP or SLAAC addresses are rejected because a temporary lease cannot safely be persisted as a static bridge address. Configure a static address for the bridge or use routed mode instead. Interfaces managed explicitly by ifupdown must also be reconfigured before ENRA can claim them.

The upstream router controls the network policy for wireless clients. Bridge mode does not create a separate guest-network security boundary.

### Routed mode

```text
Wi-Fi clients ---------+
                       |
Optional wired clients +-- ENRA gateways / DHCP / firewall / NAT
                       |                 |
                       +-----------------+
                                         |
                                  Upstream interface
                                         |
                              Existing router / Internet
```

With Wi-Fi access, ENRA creates a wireless IPv4 subnet and can add up to 32 dedicated Ethernet segments. With wired-only access, every routed segment is Ethernet-based and no wireless hardware or hostapd service is used. Each segment receives its own gateway, subnet and DHCP range.

In Wi-Fi mode, the wireless segment defaults to `10.42.0.1/24`. In wired-only mode, the first Ethernet segment uses that subnet. DHCP addresses default to `10.42.0.50-10.42.0.200`; additional segments receive separate subnets. Setup checks for conflicts and selects an available network when a suggested default is already in use.

By default, routed segments can access the upstream network but are isolated from one another and cannot accept new connections from the upstream side. Run `sudo enra setup firewall allow-all` to allow every routed segment to communicate with every other segment and allow hosts on the directly connected IPv4 subnet(s) of ENRA's upstream interface to initiate connections into every segment. This is intended for trusted lab or home networks: it exposes all routed clients to hosts on those upstream subnets. Use `sudo enra setup firewall restrict` to return to explicit allow-lists. ENRA continues to validate each segment's IPv4 source range and blocks IPv6 forwarding.

IPv6 forwarding through routed ENRA segments is blocked. ENRA does not currently provide IPv6 routing, DHCPv6 or router advertisements.

Wi-Fi mode is suitable when clients need wireless access. Wired-only mode requires one upstream Ethernet interface and at least one additional dedicated Ethernet interface for clients. In either mode, add separate wired segments only when each network should be isolated from the others.

## Cross-segment UDP discovery

In Routed mode, ENRA runs `enra-discovery-relay.service` to relay the AEGIS DMZ discovery request across routed interfaces. It listens for the existing `DMZ_DISCOVER_V1` UDP broadcast on port `5005`, derives each active interface's current broadcast address, and applies the existing routed access policy: segment-to-segment requests follow `ALLOW_INTER_SEGMENT_TRAFFIC` and `SEGMENT_ALLOW_PAIRS`; segment-to-upstream requests follow ENRA's existing outbound allowance; upstream-to-segment requests require `ALLOW_UPSTREAM_SEGMENT_TRAFFIC=true`.

The DMZ response is returned to the original device and source port through the interface on which its request arrived. ENRA refreshes the configured segment list and interface addresses when processing discovery requests, so DHCP address changes and routed segment updates do not require a fixed DMZ address, DHCP reservation or Pico firmware change. The relay is local to ENRA and does not enable IP forwarding or add a general inter-segment firewall rule.

The existing discovery response includes the MQTT broker credentials. As with direct DMZ discovery, any device on an interface path permitted to use this relay can request those credentials. Only allow trusted network paths to communicate, and treat the MQTT credentials as available to hosts on those paths.

## Wi-Fi security

ENRA supports these wireless security profiles:

- **WPA3-Personal:** SAE authentication with mandatory Protected Management Frames.
- **WPA2-Personal:** PSK authentication with AES/CCMP.
- **WPA2/WPA3 transition:** Supports both newer and older client devices.

The wizard recommends WPA2/WPA3 transition mode for compatibility. Choose WPA3-only when every device you plan to connect supports it. A compatible Wi-Fi adapter alone does not guarantee WPA3 support: the driver, firmware, hostapd build and client devices must also support the selected mode.

## Hardware detection and recovery

ENRA identifies configured Wi-Fi and Ethernet adapters by MAC address, allowing it to recover when Linux changes an interface name after a reboot or USB replug. Before reusing a configured interface name, ENRA checks that it still belongs to the saved adapter. If the original upstream or wired LAN adapter is absent, ENRA refuses to assign that role to unrelated hardware. When the original adapter returns under a new name, ENRA restores its saved role and updates DHCP/DNS bindings.

A persistent link monitor reacts to adapter and cable events. Disconnecting an Ethernet cable does not stop the Wi-Fi access point:

- In bridge mode, the access point and bridge remain available, but clients lose access to the upstream LAN until the cable is restored.
- In routed mode, local Wi-Fi and DHCP remain available, but clients cannot reach the upstream network until it returns.

In Wi-Fi mode, if the configured wireless adapter is missing, ENRA defers services that require the access point instead of allowing unrelated services to fail. In wired-only mode, ENRA does not look for a Wi-Fi adapter and continues to manage Ethernet segments. It can recover when configured Ethernet interfaces return.

In routed mode, ENRA can automatically add eligible dedicated Ethernet adapters as isolated segments. This is enabled by default and can be disabled with `AUTO_ADD_INTERFACES=false` in `/etc/enra/enra.conf`. Adapters with a static global IP address, default route, bridge/master assignment or explicit ifupdown configuration are skipped. When you explicitly select a dedicated adapter, ENRA releases its existing DHCP/SLAAC addresses before assigning the segment gateway. Automatic segment integration is disabled in bridge mode because silently bridging an unknown adapter could join unrelated networks.

## Driver handling

Wireless driver handling applies only when Wi-Fi access-point mode is selected. ENRA uses the driver already provided by Linux when it exposes a usable wireless interface. It does not replace a working driver. ENRA checks that the driver advertises AP capability and that the interface is not currently associated as a Wi-Fi client. It does not manually change the interface type before hostapd starts: hostapd performs the actual switch to AP mode. ENRA verifies that hostapd is active and the interface actually reports AP mode before reporting startup success. The hostapd service is rate-limited to prevent an endless restart loop.

For USB ID `0bda:0811`, when no wireless interface is available, setup can attempt the in-kernel `rtw88_8821au` driver and offer a targeted RTL8821AU DKMS fallback. This is a specific recovery path, not a universal driver installer. For other adapters, install the correct driver and firmware through your distribution, verify that the adapter appears with `iw dev`, then run `sudo enra setup` again.

The RTL8821AU maintainers recommend using an in-kernel driver where available. See the [upstream driver project](https://github.com/morrownr/8821au-20210708) and its [supported USB device IDs](https://github.com/morrownr/8821au-20210708/blob/main/supported-device-IDs) before using an external driver.

## ENRA commands

The installer places the `enra` command and updater in `/usr/local/sbin`.

| Command | Purpose |
|---|---|
| `sudo enra setup` | Run the full interactive setup wizard. |
| `sudo enra wifi` | View the current access-point settings or change the SSID/password without changing radio settings or network segments. |
| `sudo enra status` | Show ENRA configuration and service health. |
| `sudo enra /validate` | Check configuration, interfaces, firewall and services. |
| `sudo enra preflight` | Check whether interfaces required by the selected access mode are available. |
| `sudo enra reconcile` | Reconcile services with currently connected hardware. |
| `sudo enra logs` | Show ENRA service logs. |
| `sudo enra /config` | Edit the main configuration. |
| `sudo enra update` | Download and install the latest version from GitHub. |
| `sudo enra remove-segment <interface>` | Remove a managed routed Ethernet segment. |

Lifecycle commands:

| Command | Effect |
|---|---|
| `sudo enra start` | Start ENRA for the current session. |
| `sudo enra stop` | Stop ENRA for the current session without changing boot startup. |
| `sudo enra enable` | Enable boot startup and start ENRA. |
| `sudo enra disable` | Stop services and disable boot and hotplug startup, while keeping the configuration. |
| `sudo enra uninstall` | Ask for confirmation, then remove ENRA services, configuration and installed commands. |

A separately installed Wi-Fi DKMS driver is not removed by `sudo enra uninstall`.

### Modular setup

The full wizard is intended for first-time setup or a complete network redesign. For routine changes, use a focused setup command. These commands preserve unrelated network settings and only restart the service affected by the change. Use `sudo enra wifi` for the focused SSID/password menu; use `sudo enra setup wifi` when you also need to change the country, frequency, channel or security profile.

| Command | Effect |
|---|---|
| `sudo enra setup hostname [name]` | Change the Linux host's system hostname. Without a name, ENRA prompts for one. |
| `sudo enra setup interface ens34` | Add one existing Ethernet adapter as a new routed segment without rerunning the full wizard. |
| `sudo enra setup ens34` | Shortcut for adding that Ethernet adapter as a routed segment. |
| `sudo enra setup segment list` | List configured routed segments and their gateways/subnets. |
| `sudo enra setup segment remove ens34` | Remove one routed segment and its related pair firewall rules. |
| `sudo enra setup firewall status` | Show inter-segment and upstream-subnet access policy. |
| `sudo enra setup firewall allow ens38 ens34` | Allow bidirectional communication between only those two segments. |
| `sudo enra setup firewall deny ens38 ens34` | Remove that pair allow rule. |
| `sudo enra setup firewall restrict` | Disable broad segment and upstream access; use explicit pair and device allow-rules. |
| `sudo enra setup firewall allow-all` | Allow every routed segment and hosts on directly connected upstream IPv4 subnet(s) to communicate. |
| `sudo enra setup firewall allow-upstream` | Allow hosts on directly connected upstream IPv4 subnet(s) to initiate connections to all routed segments. |
| `sudo enra setup firewall isolate-upstream` | Block new upstream-to-segment connections again. |
| `sudo enra setup firewall isolate` | Disable broad segment/upstream access and remove pair allow-rules. |
| `sudo enra setup access list` | List upstream-to-device firewall exceptions. |
| `sudo enra setup access allow 192.168.150.1 ens34 10.44.0.116 tcp 22` | Allow one upstream IPv4 address to reach one device on one segment and TCP port. |
| `sudo enra setup access allow 192.168.150.1 ens34 10.44.0.116 tcp 1883` | Allow one upstream IPv4 address to reach one device using TCP port 1883. |
| `sudo enra setup access allow 192.168.150.1 ens34 10.44.0.116 icmp` | Allow ICMP echo requests from one upstream address to one device. |
| `sudo enra setup access remove 192.168.150.1 ens34 10.44.0.116 tcp 22` | Remove the matching upstream-to-device access exception. |
| `sudo enra setup wifi` | Reconfigure Wi-Fi radio, security, SSID and password without changing segment subnets. |
| `sudo enra setup dns [IPv4]` | Change the upstream DNS resolver for routed clients. |
| `sudo enra devices` | Show DHCP leases and observed neighbour entries by segment. |
| `sudo enra devices scan` | Actively discover devices on every configured segment using ARP. |
| `sudo enra devices monitor` | Observe IPv4 traffic routed between different ENRA segments in real time. |
| `sudo enra devices monitor --duration 30` | Monitor inter-segment traffic for 30 seconds, then exit. |
| `sudo enra devices scan 10.60.0.116` | Probe one IPv4 address across every configured segment, including devices retaining an old static address. |
| `sudo enra setup dhcp list` | List static DHCP reservations. |
| `sudo enra setup dhcp reserve ens38 AA:BB:CC:DD:EE:FF 10.43.0.50 pc` | Reserve an address for a device. |
| `sudo enra setup dhcp remove AA:BB:CC:DD:EE:FF` | Remove a static DHCP reservation. |
| `sudo enra doctor` | Run the configuration and service validation checks. |
| `sudo enra help` | Show available commands and usage. |

DHCP reservations are stored in the ENRA configuration and written into dnsmasq. The reserved address must belong to the selected segment subnet and cannot be its gateway. Reservations survive service restarts and ENRA updates. `enra devices` combines unexpired DHCP leases with kernel neighbour entries. A DHCP lease alone does not mean that a device is currently online; the neighbour state is shown separately when available. Run `sudo enra devices scan` to actively discover devices with ARP. Supply an IPv4 address to probe that address on each configured segment, which can locate a device that still has an address from an older network configuration.

`enra devices monitor` passively observes IPv4 packets entering and leaving ENRA's configured routed segment interfaces. It identifies endpoints using hostnames from active DHCP leases and MAC addresses from the lease and neighbour tables. The `IN` count records packets received from a source segment; `FORWARDED` records matching packets observed leaving the destination segment. This helps identify which devices are exchanging traffic across routed segments and whether ENRA is forwarding the packets. `NO EGRESS` means ENRA observed an incoming packet but did not observe a matching packet leaving the destination segment; the packet may have been blocked or dropped. The monitor does not inspect or store packet payloads. Devices without a known hostname are identified by MAC address. Traffic between devices on the same network segment does not need to cross ENRA and is not reliably visible.

Pair firewall rules are bidirectional. For example, `sudo enra setup firewall allow ens38 ens34` allows only those two routed segments to initiate connections to each other. Use `sudo enra setup firewall allow-all` when every ENRA segment and the hosts on ENRA's directly connected upstream subnet(s) should be able to communicate. Upstream access is limited to IPv4 source networks configured directly on the selected uplink; it does not open forwarding from unrelated interfaces or arbitrary routed Internet sources. Use `sudo enra setup firewall isolate-upstream` to keep segment-to-segment communication open while blocking new upstream-to-segment connections.

When broad upstream access is disabled, device access rules provide narrower exceptions. Each rule matches one source IPv4 address on the upstream interface, one configured segment, one destination device IPv4 address, and either a TCP/UDP destination port or ICMP echo requests. Replies are allowed by connection tracking; the rule does not expose the rest of the destination segment. These exceptions are bypassed while broad upstream access is enabled.

Adding an interface is refused when it has a static global IP address, a default route, a bridge/master assignment, or an ifupdown configuration. DHCP/SLAAC addresses on an explicitly selected dedicated adapter are released when ENRA takes ownership. This prevents ENRA from silently taking over an interface that is already doing something else. `setup hostname` changes the Linux gateway's hostname, not the hostnames of devices connected to ENRA.

## Diagnostics

Start with these commands when something does not work:

```bash
sudo enra status
sudo enra /validate
sudo enra logs
```

Use `enra status` to inspect ENRA-owned services, network addresses, wireless mode, startup state and recent logs. Use `enra /validate` for blocking configuration or service checks. Use `enra logs` to inspect service output.

ENRA manages its own systemd units, including `enra-devices.service`, `enra-link-monitor.service`, `enra-network.service`, `enra-ap.service` and `enra-hotplug-scan.service`. Routed mode also uses `enra-dnsmasq.service`. The distribution's `hostapd.service` or `dnsmasq.service` is not the ENRA service entry point; do not unmask or start those distribution units to operate ENRA.

Common checks:

- **No Wi-Fi adapter appears:** Check that Linux detects the adapter, install its driver and firmware, and verify it with `iw dev`. The driver must support AP mode.
- **A wired adapter is missing:** Check that the operating system or virtual machine detects it. For a VM, connect the virtual network adapter or pass the USB adapter through to the guest.
- **Bridge clients do not receive an address:** Confirm that the bridge port is connected to the intended LAN and that its upstream router provides DHCP.
- **Routed clients have no internet:** Check the selected upstream interface and its connection, then inspect `sudo enra status` and `sudo enra logs`.

## Configuration and limitations

The main configuration is stored in `/etc/enra/enra.conf`. Hostapd credentials and routed DHCP/DNS settings are stored separately under `/etc/enra`, with root-only permissions. Use `sudo enra /config` to edit the main configuration; edits are syntax-checked and backed up.

Important defaults:

- Automatic hardware link bring-up is enabled with `AUTO_UP_INTERFACES=true`.
- Automatic routed Ethernet segment integration is enabled with `AUTO_ADD_INTERFACES=true`.
- Inter-segment communication is disabled by default with `ALLOW_INTER_SEGMENT_TRAFFIC=false`.
- Broad access from directly connected upstream IPv4 subnet(s) into routed segments is disabled by default with `ALLOW_UPSTREAM_SEGMENT_TRAFFIC=false`.
- Automatic Wi-Fi discovery selects an adapter only when a single AP-capable interface is unambiguous.

ENRA does not currently implement VLAN management, 802.1X/RADIUS, captive portals, mesh networking, multi-AP roaming, per-client isolation or automatic channel selection. Review the network-mode behavior before connecting untrusted devices. In particular, bridge mode follows the upstream LAN's trust and firewall policy, while routed mode currently provides IPv4-only routing.

## Development and testing

ENRA is an early release. GitHub Actions checks Bash syntax, ShellCheck, setup behavior, firewall policy, packet forwarding in Linux network namespaces, kernel link-event delivery, and DHCP reservation/device-inventory behavior. DHCP tests validate generated configuration with dnsmasq, exercise reservation validation and rollback, and test lease/neighbour aggregation with isolated fixtures.

These automated tests cover important routing and recovery behavior, but they do not emulate physical Wi-Fi radios, chipset/driver compatibility, hostapd radio behavior or every DHCP client. Not every supported distribution, kernel, adapter, security mode or topology has been physically tested.

When reporting an issue, include your Linux distribution and version, kernel version, Wi-Fi chipset or USB ID, driver, selected network mode and relevant output from `sudo enra status` and `sudo enra logs`.
