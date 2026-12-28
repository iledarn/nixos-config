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

  # Bigger notifications. mkBefore: mako's global options have to come before
  # the first [criteria] section, and sway-home.nix only has sections.
  xdg.configFile."mako/config".text = lib.mkBefore ''
    font=sans 12
    width=420
    height=200
  '';
}
