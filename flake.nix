{
  description = "Home Assistant integrations, Lovelace modules, themes, blueprints, and Python dependencies";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };
  };

  nixConfig = {
    extra-substituters = [ "https://nix-hassle.cachix.org" ];
    extra-trusted-public-keys = [
      "nix-hassle.cachix.org-1:nB8SWtP7EvUCSqCXYilPF52ShRJBWw4WGPHB6LNOyUM="
    ];
  };

  outputs =
    inputs:
    inputs.flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];

      imports = [
        inputs.flake-parts.flakeModules.partitions
        ./nix
      ];
    };
}
