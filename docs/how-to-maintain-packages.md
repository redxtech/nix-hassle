# how to add and update packages

how-to guide for adding packages, running updates locally, and configuring github actions automation. for builder and attribute reference tables, see [readme.md](../readme.md).

## scaffold a package from github or PyPI

1. run the `scaffold` app with a `owner/repo` slug or github URL.

   ```bash
   nix run .#scaffold -- agittins/bermuda
   ```

2. to scaffold a python dependency directly from PyPI, pass `--pypi`.

   ```bash
   nix run .#scaffold -- --pypi pyalarmdotcomajax
   ```

3. if the scaffolder writes `npmDepsHash = lib.fakeHash` for an npm lovelace module, populate the dependency hash with `nix-update`.

   ```bash
   nix-update --flake legacyPackages.x86_64-linux.lovelace.<pname> --version=skip
   ```

4. build the new package and run `hassfest` when adding an integration.

   ```bash
   nix build .#integrations.<domain> .#checks.x86_64-linux.hassfest
   ```

## add a package manually

1. create `pkgs/<subset>/<name>/package.nix` (or `pkgs/blueprints/<domain>/<name>/package.nix`).
2. for a python dependency, write a `buildPythonPackage` expression under `pkgs/python/<pname>/package.nix`.
3. for an integration, write a `buildHomeAssistantComponent` expression under `pkgs/integrations/<domain>/package.nix` and request custom python packages directly as function arguments.
4. synchronize `readme.md` and format the repository.

   ```bash
   nix run .#sync-readme && nix fmt
   ```

## update packages locally

1. run `update-packages` to update integrations, lovelace cards, themes, and blueprints in dependency order and verify builds. `pythonPackages` are skipped by default so dependencies stay aligned with integrations (pass `--subset python` or `--include-python` to update them explicitly).

   ```bash
   nix run .#update-packages
   ```

2. to update one subset or one package, pass `--subset` or `--package`.

   ```bash
   nix run .#update-packages -- --subset integrations --package bermuda
   ```

3. to refresh the 6-month home assistant CI matrix manually, run `sync-ha-matrix`.

   ```bash
   nix run .#sync-ha-matrix -- --months 6 --output ci/ha-matrix.json
   ```

4. to regenerate or verify the `readme.md` package tables manually (already run automatically by `scaffold` and `update-packages`), run `sync-readme`.

   ```bash
   nix run .#sync-readme
   nix run .#sync-readme -- --check
   ```

## enable automated PR merging and cachix uploads on github

1. create a fine-grained PAT with `contents: write` and `pull-requests: write` permissions on `nix-hassle`.
2. save that token as the `UPDATER_TOKEN` repository secret. this secret triggers CI checks on automated PRs and enables squash auto-merge.
3. add the `CACHIX_AUTH_TOKEN` repository secret so `ci.yml` (on `main`) and `update-packages.yml` push builds to `nix-hassle.cachix.org`. add `CACHIX_SIGNING_KEY` only if the cache uses a self-managed signing key instead of a cachix-managed key.
