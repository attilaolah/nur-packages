{
  lib,
  stdenvNoCC,
  source,
}:
stdenvNoCC.mkDerivation {
  pname = "catppuccin-fzf";
  version = "0-${builtins.substring 0 7 source.version}";

  inherit (source) src;

  installPhase = ''
    runHook preInstall
    cp -r themes/catppuccin-fzf-mocha.fish "$out"
    runHook postInstall
  '';

  meta = {
    description = "Catppuccin Mocha theme for fzf";
    homepage = "https://github.com/catppuccin/fzf";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [attila];
    platforms = lib.platforms.all;
  };
}
