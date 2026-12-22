{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "visionos";
  version = "4.2.2";

  src = fetchFromGitHub {
    owner = "Nezz";
    repo = "homeassistant-visionos-theme";
    tag = finalAttrs.version;
    hash = "sha256-OCVUszrZHsaB3r7TUFmj+mOqvEhogDgEERRq7ZUzsHg=";
  };

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall

    install -Dm0644 -t "$out/themes" themes/*.yaml

    runHook postInstall
  '';

  passthru = {
    isHomeAssistantTheme = true;
    minHomeAssistantVersion = "2025.11.0b0";
  };

  meta = {
    description = "Theme inspired by visionOS for Home Assistant";
    homepage = "https://github.com/Nezz/homeassistant-visionos-theme";
    changelog = "https://github.com/Nezz/homeassistant-visionos-theme/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
    platforms = lib.platforms.all;
  };
})
