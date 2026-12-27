#!/bin/sh
# Bygger build/SnowboardLegacy.exe
cd "$(dirname "$0")/.." || exit 1
mkdir -p build/music build/boombox && touch build/.gdignore && cp music/README.txt build/music/ && cp boombox/README.txt build/boombox/ && cp CREDITS.md build/
sh tools/godot.sh --headless --export-release Windows build/SnowboardLegacy.exe 2>&1 | grep -E "ERROR|WARNING|at:|DONE" ; ls -la build
