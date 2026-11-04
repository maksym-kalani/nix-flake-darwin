"""Check Home Manager app configs and login agents without starting apps."""

import json
from pathlib import Path
import plistlib
import shlex
import sys
import tomllib


theme_path, aerospace_path, agents_path, borders_path = map(Path, sys.argv[1:])
theme = json.loads(theme_path.read_text(encoding="utf-8"))
with aerospace_path.open("rb") as source:
    aerospace = tomllib.load(source)

assert theme["version"] == 4
assert theme["transient_prompt"]["template"] == "❯ "
assert theme["transient_prompt"]["foreground"] == "#e4bad9"
assert [block["type"] for block in theme["blocks"]] == ["prompt", "rprompt", "prompt"]
assert [segment["type"] for segment in theme["blocks"][0]["segments"]] == [
    "session", "path", "git"
]
assert theme["blocks"][0]["segments"][2]["options"]["fetch_status"] is True
assert theme["blocks"][1]["segments"][0]["options"]["threshold"] == 500
assert theme["blocks"][2]["segments"][0]["type"] == "status"

assert aerospace["config-version"] == 2
assert aerospace["persistent-workspaces"] == [str(number) for number in range(1, 10)]
assert aerospace["start-at-login"] is False
assert aerospace["exec"]["inherit-env-vars"] is True
assert aerospace["exec"]["env-vars"]["PATH"].startswith("${HOME}/.nix-profile/bin:")
assert aerospace["after-startup-command"] == []

for name in ("aerospace", "sketchybar", "jankyborders"):
    with (agents_path / f"org.nix-community.home.{name}.plist").open("rb") as source:
        agent = plistlib.load(source)
    assert agent["RunAtLoad"] is True
    assert agent["KeepAlive"] is True
    assert agent["ProgramArguments"][:2] == ["/bin/sh", "-c"]
    command = shlex.split(agent["ProgramArguments"][2])
    assert command[:4] == ["/bin/wait4path", "/nix/store", "&&", "exec"]
    assert command[4].startswith("/nix/store/")
    if name == "aerospace":
        assert command[4].endswith("/AeroSpace.app/Contents/MacOS/AeroSpace")
        assert command[5:] == ["--config-path", str(aerospace_path)]
    else:
        assert len(command) == 5
        assert command[4].endswith("/bin/" + ("borders" if name == "jankyborders" else name))

borders = borders_path.read_text(encoding="utf-8")
for setting in (
    "style=round", "order=above", "hidpi=on", "width=5",
    "active_color=0xff800080", "inactive_color=0xff282c34",
    "background_color=0xff21252b",
):
    assert setting in borders
workspace_hook = aerospace["exec-on-workspace-change"]
assert workspace_hook[:2] == ["/bin/bash", "-c"]
assert workspace_hook[2] == (
    "sketchybar --trigger aerospace_workspace_change "
    "FOCUSED_WORKSPACE=$AEROSPACE_FOCUSED_WORKSPACE "
    "PREV_WORKSPACE=$AEROSPACE_PREV_WORKSPACE"
)

assert "workspace-to-monitor-force-assignment" not in aerospace
assert aerospace["gaps"]["outer"]["top"] == 55
bindings = aerospace["mode"]["main"]["binding"]
for number in range(1, 10):
    assert bindings[f"alt-{number}"] == f"workspace {number}"
    assert bindings[f"alt-shift-{number}"] == f"move-node-to-workspace {number}"
assert bindings["alt-backtick"] == "reload-config"
assert bindings["alt-q"] == "close"
assert bindings["alt-d"] == "exec-and-forget open -a Discord"
assert bindings["alt-l"] == "exec-and-forget open -a Telegram"
assert "alt-space" not in bindings

print("App config test passed (theme, AeroSpace bindings, login agents, borders; no live commands)")
