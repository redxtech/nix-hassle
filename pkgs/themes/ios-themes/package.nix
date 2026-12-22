{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "ios-themes";
  version = "3.0.3";

  src = fetchFromGitHub {
    owner = "basnijholt";
    repo = "lovelace-ios-themes";
    tag = "v${finalAttrs.version}";
    hash = "sha256-3jaG48cFAAAEYx7v9NaaP/CJuNNnAw4yHC/cmWZCepw=";
  };

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall

    install -Dm0644 -t "$out/themes" themes/ios-themes.yaml

    runHook postInstall
  '';

  passthru.isHomeAssistantTheme = true;

  meta = {
    description = "iOS Dark and Light mode inspired themes for Home Assistant";
    homepage = "https://github.com/basnijholt/lovelace-ios-themes";
    changelog = "https://github.com/basnijholt/lovelace-ios-themes/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
    platforms = lib.platforms.all;
  };
})
