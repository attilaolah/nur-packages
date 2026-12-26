# https://github.com/NixOS/nixpkgs/pull/6789
{
  lib,
  qrcode,
  source,
}:
qrcode.overrideAttrs (_finalAttrs: prevAttrs: {
  version = lib.removePrefix "v" source.version;
  inherit (source) src;
  meta =
    (prevAttrs.meta or {})
    // {
      sourceProvenance = [lib.sourceTypes.fromSource];
    };
})
