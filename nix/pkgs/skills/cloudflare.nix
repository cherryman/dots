{
  stdenvNoCC,
  fetchFromGitHub,
}:
# agent skills from https://developers.cloudflare.com/agent-setup/
# output layout is `$out/<skill>/SKILL.md`.
stdenvNoCC.mkDerivation {
  pname = "cloudflare-skills";
  version = "0-unstable-2026-12-17";

  src = fetchFromGitHub {
    owner = "cloudflare";
    repo = "skills";
    rev = "632f781b4a1f889050af7dbf70e83375135ba1ad";
    hash = "sha256-++FkCxzb9u3upAcR3PGt2Ial12xvjAn5JQ7yDwUA7ho=";
  };

  dontConfigure = true;
  dontBuild = true;
  dontFixup = true;

  installPhase = ''
    runHook preInstall
    cp -r skills $out
    runHook postInstall
  '';
}
