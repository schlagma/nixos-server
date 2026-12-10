# Everything specific to this netcup vServer, shared by the installer ISO and
# the installed system.
#
# Values from the netcup SCP, tab "Netzwerk":
#
#   MAC    ea:62:c2:e3:0d:48
#   IPv4   152.53.86.229/22         gateway 152.53.84.1
#   IPv6   2a0a:4cc0:c0:24b2::/64   gateway fe80::1 (link local)
#
# netcup hands out neither DHCP leases nor router advertisements, both
# families are configured statically. These five values are the only thing to
# change when this config is reused for another server.

{ lib, ... }:

let
  ipv4Address = "152.53.86.229/22";
  ipv4Gateway = "152.53.84.1";

  # Our address out of the assigned /64.
  ipv6Address = "2a0a:4cc0:c0:24b2::229/64";
  ipv6Gateway = "fe80::1";
in
{
  # netcup runs KVM: the guest agent reports the state of the machine to the
  # SCP and makes "shutdown" from the panel work.
  services.qemuGuest.enable = true;

  # The whole network is configured by systemd-networkd. The installation
  # device profile pulls in NetworkManager, which would fight over the link.
  networking.networkmanager.enable = lib.mkForce false;
  networking.useNetworkd = true;
  networking.useDHCP = false;
  networking.dhcpcd.enable = false;

  systemd.network = {
    enable = true;

    networks."10-wan" = {
      # Single virtio NIC, named ens3 on current netcup hosts.
      matchConfig.Name = "en*";

      networkConfig = {
        DHCP = "no";
        IPv6AcceptRA = false;
      };

      address = [ ipv4Address ipv6Address ];

      routes = [
        { Gateway = ipv4Gateway; }
        { Gateway = ipv6Gateway; }
      ];

      linkConfig.RequiredForOnline = "routable";
    };

    wait-online.anyInterface = true;
  };

  networking.nameservers = [
    "2606:4700:4700::1111"
    "2606:4700:4700::1001"
    "1.1.1.1"
    "1.0.0.1"
  ];
}
