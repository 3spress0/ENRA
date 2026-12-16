import importlib.util
import ipaddress
import pathlib
import tempfile
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[1]
SPEC = importlib.util.spec_from_file_location("udp_discovery_relay", ROOT / "udp_discovery_relay.py")
RELAY = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(RELAY)


class DiscoveryRelayTests(unittest.TestCase):
    def test_interface_broadcast_is_derived_from_current_address(self):
        interface = {
            "flags": ["BROADCAST", "UP"],
            "addr_info": [{"family": "inet", "local": "10.44.0.1", "prefixlen": 24, "scope": "global"}],
        }
        addresses = RELAY.parse_interface_addresses(interface)
        self.assertEqual(len(addresses), 1)
        self.assertEqual(str(addresses[0][2]), "10.44.0.255")

    def test_point_to_point_and_non_global_addresses_are_ignored(self):
        interface = {
            "flags": ["UP"],
            "addr_info": [
                {"family": "inet", "local": "10.44.0.1", "prefixlen": 31, "scope": "global"},
                {"family": "inet", "local": "169.254.1.2", "prefixlen": 16, "scope": "link"},
            ],
        }
        self.assertEqual(RELAY.parse_interface_addresses(interface), [])

    def test_segment_pair_policy_is_bidirectional(self):
        segments = ["wlan0", "eth1", "eth2"]
        pairs = {frozenset(("wlan0", "eth1"))}
        self.assertTrue(RELAY.pair_allowed("wlan0", "eth1", segments, "ens33", False, False, pairs))
        self.assertTrue(RELAY.pair_allowed("eth1", "wlan0", segments, "ens33", False, False, pairs))
        self.assertFalse(RELAY.pair_allowed("wlan0", "eth2", segments, "ens33", False, False, pairs))
        self.assertFalse(RELAY.pair_allowed("wlan0", "wlan0", segments, "ens33", True, True, pairs))

    def test_segment_to_upstream_discovery_matches_existing_outbound_policy(self):
        segments = ["wlan0", "eth1"]
        self.assertTrue(RELAY.pair_allowed("wlan0", "ens33", segments, "ens33", False, False, set()))
        self.assertTrue(RELAY.pair_allowed("eth1", "ens33", segments, "ens33", False, False, set()))

    def test_upstream_to_segment_discovery_respects_upstream_policy(self):
        segments = ["wlan0", "eth1"]
        self.assertFalse(RELAY.pair_allowed("ens33", "wlan0", segments, "ens33", True, False, set()))
        self.assertTrue(RELAY.pair_allowed("ens33", "wlan0", segments, "ens33", True, True, set()))

    def test_allow_all_applies_between_distinct_segments(self):
        segments = ["wlan0", "eth1"]
        self.assertTrue(RELAY.pair_allowed("wlan0", "eth1", segments, "ens33", True, False, set()))
        self.assertFalse(RELAY.pair_allowed("wlan0", "ens33", segments, "ens33", False, False, set()))

    def test_only_valid_dmz_response_from_target_segment_is_accepted(self):
        network = ipaddress.IPv4Network("10.44.0.0/24")
        valid = b'{"service":"dmz","ip":"10.44.0.116","mqtt_port":1883}'
        self.assertTrue(RELAY.valid_response(valid, ("10.44.0.116", 5005), network))
        self.assertFalse(RELAY.valid_response(valid, ("10.44.0.117", 5005), network))
        self.assertFalse(RELAY.valid_response(valid, ("10.44.0.116", 5006), network))
        self.assertFalse(RELAY.valid_response(b'{"service":"other","ip":"10.44.0.116"}', ("10.44.0.116", 5005), network))
        self.assertFalse(RELAY.valid_response(b"not-json", ("10.44.0.116", 5005), network))
        self.assertFalse(RELAY.valid_response(b'{"service":"dmz","ip":"10.44.0.116","mqtt_port":70000}', ("10.44.0.116", 5005), network))

    def test_reads_current_enra_segment_and_upstream_policy(self):
        with tempfile.TemporaryDirectory() as directory:
            config = pathlib.Path(directory) / "enra.conf"
            config.write_text(
                'NETWORK_MODE="routed"\n'
                'UPLINK_IF="ens33"\n'
                'ALLOW_INTER_SEGMENT_TRAFFIC=false\n'
                'ALLOW_UPSTREAM_SEGMENT_TRAFFIC=true\n'
                'SEGMENT_IFACES=("wlan0" "eth1" "eth2")\n'
                'SEGMENT_ALLOW_PAIRS=("wlan0|eth1")\n',
                encoding="utf-8",
            )
            interfaces, segments, uplink, allow_all, allow_upstream, pairs = RELAY.load_config(str(config))
            self.assertEqual(interfaces, ["wlan0", "eth1", "eth2", "ens33"])
            self.assertEqual(segments, ["wlan0", "eth1", "eth2"])
            self.assertEqual(uplink, "ens33")
            self.assertFalse(allow_all)
            self.assertTrue(allow_upstream)
            self.assertEqual(pairs, {frozenset(("wlan0", "eth1"))})

    def test_reads_global_segment_allow_all_from_enra_configuration(self):
        with tempfile.TemporaryDirectory() as directory:
            config = pathlib.Path(directory) / "enra.conf"
            config.write_text(
                'NETWORK_MODE="routed"\n'
                'UPLINK_IF="ens33"\n'
                'ALLOW_INTER_SEGMENT_TRAFFIC=true\n'
                'SEGMENT_IFACES=("wlan0" "eth1")\n',
                encoding="utf-8",
            )
            interfaces, segments, uplink, allow_all, allow_upstream, pairs = RELAY.load_config(str(config))
            self.assertEqual(interfaces, ["wlan0", "eth1", "ens33"])
            self.assertEqual(segments, ["wlan0", "eth1"])
            self.assertEqual(uplink, "ens33")
            self.assertTrue(allow_all)
            self.assertFalse(allow_upstream)
            self.assertEqual(pairs, set())

    def test_bridge_mode_disables_cross_segment_discovery(self):
        with tempfile.TemporaryDirectory() as directory:
            config = pathlib.Path(directory) / "enra.conf"
            config.write_text(
                'NETWORK_MODE="bridge"\n'
                'UPLINK_IF="ens33"\n'
                'SEGMENT_IFACES=("wlan0" "eth1")\n'
                'ALLOW_INTER_SEGMENT_TRAFFIC=true\n',
                encoding="utf-8",
            )
            self.assertEqual(RELAY.load_config(str(config)), ([], [], "", False, False, set()))


if __name__ == "__main__":
    unittest.main()
