{
  lib,
  buildNpmPackage,
}:

lib.extendMkDerivation {
  constructDrv = buildNpmPackage;
  excludeDrvArgNames = [
    "entrypoint"
    "bundlePath"
    "passthru"
  ];
  extendDrvArgs =
    finalAttrs:
    {
      entrypoint ? "${finalAttrs.pname}.js",
      bundlePath ? "dist/${entrypoint}",
      ...
    }@args:
    {
      installPhase =
        args.installPhase or ''
          runHook preInstall
          install -Dm0644 "${bundlePath}" "$out/${entrypoint}"
          runHook postInstall
        '';

      passthru = {
        inherit entrypoint;
      }
      // (args.passthru or { });
    };
}
