{
  lib,
  pkgs,
  ...
}:
let
  cloudflare = pkgs.callPackage ../pkgs/skills/cloudflare.nix { };
  janestreet = pkgs.callPackage ../pkgs/skills/janestreet.nix { };

  skillsFrom = package: names: lib.genAttrs names (name: "${package}/${name}");

  # skill name -> skill directory (containing `SKILL.md`).
  #
  # explicit, since every skill's description ends up in every agent's prompt.
  # merging sets with `//` would let one shadow another, so a name clash
  # between sources fails the build instead.
  skills = lib.foldl' lib.attrsets.unionOfDisjoint { } [
    (skillsFrom cloudflare [
      "agents-sdk"
      "cloudflare"
      "durable-objects"
      "workers-best-practices"
      "wrangler"
    ])
    (skillsFrom janestreet [
      "socratic-tutor"
    ])
  ];

  # linked per skill, since the agents keep their own state in these
  # directories (e.g. `~/.codex/skills/.system`).
  skillRoots = [
    ".claude/skills"
    ".codex/skills"
    # antigravity cli (`agy`).
    ".gemini/config/skills"
    # oh-my-pi only reads the other agents' user-level skills when opted in.
    ".omp/agent/skills"
  ];

  skillFiles = lib.concatMap (
    root:
    lib.mapAttrsToList (name: source: lib.nameValuePair "${root}/${name}" { inherit source; }) skills
  ) skillRoots;

  # user-level instructions, one path per agent.
  instructionPaths = [
    ".claude/CLAUDE.md"
    ".codex/AGENTS.md"
    # antigravity cli (`agy`).
    ".gemini/config/AGENTS.md"
    # oh-my-pi keeps a single user-level context file, and its own wins over
    # the ones it discovers from other agents.
    ".omp/agent/AGENTS.md"
  ];

  instructionFiles = map (
    path: lib.nameValuePair path { source = ../../agents/AGENTS.md; }
  ) instructionPaths;
in
{
  home.file = lib.listToAttrs (skillFiles ++ instructionFiles);
}
