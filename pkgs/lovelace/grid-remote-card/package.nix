{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "grid-remote-card";
  version = "1.8.0";

  src = fetchFromGitHub {
    owner = "thecodingdad";
    repo = "grid-remote-card";
    tag = "v${finalAttrs.version}";
    hash = "sha256-nFWAxtHi1XjoTyfCZipkI4qj2ayjFznoyUVzoTJbT6c=";
  };

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall

    install -Dm0444 dist/grid-remote-card.js "$out/grid-remote-card.js"
    install -Dm0444 LICENSE "$out/share/doc/${finalAttrs.pname}/LICENSE"

    runHook postInstall
  '';

  meta = {
    description = "Customizable TV and media remote control card for Home Assistant";
    homepage = "https://github.com/thecodingdad/grid-remote-card";
    changelog = "https://github.com/thecodingdad/grid-remote-card/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
    platforms = lib.platforms.all;
  };
})
