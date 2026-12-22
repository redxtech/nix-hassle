{
  lib,
  buildHomeAssistantComponent,
  fetchFromGitHub,
  pychromecast,
  pyotp,
  spotipy,
}:

buildHomeAssistantComponent (finalAttrs: {
  owner = "fondberg";
  domain = "spotcast";
  version = "6.0.0-a16";

  src = fetchFromGitHub {
    owner = "fondberg";
    repo = "spotcast";
    tag = "v${finalAttrs.version}";
    hash = "sha256-4E9wyfh3OnP2zkdeWLabwVdMitqECInz7nH5Te8t5B8=";
  };

  dependencies = [
    pychromecast
    pyotp
    spotipy
  ];

  # upstream repository ships a Makefile whose default target runs bump2version
  dontBuild = true;

  # upstream pins spotipy==2.23.0, nixpkgs ships 2.26.0
  ignoreVersionRequirement = [
    "spotipy"
  ];

  passthru = {
    minHomeAssistantVersion = "2025.4.0";
    requiredComponents = [
      "cast"
      "spotify"
    ];
  };

  meta = {
    description = "Home Assistant custom component to start Spotify playback on idle Chromecast devices and control Spotify Connect devices";
    homepage = "https://github.com/fondberg/spotcast";
    changelog = "https://github.com/fondberg/spotcast/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.asl20;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
