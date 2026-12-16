#!/usr/bin/env python3
import argparse
import ipaddress
import json
import logging
import re
import selectors
import socket
import struct
import subprocess
import time

DISCOVERY_MAGIC = b"DMZ_DISCOVER_V1"
DISCOVERY_PORT = 5005
MAX_DATAGRAM = 1024
MAX_PENDING = 256
REQUEST_TIMEOUT = 4
IP_PKTINFO = getattr(socket, "IP_PKTINFO", 8)

CONFIG_SCRIPT = r"""
source "$1"
printf 'MODE\t%s\n' "${NETWORK_MODE:-}"
printf 'UPLINK\t%s\n' "${UPLINK_IF:-}"
printf 'ALLOW_ALL\t%s\n' "${ALLOW_INTER_SEGMENT_TRAFFIC:-false}"
printf 'ALLOW_UPSTREAM\t%s\n' "${ALLOW_UPSTREAM_SEGMENT_TRAFFIC:-false}"
for iface in "${SEGMENT_IFACES[@]}"; do printf 'SEGMENT\t%s\n' "$iface"; done
for pair in "${SEGMENT_ALLOW_PAIRS[@]}"; do printf 'PAIR\t%s\n' "$pair"; done
"""


def load_config(path):
    try:
        result = subprocess.run(
            ["bash", "-c", CONFIG_SCRIPT, "enra-discovery-relay", path],
            check=True,
            capture_output=True,
            text=True,
            timeout=2,
        )
    except (OSError, subprocess.SubprocessError) as error:
        logging.warning("could not read ENRA configuration: %s", error)
        return [], False, set()

    mode = ""
    uplink = ""
    allow_all = False
    allow_upstream = False
    segments = []
    pairs = set()

    for line in result.stdout.splitlines():
        kind, _, value = line.partition("\t")
        if kind == "MODE":
            mode = value
        elif kind == "UPLINK" and re.fullmatch(r"[A-Za-z0-9_.:-]{1,15}", value):
            uplink = value
        elif kind == "ALLOW_ALL":
            allow_all = value.lower() in ("true", "yes", "1", "on")
        elif kind == "ALLOW_UPSTREAM":
            allow_upstream = value.lower() in ("true", "yes", "1", "on")
        elif kind == "SEGMENT" and re.fullmatch(r"[A-Za-z0-9_.:-]{1,15}", value):
            if value not in segments:
                segments.append(value)
        elif kind == "PAIR":
            source, separator, target = value.partition("|")
            if separator and source != target and source in segments and target in segments:
                pairs.add(frozenset((source, target)))

    if mode != "routed":
        return [], [], "", False, False, set()

    interfaces = list(segments)
    if uplink and uplink not in interfaces:
        interfaces.append(uplink)

    return interfaces, segments, uplink, allow_all, allow_upstream, pairs


def parse_interface_addresses(interface):
    addresses = []

    if "UP" not in interface.get("flags", []):
        return addresses

    for item in interface.get("addr_info", []):
        if item.get("family") != "inet" or item.get("scope") != "global":
            continue

        try:
            address = ipaddress.IPv4Address(item["local"])
            prefix = int(item["prefixlen"])
            network = ipaddress.IPv4Network((address, prefix), strict=False)
        except (KeyError, TypeError, ValueError):
            continue

        if not 0 < prefix < 31 or address.is_loopback or address.is_link_local or address.is_multicast or address.is_unspecified:
            continue

        addresses.append((address, network, network.broadcast_address))

    return addresses


def interface_snapshot(interfaces):
    try:
        result = subprocess.run(
            ["ip", "-j", "-4", "addr", "show"],
            check=True,
            capture_output=True,
            text=True,
            timeout=2,
        )
        raw_interfaces = json.loads(result.stdout)
    except (OSError, subprocess.SubprocessError, json.JSONDecodeError) as error:
        logging.warning("could not inspect ENRA interfaces: %s", error)
        return {}, set()

    by_index = {}
    local_addresses = set()
    wanted = set(interfaces)

    for interface in raw_interfaces:
        name = interface.get("ifname")
        if name not in wanted:
            continue

        addresses = parse_interface_addresses(interface)
        if not addresses:
            continue

        try:
            index = socket.if_nametoindex(name)
        except OSError:
            continue

        by_index[index] = (name, addresses)
        local_addresses.update(item[0] for item in addresses)

    return by_index, local_addresses


