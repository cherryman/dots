{
  config,
  pkgs,
  pkgs-unstable,
  lib,
  ...
}:
let
  credsd = pkgs.callPackage ./pkgs/aws/credsd.nix { };
  scrotDir = "${config.home.homeDirectory}/Pictures/screenshots";
in
{
  # nixGL not needed and no wayland/x11 issues, so including gui apps.
  home.packages = with pkgs; [
    aerospace
    alt-tab-macos
    anki-bin
    pkgs-unstable.antigravity-hub
    audacity
    discord
    emacs
    imhex
    maccy
    mpv-unwrapped
    raycast
    slack
    thunderbird-latest-unwrapped
    utm
    zotero

    credsd
    (pkgs.callPackage ./pkgs/yubico/yubico-authenticator.nix { })
  ];

  # `credsd install --user` rejects `/nix/store` (`1775 root:nixbld`) and requires
  # an Aqua login session for the data protection keychain; `darwin.nix` stages
  # the bundle at `/opt/credsd/Credsd.app` (`root:wheel 0755`).
  home.activation.credsd =
    let
      daemon = "/opt/credsd/Credsd.app/Contents/MacOS/credsd";
      plist = "${config.home.homeDirectory}/Library/LaunchAgents/com.amazon.aws.credsd.daemon.plist";
    in
    lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      marker="$hmStatePath/credsd"

      if [[ -v DRY_RUN || -x "${daemon}" ]] &&
          { [[ ! -f "${plist}" || "$(cat "$marker" 2>/dev/null)" != "${credsd}" ]] ||
            ! /usr/bin/grep -qF "${daemon}" "${plist}" 2>/dev/null; }; then
        if [[ "$(/bin/launchctl managername)" != Aqua ]]; then
          echo "Skipping credsd user install (no Aqua GUI session), will retry on next activation" >&2
        elif run mkdir -p "$hmStatePath" &&
            run "${daemon}" install --user --skip-security-warning </dev/null; then
          run sh -c 'printf "%s\n" "${credsd}" > "$1"' _ "$marker"
        else
          echo "Could not register credsd user service, will retry on next activation" >&2
        fi
      fi
    '';

  # see ssh setup in nix-darwin config. `tailscale serve` persists
  # across reboots, so may need to be manually disabled if removed.
  home.activation.tailscale-serve-ssh =
    let
      jq = "${pkgs.jq}/bin/jq";
    in
    lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      ts=/usr/local/bin/tailscale
      marker="$hmStatePath/tailscale-serve-ssh"

      if [[ ! -e "$marker" && -x "$ts" ]] &&
          "$ts" status --json | ${jq} -e '.BackendState == "Running"' >/dev/null; then
        run mkdir -p "$hmStatePath"
        if ! occupied=$("$ts" serve status --json | ${jq} -r '
          select(type == "object") | any(., .Foreground[]?; .TCP["22"] != null)
        '); then
          echo "Could not check Tailscale Serve, skipping SSH setup" >&2
        elif [[ "$occupied" == true ]]; then
          echo "Leaving existing Tailscale Serve rule on port 22 unchanged" >&2
          run touch "$marker"
        elif [[ "$occupied" == false ]] && run "$ts" serve --bg --tcp=22 tcp://127.0.0.1:2222 </dev/null; then
          run touch "$marker"
        else
          echo "Could not configure Tailscale Serve for SSH, will retry on next activation" >&2
        fi
      fi
    '';

  home.activation.fuck-you-discord =
    let
      jq = "${pkgs.jq}/bin/jq";
      sponge = "${pkgs.moreutils}/bin/sponge";
    in
    lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      settings="$HOME/Library/Application Support/discord/settings.json"

      if [[ -f "$settings" ]]; then
        ${jq} '.SKIP_HOST_UPDATE = true' "$settings" | ${sponge} "$settings"
      else
        mkdir -p "$(dirname "$settings")"
        echo '{ "SKIP_HOST_UPDATE": true }' > "$settings"
      fi
    '';

  # https://github.com/nix-community/home-manager/blob/master/modules/targets/darwin/keybindings.nix
  targets.darwin.keybindings = {
    "^u" = "deleteToBeginningOfLine:";
    "^w" = "deleteWordBackward:";
    "~f" = "moveWordForward:";
    "~b" = "moveWordBackward:";
    "~d" = "deleteWordForward:";
  };

  targets.darwin.defaults = {
    "com.apple.screencapture" = {
      location = scrotDir;
    };
  };

  # ensure that "com.apple.screencapture".location exists. defaults to ~/Desktop otherwise.
  home.activation.ensure-screencapture-location = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    mkdir -p "${scrotDir}"
  '';
}
