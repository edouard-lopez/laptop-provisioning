{
  description = "User environment of the personal laptops (x1 and t490)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { nixpkgs, home-manager, ... }:
    let
      system = "x86_64-linux";
      mkHome =
        host:
        home-manager.lib.homeManagerConfiguration {
          pkgs = nixpkgs.legacyPackages.${system};
          modules = [
            ./home/common.nix
            (./home/hosts + "/${host}.nix")
          ];
        };
      homes = nixpkgs.lib.genAttrs [ "x1" "t490" ] mkHome;
    in
    {
      homeConfigurations = homes;

      # `make home` runs this copy, so flake.lock also pins Home Manager.
      packages.${system}.home-manager = home-manager.packages.${system}.home-manager;

      # `nix flake check` builds both laptops.
      checks.${system} = builtins.mapAttrs (_: home: home.activationPackage) homes;
    };
}
