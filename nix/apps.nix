{ self, ... }:

{
  perSystem =
    { pkgs, lib, ... }:
    let
      mkScriptApp =
        {
          name,
          script,
          runtimeInputs,
          description,
        }:
        let
          pkg = pkgs.writeShellApplication {
            inherit name runtimeInputs;
            text = ''
              exec python3 ${self}/scripts/${script} "$@"
            '';
          };
        in
        {
          type = "app";
          program = lib.getExe pkg;
          meta.description = description;
        };
    in
    {
      apps = {
        scaffold = mkScriptApp {
          name = "scaffold";
          script = "scaffold.py";
          runtimeInputs = [
            pkgs.python3
            pkgs.nix
            pkgs.nixfmt
            pkgs.git
          ];
          description = "Scaffold a new nix-hassle package";
        };

        update-packages = mkScriptApp {
          name = "update-packages";
          script = "update-packages.py";
          runtimeInputs = [
            pkgs.python3
            pkgs.nix
            pkgs.nix-update
            pkgs.nixfmt
            pkgs.git
            pkgs.gh
          ];
          description = "Update nix-hassle packages in dependency order";
        };

        sync-ha-matrix = mkScriptApp {
          name = "sync-ha-matrix";
          script = "sync-ha-matrix.py";
          runtimeInputs = [
            pkgs.python3
            pkgs.nix
          ];
          description = "Synchronize the Home Assistant compatibility CI matrix";
        };

        sync-readme = mkScriptApp {
          name = "sync-readme";
          script = "sync-readme.py";
          runtimeInputs = [
            pkgs.python3
            pkgs.nix
          ];
          description = "Synchronize readme.md package tables from flake outputs";
        };
      };
    };
}
