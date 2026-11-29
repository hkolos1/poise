#!/bin/zsh
# Builds Poise.app (Release) with Xcode, signs it and installs it into /Applications.
#   ./scripts/install.sh                 signs as configured in Config/Signing.xcconfig + Config/Local.xcconfig
#   SIGN_ID=- ./scripts/install.sh       ad-hoc signature (notifications will not work)
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
sign_id="${SIGN_ID:-}"   # empty = use Config/*.xcconfig

xcodebuild -project Poise.xcodeproj -scheme Poise -configuration Release \
  -derivedDataPath build/dd ${sign_id:+CODE_SIGN_IDENTITY="$sign_id"} -quiet build
app="$root/build/dd/Build/Products/Release/Poise.app"
codesign --verify --strict "$app"

pkill -x Poise 2>/dev/null && while pgrep -x Poise >/dev/null; do sleep 0.2; done || true
rm -rf /Applications/Poise.app
cp -R "$app" /Applications/Poise.app
open /Applications/Poise.app 2>/dev/null || { sleep 1; open /Applications/Poise.app; }  # LaunchServices can reject the first open right after replacing the bundle
echo "Installed /Applications/Poise.app"
codesign -dv /Applications/Poise.app 2>&1 | grep -E "^(TeamIdentifier|Signature)="
