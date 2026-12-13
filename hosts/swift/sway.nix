{ pkgs, ... }: {
  programs.sway = {
    enable = true;
    xwayland.enable = false;
    wrapperFeatures.gtk = true;
    extraSessionCommands = ''
      export XDG_CURRENT_DESKTOP=sway
      export XDG_SESSION_TYPE=wayland
    '';
    extraPackages = with pkgs; [
      foot
      wofi
      swaylock
      swayidle
      swaybg
      grim
      slurp
      wl-clipboard
      xfce.thunar
      mako
      i3status
      brightnessctl
      libnotify
    ];
  };
  programs.dconf.enable = true;
  security.polkit.enable = true;
  nix.settings = {
    max-jobs = 1;
    cores = 2;
  };
}
