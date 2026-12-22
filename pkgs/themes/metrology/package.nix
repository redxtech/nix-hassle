{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "metrology";
  version = "1.9.1";

  src = fetchFromGitHub {
    owner = "Madelena";
    repo = "Metrology-for-Hass";
    tag = "v.${finalAttrs.version}";
    hash = "sha256-HpEXIJg6QuqypH1y45bF0Phxyui8zaikkO3vgEMs0a8=";
  };

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall

    install -Dm0644 -t "$out/themes" themes/metro.yaml

    runHook postInstall
  '';

  passthru = {
    isHomeAssistantTheme = true;
    nixUpdateArgs = [
      "--version-regex"
      "^v\\.(.+)$"
    ];
  };

  meta = {
    description = "Metro and Fluent UI inspired themes for Home Assistant";
    homepage = "https://github.com/Madelena/Metrology-for-Hass";
    changelog = "https://github.com/Madelena/Metrology-for-Hass/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.gpl3Only;
    maintainers = [ lib.maintainers.redxtech ];
    platforms = lib.platforms.all;
  };
})
