@echo off
setlocal
set "APPDATA=%~dp0tools\runtime\appdata"

"%~dp0tools\godot\4.7.2\Godot_v4.7.2-stable_win64.exe" --path "%~dp0art-tests" res://expedition/raid_test.tscn --log-file "%~dp0art-tests\raid-test-runtime.log"

