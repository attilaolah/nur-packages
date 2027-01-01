{
  authlib,
  babel,
  buildPythonPackage,
  croniter,
  email-validator,
  flask,
  flask-babel,
  flask-compress,
  flask-cors,
  flask-executor,
  flasgger,
  flit-core,
  geojson-pydantic,
  geopic-tag-reader,
  gunicorn,
  joserfc,
  lib,
  multipart,
  opendal,
  pillow,
  psycopg,
  psycopg-pool,
  pydantic,
  pydantic-extra-types,
  pygeofilter,
  pytest,
  pytestCheckHook,
  python,
  python-dateutil,
  python-dotenv,
  requests,
  rfeed,
  sentry-sdk,
  source,
  tzdata,
  writableTmpDirAsHomeHook,
  yoyo-migrations,
}:
buildPythonPackage {
  pname = "geovisio";
  inherit (source) version src;
  pyproject = true;

  build-system = [flit-core];

  nativeBuildInputs = [babel];

  preBuild = ''
    pybabel compile -d geovisio/translations
  '';

  dependencies = [
    authlib
    croniter
    email-validator
    flask
    flask-babel
    flask-compress
    flask-cors
    flask-executor
    flasgger
    geojson-pydantic
    geopic-tag-reader
    gunicorn
    joserfc
    multipart
    opendal
    pillow
    psycopg
    psycopg-pool
    pydantic
    pydantic-extra-types
    pygeofilter
    python-dateutil
    python-dotenv
    requests
    rfeed
    sentry-sdk
    tzdata
    yoyo-migrations
  ];

  nativeCheckInputs = [
    pytestCheckHook
    writableTmpDirAsHomeHook
  ];
  checkInputs = [pytest];
  pytestFlags = ["geovisio/web/params.py"];

  postPatch = ''
    substituteInPlace pyproject.toml \
      --replace-fail '"flit_core >=3.2,<4"' '"flit_core >=3.2"' \
      --replace-fail '"psycopg-binary ~= 3.3"' '"psycopg ~= 3.3"' \
      --replace-fail '"opendal_panoramax_fork ~= 0.47.3"' '"opendal ~= 0.47.3"'
  '';

  postInstall = ''
    install -Dm644 images/* -t "$out/${python.sitePackages}/images"
  '';

  # Nixpkgs provides newer compatible releases of these dependencies.
  pythonRelaxDeps = [
    "flask-babel"
    "flask-compress"
    "gunicorn"
    "joserfc"
    "opendal"
    "pillow"
    "pydantic"
    "pydantic-extra-types"
    "python-dateutil"
    "requests"
    "tzdata"
  ];

  pythonImportsCheck = ["geovisio"];

  passthru.sources.src = source.src;

  meta = {
    description = "Panoramax backend API";
    homepage = "https://gitlab.com/panoramax/server/api";
    license = lib.licenses.mit;
    mainProgram = "panoramax_backend";
    maintainers = with lib.maintainers; [attila];
    sourceProvenance = [lib.sourceTypes.fromSource];
  };
}
