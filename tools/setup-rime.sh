#!/bin/sh
# Run from the repository root after Emacs installs Rimel and liberime.
set -eu

src=$HOME/Library/Rime
for file in flypy_sys.txt flypy_user.txt build/flypy.table.bin build/flypy.reverse.bin; do
    test -r "$src/$file" || { echo "Missing Flypy dictionary: $src/$file" >&2; exit 1; }
done
pkg=$(emacs -Q --batch --eval '(progn (package-initialize) (princ (file-name-directory (locate-library "liberime"))))')
major=$(emacs -Q --batch --eval '(princ emacs-major-version)')
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
curl -fLsS https://github.com/rime/librime/releases/download/1.18.0/rime-1.18.0-macOS-universal.tar.bz2 -o "$tmp/rime.tar.bz2"
echo "e82c4986b4efae96887d25097cbf712b6f47ab1cb27a36d4222dff9ff597568e  $tmp/rime.tar.bz2" | shasum -a 256 -c -
tar -xjf "$tmp/rime.tar.bz2" -C "$tmp"
clang -bundle -undefined dynamic_lookup -I"$tmp/dist/include" -I"$pkg/emacs-module/$major" \
    "$pkg"/src/*.c "$tmp/dist/lib/librime.1.dylib" -Wl,-rpath,@loader_path -o "$tmp/liberime-core.dylib"

mkdir -p var/rime/build
cp -L "$tmp/dist/lib/librime.1.dylib" "$tmp/liberime-core.dylib" var/
cp misc/rime/*.yaml "$src/flypy_sys.txt" "$src/flypy_user.txt" var/rime/
cp "$src/build/flypy.table.bin" "$src/build/flypy.reverse.bin" var/rime/build/
