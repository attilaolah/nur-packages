{
  buildPythonPackage,
  hypothesis,
  lib,
  more-itertools,
  pytestCheckHook,
  setuptools,
  source,
  typing-extensions,
}:
buildPythonPackage {
  pname = "pygeoif";
  inherit (source) version src;
  pyproject = true;

  patches = [./hypothesis-health-check.patch];

  build-system = [setuptools];

  dependencies = [typing-extensions];

  nativeCheckInputs = [
    hypothesis
    more-itertools
    pytestCheckHook
  ];

  pythonImportsCheck = ["pygeoif"];

  meta = {
    description = "GeoJSON-like protocol for geo-spatial (GIS) vector data";
    homepage = "https://github.com/cleder/pygeoif";
    license = lib.licenses.lgpl3Plus;
    maintainers = with lib.maintainers; [attila];
    sourceProvenance = [lib.sourceTypes.fromSource];
  };
}
