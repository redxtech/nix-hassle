{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "graphite";
  version = "2.7.6";

  src = fetchFromGitHub {
    owner = "TilmanGriesel";
    repo = "graphite";
    tag = finalAttrs.version;
    hash = "sha256-BMti57/RJPcGPoMIBKe6L+J9PoP47Npv9az3NaQJkq0=";
  };

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall

    install -Dm0644 -t "$out/themes" themes/*.yaml

    runHook postInstall
  '';

  passthru.isHomeAssistantTheme = true;

  meta = {
    description = "Calm and clean theme for Home Assistant";
    homepage = "https://github.com/TilmanGriesel/graphite";
    changelog = "https://github.com/TilmanGriesel/graphite/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
    platforms = lib.platforms.all;
  };
})
