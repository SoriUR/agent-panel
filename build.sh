#!/bin/zsh
# Usage: ./build.sh            -> build into ./build/LidAwake.app
#        ./build.sh install    -> build, replace ~/Applications/LidAwake.app, relaunch
set -euo pipefail
cd "$(dirname "$0")"

APP="build/LidAwake.app"
rm -rf build
mkdir -p "$APP/Contents/MacOS"
cp Info.plist "$APP/Contents/Info.plist"
mkdir -p "$APP/Contents/Resources"
cp agent-hook.sh "$APP/Contents/Resources/agent-hook.sh"
swiftc -O -o "$APP/Contents/MacOS/LidAwake" main.swift -framework AppKit -framework ServiceManagement
codesign --force --sign - "$APP"
echo "built $APP"

if [[ "${1:-}" == "install" ]]; then
    TARGET="$HOME/Applications/LidAwake.app"
    pkill -x LidAwake || true
    mkdir -p "$HOME/Applications"
    rm -rf "$TARGET"
    cp -R "$APP" "$TARGET"
    open "$TARGET"
    echo "installed and launched $TARGET"
fi
