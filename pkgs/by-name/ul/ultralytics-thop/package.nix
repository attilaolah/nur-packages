{
  lib,
  source,
  ultralytics-thop,
}:
ultralytics-thop.overridePythonAttrs (_finalAttrs: prevAttrs: {
  version = lib.removePrefix "v" source.version;
  inherit (source) src;

  meta =
    (prevAttrs.meta or {})
    // {
      changelog = "https://github.com/ultralytics/thop/releases/tag/${source.version}";
      maintainers = (prevAttrs.meta.maintainers or []) ++ [lib.maintainers.attila];
      sourceProvenance = [lib.sourceTypes.fromSource];
    };
})
