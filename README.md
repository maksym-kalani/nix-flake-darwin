# macOS Nix config

This flake manages packages, shell settings, and app configs for `maksym`
on `FunBook` (`aarch64-darwin`).

## Layout

```text
flake.nix                 Flake inputs, outputs, and build checks
flake.lock                Pinned input versions
home/
  default.nix             Home Manager entry point
  packages.nix            General packages
  zsh.nix                 Zsh settings and integrations
  oh-my-posh/
    default.nix           Prompt integration
    probua.minimal.omp.json
  aerospace/
    default.nix           Home Manager file declaration
    aerospace.toml
  sketchybar/
    default.nix           Packages, helper builds, and config generation
    config/               Lua config, C helper sources, and fonts
darwin/
  default.nix             nix-darwin entry point
  defaults.nix            macOS settings (system.defaults)
  homebrew.nix            Packages that remain in Homebrew
helpers/
  nix-helpers.nix         ns and rebuild command definitions
tests/
  app-configs.py          Isolated JSON/TOML and integration checks
  sketchybar.lua          Isolated config test with a fake SketchyBar API
```

## App config files

- Oh My Posh uses `home/oh-my-posh/probua.minimal.omp.json` directly from the Nix
  store. This is an unchanged copy of `~/probua.minimal.omp.json`. It replaces the
  equivalent settings that were inline in the Zsh module.
- AeroSpace uses `home/aerospace/aerospace.toml`, also linked as `~/.aerospace.toml`.
  Home Manager's launchd agent passes the store config explicitly, avoiding a
  fallback to the bundled defaults at login. Key bindings, gaps, and SketchyBar
  workspace events remain in the TOML file.
- Borders uses `services.jankyborders` in `home/aerospace/default.nix`, preserving
  the purple active border, dark inactive border, and 5px width.
- SketchyBar uses the current Lua config under `home/sketchybar/config/`. See its
  [README](home/sketchybar/config/README.md) for helper, font, and permission details.

Home Manager's launchd agents start and supervise AeroSpace, SketchyBar, and
Borders independently in the GUI session. Each waits for the Nix store to mount.
AeroSpace's native `start-at-login` and its app-starting hooks are disabled to
avoid duplicate instances. Logs are in `/tmp/aerospace{,.err}.log`,
`~/Library/Logs/sketchybar/`, and `~/Library/Logs/borders/`.

Edit the copies in this flake for future changes. Builds no longer read the
original theme or AeroSpace file from the home directory.

## Build and check without activation

Run from the flake root:

```sh
nix flake check --all-systems --no-write-lock-file
nix build .#homeConfigurations.maksym.activationPackage --no-link --no-write-lock-file
nix build '.#darwinConfigurations.FunBook.system' --no-link --no-write-lock-file
```

The tests parse the declarative JSON/TOML sources, check the generated login
agents and border settings, and load SketchyBar with a fake API. They do not
start apps, run live commands, or change permissions.

## Update and activate

The build commands above do not activate configs, remove Homebrew packages, or
reload running services.

To update all flake inputs and apply the complete configuration, run:

```sh
nix flake update && rebuild
```

`rebuild` activates nix-darwin. Home Manager is embedded in the nix-darwin
configuration, so the same system generation activates the user configuration.
Home Manager also updates `rebuild`, `ns`, and `claude-code`. The standalone
`homeConfigurations` output remains available for build checks, but `rebuild`
does not activate it separately. On activation, Homebrew auto-updates, upgrades
declared packages, and uninstalls every formula, cask, and tap not declared in
`darwin/homebrew.nix` (app data in `~/Library` is kept).

Home Manager renames existing files that are in the way to `*.hm-backup`.

### One-time handoff to launchd

When applying the login-agent change for the first time, run `rebuild` without
updating inputs. Then hand over the currently running processes:

```sh
# Reload first to unregister AeroSpace's old native login item.
aerospace reload-config --no-gui && {
  pkill -x AeroSpace
  pkill -x sketchybar
  pkill -x borders
}
```

The new launchd agents restart all three. Windows and terminal sessions stay
open. Check `launchctl list | grep org.nix-community.home` for their PIDs.
If macOS asks, allow the new background items in System Settings.
