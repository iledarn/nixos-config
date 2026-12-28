# Latitude 5531, the work laptop: Kaertech dev services, face unlock, WireGuard.
{
  pkgs,
  username,
  kb,
  ...
}: {
  imports = [./wireguard.nix];

  # kb's Claude Code plugin at a username-independent path, so the shared
  # ~/.claude/settings.json (CLAUDE_CODE_PLUGIN_DIRS) works for every user/host.
  environment.etc."claude/kb-plugin".source = "${kb.packages.${pkgs.stdenv.hostPlatform.system}.default}/share/kb/claude-plugin";

  # The GNOME module used to turn these on.
  services.power-profiles-daemon.enable = true;
  services.upower.enable = true;
  services.udisks2.enable = true;
  services.gvfs.enable = true; # trash and removable drives in Thunar
  fonts.packages = [pkgs.adwaita-fonts];

  # Passwords live in KeePassXC only: Chrome and Brave get its extension and may
  # not save logins themselves (Zen has the same in home.nix). programs.chromium
  # only writes their policies, it installs no browser. The native messaging
  # manifest lets the extension in Chrome reach KeePassXC; under /etc,
  # KeePassXC's own settings page can't delete it.
  programs.chromium = {
    enable = true;
    extensions = [
      "oboonakemofpalcgghocfoadofidjkkk" # KeePassXC-Browser
      "dhdgffkkebhmkfjojejmpbldmpobfkfo" # Tampermonkey, for Teams notifications (home.nix)
    ];
    extraOpts.PasswordManagerEnabled = false;
  };
  environment.etc."opt/chrome/native-messaging-hosts/org.keepassxc.keepassxc_browser.json".source = "${pkgs.keepassxc}/etc/chromium/native-messaging-hosts/org.keepassxc.keepassxc_browser.json";

  # Native MySQL for local KMS (Kaertech Monitoring System) dev — the non-Docker
  # restore target used by the nixkms Django envs. NO credentials live here.
  # Admin is `root@localhost`, which MySQL
  # leaves passwordless over the world-readable unix socket (and which has
  # WITH GRANT OPTION) — that's what bootstraps the app user. The app/restore
  # user `kt_admin` and its password are created OUTSIDE nix (so the secret never
  # enters the world-readable nix store) and live only in ~/.my.cnf — the
  # ~/.pgpass analog. Bootstrap kt_admin with the restore-dev-db-kms skill's
  # scripts/bootstrap-native-mysql.sh after the first `nixos-rebuild`.
  services.mysql = {
    enable = true;
    package = pkgs.mysql84; # same major as KTS/KMS prod (CT 210 / CT 122, Ubuntu 26.04)
    settings.mysqld = {
      bind-address = "127.0.0.1"; # TCP on 3306 (matches Docker db + nixkms DB_PORT)
      character-set-server = "latin1";
      collation-server = "latin1_swedish_ci";
      restrict_fk_on_non_standard_key = "OFF";
    };
  };

  # Native Redis for local KMS dev — the cache/broker backend the nixkms Django
  # envs expect alongside MySQL. Mirrors services.mysql above. No credentials:
  # loopback only, no password (dev). The empty-name "" is the default instance,
  # which runs as redis.service.
  services.redis.servers."" = {
    enable = true;
    bind = "127.0.0.1"; # loopback only
    port = 6379; # TCP on 6379 (matches Docker redis + nixkms REDIS_PORT)
  };

  # Local-only nginx for the KTS v2 SPA (~/KAERTECH/kaertechKTSv2). Mirrors the
  # repo's nginx/nginx.conf: serve the prebuilt client, proxy /api to the Express
  # server and strip the /api prefix. The prefix strip is the trailing slash on
  # proxyPass (location /api/ + upstream ".../" = nginx's own rewrite), which is
  # the idiomatic equivalent of the repo's `rewrite ^/api/(.*)$ /$1 break`.
  #
  # Workers run as ildar because the document root lives under /home/ildar, which
  # is mode 0700 — the default `nginx` user cannot traverse it. Acceptable here
  # only because this vhost listens on loopback and serves a dev checkout; do not
  # copy this onto a shared or internet-facing host.
  services.nginx = {
    enable = true;
    user = "ildar";
    group = "users";
    recommendedProxySettings = true;
    recommendedGzipSettings = true;
    virtualHosts."kts-local" = {
      listen = [
        {
          addr = "127.0.0.1";
          port = 8080;
        }
      ];
      root = "/home/ildar/KAERTECH/kaertechKTSv2/client-build";
      locations."/" = {
        tryFiles = "$uri /index.html"; # SPA fallback for react-router paths
      };
      locations."/api/" = {
        proxyPass = "http://127.0.0.1:5000/";
      };
    };
  };

  # The NixOS nginx unit ships ProtectHome=yes, which makes /home appear EMPTY to
  # the service — so the document root above is unreachable no matter which user
  # the workers run as (the user=ildar setting is still needed on top of this, for
  # the 0700 traversal). nginx only ever reads the bundle, so read-only is enough.
  systemd.services.nginx.serviceConfig.ProtectHome = "read-only";

  virtualisation.docker.enable = true;

  users.users.${username} = {
    extraGroups = ["docker"];
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGITCpiGNem0NLwVYWl4X20noTFYfwUpMqrKBw/wzqCO ildar@swift"
    ];
  };

  # Face unlock (Howdy) with the Latitude 5531 IR camera, for polkit prompts only:
  # KeePassXC Quick Unlock and graphical admin prompts. Login, the lock screen,
  # sudo and pkexec keep the password. Howdy can be fooled by a good printed photo.
  # On a fresh install the emitter setup comes from hosts/lat5531/ir-emitter (below); the
  # face still has to be enrolled by hand (`sudo howdy add`), and is kept out of git.
  services.linux-enable-ir-emitter.enable = true; # device defaults to video2, the IR node
  # What `sudo linux-enable-ir-emitter configure` saved on 2026-11-18, put back into its
  # state directory when missing; a setup already there is never overwritten.
  systemd.tmpfiles.rules = let
    setup = ./ir-emitter;
    name = "pci-0000:00:14.0-usb-0:6:1.2-video-index0";
  in [
    "d /var/lib/linux-enable-ir-emitter 0755 root root -"
    "C \"/var/lib/linux-enable-ir-emitter/${name}\" 0644 root root - ${setup}/${name}"
    "C \"/var/lib/linux-enable-ir-emitter/${name}.ini\" 0644 root root - ${setup}/${name}.ini"
  ];
  services.howdy = {
    enable = true;
    settings.video.device_path = "/dev/v4l/by-path/pci-0000:00:14.0-usb-0:6:1.2-video-index0";
  };
  # services.howdy turns Howdy on for every PAM service as "required" (face AND
  # password); switch it off globally and make it an alternative to the password
  # for polkit only.
  security.pam.howdy.enable = false;
  security.pam.services.polkit-1.howdy = {
    enable = true;
    control = "sufficient";
  };
  # polkit 127 runs PAM in the sandboxed polkit-agent-helper@ unit (PrivateDevices,
  # DevicePolicy=strict), where Howdy finds no camera; let it reach V4L devices.
  systemd.services."polkit-agent-helper@".serviceConfig = {
    PrivateDevices = false;
    DeviceAllow = ["char-video4linux rw"];
  };
  # polkit can't tell PAM which action is being approved, so face would also be
  # enough for `pkexec <cmd>` as root. Refuse pkexec outright; sudo stays.
  security.polkit.extraConfig = ''
    polkit.addRule(function(action, subject) {
      if (action.id == "org.freedesktop.policykit.exec") {
        return polkit.Result.NO;
      }
    });
  '';

  # fstrim.timer is enabled by default, but discards only reach the NVMe if the
  # LUKS layer passes them through. lat5531-specific device UUID.
  boot.initrd.luks.devices."luks-7c78c455-b342-4f1e-9581-d450e15e00f9".allowDiscards = true;
}
