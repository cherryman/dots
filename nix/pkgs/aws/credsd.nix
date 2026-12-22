{
  lib,
  callPackage,
  stdenvNoCC,
  xar,
  cpio,
  bundleDir ? "/opt/credsd",
}:

# aws's own signed and notarized macOS build, repackaged as-is.
# `Credsd.app` must keep its bundle layout, code signature, and embedded
# provisioning profile intact so AMFI grants access to the
# `94KV3E626L.com.amazon.aws.credsd.daemon` data protection keychain group.
#
# currently consumed via `credential_process = .../creds get ...` so standard
# `pkgs.awscli2` and all SDKs (terraform, boto3, aws-sdk-rust, etc.) work
# uniformly. once the native `credential_daemon` provider lands in mainline
# `aws-cli` and the SDKs (see boto/botocore#3876, smithy-lang/smithy-rs#5033,
# aws/aws-sdk-js-v3#8424, plus aws-sdk-go-v2 -> terraform-provider-aws), keep
# this daemon package, symlink `~/.aws/credential-daemon.sock` to `credsd.sock`,
# and switch `~/.aws/config` from `credential_process` to `credential_daemon`.
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "credsd";
  version = "0.4.0";

  src = callPackage ../fetch-verified.nix { } {
    url = "https://github.com/aws/credential-daemon/releases/download/v${finalAttrs.version}/credsd-macos-aarch64.pkg";
    hash = "sha256-iAPzluxupR8mUpOsRYUlktJ2TiAGOfueGRjbehGixKM=";
    sigHash = "sha256-LFnblAtZb6lsQNXckzC+KeImLuUQ+H9IqE5kpWXO1LI=";
    key = ./keys/aws-credential-daemon.asc;
    fingerprint = "91AA53FE815B7D0DC20D1467189A6EBAE4B4D2A4";
  };

  nativeBuildInputs = [
    xar
    cpio
  ];

  dontConfigure = true;
  dontBuild = true;

  unpackPhase = ''
    runHook preUnpack
    xar -xf "$src"
    gzip -dc credsd-component.pkg/Payload | cpio -id --quiet
    runHook postUnpack
  '';

  # place `Credsd.app` under `$out/libexec` (not `$out/Applications`) so Home
  # Manager's user-writable `copyApps` ignores it and nix-darwin can stage it
  # under `root:wheel` `${bundleDir}/Credsd.app`. keeping `$out/bin/*` from
  # executing inside `$out/libexec/Credsd.app` also prevents macOS from stamping
  # `com.apple.macl` on the `/nix/store` bundle and blocking `nix.gc`.
  installPhase = ''
    runHook preInstall
    mkdir -p $out/libexec $out/bin
    cp -R Credsd.app $out/libexec/
    install -m 0755 Credsd.app/Contents/Resources/creds $out/bin/creds
    cat > $out/bin/credsd <<'EOF'
    #!/bin/sh
    exec "${bundleDir}/Credsd.app/Contents/MacOS/credsd" "$@"
    EOF
    chmod 0755 $out/bin/credsd
    runHook postInstall
  '';

  # stripping or patching would invalidate aws's code signature.
  dontFixup = true;

  meta = {
    description = "AWS Credential Daemon and client CLI";
    homepage = "https://github.com/aws/credential-daemon";
    changelog = "https://github.com/aws/credential-daemon/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.asl20;
    mainProgram = "creds";
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "aarch64-darwin" ];
  };
})
