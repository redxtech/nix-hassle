{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "frosted-glass";
  version = "1.4";

  src = fetchFromGitHub {
    owner = "wessamlauf";
    repo = "homeassistant-frosted-glass-themes";
    tag = "v${finalAttrs.version}";
    hash = "sha256-if+wWbDf4tWxGw0SQIxiAc+ww8qZQDCpC2splRDTgnM=";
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
    description = "Modern frosted glass theme collection for Home Assistant";
    homepage = "https://github.com/wessamlauf/homeassistant-frosted-glass-themes";
    changelog = "https://github.com/wessamlauf/homeassistant-frosted-glass-themes/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
    platforms = lib.platforms.all;
  };
})
