{
  lib,
  buildHomeAssistantComponent,
  fetchFromGitHub,
  libdyson-neon,
}:

buildHomeAssistantComponent (finalAttrs: {
  owner = "libdyson-wg";
  domain = "dyson_local";
  version = "1.7.0";

  src = fetchFromGitHub {
    owner = "libdyson-wg";
    repo = "ha-dyson";
    tag = "v${finalAttrs.version}";
    hash = "sha256-C5UDK0st0IR3PRsbiG9M9ZfGpDrPYqBcPw/8/2iWJXw=";
  };

  dependencies = [
    libdyson-neon
  ];

  passthru = {
    minHomeAssistantVersion = "2024.8.0";
    # upstream publishes tags without github release objects after v1.5.7
    useGithubReleases = false;
    requiredComponents = [
      "mqtt"
      "zeroconf"
    ];
  };

  meta = {
    description = "Home Assistant custom integration for Wi-Fi connected Dyson devices";
    homepage = "https://github.com/libdyson-wg/ha-dyson";
    changelog = "https://github.com/libdyson-wg/ha-dyson/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
