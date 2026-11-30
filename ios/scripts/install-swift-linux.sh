#!/usr/bin/env bash
# Install a project-local Swift toolchain for Linux verification.
#
# The hosted iOS build and test run on macOS with Xcode; this script only exists
# so the portable IsisCore package (domain + data) can be compiled and tested on
# a Linux host without a system-wide Swift install.
#
# Usage: ios/scripts/install-swift-linux.sh [version]
set -euo pipefail

version="${1:-6.4.3}"
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
root="$here/.toolchain"
archive="$root/swift-$version.tar.gz"
url="https://download.swift.org/swift-$version-release/ubuntu2404/swift-$version-RELEASE/swift-$version-RELEASE-ubuntu24.04.tar.gz"

mkdir -p "$root"
if [ ! -f "$archive" ]; then
  echo "Downloading $url"
  curl -fL --retry 10 --retry-all-errors --retry-delay 5 --connect-timeout 30 \
    -C - -o "$archive" "$url"
fi

if [ ! -d "$root/swift-$version-RELEASE-ubuntu24.04" ]; then
  tar xzf "$archive" -C "$root"
fi

ln -sfn "swift-$version-RELEASE-ubuntu24.04" "$root/current"

# Arch Linux ships newer SONAMEs than the upstream Ubuntu toolchain expects:
#   * libncursesw.so.6 instead of libncurses.so.6
#   * libxml2.so.16 instead of libxml2.so.2
# SwiftPM sanitises LD_LIBRARY_PATH for compiler jobs, so the shims must live on
# the toolchain's own DT_RUNPATH ($ORIGIN/../lib/swift/linux) rather than in a
# directory that only this script's environment knows about.
shim_dir="$root/current/usr/lib/swift/linux"
mkdir -p "$root/libshim"
resolve_shim() {
  local wanted="$1" candidate="$2"
  if [ ! -e "/usr/lib/$wanted" ] && [ -e "/usr/lib/$candidate" ]; then
    ln -sfn "/usr/lib/$candidate" "$shim_dir/$wanted"
    ln -sfn "/usr/lib/$candidate" "$root/libshim/$wanted"
  fi
}
resolve_shim libncurses.so.6 libncursesw.so.6
resolve_shim libxml2.so.2 libxml2.so.16

"$here/scripts/swift" --version
