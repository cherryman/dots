{
  lib,
  stdenvNoCC,
  fetchurl,
  unzip,
  gnupg,
  autoPatchelfHook,
  installShellFiles,
}:

# agilebits' own release zip of `op`, verified against the embedded `op.sig`.
#
# key provenance:
# - fingerprint `3FEF9748469ADBE15DA7CA80AC2D62742012EA22` from
#   https://developer.1password.com/docs/cli/get-started/ and
#   https://downloads.1password.com/linux/keys/1password.asc.
let
  version = "2.44.0";
  fingerprint = "3FEF9748469ADBE15DA7CA80AC2D62742012EA22";

  sources = {
    aarch64-darwin = {
      platform = "darwin_arm64";
      hash = "sha256-sV8l01yHOFMuqePMP73FPWlUDkvXtU0gdP1WFFGiX1k=";
    };
    x86_64-linux = {
      platform = "linux_amd64";
      hash = "sha256-Gk7hJPF9MGuygJFr58tRsP+JeUT3dvIRDS0ZsFtUgkw=";
    };
    aarch64-linux = {
      platform = "linux_arm64";
      hash = "sha256-jxYIDiqUe9xBtQwRaesCwbiiqs2loyb/vGfMODMYLEo=";
    };
  };

  inherit (stdenvNoCC.hostPlatform) system;
  srcInfo = sources.${system} or (throw "unsupported system: ${system}");
in
stdenvNoCC.mkDerivation {
  pname = "1password-cli";
  inherit version;

  src = fetchurl {
    url = "https://cache.agilebits.com/dist/1P/op2/pkg/v${version}/op_${srcInfo.platform}_v${version}.zip";
    inherit (srcInfo) hash;
  };

  nativeBuildInputs = [
    unzip
    gnupg
    installShellFiles
  ]
  ++ lib.optionals stdenvNoCC.hostPlatform.isLinux [
    autoPatchelfHook
  ];

  sourceRoot = ".";

  dontConfigure = true;
  dontBuild = true;

  # verify `op` against the embedded `op.sig` before installing.
  postUnpack = ''
    export GNUPGHOME=$(mktemp -d)
    gpg --dearmor < ${./keys/1password.asc} > keyring.gpg

    gpgv --keyring ./keyring.gpg --status-fd 3 op.sig op 3> status

    if ! grep -q '^\[GNUPG:\] VALIDSIG .* ${fingerprint}$' status; then
      echo "signature on op not made by ${fingerprint}" >&2
      exit 1
    fi
  '';

  installPhase = ''
    runHook preInstall
    install -Dm 0755 op $out/bin/op
    runHook postInstall
  '';

  postInstall = lib.optionalString (stdenvNoCC.buildPlatform.canExecute stdenvNoCC.hostPlatform) ''
    HOME=$TMPDIR
    installShellCompletion --cmd op \
      --bash <($out/bin/op completion bash) \
      --fish <($out/bin/op completion fish) \
      --zsh <($out/bin/op completion zsh)
  '';

  # stripping or patching on darwin would invalidate agilebits' code signature.
  dontFixup = stdenvNoCC.hostPlatform.isDarwin;

  meta = {
    description = "1Password command-line tool";
    homepage = "https://developer.1password.com/docs/cli/";
    changelog = "https://app-updates.agilebits.com/product_history/CLI2";
    license = lib.licenses.unfree;
    mainProgram = "op";
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = builtins.attrNames sources;
  };
}
