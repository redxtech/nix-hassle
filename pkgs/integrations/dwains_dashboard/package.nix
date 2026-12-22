{
  lib,
  buildHomeAssistantComponent,
  fetchFromGitHub,
}:

buildHomeAssistantComponent (finalAttrs: {
  owner = "dwainscheeren";
  domain = "dwains_dashboard";
  version = "3.10.1";

  src = fetchFromGitHub {
    owner = "dwainscheeren";
    repo = "dwains-lovelace-dashboard";
    tag = "v${finalAttrs.version}";
    hash = "sha256-UK3x2CLAva9ZBffxuwLsbi/HlievtpR57LfdzWsVyus=";
  };

  passthru = {
    minHomeAssistantVersion = "2026.5.0";
    requiredComponents = [
      "frontend"
      "http"
      "lovelace"
    ];
    # upstream lovelace yaml templates use !include_dir_merge_named and jinja2 syntax
    skipHassfest = true;
  };

  meta = {
    description = "Auto-generating Home Assistant UI dashboard for desktop, tablet, and mobile";
    homepage = "https://github.com/dwainscheeren/dwains-lovelace-dashboard";
    changelog = "https://github.com/dwainscheeren/dwains-lovelace-dashboard/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.cc-by-nc-nd-40;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
