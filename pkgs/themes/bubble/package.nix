{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "bubble";
  version = "1.2";

  src = fetchFromGitHub {
    owner = "Clooos";
    repo = "Bubble";
    tag = "v${finalAttrs.version}";
    hash = "sha256-XaU929WNHyBms+BC3KA9TnMXQ2vWfMMpH7dMHqDhJsg=";
  };

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall

    install -Dm0644 -t "$out/themes" themes/bubble.yaml

    runHook postInstall
  '';

  passthru.isHomeAssistantTheme = true;

  meta = {
    description = "Dark minimalist theme with a mobile-first approach for Home Assistant";
    homepage = "https://github.com/Clooos/Bubble";
    changelog = "https://github.com/Clooos/Bubble/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
    platforms = lib.platforms.all;
  };
})
