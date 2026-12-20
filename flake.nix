{
  description = "Unified NixOS configuration for desktop and laptop";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    agent-browser = {
      url = "github:NaifAlsultan/agent-browser";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
    opencode = {
      url = "github:anomalyco/opencode/v2.6.6";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
  };

  outputs =
    { nixpkgs, home-manager, ... }@inputs:
    let
      mkHost =
        hostName: hostModules:
        nixpkgs.lib.nixosSystem {
          system = "x86_64-linux";
          specialArgs = { inherit inputs; };
          modules = [
            ./configuration.nix
            home-manager.nixosModules.home-manager
            {
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.extraSpecialArgs = { inherit inputs; };
              home-manager.users.naif = {
                imports = [
                  ./home/common.nix
                  ./home/linux.nix
                ];
                home.stateVersion = "24.11";
              };
              networking.hostName = hostName;
            }
          ]
          ++ hostModules;
        };
    in
    {
      nixosConfigurations = {
        desktop = mkHost "desktop" [
          ./hosts/desktop/hardware-configuration.nix
          ./hosts/desktop/file-sharing.nix
          ./hosts/desktop/opencode-remote.nix
          ./hosts/desktop/no-sleep.nix
        ];

        laptop = mkHost "laptop" [
          ./hosts/laptop/hardware-configuration.nix
          ./hosts/laptop/file-sharing.nix
          ./hosts/laptop/idle-lock.nix
          ./hosts/laptop/power.nix
          ./hosts/laptop/firmware.nix
        ];
      };

      formatter.x86_64-linux = nixpkgs.legacyPackages.x86_64-linux.nixfmt-tree;
    };
}
