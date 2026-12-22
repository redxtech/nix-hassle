{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "dracula";
  version = "1.3.0";

  src = fetchFromGitHub {
    owner = "dracula";
    repo = "home-assistant";
    tag = "v${finalAttrs.version}";
    hash = "sha256-ABe7WCzPhmacWrEDcglOkK7bX2IlcRc/M3CPXWru7+s=";
  };

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall

    install -Dm0644 -t "$out/themes" themes/dracula.yaml

    runHook postInstall
  '';

  passthru.isHomeAssistantTheme = true;

  meta = {
    description = "Dark theme for Home Assistant";
    homepage = "https://github.com/dracula/home-assistant";
    changelog = "https://github.com/dracula/home-assistant/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
    platforms = lib.platforms.all;
  };
})
