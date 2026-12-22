{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "mushroom-themes";
  version = "0.0.11";

  src = fetchFromGitHub {
    owner = "piitaya";
    repo = "lovelace-mushroom-themes";
    tag = "v${finalAttrs.version}";
    hash = "sha256-JoMsM2HjZCXPJMdHevRVKkAve+hI28BY0hGhv8wQ2gE=";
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
    minHomeAssistantVersion = "2024.7.0b0";
  };

  meta = {
    description = "Additional themes for Lovelace Mushroom Cards";
    homepage = "https://github.com/piitaya/lovelace-mushroom-themes";
    changelog = "https://github.com/piitaya/lovelace-mushroom-themes/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.asl20;
    maintainers = [ lib.maintainers.redxtech ];
    platforms = lib.platforms.all;
  };
})
