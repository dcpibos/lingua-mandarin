#!/bin/zsh
set -eu
cd "$(dirname "$0")"
export MACOSX_DEPLOYMENT_TARGET=15.0
app="$PWD/../Lingua.app"
temp=$(mktemp -d "${TMPDIR:-/tmp}/lingua.XXXXXXXX")
trap 'rm -rf "$temp"' EXIT
cache="${LINGUA_BUILD_CACHE:-$temp/modules}"
bundle="$temp/Lingua.app/Contents"
mkdir -p "$bundle/MacOS" "$bundle/Resources" "$cache"
cp Info.plist "$bundle/"
cp Lingua.icns "$bundle/Resources/"
cp -R Data "$bundle/Resources/"
swiftc -module-cache-path "$cache" -parse-as-library Core.swift History.swift Checks.swift Main.swift Pages.swift Session.swift -o "$bundle/MacOS/Lingua"
codesign --force --sign - "$temp/Lingua.app"
codesign --verify --strict "$temp/Lingua.app"
"$bundle/MacOS/Lingua" --self-test
if [[ -e "$app" ]]; then mv "$app" "$temp/previous.app"; fi
ditto "$temp/Lingua.app" "$app" || { [[ -d "$temp/previous.app" ]] && ditto "$temp/previous.app" "$app"; exit 1; }
codesign --verify --strict "$app"