def pair_allowed(source, target, segments, uplink, allow_all, allow_upstream, allowed_pairs):
    if source == target:
        return False
    if source in segments and target == uplink:
        return True
    if source == uplink and target in segments:
        return allow_upstream
    return (
        source in segments
        and target in segments
        and (allow_all or frozenset((source, target)) in allowed_pairs)
    )


def valid_response(data, source, target_network):
    if source[1] != DISCOVERY_PORT:
        return False

    try:
        response = json.loads(data.decode("utf-8"))
        if not isinstance(response, dict) or response.get("service") != "dmz":
            return False

        source_ip = ipaddress.IPv4Address(source[0])
        response_ip = ipaddress.IPv4Address(response["ip"])
        mqtt_port = response.get("mqtt_port", 1883)
        if isinstance(mqtt_port, bool) or not isinstance(mqtt_port, int) or not 1 <= mqtt_port <= 65535:
            return False
    except (UnicodeDecodeError, json.JSONDecodeError, KeyError, TypeError, ValueError):
        return False

    return source_ip in target_network and response_ip == source_ip


def packet_info(ancillary):
    for level, kind, data in ancillary:
        if level == socket.IPPROTO_IP and kind == IP_PKTINFO and len(data) >= 12:
            interface_index, local_address, destination = struct.unpack("=I4s4s", data[:12])
            return interface_index, ipaddress.IPv4Address(local_address), ipaddress.IPv4Address(destination)
    return None, None, None


def close_pending(sock, selector, pending, request_sockets):
    metadata = pending.pop(sock, None)

    try:
        selector.unregister(sock)
    except (KeyError, ValueError):
        pass

    sock.close()

    if metadata:
        request_id = metadata[0]
        group = request_sockets.get(request_id)
        if group is not None:
            group.discard(sock)
            if not group:
                request_sockets.pop(request_id, None)


def close_request(request_id, selector, pending, request_sockets):
    for sock in list(request_sockets.get(request_id, ())):
        close_pending(sock, selector, pending, request_sockets)


def forward_request(selector, pending, request_sockets, request_id, requester, target_name, target_addresses):
    for local_ip, network, broadcast in target_addresses:
        if len(pending) >= MAX_PENDING:
            logging.warning("pending discovery limit reached")
            return

        sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)

        try:
            sock.setsockopt(socket.SOL_SOCKET, socket.SO_BROADCAST, 1)
            sock.bind((str(local_ip), 0))
            sock.sendto(DISCOVERY_MAGIC, (str(broadcast), DISCOVERY_PORT))
            sock.setblocking(False)
            selector.register(sock, selectors.EVENT_READ)
        except OSError as error:
            sock.close()
            logging.warning("could not relay discovery through %s: %s", target_name, error)
            continue

        pending[sock] = (request_id, requester, network, time.monotonic() + REQUEST_TIMEOUT)
        request_sockets.setdefault(request_id, set()).add(sock)
        logging.info("relayed discovery from %s through %s", requester[0], target_name)


def send_response(listener, data, requester, ingress_index, ingress_address):
    control = struct.pack("=I4s4s", ingress_index, ingress_address.packed, b"\0\0\0\0")
    listener.sendmsg(
        [data],
        [(socket.IPPROTO_IP, IP_PKTINFO, control)],
        0,
        requester,
    )


