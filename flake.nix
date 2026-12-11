{
  description = "NixOS configuration of my servers";
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    colmena = {
      url = "github:zhaofengli/colmena";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.stable.follows = "nixpkgs";
    };
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
  outputs = { self, nixpkgs, colmena, sops-nix, ... }@inputs:
    let
      pkgs = nixpkgs.legacyPackages.x86_64-linux;
    in
    {
      colmena = {
        meta = {
          nixpkgs = pkgs;
          specialArgs = inputs;
        };

        defaults = {
          imports = [ sops-nix.nixosModules.sops ];
        };

        nixos-netcup = {
          deployment.targetHost = "152.53.86.229";
          deployment.targetUser = "root";
          imports = [ ./hosts/nixos-netcup/configuration.nix ];
        };
      };

      colmenaHive = colmena.lib.makeHive self.colmena;

      # For nixos-install --flake.
      nixosConfigurations = self.colmenaHive.nodes;

      devShells.x86_64-linux.default = pkgs.mkShell {
        packages = [
          colmena.packages.x86_64-linux.colmena
          pkgs.sops
          pkgs.ssh-to-age
          # update-oci-images.sh
          pkgs.jq
          pkgs.skopeo
          pkgs.nix-prefetch-docker
        ];
      };
    };
}
