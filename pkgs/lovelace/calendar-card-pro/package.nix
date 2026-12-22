{
  lib,
  buildLovelaceNpmPackage,
  fetchFromGitHub,
}:

buildLovelaceNpmPackage (finalAttrs: {
  pname = "calendar-card-pro";
  version = "7.1.0";

  src = fetchFromGitHub {
    owner = "alexpfau";
    repo = "calendar-card-pro";
    tag = "v${finalAttrs.version}";
    hash = "sha256-rfxLFbTb1+WQq7ojz2OSUJcuYRSJVGp5Y/wcWGBzmuc=";
  };

  npmDepsHash = "sha256-fmdwrtSAKUPnRYbL2/UWJWC86U9zsdnqFDMfLqNTaqE=";

  # keep generic runtime chunks (editor.js, todos.js) scoped to avoid buildEnv collisions
  entrypoint = "calendar-card-pro/calendar-card-pro.js";

  installPhase = ''
    runHook preInstall

    install -Dm0644 dist/*.js -t "$out/calendar-card-pro"

    runHook postInstall
  '';

  meta = {
    description = "Customizable calendar card for Home Assistant";
    homepage = "https://github.com/alexpfau/calendar-card-pro";
    changelog = "https://github.com/alexpfau/calendar-card-pro/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
