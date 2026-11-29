@echo off
rem Opens the game in the Godot editor, for looking around and changing things.
start "" "%~dp0tools\godot\Godot_v4.7.2-stable_win64.exe" --path "%~dp0." --editor
