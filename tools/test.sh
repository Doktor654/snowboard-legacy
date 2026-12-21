#!/bin/sh
# sh tools/test.sh ride air grab ...   Importerar en gång och kör sviterna parallellt.
cd "$(dirname "$0")/.." || exit 1
timeout 100 sh tools/godot.sh --headless --import 2>&1 | grep -E 'SCRIPT ERROR|Parse Error|WARNING.*gd|res://.*\.gd:' | head -30
for s in "$@"; do
  ( timeout 110 sh tools/godot.sh --headless --fixed-fps 120 res://tests/run.tscn -- --test "$s" > "shots/test_$s.log" 2>&1; echo "exit $?" >> "shots/test_$s.log" ) &
done
wait
for s in "$@"; do
  echo "== $s"; grep -vE '^$|Godot Engine|leaked|Unreferenced|string_name|PagedAlloc|paged_alloc|completion|wait_to_finish|thread.cpp' "shots/test_$s.log" | head -"${LINES_MAX:-70}"
done
