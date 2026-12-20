# WireGuard remote-access tunnel to the home network (WG-200), managed as a
# NetworkManager profile so it shows up in nmcli and DNS goes through
# systemd-resolved like every other connection.
#
# Full tunnel: AllowedIPs 0.0.0.0/0 and ::/0, so all traffic goes through it
# while it is up. autoconnect is off; bring it up with `nmcli connection up
# wg-home` and down with `nmcli connection down wg-home`.
#
# The private key is not in the repo. NetworkManager's ensure-profiles service
# reads it from envFile, a root-only file of the form
#   WG_HOME_PRIVATE_KEY=<base64 key>
# Once the sops age key is back on this machine, this can move to a system-level
# sops template and envFile can point at its path instead.
{...}: let
  envFile = "/etc/nixos-secrets/wg-home.env";
in {
  networking.networkmanager.ensureProfiles = {
    environmentFiles = [envFile];
    profiles.wg-home = {
      connection = {
        id = "wg-home";
        type = "wireguard";
        interface-name = "wg-home";
        autoconnect = false;
      };
      wireguard = {
        private-key = "$WG_HOME_PRIVATE_KEY";
      };
      "wireguard-peer.8A15Wf7tCtqo5oQW8L/OHQdgg/FCU3F0M4pGY6QuxFU=" = {
        endpoint = "112.199.76.66:51821";
        allowed-ips = "0.0.0.0/0;::/0;";
      };
      ipv4 = {
        method = "manual";
        address1 = "192.168.200.2/32";
        dns = "192.168.200.1;";
        # "~" makes the tunnel's resolver the default DNS route while it is up.
        # The ~kepi / ~odoo.local split DNS in services.resolved still applies.
        dns-search = "~;";
        # lat5531 sits on the office LAN, 192.168.31.0/24, which is also a common
        # home-router subnet. When the local Wi-Fi uses it too, its connected /24
        # wins over the full-tunnel default (that lives in NM's own table), so
        # pin the host as a /32 in the main table. Longest prefix beats the /24.
        route1 = "192.168.31.156/32";
        route1_options = "table=254";
      };
      ipv6 = {
        method = "manual";
        address1 = "fd7a:4249:2426:7b76::7/128";
        dns = "fd7a:4249:2426:7b76::1;";
        dns-search = "~;";
      };
    };
  };
}
