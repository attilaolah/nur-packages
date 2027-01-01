{
  config,
  cudaCapabilities ? null,
  cudaForwardCompat ? null,
  cudaPackages,
  cudaSupport ? config.cudaSupport,
  fbida,
  jpegoptim,
  lib,
  libjpeg_turbo,
  makeWrapper,
  python3Packages,
  source,
  stdenv,
}: let
  customCudaPackages = cudaCapabilities != null || cudaForwardCompat != null;
  effectiveCudaPackages =
    if customCudaPackages
    then
      cudaPackages.override {
        config =
          config
          // lib.optionalAttrs (cudaCapabilities != null) {inherit cudaCapabilities;}
          // lib.optionalAttrs (cudaForwardCompat != null) {inherit cudaForwardCompat;};
      }
    else cudaPackages;

  # Only inspect cudaPackages when CUDA is enabled so Darwin and unfree-disabled
  # CPU evaluations do not force CUDA derivations.
  overrideCudaPackages =
    cudaSupport
    && (
      customCudaPackages
      || (python3Packages.torch.cudaSupport && cudaPackages != python3Packages.torch.cudaPackages)
    );

  pythonPackages =
    if cudaSupport != python3Packages.torch.cudaSupport || overrideCudaPackages
    then
      python3Packages.overrideScope (_final: prev: {
        torch = prev.torch.override (
          {inherit cudaSupport;}
          // lib.optionalAttrs cudaSupport {cudaPackages = effectiveCudaPackages;}
        );
      })
    else python3Packages;

  runtimePath =
    [
      jpegoptim
      (lib.getBin libjpeg_turbo)
    ]
    ++ lib.optionals stdenv.hostPlatform.isLinux [
      fbida
    ];

  pythonDeps = with pythonPackages; [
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
    ultralytics
    urllib3
    uvicorn-worker
  ];

  ultralyticsFloor = {
    ultralytics = "8.4.271";
    ultralytics-platform = "0.2.28";
    ultralytics-thop = "2.2.7";
  };

  outdatedUltralytics =
    lib.filterAttrs (
      name: minVersion:
        !(pythonPackages ? ${name})
        || lib.versionOlder (lib.getVersion pythonPackages.${name}) minVersion
    )
    ultralyticsFloor;

  warnOutdatedUltralytics = lib.warnIf (outdatedUltralytics != {}) (
    "sgblur requires patched nixpkgs (https://github.com/NixOS/nixpkgs/pull/609992); "
    + "missing or older python3Packages: "
    + lib.concatStringsSep ", " (
      lib.mapAttrsToList (
        name: minVersion: let
          actual =
            if pythonPackages ? ${name}
            then lib.getVersion pythonPackages.${name}
            else "missing";
        in "${name} (${actual} < ${minVersion})"
      )
      outdatedUltralytics
    )
  );
in
  warnOutdatedUltralytics (
    pythonPackages.buildPythonApplication {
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

      nativeCheckInputs = with pythonPackages; [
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

        makeWrapper "${lib.getExe pythonPackages.gunicorn}" "$out/bin/sgblur-blur" \
          --add-flags "-k" \
          --add-flags "uvicorn_worker.UvicornWorker" \
          --append-flags "src.blur.blur_api:app" \
          --prefix PYTHONPATH : "$out/share/sgblur:${pythonPackages.makePythonPath pythonDeps}" \
          --prefix PATH : "${lib.makeBinPath runtimePath}"

        makeWrapper "${lib.getExe pythonPackages.gunicorn}" "$out/bin/sgblur-detect" \
          --add-flags "-k" \
          --add-flags "uvicorn_worker.UvicornWorker" \
          --append-flags "src.detect.detect_api:app" \
          --prefix PYTHONPATH : "$out/share/sgblur:${pythonPackages.makePythonPath pythonDeps}" \
          --prefix PATH : "${lib.makeBinPath runtimePath}"

        ln -s sgblur-blur "$out/bin/sgblur"

        runHook postInstall
      '';

      dontWrapPythonPrograms = true;

      passthru = {
        inherit cudaSupport;
        cudaCapabilities =
          if cudaSupport
          then pythonPackages.torch.cudaCapabilities
          else [];
      };

      meta = {
        description = "Panoramax Speedy Gonzales blurring and detection API";
        homepage = "https://gitlab.com/panoramax/server/sgblur";
        license = lib.licenses.mit;
        mainProgram = "sgblur";
        maintainers = with lib.maintainers; [attila];
        platforms = with lib.platforms; linux ++ lib.optionals (!cudaSupport) darwin;
        sourceProvenance = [lib.sourceTypes.fromSource];
      };
    }
  )
