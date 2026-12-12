#!/bin/bash
timeout 600 /home/user/tools/Godot_v4.8-stable_linux.x86_64 --headless --path /home/claude/puerto-cobre res://_perf/perf.tscn -- --variant=$1 2>&1 | grep -E "^RESULT|SCRIPT ERROR"
