#!/usr/bin/env bash
# Öffnet ein neues Terminal im Home-Verzeichnis und startet darin Claude Code.
cd "$HOME"
exec gnome-terminal --title="Claude Code" -- bash -lc '"$HOME/.local/bin/claude"; exec bash'
