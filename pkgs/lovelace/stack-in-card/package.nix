{
  lib,
  buildLovelaceAsset,
  fetchurl,
}:

buildLovelaceAsset (finalAttrs: {
  pname = "stack-in-card";
  version = "0.2.0";

  src = fetchurl {
    url = "https://github.com/custom-cards/stack-in-card/releases/download/${finalAttrs.version}/stack-in-card.js";
    hash = "sha256-PrPIkJByd8XknwlR//eHr3APBMMxW+TA162Ujk7wEb0=";
  };

  meta = {
    description = "Group multiple cards into one card without borders";
    homepage = "https://github.com/custom-cards/stack-in-card";
    changelog = "https://github.com/custom-cards/stack-in-card/releases/tag/${finalAttrs.version}";
    license = lib.licenses.mit;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
