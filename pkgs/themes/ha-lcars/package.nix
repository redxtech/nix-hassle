{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "ha-lcars";
  version = "4.1.4";

  src = fetchFromGitHub {
    owner = "th3jesta";
    repo = "ha-lcars";
    tag = "HA-LCARS-${finalAttrs.version}";
    hash = "sha256-LvFvJu3/g+rPMPU9LSgIaPVACClurh2jdANUA150mbs=";
  };

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall

    install -Dm0644 -t "$out/themes" themes/lcars.yaml

    runHook postInstall
  '';

  passthru = {
    isHomeAssistantTheme = true;
    minHomeAssistantVersion = "2026.6";
    nixUpdateArgs = [
      "--version-regex"
      "^HA-LCARS-(.+)$"
    ];
  };

  meta = {
    description = "LCARS theme for Home Assistant";
    homepage = "https://github.com/th3jesta/ha-lcars";
    changelog = "https://github.com/th3jesta/ha-lcars/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
    platforms = lib.platforms.all;
  };
})
