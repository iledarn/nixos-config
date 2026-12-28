{
  pkgs,
  lib,
  kb,
  ...
}: {
  home.packages = [
    pkgs.obs-studio
    kb.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];

  sops.secrets.kb_odoo_api_key.sopsFile = ../../sops/lat5531.yaml;

  xdg.configFile."sway/config".text = lib.mkAfter ''

    # lat5531 only. Xwayland stays on here, so X11 apps get DISPLAY too.
    exec ${pkgs.dbus}/bin/dbus-update-activation-environment --systemd DISPLAY
    bindsym --locked XF86AudioMicMute exec ${pkgs.swayosd}/bin/swayosd-client --input-volume mute-toggle
  '';

  # Laptop screen alone, or only the external one when plugged in (as GNOME had it).
  xdg.configFile."kanshi/config".text = lib.mkForce ''
    profile undocked {
      output eDP-1 enable
    }
    profile docked {
      output eDP-1 disable
      output HDMI-A-1 enable
    }
  '';
}
