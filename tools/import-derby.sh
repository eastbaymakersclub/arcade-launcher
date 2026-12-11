#!/bin/sh
# Assemble a local copy to keep both repositories independently runnable.
set -eu
root=$(CDPATH='' cd "$(dirname "$0")/.." && pwd)
source_dir=${1:-"$root/../derpy-derby"}
dest="$root/launcher/games/derby"
for name in project.godot cabinet.tscn cabinet.gd arena.tscn arena.gd; do
  if [ ! -f "$source_dir/$name" ]; then
    echo "Missing $source_dir/$name. Supply a Derpy Derby checkout." >&2
    exit 1
  fi
done
if [ -e "$dest" ] && [ ! -f "$dest/.imported-by-arcade" ]; then
  echo "Refusing to overwrite a directory I did not create: $dest" >&2
  exit 1
fi
mkdir -p "$root/launcher/games"
stage=$(mktemp -d "$root/launcher/games/.derby-XXXXXXXX")
for file in "$source_dir"/*.gd "$source_dir"/*.tscn; do
  sed 's|res://|res://games/derby/|g' "$file" > "$stage/$(basename "$file")"
done
touch "$stage/.imported-by-arcade"
if [ -e "$dest" ]; then
  # Keep the previous generated copy until the replacement is in place.
  old=$(mktemp -d "$root/launcher/games/.derby-XXXXXXXX")
  mv "$dest" "$old/previous"
  if ! mv "$stage" "$dest"; then mv "$old/previous" "$dest"; exit 1; fi
  rm -r "$old/previous"
  rmdir "$old"
else
  mv "$stage" "$dest"
fi
echo "Derpy Derby is ready. Restart the launcher to pick up changed scripts."
