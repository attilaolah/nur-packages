{
  lib,
  nvidia-ml-py,
  source,
  stdenv,
  ultralytics,
  ultralytics-platform,
}:
ultralytics.overridePythonAttrs (_finalAttrs: prevAttrs: {
  version = lib.removePrefix "v" source.version;
  inherit (source) src;

  # Upstream dropped the upper bound on setuptools in pyproject.toml.
  postPatch = "";

  dependencies =
    (prevAttrs.dependencies or [])
    ++ [ultralytics-platform]
    ++ lib.optionals (!stdenv.hostPlatform.isDarwin) [nvidia-ml-py];

  # Additional tests added after 8.4.51 that require internet access.
  disabledTests =
    (prevAttrs.disabledTests or [])
    ++ [
      "test_autobackend_memory_format"
      "test_build_yolo_dataset_hyp_isolated"
      "test_ocr"
      "test_predict_classes_with_max_det"
      "test_predict_csv_multi_row"
      "test_predict_csv_single_row"
      "test_predict_ndarray_channels"
      "test_preprocess_values"
      "test_restricted_load_threaded"
      "test_semantic_polygon_data"
      "test_tiled_prediction_single_window"
    ];

  meta =
    (prevAttrs.meta or {})
    // {
      changelog = "https://github.com/ultralytics/ultralytics/releases/tag/${source.version}";
      maintainers = (prevAttrs.meta.maintainers or []) ++ [lib.maintainers.attila];
      sourceProvenance = [lib.sourceTypes.fromSource];
    };
})
