{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "ha-firemote";
  version = "4.1.9";

  src = fetchFromGitHub {
    owner = "PRProd";
    repo = "HA-Firemote";
    tag = "v${finalAttrs.version}";
    hash = "sha256-EqAO4lIe+c6LWeM0eotxIXyhq60+ywaYEL21JmXfmr0=";
  };

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall

    mkdir -p "$out"
    cp -r dist/. "$out/"

    runHook postInstall
  '';

  passthru = {
    entrypoint = "HA-Firemote.js";
  };

  meta = {
    description = "Apple TV, Amazon Fire TV, Chromecast, NVIDIA Shield, Roku, and Android TV remote control card for Home Assistant";
    homepage = "https://github.com/PRProd/HA-Firemote";
    changelog = "https://github.com/PRProd/HA-Firemote/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.gpl3Plus;
    maintainers = [ lib.maintainers.redxtech ];
    platforms = lib.platforms.all;
  };
})
