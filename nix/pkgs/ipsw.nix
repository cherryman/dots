{
  fetchFromGitHub,
  lib,
  buildGoModule,
  stdenv,
  darwin,
}:
let
  # watch out for the stale tags! v18..=v29 are >4yr old.
  version = "3.1.763";
in
buildGoModule {
  src = fetchFromGitHub {
    owner = "blacktop";
    repo = "ipsw";
    rev = "v${version}";
    sha256 = "sha256-1nW4jkbOC2AVlaOGzMNXUMNPXmJjenIPvOp+41wMW5w=";
  };
  inherit version;
  pname = "ipsw";
  # upstream has build-tagged files (`sandbox`, `ipsw_rd`, etc.) importing
  # closed-source `pkg/{ext,sandbox}` absent from public clones, which breaks
  # `go mod vendor`; `proxyVendor` uses `go mod download` instead.
  proxyVendor = true;
  vendorHash = "sha256-2UMe20Kc0nss+SR1EHWwWN+4O4TpT8vljxo7EATdjCs=";

  subPackages = [
    "cmd/ipsw"
    "cmd/ipswd"
  ];

  # consider using `zig` as `cc` as they do.
  # https://github.com/blacktop/ipsw/blob/675537bd9ea08728fdbce98611acc075411c7972/.goreleaser.yml#L119-L131
}
