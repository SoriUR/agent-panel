#!/bin/zsh
# Usage: ./build.sh            -> build into ./build/AgentPanel.app
#        ./build.sh install    -> build, replace ~/Applications/AgentPanel.app (and the old LidAwake.app), relaunch
set -euo pipefail
cd "$(dirname "$0")"

APP="build/AgentPanel.app"
rm -rf build
mkdir -p "$APP/Contents/MacOS"
cp Info.plist "$APP/Contents/Info.plist"
mkdir -p "$APP/Contents/Resources"
cp agent-hook.sh "$APP/Contents/Resources/agent-hook.sh"
cp AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
swiftc -O -o "$APP/Contents/MacOS/AgentPanel" main.swift -framework AppKit -framework ServiceManagement
codesign --force --sign - "$APP"
echo "built $APP"

if [[ "${1:-}" == "install" ]]; then
    TARGET="$HOME/Applications/AgentPanel.app"
    pkill -x LidAwake || true      # the app's name before the rename
    pkill -x AgentPanel || true
    mkdir -p "$HOME/Applications"
    rm -rf "$HOME/Applications/LidAwake.app"
    rm -rf "$TARGET"
    cp -R "$APP" "$TARGET"
    open "$TARGET"
    echo "installed and launched $TARGET"
fi
