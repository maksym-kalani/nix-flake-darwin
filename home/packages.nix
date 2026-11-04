{ nixHelpers, pkgs, ... }:
let
  lua54 = pkgs.runCommand "lua-5.4-versioned" { } ''
    mkdir -p "$out/bin"
    ln -s ${pkgs.lua5_4}/bin/lua "$out/bin/lua5.4"
    ln -s ${pkgs.lua5_4}/bin/luac "$out/bin/luac5.4"
  '';
  # Belial's home/features/desktop/scripts.nix launcher, using the macOS Chromium bundle.
  hermes-browser = pkgs.writeShellScriptBin "hermes-browser" ''
    set -euo pipefail

    PORT="''${HERMES_BROWSER_PORT:-9222}"
    USER_DATA_DIR="''${HERMES_BROWSER_PROFILE:-$HOME/.local/share/chromium-hermes}"
    HERMES_HOST="''${HERMES_BROWSER_HOST:-maksym@192.168.2.205}"
    START_URL="''${1:-about:blank}"

    CHROME_PID=""
    cleanup() {
      if [[ -n "$CHROME_PID" ]] && kill -0 "$CHROME_PID" 2>/dev/null; then
        kill "$CHROME_PID" 2>/dev/null || true
      fi
    }
    trap cleanup EXIT INT TERM

    if ${pkgs.curl}/bin/curl -s --max-time 1 "http://127.0.0.1:$PORT/json/version" >/dev/null 2>&1; then
      echo "Chromium already running on :$PORT — reusing it."
    else
      /Applications/Chromium.app/Contents/MacOS/Chromium \
        --user-data-dir="$USER_DATA_DIR" \
        --remote-debugging-port="$PORT" \
        --remote-debugging-address=127.0.0.1 \
        --no-first-run \
        --no-default-browser-check \
        "$START_URL" &
      CHROME_PID=$!

      for _ in $(seq 1 50); do
        ${pkgs.curl}/bin/curl -s --max-time 1 "http://127.0.0.1:$PORT/json/version" >/dev/null 2>&1 && break
        sleep 0.2
      done
      echo "Chromium up on :$PORT, opening tunnel to $HERMES_HOST…"
    fi

    ${pkgs.openssh}/bin/ssh -N \
      -o ExitOnForwardFailure=yes \
      -o ServerAliveInterval=30 \
      -o ServerAliveCountMax=3 \
      -R 127.0.0.1:"$PORT":127.0.0.1:"$PORT" \
      "$HERMES_HOST"
  '';
  hermes-browser-app = pkgs.runCommand "hermes-browser-app" { } ''
    app="$out/Applications/Hermes Browser.app/Contents"
    mkdir -p "$app/MacOS"
    cp ${
      pkgs.writeText "hermes-browser-Info.plist" (
        pkgs.lib.generators.toPlist { escape = true; } {
          CFBundleName = "Hermes Browser";
          CFBundleIdentifier = "xyz.laufin.hermes-browser";
          CFBundleExecutable = "hermes-browser";
          CFBundlePackageType = "APPL";
          CFBundleVersion = "1.0";
          LSArchitecturePriority = [ "arm64" ];
          LSRequiresNativeExecution = true;
        }
      )
    } "$app/Info.plist"
    cp ${pkgs.writeShellScript "hermes-browser-launcher" ''
      exec /usr/bin/open -n -a ${pkgs.kitty}/Applications/kitty.app --args \
        --title "Hermes Browser" ${hermes-browser}/bin/hermes-browser
    ''} "$app/MacOS/hermes-browser"
  '';
in
{
  home.packages = with pkgs; [
    aerospace
    element-desktop
    gh
    jankyborders
    jellyfin-desktop
    obsidian
    spotify
    zed-editor
    claude-code
    bat
    betterdisplay
    codex
    curl
    eza
    fastfetch
    fd
    ffmpeg
    git
    jq
    keycastr
    kitty
    libpq
    lua5_5
    lua54
    nerd-fonts.caskaydia-cove
    nerd-fonts.fira-code
    nerd-fonts.hack
    nowplaying-cli
    nixHelpers
    hermes-browser
    hermes-browser-app
    opencode
    openssh
    pnpm
    ripgrep
    stow
    switchaudio-osx
    tmux
    tree
    vicinae
    nil
  ];
}
