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
| `integrations.bermuda` | `0.8.7` | BLE triangulation and trilateration integration |
| `integrations.browser_mod` | `3.6.0` | turns browsers into controllable entities and media players |
| `integrations.dwains_dashboard` | `3.10.1` | auto-generating UI dashboard for desktop, tablet, and mobile (unfree: `cc-by-nc-nd-40`) |
| `integrations.dyson_local` | `1.7.0` | local Wi-Fi integration for dyson devices |
| `integrations.evcc_intg` | `2026.12.5` | solar and EV charging integration for evcc |
| `integrations.extended_openai_conversation` | `2.0.3` | custom conversation agent using OpenAI function calling |
| `integrations.ha_washdata` | `0.6.3` | smart-plug appliance cycle detection and time-remaining estimation |
| `integrations.homeconnect_ws` | `1.0.7` | local network integration for home connect appliances (unfree: `unfree`) |
| `integrations.huawei_solar` | `2.3.4` | local modbus integration for huawei solar inverters |
| `integrations.iphonedetect` | `2.5.0` | local LAN presence detection for iOS devices |
| `integrations.llmvision` | `1.7.2` | multimodal LLM image and video analysis integration |
| `integrations.mail_and_packages` | `0.6.12` | daily package counts and USPS informed delivery images |
| `integrations.meross_lan` | `6.0.4` | local HTTP, MQTT, and BLE integration for meross devices |
| `integrations.multiscrape` | `9.2.1` | multi-sensor HTML, XML, and JSON HTTP scraper with form-submit support |
| `integrations.pirateweather` | `1.12.0` | weather forecast integration for the pirate weather API |
| `integrations.proxmoxve_custom` | `7.0.0` | custom integration for monitoring and controlling proxmox VE |
| `integrations.pyscript` | `3.0.1` | python scripting engine for automations and services |
| `integrations.remote_homeassistant` | `4.7.1` | links multiple home assistant instances together |
| `integrations.solcast_solar` | `4.7.0` | rooftop PV solar forecasting integration for solcast |
| `integrations.sonoff` | `3.13.3` | LAN and cloud control for sonoff devices running ewelink firmware |
| `integrations.spotcast` | `4.0.1` | starts spotify playback on idle chromecast and spotify connect devices |
| `integrations.tapo_control` | `7.4.1` | camera control integration for TP-Link tapo cameras |
| `integrations.thermal_comfort` | `3.2.0` | dew point, heat index, absolute humidity, and thermal perception sensors |
| `integrations.tplink_router` | `2.55.0` | router administration, sensors, switches, and device tracking for TP-Link and mercusys |
| `integrations.tuya_local` | `2026.12.0` | local LAN support for tuya devices |
| `integrations.var` | `0.15.6` | declares and sets generic variable entities dynamically |
| `integrations.webrtc` | `3.7.1` | low-latency camera streaming integration and card powered by go2rtc |
| `integrations.xiaomi_cloud_map_extractor` | `2.2.5` | live vacuum map camera extractor for xiaomi cloud |

### `lovelace`

