{
  description = "A flake to install coding agents";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs?ref=nixos-unstable";
  };

  outputs = {nixpkgs, ...}: let
    systems = [
      "aarch64-darwin"
      "aarch64-linux"
      "x86_64-linux"
    ];
    forAllSystems = nixpkgs.lib.genAttrs systems;
  in {
    packages = forAllSystems (
      system: let
        pkgs = import nixpkgs {inherit system;};
        antigravity = pkgs.callPackage ./antigravity {};
        claude = pkgs.callPackage ./claude {};
        codex = pkgs.callPackage ./codex {};
        pi = pkgs.callPackage ./pi {};
      in {
        inherit antigravity claude codex pi;
        default = codex;
      }
    );
  };
}
