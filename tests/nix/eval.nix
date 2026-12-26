{
  root,
  namesJson ? "[]",
}: let
  flake = builtins.getFlake ("path:" + root);
  systems = builtins.attrNames flake.devShells;
  names = builtins.fromJSON namesJson;

  inspectExports = makeInspector:
    builtins.listToAttrs (
      map (system: {
        name = system;
        value = let
          pkgs = import flake.inputs.nixpkgs {inherit system;};
          packages = import (root + "/default.nix") {inherit pkgs;};
          inspect = makeInspector pkgs;
          inspectName = name:
            (pkgs.lib.optional (builtins.hasAttr name packages) (inspect name packages.${name}))
            ++ (
              pkgs.lib.optional (builtins.hasAttr name packages.python3Packages) (
                inspect ("python3Packages." + name) packages.python3Packages.${name}
              )
            );
        in
          builtins.listToAttrs (
            map (name: {
              inherit name;
              value = inspectName name;
            })
            names
          );
      })
      systems
    );
in {
  flakeOverlay = {
    packagesBySystem = builtins.mapAttrs (_: builtins.attrNames) (flake.packages or {});
    systems = builtins.listToAttrs (
      map (system: {
        name = system;
        value = let
          basePkgs = import flake.inputs.nixpkgs {
            inherit system;
            config.allowUnfree = true;
          };
          overlaidPkgs = import flake.inputs.nixpkgs {
            inherit system;
            config.allowUnfree = true;
            overlays = [flake.overlays.default];
          };
          nur = import (root + "/default.nix") {pkgs = basePkgs;};
          topLevelNames = builtins.attrNames (
            basePkgs.lib.filterAttrs (_: basePkgs.lib.isDerivation) nur
          );
          pythonModuleNames = builtins.attrNames (
            basePkgs.lib.filterAttrs (_: basePkgs.lib.isDerivation) nur.python3Packages
          );
        in {
          topLevelMatch = builtins.all (name: overlaidPkgs.${name}.drvPath == nur.${name}.drvPath) topLevelNames;
          pythonModulesMatch =
            builtins.all (
              name: overlaidPkgs.python3Packages.${name}.drvPath == nur.python3Packages.${name}.drvPath
            )
            pythonModuleNames;
          preservesPytest = basePkgs.lib.isDerivation overlaidPkgs.python3Packages.pytest;
          extendsPython316 = basePkgs.lib.isDerivation overlaidPkgs.python316Packages.types-pexpect;
        };
      })
      systems
    );
  };

  nurNoPkgsOverlay = let
    nurNoPkgs = import (root + "/default.nix") {pkgs = null;};
    system = builtins.head systems;
    overlaidPkgs = import flake.inputs.nixpkgs {
      inherit system;
      config.allowUnfree = true;
      overlays = [nurNoPkgs.overlays.default];
    };
    flakeOverlaidPkgs = import flake.inputs.nixpkgs {
      inherit system;
      config.allowUnfree = true;
      overlays = [flake.overlays.default];
    };
  in {
    onlyOverlays = builtins.attrNames nurNoPkgs == ["overlays"];
    matchesFlakeOverlay =
      overlaidPkgs.mcp-atlassian.drvPath
      == flakeOverlaidPkgs.mcp-atlassian.drvPath
      && overlaidPkgs.python3Packages.pypac.drvPath == flakeOverlaidPkgs.python3Packages.pypac.drvPath;
  };

  packageMaintainers = inspectExports (pkgs: attribute: package: {
    inherit attribute;
    isDerivation = pkgs.lib.isDerivation package;
    hasAttila =
      pkgs.lib.isDerivation package
      && builtins.elem pkgs.lib.maintainers.attila (package.meta.maintainers or []);
  });

  packageSourceProvenance = inspectExports (pkgs: let
    validTypes = builtins.attrValues pkgs.lib.sourceTypes;
  in
    attribute: package: let
      provenance = package.meta.sourceProvenance or null;
    in {
      inherit attribute;
      isDerivation = pkgs.lib.isDerivation package;
      hasSourceProvenance =
        pkgs.lib.isDerivation package
        && builtins.isList provenance
        && provenance != []
        && builtins.all (sourceType: builtins.elem sourceType validTypes) provenance;
    });
}
