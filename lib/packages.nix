{
  pkgs,
  byNameDir,
  sourcesFile,
  packages ? [],
  platformPackages ? {},
  python ? {},
}: let
  inherit (pkgs) lib;
  sources = pkgs.callPackage sourcesFile {};

  packagePath = name:
    byNameDir + "/${lib.toLower (builtins.substring 0 2 name)}/${name}/package.nix";
  callByName = callPackage: name:
    callPackage (packagePath name);
  callByNameWithSource = callPackage: name:
    callByName callPackage name {source = sources.${name};};

  pythonApplicationModuleNames = python.applicationModules or [];
  pythonApplicationNames = python.applications or [];
  darwinNixpkgsPythonLibraryNames = python.darwinNixpkgsLibraries or [];
  pythonLibraryNames = python.libraries or [];
  pythonModuleNames = pythonApplicationModuleNames ++ pythonLibraryNames;

  # Keep the new modules in one Python interpreter so they share a single scope.
  customPython = pkgs.python3.override {
    packageOverrides = final: _prev:
      lib.genAttrs pythonModuleNames (callByNameWithSource final.callPackage)
      // lib.genAttrs darwinNixpkgsPythonLibraryNames (name:
        callByName final.callPackage name {nixpkgsPath = pkgs.path;});
  };
  pythonPackages = customPython.pkgs;

  darwinPythonPackages = lib.optionalAttrs pkgs.stdenv.hostPlatform.isDarwin (
    lib.getAttrs darwinNixpkgsPythonLibraryNames pythonPackages
  );
in
  lib.genAttrs packages (callByNameWithSource pkgs.callPackage)
  // lib.mapAttrs (name: systems:
    callByName pkgs.callPackage name {
      sources = lib.genAttrs systems (system: sources."${name}-${system}");
    })
  platformPackages
  // lib.genAttrs pythonApplicationModuleNames (name: pythonPackages.toPythonApplication pythonPackages.${name})
  // lib.genAttrs pythonApplicationNames (name:
    callByName pkgs.callPackage name {
      python3Packages = pythonPackages;
      source = sources.${name};
    })
  // lib.getAttrs pythonLibraryNames pythonPackages
  // {
    # Expose the modules without putting the entire customised set into NUR.
    python3Packages = lib.getAttrs pythonModuleNames pythonPackages // darwinPythonPackages;
  }
  // darwinPythonPackages
