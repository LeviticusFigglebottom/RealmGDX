@echo off
REM M2 playable: "One Evening at the Inn". Controls: F1 in game; playtest script: docs\M2_PLAYTEST.md.
REM Extra arguments pass through to Godot (for example --fixed-fps 60 for a capture run).
cd /d "%~dp0game"
start "" "C:\Users\<user>\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64.exe" --path . res://scenes/inn/inn_evening.tscn %*
