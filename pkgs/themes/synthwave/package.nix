{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "synthwave";
  version = "0.4.3";

  src = fetchFromGitHub {
    owner = "bbbenji";
    repo = "synthwave-hass";
    tag = finalAttrs.version;
    hash = "sha256-FV1VGOfltv2Kg8G4+QwZz55fmXG0b2SnZaHak/mnlE8=";
  };

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall

    install -Dm0644 -t "$out/themes" themes/synthwave.yaml

    runHook postInstall
  '';

  passthru.isHomeAssistantTheme = true;

  meta = {
    description = "Synthwave inspired theme for Home Assistant";
    homepage = "https://github.com/bbbenji/synthwave-hass";
    changelog = "https://github.com/bbbenji/synthwave-hass/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
    platforms = lib.platforms.all;
  };
})
