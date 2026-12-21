#!/bin/sh
# Godot 4.8 från Steam, körd mot projektet
exec "/c/Program Files (x86)/Steam/steamapps/common/Godot Engine/godot.windows.opt.tools.64.exe" --path "$(cd "$(dirname "$0")/.." && pwd -W)" "$@"
