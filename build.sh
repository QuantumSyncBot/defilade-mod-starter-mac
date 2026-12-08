#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
project_dir="$PWD"
build_dir="$(mktemp -d "${TMPDIR:-/tmp}/defilade-build.XXXXXXXX")"
trap 'rm -rf "$build_dir"' EXIT
app="$build_dir/Defilade Mod Starter.app"
icons="$build_dir/AppIcon.iconset"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$icons" dist
xcrun swiftc -O -swift-version 5 -target arm64-apple-macos13.0 \
  -module-cache-path "$build_dir/swift-cache" -file-prefix-map "$project_dir=." \
  Installer.swift Setup.swift -o "$app/Contents/MacOS/ModStarter"
cp Info.plist "$app/Contents/"
cp boot.gd boot.tscn prepare.gd LICENSE "$app/Contents/Resources/"
for size in 16 32 128 256 512; do
  for scale in 1 2; do
    suffix=""
    if [[ "$scale" == 2 ]]; then suffix="@2x"; fi
    pixels=$((size * scale))
    sips -s format png -z "$pixels" "$pixels" AppIcon.png --out "$icons/icon_${size}x${size}${suffix}.png" >/dev/null
  done
done
iconutil -c icns "$icons" -o "$app/Contents/Resources/AppIcon.icns"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
(cd "$build_dir" && COPYFILE_DISABLE=1 /usr/bin/zip -q -X -r "Defilade-Mod-Starter-macOS.zip" "Defilade Mod Starter.app")
mv -f "$build_dir/Defilade-Mod-Starter-macOS.zip" "$project_dir/dist/"
(cd dist && shasum -a 256 Defilade-Mod-Starter-macOS.zip > SHA256SUMS.txt)
cat dist/SHA256SUMS.txt
