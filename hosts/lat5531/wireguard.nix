{
  config,
  pkgs,
  username,
  ...
}: {
  environment.systemPackages = [pkgs.wireguard-tools];

  sops = {
    defaultSopsFile = ../../sops/lat5531.yaml;
    age.keyFile = "/home/${username}/.config/sops/age/keys.txt";
    secrets.wg_kaertech_home_private_key = {};
    templates."wg-kaertech-home.env".content = ''
      WG_KAERTECH_HOME_PRIVATE_KEY=${config.sops.placeholder.wg_kaertech_home_private_key}
    '';
  };

  networking.networkmanager.ensureProfiles = {
    environmentFiles = [config.sops.templates."wg-kaertech-home.env".path];
    profiles.kaertech-wg-home = {
      connection = {
        id = "Kaertech WG Home";
        type = "wireguard";
        interface-name = "wg-kaertech";
        autoconnect = false;
      };
      wireguard.private-key = "$WG_KAERTECH_HOME_PRIVATE_KEY";
      "wireguard-peer.8A15Wf7tCtqo5oQW8L/OHQdgg/FCU3F0M4pGY6QuxFU=" = {
        endpoint = "112.199.76.66:51821";
        allowed-ips = "0.0.0.0/0;::/0;";
      };
      ipv4 = {
        method = "manual";
        address1 = "192.168.200.2/32";
        dns = "192.168.200.1;";
        dns-search = "~.;";
      };
      ipv6 = {
        method = "manual";
        address1 = "fd7a:4249:2426:7b76::2/128";
        dns = "fd7a:4249:2426:7b76::1;";
        dns-search = "~.;";
      };
    };
  };
}
