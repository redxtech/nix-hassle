{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "custom-card-features";
  version = "4.11.4";

  src = fetchFromGitHub {
    owner = "Nerwyn";
    repo = "custom-card-features";
    tag = finalAttrs.version;
    hash = "sha256-11mW2X1Z9lP4T+sXdRWYxZRFN+ik6XpOtFEgMx739aM=";
  };

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall

    mkdir -p "$out"
    cp -r dist/. "$out/"
    install -Dm0444 LICENSE "$out/share/doc/${finalAttrs.pname}/LICENSE"

    runHook postInstall
  '';

  passthru = {
    entrypoint = "custom-card-features.min.js";
    minHomeAssistantVersion = "2026.5.0";
  };

  meta = {
    description = "Home Assistant custom features for tile cards and more";
    homepage = "https://github.com/Nerwyn/custom-card-features";
    changelog = "https://github.com/Nerwyn/custom-card-features/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.asl20;
    maintainers = [ lib.maintainers.redxtech ];
    platforms = lib.platforms.all;
  };
})
