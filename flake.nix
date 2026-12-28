{
  description = "NixOS configuration";

  inputs = {
    nixpkgs-26-11.url = "github:NixOS/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    codex-cli-nix.url = "github:sadjow/codex-cli-nix";
    claude-code-nix.url = "github:sadjow/claude-code-nix";
    # Knowledge/todo store + Claude Code plugin used in kaertech-odoo-16
    # (lat5531 only). No nixpkgs.follows: it pins its own python.
    kb.url = "github:okolovmark/kb";
    # No nixpkgs.follows, so qemu-cowork and libpipewire come from
    # danielbodart.cachix.org; the patched .deb is built locally.
    claude-desktop.url = "github:danielbodart/claude-desktop";
    home-manager-26-11 = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs-26-11";
    };
    nix-flatpak.url = "github:gmodena/nix-flatpak";
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs-26-11";
    };
    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
  };

  outputs = inputs @ {
    self,
    nixpkgs-26-11,
    nixpkgs-unstable,
    codex-cli-nix,
    claude-code-nix,
    home-manager-26-11,
    nix-flatpak,
    sops-nix,
    ...
  }: {
    nixosConfigurations = let
      system = "x86_64-linux";

      # Unstable pkgs set (only for codex/kiro/kiro-cli)
      pkgsUnstable = import nixpkgs-unstable {
        inherit system;
        config.allowUnfree = true; # needed for kiro
      };

      codexCliNix = codex-cli-nix;
      claudeCodeNix = claude-code-nix;

      mkSystem = {
        hostname,
        username,
        nixpkgsInput,
        homeManagerInput,
        stateVersion,
      }:
        nixpkgsInput.lib.nixosSystem {
          system = "x86_64-linux";
          specialArgs = {
            inherit hostname username stateVersion pkgsUnstable codexCliNix claudeCodeNix;
            inherit (inputs) kb;
          };
          modules = [
            ./common-configuration.nix
            nix-flatpak.nixosModules.nix-flatpak
            homeManagerInput.nixosModules.home-manager
            inputs.sops-nix.nixosModules.sops
            inputs.claude-desktop.nixosModules.default
            {
              home-manager.useUserPackages = true;
              # Automatically back up files that clash with Home Manager links
              home-manager.backupFileExtension = "bak";
              home-manager.users.${username} = import ./home.nix;
              home-manager.extraSpecialArgs = {
                inherit hostname username stateVersion pkgsUnstable codexCliNix claudeCodeNix; # This makes username available in home.nix
                inherit (inputs) sops-nix zen-browser kb;
              };
            }
          ];
        };
    in {
      lat5531 = mkSystem {
        hostname = "lat5531";
        username = "ildar";
        nixpkgsInput = nixpkgs-26-11;
        homeManagerInput = home-manager-26-11;
        # Release of the first install, not of nixpkgs: stays when nixpkgs moves on.
        stateVersion = "26.05";
      };

      swift = mkSystem {
        hostname = "swift";
        username = "ildar";
        nixpkgsInput = nixpkgs-26-11;
        homeManagerInput = home-manager-26-11;
        stateVersion = "26.11";
      };
    };

    formatter.x86_64-linux = nixpkgs-26-11.legacyPackages.x86_64-linux.alejandra;
  };
}
