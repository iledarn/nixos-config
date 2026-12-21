{pkgs, ...}: {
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
      satty
      wl-clipboard
      thunar
      mako
      i3status
      brightnessctl
      libnotify
    ];
  };
  programs.dconf.enable = true;
  # GNOME turned Bluetooth on implicitly; Sway does not. Pair with `bluetui`.
  hardware.bluetooth.enable = true;
  environment.systemPackages = [pkgs.bluetui];
  # KeePassXC is the Secret Service (org.freedesktop.secrets) here. The
  # claude-desktop module turns gnome-keyring on with mkDefault; without a
  # PAM-unlocked login keyring it only pops "Unlock Login Keyring" prompts.
  services.gnome.gnome-keyring.enable = false;
  # gcr-ssh-agent went with gnome-keyring. ssh -A (deploys, test-box refreshes)
  # needs a local agent to forward: OpenSSH's own, keys added on first use
  # (AddKeysToAgent in sway-home.nix).
  programs.ssh.startAgent = true;
  security.polkit.enable = true;
  # No fprintd: libfprint's egis0570 driver reads the EgisTec 1c7a:0570 but
  # finds no minutiae in its images, so enrollment never completes.
  nix.settings = {
    max-jobs = 1;
    cores = 2;
  };
}
