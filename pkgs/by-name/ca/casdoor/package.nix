# https://github.com/NixOS/nixpkgs/pull/582989
{
  lib,
  buildGoModule,
  fetchYarnDeps,
  yarnConfigHook,
  yarnBuildHook,
  nodejs,
  stdenv,
  runtimeShell,
  source,
}: let
  version = lib.removePrefix "v" source.version;
  inherit (source) src;

  # The web console is a separate React/Vite application in web/. It has to be
  # built before the Go binary can serve it, and the Go binary serves it from
  # disk relative to its working directory (see routers/static_filter.go).
  #
  # Some of its settings live in "web/src/Conf.ts" and are compiled into the
  # bundle, so they can only be changed before "yarn build" runs. The
  # derivation is therefore a function of them, and the main package exposes
  # them as overridable attributes via "overrideAttrs".
  frontend = {
    customFooter ? "",
    showCloudPromotion ? true,
  }:
    stdenv.mkDerivation {
      pname = "casdoor-frontend";
      inherit version;

      src = "${src}/web";

      offlineCache = fetchYarnDeps {
        yarnLock = "${src}/web/yarn.lock";
        hash = "sha256-KN9zWNosXhRki2mA6iPNyLabrjNouwF7ALKT0Hhcu4g=";
      };

      nativeBuildInputs = [
        nodejs
        yarnConfigHook
        yarnBuildHook
      ];

      # Skip Cypress's ~200MB browser download (only used for e2e tests).
      CYPRESS_INSTALL_BINARY = "0";

      inherit customFooter showCloudPromotion;

      patchPhase = ''
        runHook prePatch

        if [ -n "$customFooter" ]; then
          # Conf.ts is plain TypeScript (no JSX), so build the HTML fragment via React.createElement.
          substituteInPlace src/Conf.ts \
            --replace-fail "export const CustomFooter = null;" \
            "export const CustomFooter = React.createElement(\"div\", { dangerouslySetInnerHTML: { __html: \`$customFooter\` } });"

          if ! grep -q "from \"react\"" src/Conf.ts; then
            printf '\nimport * as React from "react";\n' >> src/Conf.ts
          fi
        fi

        substituteInPlace src/Conf.ts \
          --replace-fail "export let ShowCloudPromotion = true;" \
          "export let ShowCloudPromotion = ${lib.boolToString showCloudPromotion};"

        runHook postPatch
      '';

      installPhase = ''
        runHook preInstall

        mkdir -p $out
        # "yarn build" compiles into build-temp and renames it to build via postbuild.
        cp -r build $out/build

        runHook postInstall
      '';

      doCheck = false;

      meta = {
        description = "Casdoor web console frontend";
        license = lib.licenses.asl20;
        platforms = lib.platforms.unix;
        sourceProvenance = [lib.sourceTypes.fromSource];
      };
    };
in
  buildGoModule (finalAttrs: {
    pname = "casdoor";
    inherit version src;

    __structuredAttrs = true;

    vendorHash = "sha256-3kroD8Mt3md9w3wllI6EvtN8LX/rbCyGaB5IWpUQmDI=";

    # Upstream tests require a running database server and network access.
    doCheck = false;

    ldflags = [
      "-s"
      "-w"
      "-X github.com/casdoor/casdoor/util.Version=${finalAttrs.version}"
      "-X github.com/casdoor/casdoor/util.CommitId=${finalAttrs.src.rev}"
    ];

    # All database drivers are pure Go; link statically like upstream.
    env.CGO_ENABLED = 0;

    # Statically linked binaries have no dynamic section for patchelf.
    dontPatchELF = true;

    # Optional HTML fragment replacing the default web console footer.
    customFooter = "";

    # Default visibility of Casdoor Cloud promotions before runtime cookies apply.
    showCloudPromotion = true;

    # Place the built web console in web/build before building and installing.
    preBuild = ''
      cp -r ${
        frontend {
          inherit (finalAttrs) customFooter showCloudPromotion;
        }
      }/build ./web/build
    '';

    installPhase = ''
      runHook preInstall

      mkdir -p $out
      cp -r "$GOPATH/bin" $out

      mkdir -p $out/share/casdoor/web
      cp -r ./web/build $out/share/casdoor/web/build
      cp -r ./swagger $out/share/casdoor/swagger
      # Only app.conf is read at runtime; WAF config is embedded in the binary.
      mkdir -p $out/share/casdoor/conf
      cp ./conf/app.conf $out/share/casdoor/conf/app.conf
      cp -r ./init_data.json.template $out/share/casdoor/init_data.json.template

      # Default to production mode with SQLite instead of a local MySQL server.
      substituteInPlace $out/share/casdoor/conf/app.conf \
        --replace-fail "driverName = mysql" "driverName = sqlite" \
        --replace-fail 'dataSourceName = root:123456@tcp(localhost:3306)/' "dataSourceName = casdoor.db" \
        --replace-fail "runmode = dev" "runmode = prod" \
        --replace-fail 'frontendBaseDir = "../cc_0"' ""

      # Allow overriding quota and httpport via environment variables (expanded by Beego).
      sed -i 's@^quota = .*@quota = ''${CASDOOR_QUOTA||{"organization": -1, "user": -1, "application": -1, "provider": -1}}@' \
        $out/share/casdoor/conf/app.conf
      sed -i 's@^httpport = .*@httpport = ''${CASDOOR_HTTP_PORT||8000}@' \
        $out/share/casdoor/conf/app.conf

      # Wrap the binary to run from a writable directory with read-only store symlinks.
      mv $out/bin/casdoor $out/bin/.casdoor-unwrapped
      cat > $out/bin/casdoor <<EOF
      #!${runtimeShell}
      set -euo pipefail

      runtimeDir="\''${CASDOOR_RUNTIME_DIR:-\''${XDG_STATE_HOME:-\''${HOME}/.local/state}/casdoor}"
      export CASDOOR_RUNTIME_DIR="\$runtimeDir"

      mkdir -p "\$runtimeDir"

      for d in conf web swagger; do
        # Refresh existing or dangling symlinks so upgrades serve the new store path.
        if [ -L "\$runtimeDir/\$d" ] || [ ! -e "\$runtimeDir/\$d" ]; then
          ln -sfn "$out/share/casdoor/\$d" "\$runtimeDir/\$d"
        fi
      done

      cd "\$runtimeDir"

      exec "$out/bin/.casdoor-unwrapped" "\$@"
      EOF
      chmod +x $out/bin/casdoor

      runHook postInstall
    '';

    passthru.frontend = frontend {
      inherit (finalAttrs) customFooter showCloudPromotion;
    };

    meta = {
      description = "Open-source, self-hosted identity and access management platform";
      homepage = "https://casdoor.org";
      changelog = "https://github.com/casdoor/casdoor/releases/tag/v${finalAttrs.version}";
      license = lib.licenses.asl20;
      mainProgram = "casdoor";
      maintainers = with lib.maintainers; [attila];
      platforms = lib.platforms.unix;
      sourceProvenance = [lib.sourceTypes.fromSource];
    };
  })
