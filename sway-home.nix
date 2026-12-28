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
    + clickFocuses "Telegram Desktop" "org.telegram.desktop"
    # "Copied to clipboard." after a screenshot: nothing to click, so it leaves
    # by itself after 1.5 s. Everything else stays until dismissed.
    + ''
      [app-name="satty"]
      default-timeout=1500
      ignore-timeout=1
      # Super+N, for calls and screen recordings: nothing is drawn, and what
      # came in meanwhile shows up when the mode is switched off.
      [mode=do-not-disturb]
      invisible=1
    '';
  # Status bar: i3status-rs rather than i3status for the keyboard layout block,
  # which listens to Sway's input events and updates the moment the layout
  # switches (Shift+Shift) instead of on the next poll.
  xdg.configFile."i3status-rust/config.toml".text = ''
    [theme]
    theme = "plain"
    [icons]
    icons = "none"

    # Shown only while do-not-disturb is on; Super+N sends the signal.
    [[block]]
    block = "custom"
    command = "${pkgs.mako}/bin/makoctl mode | grep -qx do-not-disturb && echo '{\"text\":\"DND\",\"state\":\"Warning\"}' || echo '{\"text\":\"\"}'"
    json = true
    hide_when_empty = true
    interval = "once"
    signal = 4

    [[block]]
    block = "keyboard_layout"
    driver = "sway"
    format = " $layout "
    [block.mappings]
    "English (US)" = "EN"
    "Russian (N/A)" = "RU"

    [[block]]
    block = "net"
    format = " {$ssid|$device}{ $ip|} "
    inactive_format = " net down "
    missing_format = " no net "

    [[block]]
    block = "disk_space"
    path = "/"
    format = " / $available "

    [[block]]
    block = "memory"
    format = " RAM $mem_used_percents "

    [[block]]
    block = "load"
    format = " load $1m "

    [[block]]
    block = "battery"
    format = " BAT $percentage{ $time_remaining.dur(hms:true, min_unit:m)|} "
    full_format = " BAT full "
    not_charging_format = " BAT $percentage "
    empty_format = " BAT $percentage "

    [[block]]
    block = "time"
    interval = 5
    format = " $timestamp.datetime(f:'%a %d %b %H:%M') "
  '';
  # Display profiles: kanshi picks the profile whose outputs match what is
  # plugged in. "*" matches any one other output, so the work monitor needs no
  # model name; the laptop panel (1920x1080 at scale 1) stays on the left.
  xdg.configFile."kanshi/config".text = ''
    profile laptop {
      output eDP-1 enable position 0,0
    }
    profile docked {
      output eDP-1 enable position 0,0
      output * enable position 1920,0
    }
  '';
  xdg.configFile."sway/config".text = ''
    set $mod Mod4
    font pango:monospace 10
    floating_modifier $mod normal
    default_border pixel 2
    # Gaps and borders only when there is more than one window on the
    # workspace; a lone window gets the whole screen edge to edge.
    gaps inner 4
    smart_gaps on
    hide_edge_borders --i3 smart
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
    exec ${pkgs.swayosd}/bin/swayosd-server
    # polkit authentication agent: without one, polkit can't prompt, and
    # KeePassXC Quick Unlock (password via polkit) has nothing to ask.
    exec ${pkgs.polkit_gnome}/libexec/polkit-gnome-authentication-agent-1
    # Secret Service provider (Settings > Secret Service Integration).
    exec keepassxc --minimized
    assign [app_id="^org\.keepassxc\.KeePassXC$"] workspace number 9
    # Lock after 5 min idle, blank the panel after 10 to save battery; any
    # input powers it back on. A fullscreen window (video, call) holds both off.
    exec ${pkgs.swayidle}/bin/swayidle -w timeout 300 '${pkgs.swaylock}/bin/swaylock -f -c 241f31' timeout 600 'swaymsg "output * power off"' resume 'swaymsg "output * power on"' before-sleep '${pkgs.swaylock}/bin/swaylock -f -c 241f31' lock '${pkgs.swaylock}/bin/swaylock -f -c 241f31'
    for_window [all] inhibit_idle fullscreen
    # Clipboard history: every copy (text or image) goes to cliphist;
    # Super+C picks an older entry with wofi and puts it back on the clipboard.
    exec ${pkgs.wl-clipboard}/bin/wl-paste --watch ${pkgs.cliphist}/bin/cliphist store
    # swayrd records window focus order for the swayr window switcher
    # (Super+Space); its menu is wofi by default.
    exec ${pkgs.swayr}/bin/swayrd
    # exec_always: a config reload resets every output to its defaults, and only
    # a fresh kanshi puts the profile (scale, which screens are on) back.
    exec_always "pkill -x kanshi; sleep 0.5; exec ${pkgs.kanshi}/bin/kanshi"

    bindsym $mod+Return exec foot
    bindsym --to-code $mod+d exec wofi --show drun
    bindsym --to-code $mod+e exec thunar
    bindsym --to-code $mod+c exec ${pkgs.cliphist}/bin/cliphist list | wofi --dmenu --prompt clipboard | ${pkgs.cliphist}/bin/cliphist decode | ${pkgs.wl-clipboard}/bin/wl-copy
    bindsym --to-code $mod+Shift+q kill
    bindsym --to-code $mod+Shift+r reload
    # Power menu: swaynag ships with sway; Esc or the x closes it.
    bindsym --to-code $mod+Shift+e exec swaynag -t warning -m 'Power' -B 'Power off' 'systemctl poweroff' -B 'Reboot' 'systemctl reboot' -B 'Exit Sway' 'swaymsg exit'
    # Do not disturb on/off; the bar shows DND while it is on.
    bindsym --to-code $mod+n exec "${pkgs.mako}/bin/makoctl mode -t do-not-disturb; pkill -RTMIN+4 i3status-rs"
    bindsym --to-code $mod+l exec swaylock -f -c 241f31
    bindsym $mod+Left focus left
    bindsym $mod+Right focus right
    bindsym $mod+Up focus up
    bindsym $mod+Down focus down
    bindsym $mod+Shift+Left move left
    bindsym $mod+Shift+Right move right
    bindsym $mod+Shift+Up move up
    bindsym $mod+Shift+Down move down
    bindsym --to-code $mod+f fullscreen toggle
    bindsym $mod+Shift+space floating toggle
    bindsym $mod+space exec ${pkgs.swayr}/bin/swayr switch-window
    bindsym --to-code $mod+h splith
    bindsym --to-code $mod+v splitv
    bindsym --to-code $mod+s layout stacking
    bindsym --to-code $mod+w layout tabbed
    bindsym --to-code $mod+t layout toggle split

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
    # Volume and brightness keys go through swayosd-client, which changes the
    # level and has swayosd-server flash a bar with it on screen.
    bindsym --locked XF86AudioRaiseVolume exec ${pkgs.swayosd}/bin/swayosd-client --output-volume raise --max-volume 100
    bindsym --locked XF86AudioLowerVolume exec ${pkgs.swayosd}/bin/swayosd-client --output-volume lower
    bindsym --locked XF86AudioMute exec ${pkgs.swayosd}/bin/swayosd-client --output-volume mute-toggle
    bindsym --locked XF86MonBrightnessUp exec ${pkgs.swayosd}/bin/swayosd-client --brightness raise
    bindsym --locked XF86MonBrightnessDown exec ${pkgs.swayosd}/bin/swayosd-client --brightness lower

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

    # Super+N goes to workspace N (0 is 10), Super+Shift+N moves the window
    # there. Pressing Super+N for the workspace you are already on jumps back
    # to the previous one.
    workspace_auto_back_and_forth yes
    bindsym --to-code $mod+1 workspace number 1
    bindsym --to-code $mod+Shift+1 move container to workspace number 1
    bindsym --to-code $mod+2 workspace number 2
    bindsym --to-code $mod+Shift+2 move container to workspace number 2
    bindsym --to-code $mod+3 workspace number 3
    bindsym --to-code $mod+Shift+3 move container to workspace number 3
    bindsym --to-code $mod+4 workspace number 4
    bindsym --to-code $mod+Shift+4 move container to workspace number 4
    bindsym --to-code $mod+5 workspace number 5
    bindsym --to-code $mod+Shift+5 move container to workspace number 5
    bindsym --to-code $mod+6 workspace number 6
    bindsym --to-code $mod+Shift+6 move container to workspace number 6
    bindsym --to-code $mod+7 workspace number 7
    bindsym --to-code $mod+Shift+7 move container to workspace number 7
    bindsym --to-code $mod+8 workspace number 8
    bindsym --to-code $mod+Shift+8 move container to workspace number 8
    bindsym --to-code $mod+9 workspace number 9
    bindsym --to-code $mod+Shift+9 move container to workspace number 9
    bindsym --to-code $mod+0 workspace number 10
    bindsym --to-code $mod+Shift+0 move container to workspace number 10

    bar {
      position top
      status_command ${pkgs.i3status-rust}/bin/i3status-rs
    }
  '';
}
