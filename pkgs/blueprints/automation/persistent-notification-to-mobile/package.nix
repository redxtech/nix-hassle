{
  lib,
  buildBlueprint,
  fetchFromGitHub,
}:

buildBlueprint {
  pname = "persistent-notification-to-mobile";
  version = "0-unstable-2025-11-05";

  src = fetchFromGitHub {
    owner = "EPMatt";
    repo = "awesome-ha-blueprints";
    rev = "79b7c6b65a0d19de0863d588c600803cbc879a34";
    hash = "sha256-sHLWNxdlsOpg7K7EUPGjNVxZt5G4DNToOtZCHUowIeQ=";
  };

  blueprintPath = "blueprints/automation/persistent_notification_to_mobile/persistent_notification_to_mobile.yaml";

  passthru.nixUpdateArgs = [ "--version=branch" ];

  meta = {
    description = "Home Assistant automation blueprint that forwards persistent notifications to mobile devices";
    homepage = "https://epmatt.github.io/awesome-ha-blueprints/docs/blueprints/automation/persistent_notification_to_mobile";
    changelog = "https://github.com/EPMatt/awesome-ha-blueprints/commits/main";
    license = lib.licenses.gpl3Only;
    maintainers = [ lib.maintainers.redxtech ];
  };
}