def run(config_path):
    if not hasattr(socket.socket, "recvmsg") or not hasattr(socket.socket, "sendmsg"):
        raise RuntimeError("ENRA discovery relay requires Linux UDP packet-info support")

    selector = selectors.DefaultSelector()
    listener = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    pending = {}
    request_sockets = {}
    request_id = 0

    try:
        listener.setsockopt(socket.SOL_SOCKET, socket.SO_BROADCAST, 1)
        listener.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        listener.setsockopt(socket.IPPROTO_IP, IP_PKTINFO, 1)
        listener.bind(("0.0.0.0", DISCOVERY_PORT))
        listener.setblocking(False)
        selector.register(listener, selectors.EVENT_READ)

        logging.info("listening on UDP %s for %s", DISCOVERY_PORT, DISCOVERY_MAGIC.decode())

        while True:
            now = time.monotonic()
            for sock, metadata in list(pending.items()):
                if metadata[3] <= now:
                    close_pending(sock, selector, pending, request_sockets)

            for key, _ in selector.select(timeout=0.25):
                sock = key.fileobj

                if sock is listener:
                    try:
                        data, ancillary, flags, requester = listener.recvmsg(
                            MAX_DATAGRAM, socket.CMSG_SPACE(12)
                        )
                    except BlockingIOError:
                        continue
                    except OSError as error:
                        logging.warning("could not receive discovery packet: %s", error)
                        continue

                    if flags & getattr(socket, "MSG_TRUNC", 0) or data != DISCOVERY_MAGIC:
                        continue

                    ingress_index, packet_local_address, destination = packet_info(ancillary)
                    if ingress_index is None:
                        continue

                    interfaces, segments, uplink, allow_all, allow_upstream, allowed_pairs = load_config(config_path)
                    snapshot, local_addresses = interface_snapshot(interfaces)
                    ingress = snapshot.get(ingress_index)
                    if ingress is None:
                        continue

                    ingress_name, ingress_addresses = ingress

                    try:
                        requester_ip = ipaddress.IPv4Address(requester[0])
                    except ValueError:
                        continue

                    if requester_ip in local_addresses or not any(
                        requester_ip in network for _, network, _ in ingress_addresses
                    ):
                        continue

                    matching_address = next(
                        (address for address, network, broadcast in ingress_addresses
                         if address == packet_local_address or destination == broadcast),
                        None,
                    )
                    is_broadcast = destination == ipaddress.IPv4Address("255.255.255.255")
                    is_broadcast = is_broadcast or any(
                        destination == broadcast for _, _, broadcast in ingress_addresses
                    )
                    if not is_broadcast:
                        continue

                    if matching_address is None:
                        matching_address = ingress_addresses[0][0]

                    targets = []
                    for target_index, (target_name, target_addresses) in snapshot.items():
                        if target_index != ingress_index and pair_allowed(
                            ingress_name, target_name, segments, uplink, allow_all, allow_upstream, allowed_pairs
                        ):
                            targets.append((target_name, target_addresses))

                    if not targets:
                        continue

                    request_id += 1
                    for target_name, target_addresses in targets:
                        forward_request(
                            selector, pending, request_sockets, request_id,
                            requester, target_name, target_addresses
                        )
                    if request_sockets.get(request_id):
                        for pending_sock in request_sockets[request_id]:
                            metadata = pending[pending_sock]
                            pending[pending_sock] = (
                                metadata[0], metadata[1], metadata[2],
                                metadata[3], ingress_index, matching_address
                            )
                    continue

                metadata = pending.get(sock)
                if metadata is None:
                    continue

                try:
                    data, source = sock.recvfrom(MAX_DATAGRAM)
                except (BlockingIOError, OSError):
                    continue

                request_id_for_response, requester, target_network, _, ingress_index, ingress_address = metadata
                if not valid_response(data, source, target_network):
                    continue

                try:
                    send_response(listener, data, requester, ingress_index, ingress_address)
                    logging.info("returned DMZ discovery response to %s", requester[0])
                except OSError as error:
                    logging.warning("could not return discovery response to %s: %s", requester[0], error)
                finally:
                    close_request(request_id_for_response, selector, pending, request_sockets)
    finally:
        for sock in list(pending):
            sock.close()
        selector.close()
        listener.close()


def main():
    parser = argparse.ArgumentParser(
        description="Relay permitted ENRA DMZ discovery broadcasts between routed segments."
    )
    parser.add_argument("--config", required=True, help="ENRA configuration file")
    args = parser.parse_args()
    logging.basicConfig(level=logging.INFO, format="[DISCOVERY] %(message)s")
    run(args.config)


if __name__ == "__main__":
    main()
