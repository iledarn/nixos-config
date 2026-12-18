{
  description = "NixOS configuration";

  inputs = {
    nixpkgs-26-05.url = "github:NixOS/nixpkgs/nixos-26.05";
    # MySQL only: 26.05 dropped mysql80 (EOL 2026-04-30). Pinned to the same
    # rev the dell_p171g branch uses so both machines run identical MySQL 8.0.
    nixpkgs-25-11.url = "github:NixOS/nixpkgs/nixos-25.11";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    codex-cli-nix.url = "github:sadjow/codex-cli-nix";
    claude-code-nix.url = "github:sadjow/claude-code-nix";
    # Neo4j-backed notes/todo store + Claude Code plugin used in kaertech-odoo-16.
    # No nixpkgs.follows: it pins its own python314 and neo4j.
    kb.url = "github:okolovmark/kb";
    # Official Claude Desktop Linux .deb from Anthropic's signed apt repo.
    # Own fork of danielbodart/claude-desktop until its PR #2 is merged.
    # No nixpkgs.follows, so qemu-cowork and libpipewire come from
    # danielbodart.cachix.org; the patched .deb is built locally.
    claude-desktop.url = "github:iledarn/claude-desktop";
    home-manager-26-05 = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs-26-05";
    };
    nix-flatpak.url = "github:gmodena/nix-flatpak";
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs-26-05";
    };
    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
  };

  outputs = inputs @ {
    self,
    nixpkgs-26-05,
    nixpkgs-25-11,
    nixpkgs-unstable,
    codex-cli-nix,
    claude-code-nix,
    home-manager-26-05,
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

      # MySQL 8.0 pkgs set (only for services.mysql)
      pkgsMysql = import nixpkgs-25-11 {
        inherit system;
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
            inherit hostname username pkgsUnstable pkgsMysql codexCliNix claudeCodeNix;
            inherit (inputs) kb;
          };
          modules = [
            ./common-configuration.nix
            ./wireguard.nix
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
                inherit username stateVersion pkgsUnstable codexCliNix claudeCodeNix; # This makes username available in home.nix
                inherit (inputs) sops-nix zen-browser kb;
              };
            }
          ];
        };
    in {
      lat5531 = mkSystem {
        hostname = "lat5531";
        username = "ildar";
        nixpkgsInput = nixpkgs-26-05;
        homeManagerInput = home-manager-26-05;
        stateVersion = "26.05";
      };
    };

    formatter.x86_64-linux = nixpkgs-26-05.legacyPackages.x86_64-linux.alejandra;
  };
}
