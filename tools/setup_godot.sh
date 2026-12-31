#!/usr/bin/env bash
# Downloads the pinned Godot build for Linux into .godot-bin/ (git-ignored).
set -euo pipefail
cd "$(dirname "$0")/.."
VERSION="4.8-stable"
DIR=".godot-bin"
if [ -x "$DIR/godot" ] && [ "$(cat "$DIR/version" 2>/dev/null)" = "$VERSION" ]; then echo "Godot $VERSION already installed"; exit 0; fi
mkdir -p "$DIR"; touch "$DIR/.gdignore"
curl -fsSL -o "$DIR/godot.zip" "https://github.com/godotengine/godot/releases/download/$VERSION/Godot_v${VERSION}_linux.x86_64.zip"
unzip -qo "$DIR/godot.zip" -d "$DIR"
mv "$DIR/Godot_v${VERSION}_linux.x86_64" "$DIR/godot"
chmod +x "$DIR/godot"; rm "$DIR/godot.zip"; echo "$VERSION" > "$DIR/version"
"$DIR/godot" --version
