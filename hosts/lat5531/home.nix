{
  pkgs,
  lib,
  kb,
  ...
}: let
  # Web apps in a Chrome window of their own (no tabs, no address bar), each on
  # its workspace and started with Sway, so their notifications come from login
  # on. appId is what Chrome derives from the URL; host is what it writes into
  # the text of a notification from that site.
  webApps = {
    teams = {
      name = "Teams";
      url = "https://teams.cloud.microsoft/";
      host = "teams.cloud.microsoft";
      appId = "chrome-teams.cloud.microsoft__-Default";
      workspace = 4;
    };
    outlook = {
      name = "Outlook";
      url = "https://outlook.cloud.microsoft/mail/";
      host = "outlook.cloud.microsoft";
      appId = "chrome-outlook.cloud.microsoft__mail_-Default";
      workspace = 8;
    };
  };
  forEachWebApp = f: lib.concatMapStrings f (lib.attrValues webApps);
in {
  home.packages = [
    pkgs.obs-studio
    kb.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];

  xdg.desktopEntries =
    lib.mapAttrs (_: app: {
      inherit (app) name;
      exec = "google-chrome-stable --app=${app.url}";
      icon = "google-chrome";
      settings.StartupWMClass = app.appId;
    })
    webApps;

  sops.secrets.kb_odoo_api_key.sopsFile = ../../sops/lat5531.yaml;

  xdg.configFile."sway/config".text = lib.mkAfter ''

    # lat5531 only. Xwayland stays on here, so X11 apps get DISPLAY too.
    exec ${pkgs.dbus}/bin/dbus-update-activation-environment --systemd DISPLAY
    bindsym --locked XF86AudioMicMute exec ${pkgs.swayosd}/bin/swayosd-client --input-volume mute-toggle
    ${forEachWebApp (app: ''
      assign [app_id="^${lib.escapeRegex app.appId}$"] workspace number ${toString app.workspace}
      exec google-chrome-stable --app=${app.url}
    '')}
  '';

  # Laptop screen alone, or only the external one when plugged in (as GNOME had it).
  # The 32" UHD work monitor gets 1.25 (picked by eye, 1.4 and 1.6 were too much):
  # text is readable from ~32" away. kanshi takes the first profile that matches.
  xdg.configFile."kanshi/config".text = lib.mkForce ''
    profile undocked {
      output eDP-1 enable
    }
    profile docked-uhd {
      output eDP-1 disable
      output "ViewSonic Corporation VA3208-UHD *" enable scale 1.25
    }
    profile docked {
      output eDP-1 disable
      output HDMI-A-1 enable scale 1
    }
  '';

  xdg.configFile."mako/config".text = lib.mkMerge [
    # Bigger notifications. mkBefore: mako's global options have to come before
    # the first [criteria] section.
    (lib.mkBefore ''
      font=sans 12
      width=420
      height=200
    '')
    # A click opens the chat or mail in the web app's window, as for Claude and
    # Telegram in sway-home.nix. Chrome signs every notification "Google Chrome",
    # so the site's host in the text tells the apps apart. They stay until
    # clicked: Chrome's timeout is ignored here, and Teams itself is kept from
    # closing them by keep-ms-notifications.user.js in Tampermonkey
    # (~/agent-notes/scripts/tampermonkey_userscripts).
    (forEachWebApp (app: ''
      [app-name="Google Chrome" body~="${app.host}"]
      default-timeout=0
      ignore-timeout=1
      on-button-left=exec makoctl invoke -n "$id" default; makoctl dismiss -n "$id"; swaymsg '[app_id="${app.appId}"] focus'
    ''))
  ];
}
