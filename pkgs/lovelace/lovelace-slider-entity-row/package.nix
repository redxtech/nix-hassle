{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "lovelace-slider-entity-row";
  version = "17.5.0";

  src = fetchFromGitHub {
    owner = "thomasloven";
    repo = "lovelace-slider-entity-row";
    tag = "v${finalAttrs.version}";
    hash = "sha256-1lfYQRi/uW5gbH50yO3l9FUuUmn5mz5rHTPn/fi8fcE=";
  };

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall

    install -Dm0644 slider-entity-row.js "$out/slider-entity-row.js"

    runHook postInstall
  '';

  passthru = {
    entrypoint = "slider-entity-row.js";
    minHomeAssistantVersion = "2025.10.0b0";
  };

  meta = {
    description = "Add sliders to entity cards in Home Assistant";
    homepage = "https://github.com/thomasloven/lovelace-slider-entity-row";
    changelog = "https://github.com/thomasloven/lovelace-slider-entity-row/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
    platforms = lib.platforms.all;
  };
})
