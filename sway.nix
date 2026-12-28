# Boot entry "sway": this same system without GNOME. GNOME stays the default
# entry; pick "sway" in the systemd-boot menu, log in on the TTY and run `sway`.
# Mirrors hosts/swift/sway.nix on the swift branch; the lat5531-only parts are
# marked below.
#
# While booted into it, rebuild with
#   sudo nixos-rebuild switch --flake ~/nixos-config#lat5531 --specialisation sway
# A plain `switch` activates the GNOME base under the running sway session
# (/etc, user units and Home Manager files all flip to the GNOME ones).
# /etc/specialisation says which entry is running.
{
  pkgs,
  lib,
  username,
  ...
}: {
  specialisation.sway.configuration = {
    system.nixos.tags = ["sway"];
    environment.etc.specialisation.text = "sway";

    services.desktopManager.gnome.enable = lib.mkForce false;
    services.displayManager.gdm.enable = lib.mkForce false;
    services.xserver.enable = lib.mkForce false;
    xdg.portal.extraPortals = lib.mkForce [pkgs.xdg-desktop-portal-gtk pkgs.xdg-desktop-portal-wlr];

    programs.sway = {
      enable = true;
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
        thunar
        mako
        i3status
        brightnessctl
        libnotify
      ];
    };
    programs.dconf.enable = true;
    # KeePassXC is the Secret Service (org.freedesktop.secrets) here. The
    # claude-desktop module turns gnome-keyring on with mkDefault; without a
    # PAM-unlocked login keyring it only pops "Unlock Login Keyring" prompts.
    services.gnome.gnome-keyring.enable = false;
    # gcr-ssh-agent went with gnome-keyring. ssh -A (deploys, test-box refreshes)
    # needs a local agent to forward: OpenSSH's own, keys added on first use
    # (AddKeysToAgent in sway-home.nix).
    programs.ssh.startAgent = true;
    security.polkit.enable = true;

    # lat5531 only, from here on.

    # Turned on by the GNOME module in the base entry. Bluetooth carries the
    # K580 when it is not on the Unifying dongle.
    hardware.bluetooth.enable = true;
    services.power-profiles-daemon.enable = true;
    services.upower.enable = true;
    services.udisks2.enable = true;
    fonts.packages = [pkgs.adwaita-fonts];

    environment.systemPackages = with pkgs; [kanshi polkit_gnome];

    home-manager.users.${username}.imports = [./sway-home.nix];
  };
}
