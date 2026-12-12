#!/bin/bash
xvfb-run -a -s "-screen 0 1280x720x24" timeout 900 /home/user/tools/Godot_v4.8-stable_linux.x86_64 --path /home/claude/puerto-cobre --rendering-driver opengl3 --resolution 1152x648 res://_perf/tri.tscn -- --variant=$1 2>&1 | grep -E "^VIS|SCRIPT ERROR|at: " 
