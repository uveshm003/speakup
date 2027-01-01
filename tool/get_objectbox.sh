#!/usr/bin/env bash
# Fetches the ObjectBox library the database tests load on this computer. The app itself gets its own from its plugin.
# Move the version together with the ObjectBox packages in pubspec.yaml.
set -euo pipefail
version=v6.0.0-rc

case "$(uname -s)-$(uname -m)" in
  Darwin-*) file=objectbox-macos-universal.zip lib=libobjectbox.dylib sum=46f669657923056b03a08da00f3ea834d52711209929f2f3e1333ee97c4b4113 ;;
  Linux-x86_64) file=objectbox-linux-x64.tar.gz lib=libobjectbox.so sum=31182a4a944b5b147cf952565e104642c28b16a27f98ccd78d9dae0d37d19902 ;;
  *) echo "No ObjectBox library is pinned for $(uname -s) $(uname -m); the database tests are skipped." && exit 0 ;;
esac

project="$(cd "$(dirname "$0")/.." && pwd)"
work="$(mktemp -d)"
curl -fsSL --retry 3 -o "$work/$file" "https://github.com/objectbox/objectbox-c/releases/download/$version/$file"
echo "$sum  $work/$file" | shasum -a 256 -c - >/dev/null
mkdir "$work/out"
case "$file" in
  *.zip) unzip -q "$work/$file" -d "$work/out" ;;
  *) tar -xzf "$work/$file" -C "$work/out" ;;
esac
cp "$work/out/lib/$lib" "$project/lib/$lib"
echo "Put $lib in lib/. Git ignores it."
