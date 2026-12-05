#!/bin/zsh
# Usage: run.sh <bench args...>   One Godot process, 30 s alarm (a run takes 2-5 s; a hang is killed, rerun it). Windowed GL Compatibility.
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
RES=${RES:-1280x720}
/usr/bin/perl -e 'alarm shift; exec @ARGV' 30 /opt/homebrew/bin/godot --rendering-driver opengl3 \
  --rendering-method gl_compatibility --resolution $RES --disable-vsync --path "$ROOT" \
  res://prototypes/thread_shader/bench.tscn -- "$@" 2>&1 | grep -E "BENCH|LOOKAHEAD|ERROR|WARNING|SCRIPT|DBG" | sed 's/^BENCH //'
