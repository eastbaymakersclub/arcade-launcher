# East Bay Arcade

A Godot launcher for the East Bay Makers Club arcade cabinet. Pick a game with
the stick and press the first button to play. When the cabinet is idle, the
menu cycles through animated pixel art for the installed games.

![The East Bay Arcade menu with Derpy Derby and Signal Sprint](docs/lineup.png)

## Play in a minute

1. Clone this project and open **launcher/project.godot** in Godot 4.7.2.
2. Press **F5**. Choose **Signal Sprint** with Enter, Space or gamepad A.
3. Press again to start. Tap as the moving marker crosses the target.
   Beat your streak before you lose three lives. Press Escape or B to return.

If Godot is on your path, `godot --path launcher` starts the same project.
The [bundled game](docs/sprint.png) runs offline. No cabinet hardware, browser or second
repository is required.

## Add Derpy Derby

[Derpy Derby](https://github.com/johnboiles/derpy-derby) is a separate Godot
project. From the root of this repository, run these commands in a POSIX shell.

```sh
git clone https://github.com/johnboiles/derpy-derby.git ../derpy-derby
./tools/import-derby.sh ../derpy-derby
godot --path launcher
```

The importer copies the scripts and scenes under `launcher/games/derby/` and
rewrites resource paths so both games can share a window. That directory is
ignored by Git. Edit the game in its own checkout and run the importer again
to refresh your local copy. Hold both arcade buttons or Escape for two
seconds to leave a race.

## Build a game for the menu

[Signal Sprint](launcher/examples/sprint/sprint.gd) is the smallest working
example. Copy its folder, update the paths in the new scene and give your
game a unique ID in [library.json](launcher/library.json). Your scene needs
an `embedded` flag and a `return_requested` signal.

```gdscript
extends Node2D
signal return_requested
var embedded := false

func _unhandled_input(event):
    if event.is_action_pressed("ui_cancel"):
        if embedded:
            return_requested.emit()
        else:
            get_tree().quit()
```

[The contributor guide](CONTRIBUTING.md) explains game metadata, artwork,
window sizing and tests. The menu hides missing optional games and handles
one game, a short row, or a scrolling library of more than five.

## Run a cabinet

The club's portrait screen has a physical mask. Its visible area measures
2160 × 1675 pixels from the upper-left corner. The menu and embedded games
share one fullscreen window, keeping their origin and size stable.

- Select with the joystick, D-pad, arrow keys or WASD. Launch with button 1,
  A, Enter or Space. The footer shows how to return from each game.
- On macOS, run `./macos/launch.sh` for fullscreen. The optional login
  item, USB mapping and browser game support are in the
  [cabinet setup guide](docs/cabinet.md).
- Drop trusted macOS app bundles into `~/Arcade/Games`. The menu rescans
  every ten seconds. Press **R** to refresh immediately.

## License

The original launcher code, artwork and included sample are available under
the [MIT License](LICENSE). External games and Godot retain their own licenses.
