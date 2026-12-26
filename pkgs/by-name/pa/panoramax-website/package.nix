{
  fetchPnpmDeps,
  lib,
  makeWrapper,
  nodejs_24,
  pnpm_10,
  pnpmConfigHook,
  source,
  stdenv,
}: let
  inherit (source) version src;
in
  stdenv.mkDerivation {
    pname = "panoramax-website";
    inherit version src;

    patches = [./website-header-offline-tests.patch];

    pnpmDeps = fetchPnpmDeps {
      pname = "panoramax-website";
      inherit version src;
      pnpm = pnpm_10;
      fetcherVersion = 4;
      hash = "sha256-o8zrWeQLrJtqk8gG8II2FEuuLw+6UMBsKvGtFfkNT5w=";
    };

    nativeBuildInputs = [
      makeWrapper
      nodejs_24
      pnpmConfigHook
      pnpm_10
    ];

    doCheck = true;

    buildPhase = ''
      runHook preBuild
      pnpm build
      runHook postBuild
    '';

    checkPhase = ''
      runHook preCheck
      pnpm test:unit
      runHook postCheck
    '';

    installPhase = ''
      runHook preInstall
      mkdir -p $out/lib/panoramax-website $out/bin
      cp -r admin app dist server.js package.json node_modules $out/lib/panoramax-website/
      makeWrapper ${nodejs_24}/bin/node $out/bin/panoramax-website         --add-flags "$out/lib/panoramax-website/server.js"
      runHook postInstall
    '';

    meta = {
      description = "Panoramax website";
      homepage = "https://gitlab.com/panoramax/server/website";
      license = lib.licenses.mit;
      mainProgram = "panoramax-website";
      maintainers = with lib.maintainers; [attila];
      sourceProvenance = [lib.sourceTypes.fromSource];
    };
  }
