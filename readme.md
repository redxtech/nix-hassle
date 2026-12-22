# nix-hassle

reference for the `nix-hassle` nix flake. this repository packages home assistant custom integrations, lovelace modules, themes, blueprints, and python dependencies.

for task procedures, see [how to use nix-hassle packages on nixos](docs/how-to-consume-packages.md) and [how to add and update packages](docs/how-to-maintain-packages.md).

## flake outputs

supported systems: `x86_64-linux` and `aarch64-linux`.

| output | type | description |
| --- | --- | --- |
| `packages.<system>.default` | derivation | alias for `packages.<system>.home-assistant` |
| `packages.<system>.home-assistant` | derivation | `pkgs.home-assistant` with `nix-hassle` `packageOverrides` applied |
| `legacyPackages.<system>.integrations.<domain>` | attribute set | home assistant custom components |
| `legacyPackages.<system>.lovelace.<pname>` | attribute set | lovelace frontend modules |
| `legacyPackages.<system>.pythonPackages.<pname>` | attribute set | python libraries built against `home-assistant.python3Packages` |
| `legacyPackages.<system>.themes.<pname>` | attribute set | home assistant themes (`isHomeAssistantTheme = true`) |
| `legacyPackages.<system>.blueprints.<domain>.<pname>` | attribute set | YAML blueprints under `automation`, `script`, and `template` |
| `legacyPackages.<system>.builders` | attribute set | custom package builders (`buildHomeAssistantComponent`, `buildLovelaceAsset`, `buildLovelaceNpmPackage`, `buildBlueprint`) |
| `overlays.default` | nixpkgs overlay | overrides `pkgs.home-assistant`, adds `pkgs.nix-hassle`, and extends `pkgs.home-assistant-custom-components`, `pkgs.home-assistant-custom-lovelace-modules`, and `pkgs.home-assistant-themes` |
| `overlays.nix-hassle` | nixpkgs overlay | alias for `overlays.default` |
| `nixosModules.default` | nixos module | defines `services.home-assistant.nix-hassle` and wires component permissions, `requiredComponents`, and `custom_sentences` |
| `nixosModules.nix-hassle` | nixos module | alias for `nixosModules.default` |
| `apps.<system>.scaffold` | flake app | generates `package.nix` definitions from github repositories or PyPI |
| `apps.<system>.update-packages` | flake app | updates packages in dependency order with `nix-update` |
| `apps.<system>.sync-ha-matrix` | flake app | writes `ci/ha-matrix.json` from nixhub and stable `nixpkgs` branches |
| `apps.<system>.sync-readme` | flake app | synchronizes the `packaged subsets` tables in `readme.md` from flake outputs |
| `checks.<system>.*` | derivations | package builds, offline `hassfest` validation, and nixos module assertions |
| `formatter.<system>` | derivation | `treefmt` wrapper from the `dev` partition (`nixfmt`, `deadnix`, `statix`) |
| `devShells.<system>.default` | derivation | development shell from the `dev` partition |

## packaged subsets

### `integrations`

| attribute | version | description |
| --- | --- | --- |
| `integrations.bermuda` | `0.9.0-pre1` | BLE triangulation and trilateration integration |
| `integrations.browser_mod` | `3.5.0` | turns browsers into controllable entities and media players |
| `integrations.dwains_dashboard` | `3.10.1` | auto-generating UI dashboard for desktop, tablet, and mobile (unfree: `cc-by-nc-nd-40`) |
| `integrations.iphonedetect` | `2.5.0` | local LAN presence detection for iOS devices |
| `integrations.pirateweather` | `1.11.0` | weather forecast integration for the pirate weather API |
| `integrations.spotcast` | `4.0.1` | starts spotify playback on idle chromecast and spotify connect devices |
| `integrations.tuya_local` | `2026.12.0` | local LAN support for tuya devices |
| `integrations.var` | `0.15.6` | declares and sets generic variable entities dynamically |

### `lovelace`

| attribute | version | description |
| --- | --- | --- |
| `lovelace.bubble-card` | `3.4.3` | minimalist card collection with pop-ups |
| `lovelace.config-template-card` | `2.4.0` | templatable lovelace card configurations |
| `lovelace.custom-brand-icons` | `2026.12.2` | custom brand icon pack |
| `lovelace.grid-remote-card` | `1.8.0` | media remote control card |
| `lovelace.ha-firemote` | `4.1.9` | remote control card for streaming devices |
| `lovelace.lovelace-card-tools` | `11` | helper library for lovelace plugins |
| `lovelace.lovelace-horizon-card` | `1.5.3` | visualizes the position of the sun over the horizon |
| `lovelace.lovelace-layout-card` | `2.4.7` | layout and placement control for lovelace cards |
| `lovelace.power-flow-card-plus` | `0.6.2` | power distribution card |
| `lovelace.waze-travel-time` | `0-unstable-2020-05-15` | card for the waze travel time sensor |

### `pythonPackages`

