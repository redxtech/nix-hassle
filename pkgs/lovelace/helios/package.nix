{
  lib,
  buildLovelaceAsset,
  fetchurl,
}:

buildLovelaceAsset (finalAttrs: {
  pname = "helios";
  version = "2026.12.0";

  src = fetchurl {
    url = "https://github.com/ReikanYsora/Helios/releases/download/${finalAttrs.version}/helios.js";
    hash = "sha256-V63pQZIX+jJLZpzkhw1wZA/wNsC3ZbE1mJ4JKEoOtMA=";
  };

  passthru = {
    minHomeAssistantVersion = "2026.1.0";
  };

  meta = {
    description = "Make your energy visible in 2.5D in a Lovelace card for Home Assistant";
    homepage = "https://github.com/ReikanYsora/Helios";
    changelog = "https://github.com/ReikanYsora/Helios/releases/tag/${finalAttrs.version}";
    license = lib.licenses.gpl3Plus;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
