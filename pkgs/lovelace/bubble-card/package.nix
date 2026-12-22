{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "bubble-card";
  version = "3.4.3";

  src = fetchFromGitHub {
    owner = "Clooos";
    repo = "Bubble-Card";
    tag = "v${finalAttrs.version}";
    hash = "sha256-rDJd/EfURb3r57JwnDiW/XY9mkZ4ryg1QcKeeImcv6U=";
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
    entrypoint = "bubble-card.js";
    minHomeAssistantVersion = "2023.9.0";
  };

  meta = {
    description = "Minimalist card collection for Home Assistant with a pop-up touch";
    homepage = "https://github.com/Clooos/Bubble-Card";
    changelog = "https://github.com/Clooos/Bubble-Card/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
    platforms = lib.platforms.all;
  };
})
