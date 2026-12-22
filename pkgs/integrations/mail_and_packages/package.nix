{
  lib,
  buildHomeAssistantComponent,
  fetchFromGitHub,
  aioimaplib,
  beautifulsoup4,
  dateparser,
  ffmpeg-headless,
}:

buildHomeAssistantComponent (finalAttrs: {
  owner = "moralmunky";
  domain = "mail_and_packages";
  version = "0.6.12";

  src = fetchFromGitHub {
    owner = "moralmunky";
    repo = "Home-Assistant-Mail-And-Packages";
    tag = finalAttrs.version;
    hash = "sha256-b48h1sZ3mzxHSCqQhCqXZf2YhUyLj7yXOYTh0xMY1N8=";
  };

  dependencies = [
    aioimaplib
    beautifulsoup4
    dateparser
  ];

  passthru = {
    minHomeAssistantVersion = "2025.5.0";
    requiredComponents = [
      "application_credentials"
      "http"
    ];
    hassPermissions.runtimePackages = [
      ffmpeg-headless
    ];
  };

  meta = {
    description = "Home Assistant integration providing daily package counts and USPS Informed Delivery images";
    homepage = "https://github.com/moralmunky/Home-Assistant-Mail-And-Packages";
    changelog = "https://github.com/moralmunky/Home-Assistant-Mail-And-Packages/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
