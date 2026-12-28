{
  pkgs,
  username,
  ...
}: {
  home.packages = with pkgs; [
    bleachbit
    enlightenment.terminology
    mc
    slack
    insomnia
    icloudpd
    digikam
  ];

  # The other laptop, reached through the wg-home VPN. It accepts the
  # GitHub key; IdentitiesOnly stops ssh offering every default key first.
  programs.ssh.settings.lat5531 = {
    HostName = "192.168.31.156";
    User = username;
    IdentityFile = "/home/${username}/.ssh/id_ed25519_github";
    IdentitiesOnly = true;
  };
}
