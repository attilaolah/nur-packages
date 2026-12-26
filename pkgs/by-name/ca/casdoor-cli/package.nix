# https://github.com/NixOS/nixpkgs/pull/582989
{
  lib,
  buildGoModule,
  source,
}:
buildGoModule (finalAttrs: {
  pname = "casdoor-cli";
  version = lib.removePrefix "v" source.version;
  inherit (source) src;

  __structuredAttrs = true;

  vendorHash = "sha256-A8cqbuEKeebi9qWswhMBblqmXa3zcepMaQ7uKxQVzjY=";

  ldflags = [
    "-s"
    "-w"
    "-X github.com/casdoor/casdoor-cli/internal/cli.Version=${finalAttrs.version}"
  ];

  # Pure Go; build statically like upstream's goreleaser configuration.
  env.CGO_ENABLED = 0;

  meta = {
    description = "Command line interface for Casdoor";
    homepage = "https://github.com/casdoor/casdoor-cli";
    changelog = "https://github.com/casdoor/casdoor-cli/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.asl20;
    mainProgram = "casdoor";
    maintainers = with lib.maintainers; [attila];
    platforms = lib.platforms.unix;
    sourceProvenance = [lib.sourceTypes.fromSource];
  };
})
