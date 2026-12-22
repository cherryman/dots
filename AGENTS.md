## updating deps

when asked to update deps:

`nix flake update` of course. this usually causes several packages to
break, especially on macos. here, i usually try to do a build and
incrementally patch whatever is needed. ideally, find all broken
packages, causes, and let me triage.

if a new nixpkgs, home-manager, andor nix-darwin version is out, ask me
about updating them.

bump pinned packages under `nix/pkgs/`. the derivations have
details you need to know what to do. if update derivations, make sure
they are also self-contained!

remind me to disable app management tcc after i do a rebuild (on macos)!
i usually only enable it for the rebuild to go through, and then disable
it afterwards
