let
  mkHelpers = {
    byNameDir,
    sourcesFile,
    packages ? [],
    platformPackages ? {},
    python ? {},
  }: pkgs: let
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

    pythonPackageOverrides = pyFinal: _pyPrev:
      lib.genAttrs pythonModuleNames (callByNameWithSource pyFinal.callPackage)
      // lib.genAttrs darwinNixpkgsPythonLibraryNames (name:
        callByName pyFinal.callPackage name {nixpkgsPath = pkgs.path;});

    mkTopLevel = callPackage: pyPackages:
      lib.genAttrs packages (callByNameWithSource callPackage)
      // lib.mapAttrs (name: systems:
        callByName callPackage name {
          sources = lib.genAttrs systems (system: sources."${name}-${system}");
        })
      platformPackages
      // lib.genAttrs pythonApplicationModuleNames (
        name: pyPackages.toPythonApplication pyPackages.${name}
      )
      // lib.genAttrs pythonApplicationNames (name:
        callByName callPackage name {
          python3Packages = pyPackages;
          source = sources.${name};
        });
  in {
    inherit
      darwinNixpkgsPythonLibraryNames
      lib
      mkTopLevel
      pythonModuleNames
      pythonPackageOverrides
      ;
  };
in {
  mkOverlay = manifest: final: prev: let
    helpers = mkHelpers manifest prev;
  in
    helpers.mkTopLevel final.callPackage final.python3Packages
    // {
      pythonPackagesExtensions =
        (prev.pythonPackagesExtensions or [])
        ++ [helpers.pythonPackageOverrides];
    };

  mkPackages = manifest: pkgs: let
    helpers = mkHelpers manifest pkgs;
    inherit (helpers) lib;

    # Keep the new modules in one Python interpreter so they share a single scope.
    customPython = pkgs.python3.override {
      packageOverrides = helpers.pythonPackageOverrides;
    };
    pythonPackages = customPython.pkgs;

    darwinPythonPackages = lib.optionalAttrs pkgs.stdenv.hostPlatform.isDarwin (
      lib.getAttrs helpers.darwinNixpkgsPythonLibraryNames pythonPackages
    );
  in
    helpers.mkTopLevel pkgs.callPackage pythonPackages
    // {
      # Expose the modules without putting the entire customised set into NUR.
      python3Packages = lib.recurseIntoAttrs (
        lib.getAttrs helpers.pythonModuleNames pythonPackages // darwinPythonPackages
      );
    };
}
