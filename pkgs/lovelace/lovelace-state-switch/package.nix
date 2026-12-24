{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "lovelace-state-switch";
  version = "8";

  src = fetchFromGitHub {
    owner = "thomasloven";
    repo = "lovelace-state-switch";
    tag = finalAttrs.version;
    hash = "sha256-zhGWHrYFCUkhhhh/ISb4Itn/mNQj/6wVTcxXwkxnlP8=";
  };

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall

    install -Dm0444 state-switch.js "$out/state-switch.js"
    install -Dm0444 LICENSE.txt "$out/share/doc/${finalAttrs.pname}/LICENSE"

    runHook postInstall
  '';

  passthru = {
    entrypoint = "state-switch.js";
  };

  meta = {
    description = "Dynamically replace Lovelace cards depending on occasion";
    homepage = "https://github.com/thomasloven/lovelace-state-switch";
    changelog = "https://github.com/thomasloven/lovelace-state-switch/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
    platforms = lib.platforms.all;
  };
})
