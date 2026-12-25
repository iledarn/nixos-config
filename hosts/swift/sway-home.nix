{
  pkgs,
  lib,
  ...
}: {
  # GTK apps read these under any desktop.
  dconf.settings = let
    fileChooser = {
      date-format = "regular";
      location-mode = "path-bar";
      show-hidden = false;
      show-size-column = true;
      show-type-column = true;
      sort-column = "modified";
      sort-order = "descending";
      type-format = "category";
    };
  in {
    "org/gnome/desktop/interface" = {
      color-scheme = "prefer-light";
      cursor-size = 32;
    };
    "org/gtk/settings/file-chooser" = fileChooser // {sort-directories-first = false;};
    "org/gtk/gtk4/settings/file-chooser" =
      fileChooser
      // {
        sort-directories-first = true;
        view-type = "list";
      };
  };
  programs.ssh.settings."*".AddKeysToAgent = lib.mkForce "yes";
  # graphical-session.target refuses manual start; a target that BindsTo it
  # is the standard way for a compositor to activate it.
  systemd.user.targets.sway-session.Unit = {
    Description = "Sway compositor session";
    BindsTo = ["graphical-session.target"];
    Wants = ["graphical-session-pre.target"];
    After = ["graphical-session-pre.target"];
  };
  # Left click on a Claude or Telegram notification: run its default action
  # and bring the window forward. Both get the xdg-activation token mako sends
  # with the action but don't use it, so Sway only marks them urgent.
  xdg.configFile."mako/config".text = let
    clickFocuses = appName: appId: ''
      [app-name="${appName}"]
      on-button-left=exec makoctl invoke -n "$id" default; makoctl dismiss -n "$id"; swaymsg '[app_id="${appId}"] focus'
    '';
  in
    clickFocuses "Claude" "com.anthropic.Claude"
    + clickFocuses "Telegram Desktop" "org.telegram.desktop";
  xdg.configFile."sway/config".text = ''
    set $mod Mod4
    font pango:monospace 10
    floating_modifier $mod normal
    default_border pixel 2
    output * bg #241f31 solid_color

    input type:keyboard {
      xkb_layout us,ru
      xkb_options ctrl:nocaps,grp:shifts_toggle
    }
    input type:touchpad {
      tap enabled
    }

    # Hand the session's env to systemd, then bring up graphical-session.target:
    # xdg-desktop-portal is Requisite= on it, and without the portal Flatpak
    # apps (Telegram) can't open links or file pickers. Stopping first drops a
    # stale target left over from a previous Sway login.
    exec "systemctl --user stop sway-session.target; ${pkgs.dbus}/bin/dbus-update-activation-environment --systemd WAYLAND_DISPLAY SWAYSOCK XDG_CURRENT_DESKTOP XDG_SESSION_TYPE && systemctl --user start sway-session.target"
    exec mako
    # polkit authentication agent: without one, polkit can't prompt, and
    # KeePassXC Quick Unlock (password via polkit) has nothing to ask.
    exec ${pkgs.polkit_gnome}/libexec/polkit-gnome-authentication-agent-1
    # Secret Service provider (Settings > Secret Service Integration).
    exec keepassxc --minimized
    assign [app_id="^org\.keepassxc\.KeePassXC$"] workspace number 9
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

    # Screenshot a selection and annotate it in Satty: Enter copies and closes,
    # Ctrl+S saves to ~/Pictures, Esc discards. wl-copy keeps the image on the
    # clipboard after Satty's window is gone.
    bindsym --to-code Mod1+Shift+p exec grim -g "$(slurp)" - | satty --filename - --copy-command wl-copy --early-exit copy --actions-on-enter save-to-clipboard --actions-on-escape exit --output-filename ~/Pictures/screenshot-%Y%m%d-%H%M%S.png
    for_window [app_id="com.gabm.satty"] floating enable
    bindsym Print exec grim - | wl-copy
    bindsym --locked XF86AudioRaiseVolume exec wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+
    bindsym --locked XF86AudioLowerVolume exec wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-
    bindsym --locked XF86AudioMute exec wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle
    bindsym --locked XF86MonBrightnessUp exec brightnessctl set +5%
    bindsym --locked XF86MonBrightnessDown exec brightnessctl set 5%-

    # Workspace aliases and move shortcuts.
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
  '';
}
