#!/bin/bash
set -euo pipefail

export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
cd "$(dirname "$0")"
./generateProject.sh
cd ..

derived_data="$HOME/Library/Developer/Xcode/DerivedData/XcodePilot-local"
install_path="$HOME/Applications/XcodePilot.app"

xcodebuild -project XcodePilot.xcodeproj -scheme XcodePilot -configuration Debug \
    -destination 'platform=macOS,arch=arm64' -derivedDataPath "$derived_data" \
    CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= CODE_SIGN_STYLE=Manual build

product="$derived_data/Build/Products/Debug/XcodePilot.app"
codesign --verify --deep --strict "$product"
if [[ -L "$install_path" || ( -e "$install_path" && ! -d "$install_path" ) ]]; then
    echo "Unexpected installation path: $install_path" >&2
    exit 1
fi
mkdir -p "$install_path"
/usr/bin/rsync -aE --delete "$product/" "$install_path/"
codesign --verify --deep --strict "$install_path"
echo "Installed $install_path"
