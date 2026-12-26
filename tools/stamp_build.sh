#!/bin/sh
# Writes the build's number in scripts/net.gd (Net.BUILD), right before exporting: a fingerprint of the game's files,
# so it only changes when the game does (not for a README). Online, two players need the same one.
cd "$(dirname "$0")/.." || exit 1
id=$(git ls-files -s project.godot scripts scenes shaders assets | sha1sum | cut -c1-7)
sed -i "s/^const BUILD := .*/const BUILD := \"$id\"/" scripts/net.gd
echo "build $id"
