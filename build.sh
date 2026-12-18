#!/bin/sh
# checks the Lua and packs HideCombatText.pak. run from Git Bash in this folder
set -e
cd "$(dirname "$0")"
DIVINE=${DIVINE:-/c/Users/rboon/Tools/Divine/Divine.exe}
HERE=$(pwd -W)

mkdir -p .luacheck
for f in mod/Mods/*/ScriptExtender/Lua/*.lua; do
    sed 's#//#/#g' "$f" > .luacheck/check.lua
    luac -p .luacheck/check.lua || { echo "lua syntax error in $f"; exit 1; }
done
rm -rf .luacheck
python -I ../tools/lua-globals.py mod/Mods/HideCombatText_b6ff59ad-edb6-4c62-b833-d44443dd91a9/ScriptExtender/Lua
python -I -c "import json,sys; json.load(open(sys.argv[1]))" mod/Mods/HideCombatText_b6ff59ad-edb6-4c62-b833-d44443dd91a9/MCM_blueprint.json

"$DIVINE" -g bg3 -a create-package -s "$HERE/mod" -d "$HERE/HideCombatText.pak" -c lz4 >/dev/null
ls -l HideCombatText.pak
