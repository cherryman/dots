{
  lib,
  callPackage,
  stdenvNoCC,
  undmg,
}:

# yubico's own signed and notarized macOS build, repackaged as-is.
stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "yubico-authenticator";
  version = "7.5.2";

  src = callPackage ../fetch-verified.nix { } {
    url = "https://developers.yubico.com/yubioath-flutter/Releases/yubico-authenticator-${finalAttrs.version}-macos.dmg";
    hash = "sha256-AE8xCcYYvo7WZ/cAY1Szza7Ddy55cNJ6v3v9dFOook4=";
    sigHash = "sha256-G0qru93wU57rPDEMQhm1OSYbVQf+UuGlmwfwnR1j8tw=";
    key = ./keys/dain-nilsson.asc;
    fingerprint = "20EE325B86A81BCBD3E56798F04367096FBA95E8";
  };

  nativeBuildInputs = [ undmg ];

  sourceRoot = ".";

  installPhase = ''
    runHook preInstall
    mkdir -p $out/Applications
    cp -R "Yubico Authenticator.app" $out/Applications/
    runHook postInstall
  '';

  # stripping or patching would invalidate yubico's code signature.
  dontFixup = true;

  meta = {
    description = "Yubico Authenticator for OATH and other YubiKey applications";
    homepage = "https://developers.yubico.com/yubioath-flutter/";
    changelog = "https://github.com/Yubico/yubioath-flutter/releases/tag/${finalAttrs.version}";
    license = lib.licenses.asl20;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = lib.platforms.darwin;
  };
})
