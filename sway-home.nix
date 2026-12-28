# Home Manager side of the "sway" boot entry (sway.nix). The sway config is
# hosts/swift/sway-home.nix from the swift branch as is; the lat5531-only lines
# are the block at its end.
{
  pkgs,
  lib,
  ...
}: {
  # The existing dconf.nix remains imported by home.nix.
  programs.ssh.settings."*".AddKeysToAgent = lib.mkForce "yes";
  xdg.configFile."sway/config".text = ''
    set $mod Mod4
    font pango:monospace 10
    floating_modifier $mod normal
    default_border pixel 2
    output * bg #241f31 solid_color

    input type:keyboard {
      xkb_layout us,ru
      xkb_options lv4:ralt_switch,ctrl:nocaps,grp:shifts_toggle
    }
    input type:touchpad {
      tap enabled
    }

    exec ${pkgs.dbus}/bin/dbus-update-activation-environment --systemd WAYLAND_DISPLAY SWAYSOCK XDG_CURRENT_DESKTOP XDG_SESSION_TYPE
    exec mako
    # Secret Service provider (Settings > Secret Service Integration).
    exec keepassxc --minimized
    exec ${pkgs.swayidle}/bin/swayidle -w timeout 300 '${pkgs.swaylock}/bin/swaylock -f -c 241f31' before-sleep '${pkgs.swaylock}/bin/swaylock -f -c 241f31' lock '${pkgs.swaylock}/bin/swaylock -f -c 241f31'

    bindsym $mod+Return exec foot
    bindsym $mod+d exec wofi --show drun
    bindsym $mod+e exec thunar
    bindsym $mod+Shift+q kill
    bindsym $mod+Shift+r reload
    # Power menu: swaynag ships with sway; Esc or the x closes it.
    bindsym $mod+Shift+e exec swaynag -t warning -m 'Power' -B 'Power off' 'systemctl poweroff' -B 'Reboot' 'systemctl reboot' -B 'Exit Sway' 'swaymsg exit'
    bindsym $mod+l exec swaylock -f -c 241f31
    bindsym $mod+Left focus left
    bindsym $mod+Right focus right
    bindsym $mod+Up focus up
    bindsym $mod+Down focus down
    bindsym $mod+Shift+Left move left
    bindsym $mod+Shift+Right move right
    bindsym $mod+Shift+Up move up
    bindsym $mod+Shift+Down move down
    bindsym $mod+f fullscreen toggle
    bindsym $mod+Shift+space floating toggle
    bindsym $mod+h splith
    bindsym $mod+v splitv
    bindsym $mod+s layout stacking
    bindsym $mod+w layout tabbed
    bindsym $mod+t layout toggle split

    # Alt+Tab: back to the previous workspace. Super+Tab: cycle windows here.
    bindsym Mod1+Tab workspace back_and_forth
    bindsym $mod+Tab focus next
    bindsym $mod+Shift+Tab focus prev

    # Screenshot selection copied directly to clipboard, without Flameshot.
    bindsym --to-code Mod1+Shift+p exec grim -g "$(slurp)" - | wl-copy
    bindsym Print exec grim - | wl-copy
    bindsym --locked XF86AudioRaiseVolume exec wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+
    bindsym --locked XF86AudioLowerVolume exec wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-
    bindsym --locked XF86AudioMute exec wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle
    bindsym --locked XF86MonBrightnessUp exec brightnessctl set +5%
    bindsym --locked XF86MonBrightnessDown exec brightnessctl set 5%-

    # Workspace aliases and move shortcuts from dconf.nix.
    bindsym --to-code Ctrl+Mod1+1 workspace number 1
    bindsym --to-code Ctrl+Shift+1 move container to workspace number 1
    bindsym --to-code Ctrl+Mod1+x workspace number 1
    bindsym --to-code Ctrl+Mod1+2 workspace number 2
    bindsym --to-code Ctrl+Shift+2 move container to workspace number 2
    bindsym --to-code Ctrl+Mod1+d workspace number 2
    bindsym --to-code Ctrl+Mod1+3 workspace number 3
    bindsym --to-code Ctrl+Shift+3 move container to workspace number 3
    bindsym --to-code Ctrl+Mod1+f workspace number 3
    bindsym --to-code Ctrl+Mod1+4 workspace number 4
    bindsym --to-code Ctrl+Shift+4 move container to workspace number 4
    bindsym --to-code Ctrl+Mod1+e workspace number 4
    bindsym --to-code Ctrl+Mod1+5 workspace number 5
    bindsym --to-code Ctrl+Shift+5 move container to workspace number 5
    bindsym --to-code Ctrl+Mod1+w workspace number 5
    bindsym --to-code Ctrl+Mod1+6 workspace number 6
    bindsym --to-code Ctrl+Shift+6 move container to workspace number 6
    bindsym --to-code Ctrl+Mod1+t workspace number 6
    bindsym --to-code Ctrl+Mod1+7 workspace number 7
    bindsym --to-code Ctrl+Shift+7 move container to workspace number 7
    bindsym --to-code Ctrl+Mod1+c workspace number 7
    bindsym --to-code Ctrl+Mod1+8 workspace number 8
    bindsym --to-code Ctrl+Shift+8 move container to workspace number 8
    bindsym --to-code Ctrl+Mod1+v workspace number 8
    bindsym --to-code Ctrl+Mod1+9 workspace number 9
    bindsym --to-code Ctrl+Shift+9 move container to workspace number 9
    bindsym --to-code Ctrl+Mod1+k workspace number 9
    bindsym --to-code Ctrl+Mod1+g workspace number 10
    bindsym --to-code Ctrl+Shift+g move container to workspace number 10
    bindsym --to-code Ctrl+Mod1+s workspace number 11
    bindsym --to-code Ctrl+Shift+s move container to workspace number 11
    bindsym --to-code Ctrl+Mod1+o workspace number 12
    bindsym --to-code Ctrl+Shift+o move container to workspace number 12

    bar {
      position top
      status_command ${pkgs.i3status}/bin/i3status
    }

    # lat5531 only. Xwayland stays on here, so X11 apps get DISPLAY too.
    exec ${pkgs.dbus}/bin/dbus-update-activation-environment --systemd DISPLAY
    # Password prompts for polkit actions, e.g. KeePassXC Quick Unlock.
    exec ${pkgs.polkit_gnome}/libexec/polkit-gnome-authentication-agent-1
    # Laptop screen alone, or only the external one when plugged in (as GNOME had it).
    exec ${pkgs.kanshi}/bin/kanshi
    bindsym --locked XF86AudioMicMute exec wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle
  '';

  xdg.configFile."kanshi/config".text = ''
    profile undocked {
      output eDP-1 enable
    }
    profile docked {
      output eDP-1 disable
      output HDMI-A-1 enable
    }
  '';

  # GNOME Text Editor is not in this entry; gedit as on swift.
  home.packages = [pkgs.gedit];
  xdg.mimeApps.defaultApplications."text/plain" = lib.mkForce "org.gnome.gedit.desktop";
}
