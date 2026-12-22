{
  lib,
  buildLovelaceAsset,
  fetchurl,
}:

buildLovelaceAsset (finalAttrs: {
  pname = "week-planner-card";
  version = "1.15.0";

  src = fetchurl {
    url = "https://github.com/FamousWolf/week-planner-card/releases/download/v${finalAttrs.version}/week-planner-card.js";
    hash = "sha256-UOFJcOkjiR+FxB1Y+oy3xjn1Fod7BJBflHEyxmrrxh0=";
  };

  passthru = {
    minHomeAssistantVersion = "2026.12";
  };

  meta = {
    description = "Custom Home Assistant card displaying a responsive overview of multiple days with events from one or multiple calendars";
    homepage = "https://github.com/FamousWolf/week-planner-card";
    changelog = "https://github.com/FamousWolf/week-planner-card/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