| attribute | version | description |
| --- | --- | --- |
| `pythonPackages.pyalarmdotcomajax` | `0.5.13` | python client for alarm.com |
| `pythonPackages.python-forecastio` | `1.3.4-unstable-2018-03-17` | python client for the forecast.io weather API |

### `themes`

| attribute | version | description |
| --- | --- | --- |
| `themes.dracula` | `1.3.0` | dark theme for home assistant |
| `themes.graphite` | `2.7.6` | dark and light theme suite for home assistant |

### `blueprints`

| attribute | version | description |
| --- | --- | --- |
| `blueprints.automation.bosch-thermostat-sync` | `1.1.0` | syncs external temperature sensors with bosch thermostats |
| `blueprints.script.confirmable-notification` | `2026.12.3` | sends an actionable confirmation notification |
| `blueprints.template.inverted-binary-sensor` | `2026.12.3` | creates an inverted binary sensor |

## nixos module options

`nixosModules.default` defines these options under `services.home-assistant.nix-hassle`:

| option | type | default | description |
| --- | --- | --- | --- |
| `enable` | `bool` | `true` | activates automatic `requiredComponents`, `hassPermissions`, and `custom_sentences` wiring |
| `usePackage` | `bool` | `false` | sets `services.home-assistant.package` to `nix-hassle.packages.<system>.home-assistant` |
| `applyOverlay` | `bool` | `false` | appends `nix-hassle.overlays.default` to `nixpkgs.overlays` |
| `binaryCache.enable` | `bool` | `false` | registers `binaryCache.url` and `binaryCache.publicKey` in `nix.settings` |
| `binaryCache.url` | `str` | `"https://nix-hassle.cachix.org"` | substituter URL |
| `binaryCache.publicKey` | `str` | `"nix-hassle.cachix.org-1:nB8SWtP7EvUCSqCXYilPF52ShRJBWw4WGPHB6LNOyUM="` | trusted public key for the substituter |

## builders and `passthru` contracts

### builders

- `buildHomeAssistantComponent`: wraps `pkgs.buildHomeAssistantComponent` for `nix-hassle` and preserves `version` source positions for `nix-update --flake`
- `buildLovelaceAsset`: wraps `stdenvNoCC.mkDerivation` for single-file `.js` release assets, installs `$src` to `$out/${entrypoint}`, and sets `passthru.entrypoint`
- `buildLovelaceNpmPackage`: wraps `buildNpmPackage`, installs `${bundlePath}` (default `dist/${entrypoint}`) to `$out/${entrypoint}`, and sets `passthru.entrypoint`
- `buildBlueprint`: wraps `stdenvNoCC.mkDerivation` with derivation `name = "${pname}.yaml"` and outputs a single `.yaml` file compatible with `services.home-assistant.blueprints.<domain>`

### package `passthru` attributes

| attribute | type | effect |
| --- | --- | --- |
| `minHomeAssistantVersion` | `str` | skips `checks` evaluation against `home-assistant` versions older than this version |
| `nixUpdateArgs` | `list of str` | extra CLI flags passed to `nix-update` by `apps.<system>.update-packages` |
| `skipHassfest` | `bool` | excludes an integration from `checks.<system>.hassfest` |
| `requiredComponents` | `list of str` | core components merged into `services.home-assistant.extraComponents` by `nixosModules.default` |
| `hassPermissions.bluetooth` | `bool` | grants `AF_BLUETOOTH`, `CAP_NET_ADMIN`, and `CAP_NET_RAW` to `home-assistant.service` |
| `hassPermissions.serial` | `bool` | grants `char-ttyACM`, `char-ttyAMA`, and `char-ttyUSB` access plus the `dialout` group |
| `hassPermissions.packetCapture` | `bool` | grants `AF_PACKET` and `CAP_NET_RAW` to `home-assistant.service` |
| `hassPermissions.ping` | `bool` | grants `capset` and `setuid` system calls and adds `ping` to `home-assistant.service` `PATH` |
| `hassPermissions.runtimePackages` | `list of package` | appends packages to `home-assistant.service` `PATH` |
| `hassPermissions.firewallTCPPorts` | `list of int` | TCP ports opened when `services.home-assistant.openFirewallForComponents` is `true` |
| `hassPermissions.firewallUDPPorts` | `list of int` | UDP ports opened when `services.home-assistant.openFirewallForComponents` is `true` |

## github actions secrets

| name | kind | effect |
| --- | --- | --- |
| `CACHIX_AUTH_TOKEN` | repository secret | authenticates uploads to the `nix-hassle` cachix cache on `main` and package update runs |
| `CACHIX_SIGNING_KEY` | repository secret | optional signing key used alongside `CACHIX_AUTH_TOKEN` only when the cache uses a self-managed signing key |
| `UPDATER_TOKEN` | repository secret | optional PAT or github app token used by `update-packages.yml` and `update-flake.yml` to trigger `pull_request` CI checks and enable `--auto-merge` |
