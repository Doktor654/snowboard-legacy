#!/bin/sh
# sh tools/commit.sh "meddelande"
cd "$(dirname "$0")/.." && git add -A && git commit -qm "$1

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>" && git push -q && git log --oneline -1
