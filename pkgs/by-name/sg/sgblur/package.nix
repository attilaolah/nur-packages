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

      dependencies = with pythonPackages; [
        exifread
        fastapi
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
        uvicorn
      ];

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

        cat > "$out/bin/sgblur-blur" <<'EOF'
        #!${pythonPackages.python.interpreter}
        import sys
        import uvicorn

        sys.argv[1:1] = ["src.blur.blur_api:app"]
        sys.exit(uvicorn.main())
        EOF
        chmod +x "$out/bin/sgblur-blur"

        cat > "$out/bin/sgblur-detect" <<'EOF'
        #!${pythonPackages.python.interpreter}
        import sys
        import uvicorn

        sys.argv[1:1] = ["src.detect.detect_api:app"]
        sys.exit(uvicorn.main())
        EOF
        chmod +x "$out/bin/sgblur-detect"

        ln -s sgblur-blur "$out/bin/sgblur"

        runHook postInstall
      '';

      makeWrapperArgs = [
        "--prefix"
        "PYTHONPATH"
        ":"
        "${placeholder "out"}/share/sgblur"
        "--prefix"
        "PATH"
        ":"
        (lib.makeBinPath runtimePath)
      ];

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
