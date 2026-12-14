#!/usr/bin/env bash

if pgrep -x "brave" >/dev/null || pgrep -f "brave-browser" >/dev/null; then
    wmctrl -x -R "brave-browser.Brave-browser" || wmctrl -a "Brave"
else
    exec gtk-launch brave-browser   # nutzt ~/.local/share/applications/brave-browser.desktop (Vulkan/VA-API-Flags)
fi
