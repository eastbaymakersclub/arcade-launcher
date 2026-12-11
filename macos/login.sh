#!/bin/sh
# Opt-in login item for this checkout only. Never disables other login items.
set -eu
root=$(CDPATH='' cd "$(dirname "$0")/.." && pwd)
label=org.eastbaymakersclub.arcade-launcher
folder="$HOME/Library/LaunchAgents"
file="$folder/$label.plist"
domain="gui/$(id -u)"
case "${1:-}" in
  install)
    engine=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
    [ -x "$engine" ] || { echo "Godot not found: $engine" >&2; exit 1; }
    [ ! -e "$file" ] || { echo "Login item exists. Remove it before reinstalling." >&2; exit 1; }
    mkdir -p "$folder" "$HOME/Library/Logs"
    temp=$(mktemp "$folder/.arcade-XXXXXXXX")
    trap 'rm -f "$temp"' EXIT
    plutil -create xml1 "$temp"
    plutil -insert Label -string "$label" "$temp"
    plutil -insert RunAtLoad -bool true "$temp"
    plutil -insert LimitLoadToSessionType -string Aqua "$temp"
    plutil -insert ProgramArguments -json '[]' "$temp"
    plutil -insert ProgramArguments.0 -string /bin/sh "$temp"
    plutil -insert ProgramArguments.1 -string "$root/macos/launch.sh" "$temp"
    plutil -insert EnvironmentVariables -json '{}' "$temp"
    plutil -insert EnvironmentVariables.GODOT -string "$engine" "$temp"
    plutil -insert EnvironmentVariables.ARCADE_DRAGONRISE -string "${ARCADE_DRAGONRISE:-0}" "$temp"
    for key in ARCADE_WEB_ROOT ARCADE_GAMES_DIR; do
      value=$(printenv "$key" || true)
      [ -z "$value" ] || plutil -insert "EnvironmentVariables.$key" -string "$value" "$temp"
    done
    plutil -insert StandardOutPath -string "$HOME/Library/Logs/EastBayArcade.log" "$temp"
    plutil -insert StandardErrorPath -string "$HOME/Library/Logs/EastBayArcade.log" "$temp"
    plutil -lint "$temp"
    mv "$temp" "$file"
    if ! launchctl bootstrap "$domain" "$file"; then
      mv "$file" "$temp"
      echo "Could not register the login item." >&2
      exit 1
    fi
    ;;
  remove)
    [ -f "$file" ] || exit 0
    [ "$(plutil -extract Label raw "$file")" = "$label" ] || exit 1
    launchctl bootout "$domain/$label" 2>/dev/null || true
    rm "$file"
    ;;
  *) echo "Usage: $0 install|remove" >&2; exit 2 ;;
esac
