{
  lib,
  buildHomeAssistantComponent,
  fetchFromGitHub,
}:

buildHomeAssistantComponent (finalAttrs: {
  owner = "agittins";
  domain = "bermuda";
  version = "0.8.7";

  src = fetchFromGitHub {
    owner = "agittins";
    repo = "bermuda";
    tag = "v${finalAttrs.version}";
    hash = "sha256-UY4Cd0yt7yAbsYHr+KsLUan3dJSv80hhEPRmoy+8nO4=";
  };

  passthru = {
    minHomeAssistantVersion = "2025.3";
    requiredComponents = [
      "bluetooth"
      "bluetooth_adapters"
      "private_ble_device"
    ];
    hassPermissions.bluetooth = true;
  };

  meta = {
    description = "Bermuda Bluetooth/BLE triangulation and trilateration for Home Assistant";
    homepage = "https://github.com/agittins/bermuda";
    changelog = "https://github.com/agittins/bermuda/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
