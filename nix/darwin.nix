{
  config,
  pkgs,
  lib,
  ...
}:
let
  credsd = pkgs.callPackage ./pkgs/aws/credsd.nix { };
  onepassword = pkgs.callPackage ./pkgs/1password/1password.nix { };
in
{
  # intentionally disabled to avoid collisions.
  nix.enable = false;

  nixpkgs.config.allowUnfree = true;
  # zotero 10 still embeds firefox esr 140 (eol 2026-10-13). remove once
  # zotero moves to a supported esr.
  nixpkgs.config.permittedInsecurePackages = [
    "firefox-esr-140-bin-unwrapped-140.17.0esr"
  ];
  nixpkgs.hostPlatform = "aarch64-darwin";

  # see `darwin-rebuild changelog` before changing.
  system.stateVersion = 6;

  # needed to generate nix-darwin setup in `/etc/fish`
  programs.fish = {
    enable = true;
    useBabelfish = true;
  };

  # don't forget to `chsh -s /run/current-system/sw/bin/fish`
  environment.shells = [ pkgs.fish ];
  environment.systemPackages = [ ];

  services.openssh = {
    # disable Remote Login, it opens connections from all networks
    enable = false;
    extraConfig = ''
      # loopback only.
      AllowUsers sheheryar@127.0.0.1
      AuthenticationMethods publickey
      PasswordAuthentication no
      KbdInteractiveAuthentication no
      PermitRootLogin no
    '';
  };

  # launchd passes each accepted connection to Apple's OpenSSH.
  # home.darwin.nix sets up Tailscale Serve for this socket.
  launchd.daemons.openssh-loopback.serviceConfig = {
    ProgramArguments = [
      "/usr/sbin/sshd"
      "-i"
    ];
    inetdCompatibility.Wait = false;
    Sockets.Listeners = {
      SockNodeName = "127.0.0.1";
      SockServiceName = "2222";
    };
  };

  homebrew = {
    enable = true;
    casks = [
      "breaktimer"
      "chatgpt"
      "claude"
      "karabiner-elements"
      "krita"
      "mixed-in-key"
      "obsidian"
      "protonvpn"
      "rekordbox"
      "spotify"
      "tailscale-app"
      "todoist-app"
      "willow-voice"
      "zen"
    ];
  };

  security.pam.services.sudo_local = {
    enable = true;
    touchIdAuth = true;
    # fixes sudo touch id not working in tmux
    reattach = true;
  };

  # stage `Credsd.app` under `root:wheel` (`0755`) so `uid 501` / `admin`
  # processes cannot modify it (even in a terminal with App Management TCC),
  # while `home.activation.credsd` still runs it as a user LaunchAgent.
  system.activationScripts.extraActivation.text = ''
    target=/opt/credsd
    marker="$target/.nix-source"

    if [[ ! -x "$target/Credsd.app/Contents/MacOS/credsd" || "$(cat "$marker" 2>/dev/null)" != "${credsd}" ]]; then
      echo "setting up $target/Credsd.app..." >&2
      install -d -m 0755 -o root -g wheel "$target"
      if ! ${lib.getExe pkgs.rsync} \
          --recursive --checksum --perms --links --copy-unsafe-links --specials --delete \
          --chmod=u+w,go-w --no-owner --no-group \
          "${credsd}/libexec/Credsd.app" "$target/"; then
        echo "error: failed to update $target/Credsd.app (ensure your terminal has App Management enabled during upgrades)" >&2
        exit 1
      fi
      chown -Rh root:wheel "$target/Credsd.app"
      printf '%s\n' "${credsd}" > "$marker"
    fi

    # stage `1Password.app` at `/Applications/1Password.app` under `root:wheel`
    # (`0755`) + `uchg` on the top-level bundle so `uid 501` / `admin` processes
    # cannot edit inside it or swap it out of group-writable `/Applications`.
    # disable 1Password's in-app auto-updater (Settings -> Advanced) since `uid 501`
    # cannot write to this bundle; bump `nix/pkgs/1password/1password.nix` instead.
    opTarget=/Applications/1Password.app
    opMarker=/var/db/nix-1password-source

    if [[ ! -x "$opTarget/Contents/MacOS/1Password" || "$(cat "$opMarker" 2>/dev/null)" != "${onepassword}" ]]; then
      echo "setting up $opTarget..." >&2
      if ! /usr/bin/codesign --verify --deep --strict \
          -R '=anchor apple generic and certificate leaf[subject.OU] = "2BUA8C4S2C" and identifier "com.1password.1password"' \
          "${onepassword}/libexec/1Password.app"; then
        echo "error: ${onepassword}/libexec/1Password.app failed Apple Developer ID verification" >&2
        exit 1
      fi
      if /usr/bin/pgrep -xq 1Password; then
        /usr/bin/su -l "${config.system.primaryUser}" -c '/usr/bin/osascript -e "quit app \"1Password\""' 2>/dev/null || true
        for _ in 1 2 3 4 5; do
          /usr/bin/pgrep -xq 1Password || break
          sleep 1
        done
      fi
      if [[ -e "$opTarget" ]]; then
        /usr/bin/chflags nouchg "$opTarget"
      fi
      if ! ${lib.getExe pkgs.rsync} \
          --recursive --checksum --perms --links --copy-unsafe-links --specials --delete \
          --chmod=u+w,go-w --no-owner --no-group \
          "${onepassword}/libexec/1Password.app" /Applications/; then
        if [[ -e "$opTarget" ]]; then
          /usr/bin/chflags uchg "$opTarget"
        fi
        echo "error: failed to update $opTarget (ensure your terminal has App Management enabled during upgrades)" >&2
        exit 1
      fi
      chown -Rh root:wheel "$opTarget"
      /usr/bin/chflags uchg "$opTarget"
      printf '%s\n' "${onepassword}" > "$opMarker"
    fi
  '';

  system.keyboard = {
    enableKeyMapping = true;
    # swapped in karabiner to not affect external keyboards
    # swapLeftCtrlAndFn = true;
    userKeyMapping = [
      # caps lock -> option
      {
        HIDKeyboardModifierMappingSrc = 30064771129;
        HIDKeyboardModifierMappingDst = 30064771298;
      }
    ];
  };

  system.defaults.CustomSystemPreferences."com.apple.AdLib" = {
    allowApplePersonalizedAdvertising = false;
    allowIdentifierForAdvertising = false;
    forceLimitAdTracking = true;
    personalizedAdsMigrated = false;
  };

  system.defaults.LaunchServices = {
    # disable "Application Downloaded from Internet" popup
    LSQuarantine = false;
  };

  system.defaults.NSGlobalDomain = {
    # expand save panel by default
    NSNavPanelExpandedStateForSaveMode = true;
    NSNavPanelExpandedStateForSaveMode2 = true;
    # expand print panel by default
    PMPrintingExpandedStateForPrint = true;
    PMPrintingExpandedStateForPrint2 = true;

    NSAutomaticCapitalizationEnabled = false;
    NSAutomaticDashSubstitutionEnabled = false;
    NSAutomaticPeriodSubstitutionEnabled = false;
    NSAutomaticQuoteSubstitutionEnabled = false;
    NSAutomaticSpellingCorrectionEnabled = false;

    # drag windows by holding ctrl + cmd and clicking anywhere in the window
    # does not work for windows without window decorations
    NSWindowShouldDragOnGesture = true;
  };

  system.defaults.dock = {
    autohide = true;
    # basically disable dock
    autohide-delay = 30.0;
    # disable workspace sorting.
    mru-spaces = false;
    # https://nikitabobko.github.io/AeroSpace/guide#a-note-on-displays-have-separate-spaces
    expose-group-apps = true;
  };

  system.defaults.spaces = {
    # https://nikitabobko.github.io/AeroSpace/guide#a-note-on-displays-have-separate-spaces
    spans-displays = true;
  };

  system.defaults.finder = {
    AppleShowAllExtensions = true;
    AppleShowAllFiles = true;
    FXEnableExtensionChangeWarning = false;
    FXPreferredViewStyle = "Nlsv"; # list style
    _FXSortFoldersFirst = true;
    _FXSortFoldersFirstOnDesktop = false;
    ShowPathbar = true;
    ShowStatusBar = true;
  };

  system.defaults.CustomSystemPreferences = {
    "com.apple.desktopservices" = {
      DSDontWriteNetworkStores = true;
      DSDontWriteUSBStores = true;
    };
    "com.apple.dock" = {
      no-bouncing = true;
    };
  };
}
