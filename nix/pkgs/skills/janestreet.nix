{
  stdenvNoCC,
  fetchFromGitHub,
}:
# agent skills from https://github.com/janestreet/agent_skills
# output layout is `$out/<skill>/SKILL.md`.
stdenvNoCC.mkDerivation {
  pname = "janestreet-skills";
  version = "0-unstable-2026-11-30";

  src = fetchFromGitHub {
    owner = "janestreet";
    repo = "agent_skills";
    rev = "45a7e47ad18b692e0df94df5619bc38b482f3d51";
    hash = "sha256-Pqx/s/QdyNF63jaYKomoSoYDZM/Sdl5+7g05GesJRSw=";
  };

  dontConfigure = true;
  dontBuild = true;
  dontFixup = true;

  # skills sit at the repo root, next to the readme and license.
  installPhase = ''
    runHook preInstall
    mkdir -p $out
    for skill in */SKILL.md; do
      cp -r "$(dirname "$skill")" $out/
    done
    runHook postInstall
  '';
}
