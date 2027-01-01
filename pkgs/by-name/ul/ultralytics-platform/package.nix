{
  buildPythonPackage,
  httpx2,
  lib,
  source,
  uv-build,
}:
buildPythonPackage {
  pname = "ultralytics-platform";
  version = lib.removePrefix "v" source.version;
  inherit (source) src;
  sourceRoot = "${source.src.name}/sdk/python";
  pyproject = true;

  postPatch = ''
    sed -i -E 's/"uv_build[^"]*"/"uv_build"/' pyproject.toml
  '';

  build-system = [uv-build];

  dependencies = [httpx2];

  # Tests live outside sdk/python and target the full SDK monorepo.
  doCheck = false;

  pythonImportsCheck = ["ultralytics_platform"];

  meta = {
    description = "Typed Python SDK for the Ultralytics Platform API";
    homepage = "https://github.com/ultralytics/sdk";
    changelog = "https://github.com/ultralytics/sdk/releases/tag/${source.version}";
    license = lib.licenses.agpl3Only;
    mainProgram = "ul";
    maintainers = with lib.maintainers; [attila];
    sourceProvenance = [lib.sourceTypes.fromSource];
  };
}
