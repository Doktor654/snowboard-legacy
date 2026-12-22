#!/bin/sh
# sh tools/shot.sh scenario ...   Importerar, stannar vid kodfel, kör sedan bildscenarier (två åt gången)
cd "$(dirname "$0")/.." || exit 1
err=$(timeout 100 sh tools/godot.sh --headless --import 2>&1 | grep -E -A1 'SCRIPT ERROR|Parse Error|SHADER ERROR|^ERROR.*res://' | head -30)
if [ -n "$err" ]; then echo "KODFEL:"; echo "$err"; exit 1; fi
printf '%s\n' "$@" | xargs -P 2 -I{} sh -c 'timeout 80 sh tools/godot.sh --audio-driver Dummy --fixed-fps 60 res://tests/shot.tscn -- --shot {} 2>&1 | grep -E -A2 "ERROR|WARNING|^  " | grep -vE "leaked|RID alloc|Unreferenced|string_name" | awk "!s[\$0]++" | head -60'
