#!/bin/bash
set -euo pipefail

export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
cd "$(dirname "$0")"
./generateProject.sh
cd ..

derived_data="$HOME/Library/Developer/Xcode/DerivedData/XcodePilot-local"
install_path="/Applications/XcodePilot.app"

xcodebuild -project XcodePilot.xcodeproj -scheme XcodePilot -configuration Debug \
    -destination 'platform=macOS,arch=arm64' -derivedDataPath "$derived_data" \
    CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= CODE_SIGN_STYLE=Manual build

product="$derived_data/Build/Products/Debug/XcodePilot.app"
codesign --verify --deep --strict "$product"
if [[ -L "$install_path" || ( -e "$install_path" && ! -d "$install_path" ) ]]; then
    echo "Unexpected installation path: $install_path" >&2
    exit 1
fi
staging="$(mktemp -d /Applications/.XcodePilot-install.XXXXXX)"
trap 'rm -rf -- "$staging"' EXIT
ditto "$product" "$staging/new.app"
codesign --verify --deep --strict "$staging/new.app"

if [[ -d "$install_path" ]]; then
    mv "$install_path" "$staging/previous.app"
fi
if ! mv "$staging/new.app" "$install_path"; then
    if [[ -d "$staging/previous.app" ]] && ! mv "$staging/previous.app" "$install_path"; then
        trap - EXIT
        echo "Previous installation saved at $staging/previous.app" >&2
    fi
    exit 1
fi
echo "Installed $install_path"
cli_dir="$HOME/.local/bin"
mkdir -p "$cli_dir"
install -m 755 Scripts/xcodepilot "$cli_dir/xcodepilot"
