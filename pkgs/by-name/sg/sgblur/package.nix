{
  fbida,
  jpegoptim,
  lib,
  libjpeg_turbo,
  makeWrapper,
  python3Packages,
  source,
  stdenv,
}: let
  runtimePath =
    [
      jpegoptim
      (lib.getBin libjpeg_turbo)
    ]
    ++ lib.optionals stdenv.hostPlatform.isLinux [
      fbida
    ];

  pythonDeps = with python3Packages; [
    exifread
    fastapi
    gunicorn
    piexif
    pillow
    pydantic
    pydantic-settings
    python-multipart
    pyturbojpeg
    requests
    torch
    # Requires ultralytics >= 8.4.260 (https://github.com/NixOS/nixpkgs/pull/609992).
    ultralytics
    urllib3
    uvicorn-worker
  ];
in
  python3Packages.buildPythonApplication {
    pname = "sgblur";
    version = "0-unstable-${source.date}";
    inherit (source) src;
    pyproject = false;

    patches = [
      ./cpu-only-pytorch-cuda-probe.patch
      ./resolve-bundled-assets.patch
    ];

    nativeBuildInputs = [makeWrapper];

    dependencies = pythonDeps;

    nativeCheckInputs = with python3Packages; [
      httpx
      multipart
      pytestCheckHook
      requests-mock
    ];

    preCheck = ''
      mkdir -p "$TMPDIR/matplotlib" "$TMPDIR/ultralytics"
      export HOME="$TMPDIR"
      export MPLCONFIGDIR="$TMPDIR/matplotlib"
      export YOLO_CONFIG_DIR="$TMPDIR/ultralytics"
      export PATH="${lib.makeBinPath runtimePath}:$PATH"
    '';

    installPhase = ''
      runHook preInstall

      mkdir -p "$out/share/sgblur" "$out/bin"
      cp -r src models demo.html "$out/share/sgblur/"

      makeWrapper "${lib.getExe python3Packages.gunicorn}" "$out/bin/sgblur-blur" \
        --add-flags "-k" \
        --add-flags "uvicorn_worker.UvicornWorker" \
        --append-flags "src.blur.blur_api:app" \
        --prefix PYTHONPATH : "$out/share/sgblur:${python3Packages.makePythonPath pythonDeps}" \
        --prefix PATH : "${lib.makeBinPath runtimePath}"

      makeWrapper "${lib.getExe python3Packages.gunicorn}" "$out/bin/sgblur-detect" \
        --add-flags "-k" \
        --add-flags "uvicorn_worker.UvicornWorker" \
        --append-flags "src.detect.detect_api:app" \
        --prefix PYTHONPATH : "$out/share/sgblur:${python3Packages.makePythonPath pythonDeps}" \
        --prefix PATH : "${lib.makeBinPath runtimePath}"

      ln -s sgblur-blur "$out/bin/sgblur"

      runHook postInstall
    '';

    dontWrapPythonPrograms = true;

    passthru = {
      inherit (python3Packages.torch) cudaSupport cudaCapabilities;
    };

    meta = {
      description = "Panoramax Speedy Gonzales blurring and detection API";
      homepage = "https://gitlab.com/panoramax/server/sgblur";
      license = lib.licenses.mit;
      mainProgram = "sgblur";
      maintainers = with lib.maintainers; [attila];
      platforms = with lib.platforms; linux ++ lib.optionals (!python3Packages.torch.cudaSupport) darwin;
      sourceProvenance = [lib.sourceTypes.fromSource];
    };
  }
