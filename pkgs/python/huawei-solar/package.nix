{
  lib,
  buildPythonPackage,
  fetchFromGitHub,
  hatch-vcs,
  hatchling,
  tmodbus,
  pytest-asyncio,
  pytestCheckHook,
}:

buildPythonPackage (finalAttrs: {
  pname = "huawei-solar";
  version = "3.2.4";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "wlcrs";
    repo = "huawei-solar-lib";
    tag = "v${finalAttrs.version}";
    hash = "sha256-RwKu80HoejK/oQILH/ykceqkQ9LYUI9dWlVSVj1lo60=";
  };

  env.SETUPTOOLS_SCM_PRETEND_VERSION = finalAttrs.version;

  build-system = [
    hatch-vcs
    hatchling
  ];

  dependencies = [
    tmodbus
  ]
  ++ tmodbus.optional-dependencies.async-serial;

  nativeCheckInputs = [
    pytest-asyncio
    pytestCheckHook
  ];

  # upstream test mixes wall-clock DST offset with a hardcoded August timestamp and fails outside summer DST
  disabledTests = [
    "test_emma_adopts_matching_host_timezone_across_dst"
  ];

  pythonImportsCheck = [
    "huawei_solar"
  ];

  meta = {
    description = "Python wrapper for the Huawei Inverter Modbus TCP and RTU API";
    homepage = "https://github.com/wlcrs/huawei-solar-lib";
    changelog = "https://github.com/wlcrs/huawei-solar-lib/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.agpl3Only;
    maintainers = [ lib.maintainers.redxtech ];
  };
})
