import socket
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

import status as config


class NetworkTest(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name)
        self.addresses = {}
        self.routes = ["Iface Destination Gateway Flags RefCnt Use Metric Mask"]
        for target, kwargs in (
            ("status.net_root", {"new": self.root}),
            ("status.read_file", {"side_effect": self.read}),
            ("status.socket.socket", {}),
            ("status.fcntl.ioctl", {"side_effect": self.ioctl}),
        ):
            mock = patch(target, **kwargs)
            mock.start()
            self.addCleanup(mock.stop)

    def read(self, path):
        if str(path) == "/proc/net/route":
            return "\n".join(self.routes)
        return Path(path).read_text()

    def add(self, name, address, mask, metric=None, carrier=True):
        device = self.root / name
        device.mkdir()
        (device / "carrier").write_text("1" if carrier else "0")
        self.addresses[name] = (address, mask)
        if metric is not None:
            self.routes.append(f"{name} 00000000 0100000A 0003 0 0 {metric} 00000000")

    def ioctl(self, fd, request, interface):
        name = interface.split(b"\0")[0].decode()
        addr, mask = self.addresses[name]
        if not addr:
            raise OSError("No IPv4 address")
        value = {config.SIOCGIFADDR: addr, config.SIOCGIFNETMASK: mask}[request]
        return bytes(20) + socket.inet_aton(value) + bytes(232)

    def test_lower_metric_wins(self):
        self.add("enp1s0", "10.0.1.15", "255.255.255.0", 600)
        self.add("wlp2s0", "192.168.20.11", "255.255.254.0", 100)
        self.assertEqual(config.local_address(), ("wifi", "192.168.20.11/23"))

    def test_cable_unplugged(self):
        self.add("eth0", "10.0.0.20", "255.255.255.0", 10, carrier=False)
        self.add("wlan0", "172.16.0.142", "255.255.255.192", 20)
        self.assertEqual(config.local_address(), ("wifi", "172.16.0.142/26"))

    def test_local_subnet_without_gateway(self):
        self.add("docker0", "172.17.0.1", "255.255.0.0")
        self.add("eth0", "10.0.0.4", "255.255.255.252")
        self.assertEqual(config.local_address(), ("lan", "10.0.0.4/30"))

    def test_waiting_for_dhcp(self):
        self.add("lo", "127.0.0.1", "255.0.0.0")
        self.add("eth0", None, None, 10)
        self.add("wlx0001", "169.254.1.1", "255.255.0.0")
        self.assertEqual(config.local_address(), ("offline", "No IPv4"))

    def test_address_refresh(self):
        self.add("eth0", "10.0.0.20", "255.255.255.0", 10)
        self.assertEqual(config.local_address(), ("lan", "10.0.0.20/24"))
        self.addresses["eth0"] = ("10.0.0.129", "255.255.255.128")
        self.assertEqual(config.local_address(), ("lan", "10.0.0.129/25"))
