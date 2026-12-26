{
  buildPythonPackage,
  dateparser,
  lark,
  lib,
  pygeoif,
  pytestCheckHook,
  setuptools,
  shapely,
  source,
}:
buildPythonPackage {
  pname = "pygeofilter";
  inherit (source) version src;
  pyproject = true;

  build-system = [setuptools];

  dependencies = [
    dateparser
    lark
    pygeoif
    shapely
  ];

  nativeCheckInputs = [pytestCheckHook];

  # Optional backends and parsers need dependencies not included in this package.
  pytestFlags = [
    "--ignore=tests/backends/django"
    "--ignore=tests/backends/elasticsearch"
    "--ignore=tests/backends/opensearch"
    "--ignore=tests/backends/sqlalchemy"
    "--ignore=tests/parsers/fes"
    "--ignore=tests/test_geopandas"
    "--ignore=tests/test_sql"
  ];

  pythonImportsCheck = ["pygeofilter"];

  meta = {
    description = "Pure Python parser and backend-independent filter model for OGC standards";
    homepage = "https://github.com/geopython/pygeofilter";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [attila];
    sourceProvenance = [lib.sourceTypes.fromSource];
  };
}
