{
  description = "NixOS configuration of my servers";
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
  };
  outputs = { nixpkgs, ... }@inputs: {

    nixosConfigurations.nixos-netcup = nixpkgs.lib.nixosSystem {
      specialArgs = inputs;
      modules = [ ./hosts/nixos-netcup/configuration.nix ];
    };

  };
}
