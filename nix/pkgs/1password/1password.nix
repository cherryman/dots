{
  lib,
  stdenvNoCC,
  fetchurl,
  unzip,
}:

# agilebits' own signed and notarized macOS build, repackaged as-is.
# `1Password.app` must live at `/Applications/1Password.app` with its bundle
# layout and Apple Developer ID signature (`2BUA8C4S2C`) intact for Touch ID,
# AutoFill/Passkeys, browser native messaging, SSH agent, and CLI integration.
#
# agilebits does not publish detached PGP signatures for the macOS desktop zip,
# so `darwin.nix` verifies the Apple Developer ID signature + Team ID
# (`2BUA8C4S2C`) via `codesign` before staging it into `/Applications`.
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "1password";
  # track stable releases (X.Y.Z); OPM8 feeds mix in BETA/NIGHTLY builds.
  version = "8.12.50";

  src = fetchurl {
    url = "https://downloads.1password.com/mac/1Password-${finalAttrs.version}-aarch64.zip";
    hash = "sha256-cYrQBLyQR+Xwmz4+8BM/+w7QGV8lBAA/YyTJuAogVfM=";
  };

  nativeBuildInputs = [ unzip ];

  sourceRoot = ".";

  dontConfigure = true;
  dontBuild = true;

  # place `1Password.app` under `$out/libexec` (not `$out/Applications`) so
  # Home Manager's user-writable `copyApps` ignores it and nix-darwin can stage
  # it under `root:wheel` at `/Applications/1Password.app`.
  installPhase = ''
    runHook preInstall
    mkdir -p $out/libexec
    cp -R 1Password.app $out/libexec/
    runHook postInstall
  '';

  # stripping or patching would invalidate agilebits' code signature.
  dontFixup = true;

  meta = {
    description = "Multi-platform password manager";
    homepage = "https://1password.com/";
    changelog = "https://app-updates.agilebits.com/product_history/OPM8";
    license = lib.licenses.unfree;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "aarch64-darwin" ];
  };
})
