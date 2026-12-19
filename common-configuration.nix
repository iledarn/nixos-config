# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).
{
  config,
  pkgs,
  lib,
  hostname,
  username,
  ...
}: {
  imports =
    [
      # Include the results of the hardware scan.
      ./hosts/${hostname}/hardware-configuration.nix
    ]
    ++ lib.optional (hostname == "swift") ./hosts/swift/sway.nix
    ++ lib.optional (hostname == "swift") ./hosts/swift/wireguard.nix;

  # Bootloader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # boot.initrd.luks.devices."luks-4608edec-17fe-4266-acd3-ea1acb4a1a60".device = "/dev/disk/by-uuid/4608edec-17fe-4266-acd3-ea1acb4a1a60";
  networking.hostName = hostname; # Define your hostname.
  networking.extraHosts = ''
  '';
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Enable networking
  networking.networkmanager.enable = true;

  # Hand DNS to systemd-resolved so split DNS for the Kaertech LAN
  # zones works (see services.resolved block below).
  networking.networkmanager.dns = "systemd-resolved";

  # Split DNS for Kaertech LAN: resolve *.odoo.local and the whole .kepi TLD
  # (odoo1.kepi .. odoo4.kepi per-developer boxes, etc.) via dnsmasq on
  # CT 108 (192.168.20.108). All other queries continue through
  # NetworkManager's normal upstream. The leading ~ marks each as a
  # routing-only domain (not a search domain / default resolver); ~kepi
  # covers every *.kepi name, ~odoo.local the legacy test hostnames.
  # nixpkgs 26.05 replaced services.resolved.extraConfig with the structured
  # settings.Resolve; this renders the same [Resolve] block in resolved.conf.
  services.resolved = {
    enable = true;
    settings.Resolve = {
      DNS = ["192.168.20.108"];
      Domains = ["~odoo.local" "~kepi"];
    };
  };

  # Set your time zone.
  time.timeZone = "Asia/Manila";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_PH.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "fil_PH";
    LC_IDENTIFICATION = "fil_PH";
    LC_MEASUREMENT = "fil_PH";
    LC_MONETARY = "fil_PH";
    LC_NAME = "fil_PH";
    LC_NUMERIC = "fil_PH";
    LC_PAPER = "fil_PH";
    LC_TELEPHONE = "fil_PH";
    LC_TIME = "fil_PH";
  };

  # Enable the X11 windowing system.
  services.xserver.enable = hostname != "swift";

  # Enable the GNOME Desktop Environment.
  services.displayManager.gdm.enable = hostname != "swift";
  services.desktopManager.gnome.enable = hostname != "swift";

  services.udev.packages = lib.optionals (hostname != "swift") [pkgs.gnome-settings-daemon];

  # Never sleep, so Claude Desktop Remote Control stays reachable: closing the
  # lid only locks the screen, and suspend/hibernate are refused outright
  # (this also covers the GDM greeter's own idle suspend).
  services.logind.settings.Login = {
    HandleLidSwitch = "lock";
    HandleLidSwitchExternalPower = "lock";
    HandleLidSwitchDocked = "ignore";
  };
  systemd.sleep.settings.Sleep = {
    AllowSuspend = "no";
    AllowHibernation = "no";
    AllowHybridSleep = "no";
    AllowSuspendThenHibernate = "no";
  };

  services.flatpak = {
    enable = true;
    remotes = [
      {
        name = "flathub";
        location = "https://flathub.org/repo/flathub.flatpakrepo";
      }
    ];
    packages = ["org.telegram.desktop"];
    update.auto = {
      enable = true;
      onCalendar = "weekly";
    };
  };

  xdg.portal = {
    enable = true;
    extraPortals = lib.optionals (hostname != "swift") [pkgs.xdg-desktop-portal-gnome];
  };

  # Configure keymap in X11
  services.xserver = {
    xkb.layout = "us,ru";
    xkb.variant = "";
    xkb.options = "ctrl:nocaps";
  };

  # Logitech K580 quirk: over the Unifying dongle the keyboard enumerates as
  # 046d:4089 and swaps Left Alt with Left Super; over Bluetooth it enumerates
  # with a different id and behaves correctly. Swap the two modifiers back for
  # the dongle device only.
  #
  # This is done with a udev hwdb keycode remap rather than keyd on purpose:
  # keyd grabs the device and re-emits through a virtual keyboard, which stops
  # GNOME's xkb options (notably grp:shifts_toggle layout switching) from
  # applying. hwdb rewrites the keycodes in place on the real device, so GNOME
  # still sees the K580 with all xkb options intact. The match is bus 0003 (USB
  # receiver) only, so the Bluetooth connection is untouched. Standard HID
  # scancodes: 0x700e2 = Left Alt, 0x700e3 = Left GUI/Super.
  services.udev.extraHwdb = ''
    evdev:input:b0003v046Dp4089*
     KEYBOARD_KEY_700e2=leftmeta
     KEYBOARD_KEY_700e3=leftalt
  '';

  # Enable CUPS to print documents.
  services.printing.enable = true;

  # Enable firmware updates via fwupd.
  services.fwupd.enable = true;
  services.thermald.enable = true;

  services.timesyncd.enable = false;
  services.chrony = {
    enable = true;
    servers = ["pool.ntp.org" "time.google.com"];
  };

  # Enable sound with pipewire.
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    # If you want to use JACK applications, uncomment this
    #jack.enable = true;

    # use the example session manager (no others are packaged yet so this is enabled by default,
    # no need to redefine it in your config for now)
    #media-session.enable = true;
  };

  # Garbage collection can be automated
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 30d";
  };

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users.${username} = {
    isNormalUser = true;
    description = username;
    extraGroups = ["networkmanager" "wheel"]; # docker dropped with virtualisation.docker
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKhxNwOPv2XsxKzlY9WAwjxLaraFxu83Aam87ZOiFDWZ iledarnp@gmail.com"
    ];
    packages = with pkgs; [
      firefox
    ];
  };

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs;
    [
      adwaita-icon-theme
      wget
      unzip
      nmap
      openssl
      nettools # netstat, ifconfig, route, arp (ss/ip from iproute2 are the modern equivalents)
      dnsutils # dig, nslookup, host, nsupdate (BIND tools)
      # System profile, not Home Manager: polkit reads action files only from here, and
      # KeePassXC 2.8 Quick Unlock needs its org.keepassxc.KeePassXC.unlockDatabase action.
      keepassxc
      # Zen (same build as Home Manager's, policies included) also goes in the system
      # profile: Claude Desktop 5.x narrows PATH to system dirs, and gio skips desktop
      # entries whose Exec isn't on PATH, so its links fell back to GNOME Web.
      config.home-manager.users.${username}.programs.zen-browser.finalPackage
    ]
    ++ lib.optionals (hostname != "swift") [gnome-tweaks gnomeExtensions.appindicator];

  # Point non-nixpkgs interpreters (uv/python-build-standalone, used by uvx-launched
  # MCP servers, etc.) at the system CA bundle. Their compiled-in default cafile path
  # doesn't exist here, so without this they can't verify TLS (CERTIFICATE_VERIFY_FAILED).
  # OpenSSL reads SSL_CERT_FILE at runtime regardless of the interpreter.
  environment.variables.SSL_CERT_FILE = "/etc/ssl/certs/ca-certificates.crt";

  environment.sessionVariables = {
    NIXOS_OZONE_WL = "1";
  };

  system.activationScripts.playwrightChrome = ''
    mkdir -p /opt/google/chrome
    ln -sfn ${pkgs.google-chrome}/bin/google-chrome-stable /opt/google/chrome/chrome
  '';

  nix.settings = {
    auto-optimise-store = true;
    keep-outputs = true;
    keep-derivations = true;
    experimental-features = ["nix-command" "flakes"];
    trusted-users = ["root" username];
    substituters = [
      "https://cache.nixos.org"
      "https://nix-community.cachix.org"
      "https://codex-cli.cachix.org"
      "https://claude-code.cachix.org"
      "https://danielbodart.cachix.org"
    ];
    trusted-public-keys = [
      "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      "codex-cli.cachix.org-1:1Br3H1hHoRYG22n//cGKJOk3cQXgYobUel6O8DgSing="
      "claude-code.cachix.org-1:YeXf2aNu7UTX8Vwrze0za1WEDS+4DuI2kVeWEE4fsRk="
      "danielbodart.cachix.org-1:751qv4GxLFJCThWMEw1WL6kUqY0DpF6oqPqsLKnnEwU="
    ];
  };

  # Claude Desktop (official Linux build). Cowork (QEMU VM sessions) left off;
  # enabling it is cowork = { enable = true; users = [username]; };
  programs.claude-desktop.enable = true;

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
    };
    openFirewall = true;
  };

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  networking.firewall.enable = false;

  systemd = {
    coredump.enable = false;
  };

  zramSwap = {
    enable = true;
    # zstd compresses ~3.5x, so over-committing zram past 100% of RAM is nearly
    # free and buys real headroom.
    memoryPercent = 150;
    # algorithm = "zstd"; # Default is lz4
  };

  # zram is fast, so page out to it aggressively instead of holding cold pages in RAM.
  boot.kernel.sysctl."vm.swappiness" = 180;

  # Disk swapfile as an OOM backstop for runaway Odoo/DB restores. Lives on the
  # ext4 root, which on swift is NOT encrypted (no LUKS), so swapped-out
  # memory (secrets included) lands on disk in the clear.
  swapDevices = [
    {
      device = "/swapfile";
      size = 8 * 1024; # MiB
    }
  ];

  programs.nix-ld = {
    enable = true;
    package = pkgs.nix-ld;
  };

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "26.11"; # Did you read the comment?
}
