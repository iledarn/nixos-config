{
  pkgs,
  username,
  ...
}: {
  imports = [./wireguard.nix];

  programs.sway.xwayland.enable = false;
  # No fprintd: libfprint's egis0570 driver reads the EgisTec 1c7a:0570 but
  # finds no minutiae in its images, so enrollment never completes.
  nix.settings = {
    max-jobs = 1;
    cores = 2;
  };
  users.users.${username}.packages = [pkgs.firefox];
}
