#!/bin/sh
# This wrapper scopes the USB controller override to this process.
set -eu
root=$(CDPATH='' cd "$(dirname "$0")/.." && pwd)
engine=${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}
if [ ! -x "$engine" ]; then
  echo "Set GODOT to the path to your Godot 4 executable." >&2
  exit 1
fi
if [ "${ARCADE_DRAGONRISE:-0}" = 1 ]; then
  export SDL_JOYSTICK_MFI=0
  export SDL_GAMECONTROLLERCONFIG='0300457e790000000600000007010000,Arcade Cabinet,a:b0,b:b1,x:b2,y:b3,leftx:a0,lefty:a1,dpup:h0.1,dpright:h0.2,dpdown:h0.4,dpleft:h0.8,platform:Mac OS X,'
fi
export EAST_BAY_CABINET=1
exec "$engine" --path "$root/launcher" --fullscreen "$@"
