{
  description = "Centralized Management of Flake Inputs & Commons settings";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      disko,
      ...
    }@inputs:
    {
      nixosModules = {
        default =
          {
            config,
            lib,
            pkgs,
            modulesPath,
            ...
          }:
          {
            imports = [
              disko.nixosModules.disko
              ./disk-config.nix
              (modulesPath + "/profiles/qemu-guest.nix")
            ];
            boot.loader = {
              grub = {
                enable = true;
                efiSupport = false;
              };
              timeout = 1;
            };

            nixpkgs.config.allowUnfree = true;

            services.getty = {
              autologinUser = "root";
            };

            console.keyMap = "fi";

            nix.gc = {
              automatic = true;
              dates = "weekly";
              options = "--delete-older-than 2d";
            };
            nix.settings.auto-optimise-store = true;
            nix.optimise = {
              automatic = true;
              dates = [ "17:00" ];
            };

            services = {
              openssh.enable = true;

              qemuGuest.enable = true;

              prometheus = {
                exporters = {
                  node = {
                    enable = true;
                    enabledCollectors = [ "systemd" ];
                  };
                };
              };
            };

            environment.systemPackages = map lib.lowPrio [
              pkgs.curl
              pkgs.gitMinimal
            ];

            users.users.root.openssh.authorizedKeys.keys = [
              "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFtV1jm6PiSG5WwY4rMn2yfBAVaQbSvPA6WeZJ5e/rZH"
            ];

            security.pki.certificateFiles = [ ./rootCA.cert ];

            networking = {
              firewall.allowedTCPPorts = [
                9100
              ];
            };
          };
      };
    };
}
