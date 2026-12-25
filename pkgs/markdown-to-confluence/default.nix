# https://github.com/NixOS/nixpkgs/pull/567590
{
  buildPythonPackage,
  cattrs,
  lib,
  lxml,
  markdown,
  orjson,
  pathspec,
  pymdown-extensions,
  pytestCheckHook,
  pyyaml,
  requests,
  setuptools,
  source,
  truststore,
  versionCheckHook,
}:
buildPythonPackage {
  pname = "markdown-to-confluence";
  inherit (source) version src;
  pyproject = true;

  build-system = [setuptools];

  dependencies = [
    cattrs
    lxml
    markdown
    orjson
    pathspec
    pymdown-extensions
    pyyaml
    requests
    truststore
  ];

  pythonRelaxDeps = [
    "cattrs" # https://github.com/NixOS/nixpkgs/pull/571488
    "pymdown-extensions" # https://github.com/NixOS/nixpkgs/pull/571450
  ];

  nativeCheckInputs = [pytestCheckHook versionCheckHook];

  disabledTestPaths = [
    # Requires credentials and a live Confluence instance.
    "integration_tests"
  ];

  pythonImportsCheck = ["md2conf"];

  meta = {
    description = "Publish Markdown files to Confluence wiki";
    homepage = "https://github.com/hunyadi/md2conf";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [attila];
    mainProgram = "md2conf";
    sourceProvenance = [lib.sourceTypes.fromSource];
  };
}
