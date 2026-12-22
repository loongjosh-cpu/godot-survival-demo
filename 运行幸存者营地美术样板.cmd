@echo off
chcp 65001 >nul
setlocal
set "APPDATA=%~dp0tools\runtime\appdata"
echo 正在启动【幸存者营地 · 美术与空间样板】...
echo 操作提示：WASD移动 / Shift潜行 / Ctrl奔跑 / 靠近药商按 E 打开对话头像预览 / H 隐藏HUD / Tab 全景俯视
"%~dp0tools\godot\4.7.2\Godot_v4.7.2-stable_win64.exe" --path "%~dp0art-tests" res://expedition/camp_art_demo.tscn --log-file "%~dp0art-tests\evidence\camp-art-runtime.log"