| attribute | version | description |
| --- | --- | --- |
| `lovelace.bar-card` | `3.2.0` | customizable animated bar card |
| `lovelace.bubble-card` | `3.4.3` | minimalist card collection with pop-ups |
| `lovelace.calendar-card-pro` | `7.2.0` | customizable calendar card |
| `lovelace.config-template-card` | `2.4.0` | templatable lovelace card configurations |
| `lovelace.custom-brand-icons` | `2026.12.2` | custom brand icon pack |
| `lovelace.custom-card-features` | `4.11.4` | custom controls and features for tile cards |
| `lovelace.energy-flow-card-plus` | `0.5.2` | energy distribution card with individual device flows |
| `lovelace.grid-remote-card` | `1.8.0` | media remote control card |
| `lovelace.ha-firemote` | `4.1.9` | remote control card for streaming devices |
| `lovelace.ha-floorplan` | `1.1.5` | interactive SVG floorplan card |
| `lovelace.helios` | `2026.12.0` | 2.5D energy visualization card |
| `lovelace.hue-like-light-card` | `1.12.1` | philips hue style light control card |
| `lovelace.lovelace-card-tools` | `11` | helper library for lovelace plugins |
| `lovelace.lovelace-horizon-card` | `1.5.3` | visualizes the position of the sun over the horizon |
| `lovelace.lovelace-layout-card` | `2.4.7` | layout and placement control for lovelace cards |
| `lovelace.lovelace-slider-entity-row` | `17.5.0` | inline slider controls for entity rows |
| `lovelace.lovelace-state-switch` | `1.9.6` | conditional card switcher by entity, user, or viewport |
| `lovelace.lovelace-wallpanel` | `4.72.0` | wall panel mode and photo screensaver overlay |
| `lovelace.power-flow-card-plus` | `0.6.2` | power distribution card |
| `lovelace.rgb-light-card` | `1.14.0` | preset color buttons card for RGB lights |
| `lovelace.simple-thermostat` | `2.5.0` | compact thermostat control card |
| `lovelace.stack-in-card` | `0.2.0` | groups multiple cards into one borderless card |
| `lovelace.timer-bar-card` | `1.32.0` | progress bar display for timers |
| `lovelace.vertical-stack-in-card` | `1.1.4` | vertical borderless card container |
| `lovelace.waze-travel-time` | `0-unstable-2020-05-15` | card for the waze travel time sensor |
| `lovelace.week-planner-card` | `1.15.0` | multi-day responsive calendar planner card |

### `pythonPackages`

| attribute | version | description |
| --- | --- | --- |
| `pythonPackages.homeconnect-websocket` | `1.5.8` | python client for local home connect WebSocket appliances (unfree: `unfree`) |
| `pythonPackages.huawei-solar` | `3.2.4` | python wrapper for the huawei inverter modbus TCP and RTU API |
| `pythonPackages.libdyson-neon` | `1.6.0` | python library for communicating with dyson devices |
| `pythonPackages.pyalarmdotcomajax` | `0.5.13` | python client for alarm.com |
| `pythonPackages.pytapo` | `3.4.46` | python library for communicating with tapo cameras |
| `pythonPackages.python-forecastio` | `1.4.0` | python client for the forecast.io weather API |
| `pythonPackages.tplinkrouterc6u` | `5.49.0` | python API client for TP-Link and mercusys routers |

### `themes`

| attribute | version | description |
| --- | --- | --- |
| `themes.bubble` | `1.2` | dark minimalist theme paired with bubble card |
| `themes.dracula` | `1.3.0` | dark theme for home assistant |
| `themes.frosted-glass` | `1.4` | frosted glass light and dark theme collection |
| `themes.graphite` | `2.7.6` | dark and light theme suite for home assistant |
| `themes.ha-lcars` | `4.1.4` | LCARS theme suite for home assistant |
| `themes.ios-themes` | `3.0.3` | iOS dark and light mode inspired themes |
| `themes.metrology` | `1.9.1` | metro and fluent UI inspired theme suite |
| `themes.mushroom-themes` | `0.0.11` | companion theme suite for mushroom cards |
| `themes.synthwave` | `0.4.3` | synthwave inspired dark theme |
| `themes.visionos` | `4.2.2` | visionOS inspired translucent themes |

### `blueprints`

| attribute | version | description |
| --- | --- | --- |
| `blueprints.automation.bosch-thermostat-sync` | `1.1.0` | syncs external temperature sensors with bosch thermostats |
| `blueprints.automation.link-multiple-devices` | `20261017` | synchronizes on/off states across multiple devices |
| `blueprints.automation.motion-light` | `2026.12.3` | turns on a light when motion is detected |
| `blueprints.automation.notify-leaving-zone` | `2026.12.4` | sends a notification when a person leaves a zone |
| `blueprints.automation.persistent-notification-to-mobile` | `0-unstable-2025-11-05` | forwards persistent notifications to mobile devices |
| `blueprints.automation.voice-weather-forecast-local` | `20261224` | requests local weather forecasts via assist |
| `blueprints.script.camera-snapshot-llm` | `20261017` | captures camera snapshots or clips for scripts and assist |
| `blueprints.script.confirmable-notification` | `2026.12.3` | sends an actionable confirmation notification |
| `blueprints.template.alert-data-sensor` | `20261224` | creates a template sensor storing active alert data |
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
| `useGithubReleases` | `bool` | selects whether `apps.<system>.update-packages` passes `--use-github-releases` to `nix-update` (default `true`) |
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
