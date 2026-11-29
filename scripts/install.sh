#!/bin/zsh
# Builds Poise.app (Release) with Xcode, signs it and installs it into /Applications.
#   ./scripts/install.sh                                 ad-hoc signature (no Apple account needed)
#   SIGN_ID="Apple Development" ./scripts/install.sh     keeps the Motion permission across reinstalls
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
sign_id="${SIGN_ID:--}"

xcodebuild -project Poise.xcodeproj -scheme Poise -configuration Release \
  -derivedDataPath build/dd CODE_SIGN_IDENTITY="$sign_id" -quiet build
app="$root/build/dd/Build/Products/Release/Poise.app"
codesign --verify --strict "$app"

pkill -x Poise 2>/dev/null && while pgrep -x Poise >/dev/null; do sleep 0.2; done || true
rm -rf /Applications/Poise.app
cp -R "$app" /Applications/Poise.app
open /Applications/Poise.app 2>/dev/null || { sleep 1; open /Applications/Poise.app; }  # LaunchServices can reject the first open right after replacing the bundle
echo "Installed /Applications/Poise.app (signed: $sign_id)"
