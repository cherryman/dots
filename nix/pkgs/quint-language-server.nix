{
  lib,
  buildNpmPackage,
  fetchFromGitHub,
}:

buildNpmPackage (finalAttrs: {
  pname = "quint-language-server";
  version = "0.21.0";

  # the language server is versioned separately, and is released as part of
  # the quint repo.
  src = fetchFromGitHub {
    owner = "quint-co";
    repo = "quint";
    tag = "v0.35.0";
    hash = "sha256-JUddMFMHoCHRcADCbGKNLz5FdfNpNVm8B9vx1UgNJaI=";
  };

  sourceRoot = "${finalAttrs.src.name}/vscode/quint-vscode/server";

  npmDepsHash = "sha256-/mAjoA/OSbyQx2xYcODnQbDxB3FP/o5wIxAl9uTYdMs=";

  # `vscode-languageclient` is only a dependency of the parent vscode extension
  # package, the server gets it by accident when built from there. the type is
  # the same one re-exported by both.
  postPatch = ''
    substituteInPlace src/complete.ts \
      --replace-fail "from 'vscode-languageclient'" "from 'vscode-languageserver'"
  '';

  npmBuildScript = "compile";

  meta = {
    description = "Language server for the Quint specification language";
    homepage = "https://quint-lang.org";
    license = lib.licenses.asl20;
    mainProgram = "quint-language-server";
  };
})
