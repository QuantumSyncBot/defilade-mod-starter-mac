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
for size in 16 32 64 128 256 512 1024; do
  sips -s format png -z "$size" "$size" AppIcon.png --out "$icons/$size.png" >/dev/null
done
# An ICNS file is a sequence of typed PNG renditions, each with a big-endian size.
# Build it directly so packaging also works on headless macOS build machines.
/usr/bin/perl - "$icons" "$app/Contents/Resources/AppIcon.icns" <<'PERL'
use strict;
use warnings;
my ($dir, $out) = @ARGV;
my @types = qw(icp4 icp5 icp6 ic07 ic08 ic09 ic10 ic11 ic12 ic13 ic14);
my @sizes = (16, 32, 64, 128, 256, 512, 1024, 32, 64, 256, 512);
my $payload = "";
for my $tag (@types) {
    my $size = shift @sizes;
    open my $png, "<:raw", "$dir/$size.png" or die $!;
    local $/;
    my $data = <$png>;
    $payload .= pack("a4N", $tag, length($data) + 8) . $data;
}
open my $icon, ">:raw", $out or die $!;
print {$icon} pack("a4N", "icns", length($payload) + 8), $payload;
close $icon or die $!;
PERL
codesign --force --sign - "$app"
codesign --verify --strict "$app"
(cd "$build_dir" && COPYFILE_DISABLE=1 /usr/bin/zip -q -X -r "Defilade-Mod-Starter-macOS.zip" "Defilade Mod Starter.app")
mv -f "$build_dir/Defilade-Mod-Starter-macOS.zip" "$project_dir/dist/"
(cd dist && shasum -a 256 Defilade-Mod-Starter-macOS.zip > SHA256SUMS.txt)
cat dist/SHA256SUMS.txt
