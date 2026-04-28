{
  description = "Story of Alicia on Linux: launcher, Wine, DXVK";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs = { self, nixpkgs }:
  let
    system = "x86_64-linux";
    pkgs = nixpkgs.legacyPackages.${system};
  in
  {
    packages.${system} = {
      alicia-manager = pkgs.callPackage ./pkgs/alicia-manager.nix {};
      alicia-runner = pkgs.callPackage ./pkgs/alicia-runner.nix {};
      alicia-fps-patch = pkgs.callPackage ./pkgs/alicia-fps-patch.nix {};
      default = self.packages.${system}.alicia-manager;
    };

    overlays.default = final: prev: {
      alicia-manager = final.callPackage ./pkgs/alicia-manager.nix {};
      alicia-runner = final.callPackage ./pkgs/alicia-runner.nix {};
      alicia-fps-patch = final.callPackage ./pkgs/alicia-fps-patch.nix {};
    };

    homeManagerModules.default = import ./modules/home-manager.nix;
    homeManagerModules.alicia = self.homeManagerModules.default;
  };
}
