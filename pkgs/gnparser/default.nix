{
  lib,
  buildGoModule,
  installShellFiles,
  source,
}:
buildGoModule (finalAttrs: {
  pname = "gnparser";
  version = lib.removePrefix "v" source.version;

  inherit (source) src;

  vendorHash = "sha256-Oitse5Te35Cs8Ub7ueDw60JM5p8FOsyMsZif8OQQ+uE=";

  subPackages = ["gnparser"];

  ldflags = [
    "-s"
    "-w"
    "-X github.com/gnames/gnparser/ent/version.Version=${finalAttrs.version}"
  ];
  nativeBuildInputs = [installShellFiles];

  postInstall = ''
    installManPage man/gnparser.1
  '';
  meta = {
    description = "Parser for scientific names";
    homepage = "https://github.com/gnames/gnparser";
    changelog = "https://github.com/gnames/gnparser/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.mit;
    mainProgram = "gnparser";
    maintainers = with lib.maintainers; [attila];
  };
})
