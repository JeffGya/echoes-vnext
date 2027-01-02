#!/bin/bash
# Starts the playtest version of balance step A in a window, without the Godot editor.
# Usage: bash playtest/play.sh <1|2|3> [new]
#   1 = new game, 2 = 5th Realm, 3 = 10th Realm. "new" starts that save again from the beginning.
# The game gets its own home folder, so it cannot open the real save.
GAME=7f6bbe6
GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
W="$(cd "$(dirname "$0")/.." && pwd)"
N="$1"
case "$N" in 1|2|3) ;; *) echo "Give a save number: 1, 2 or 3."; exit 1;; esac

# 1. The right version?
if ! git -C "$W" diff --quiet "$GAME" -- core data project.godot '*.gd' '*.tscn'; then
  echo "STOP: the game files here are not version $GAME. Nothing was started."; exit 1
fi
V="$("$GODOT" --version 2>/dev/null | tail -1)"
case "$V" in 4.6*) ;; *) echo "STOP: Godot 4.6 was not found (found: '$V'). Nothing was started."; exit 1;; esac

# 2. The test save, in its own folder.
if [ "$(uname)" = Darwin ]; then DATA="Library/Application Support/Godot"; else DATA=".local/share/godot"; fi
REAL="$HOME/$DATA/app_userdata/echoes-vnext/saves/slot_01.json"
TEST_HOME="$HOME/echoes-playtest/step-a/save-$N"
SAVES="$TEST_HOME/$DATA/app_userdata/echoes-vnext/saves"
if [ "$2" = new ] && [ -d "$TEST_HOME" ]; then mv "$TEST_HOME" "$TEST_HOME-old-$(date +%Y%m%d-%H%M%S)"; fi
if [ ! -d "$SAVES" ]; then
  mkdir -p "$SAVES" || exit 1
  if [ "$N" != 1 ]; then cp "$W/playtest/saves/save-$N.json" "$SAVES/slot_01.json" || exit 1; fi
fi
stamp() { [ -f "$REAL" ] && cksum < "$REAL" || echo none; }
BEFORE="$(stamp)"

# 3. First start only: Godot prepares the pictures and fonts. This takes a few minutes.
if [ ! -f "$W/.godot/playtest-ready" ]; then
  echo "First start: Godot prepares the files. Please wait."
  HOME="$TEST_HOME" "$GODOT" --headless --path "$W" --import > "$W/playtest/import.log" 2>&1 && touch "$W/.godot/playtest-ready" \
    || { echo "STOP: the preparation failed. See $W/playtest/import.log"; exit 1; }
fi

echo "Version:  balance step A, $GAME"
echo "Folder:   $W"
echo "Save:     $N, in $TEST_HOME"
HOME="$TEST_HOME" "$GODOT" --path "$W" --windowed > "$TEST_HOME/game.log" 2>&1

[ "$BEFORE" = "$(stamp)" ] && echo "Game closed. Your real save did not change." || echo "WARNING: your real save changed while the game ran."
