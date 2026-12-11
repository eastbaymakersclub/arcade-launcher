# Contributing a game

Start by playing Signal Sprint from a fresh checkout. Then copy
`launcher/examples/sprint/` to a folder such as `launcher/games/orbit/`.
Rename the scene and script and fix the script path in the scene. Godot
interprets `res://` relative to `launcher/`.

## Register the scene

Add an entry to the array in `launcher/library.json`. Use a unique ID, two
short title words, a brief genre label, a one-line invitation, two six-digit
hex colors and the scene's path.

```json
{
  "id": "orbit",
  "title": "Orbit Dash",
  "label": "TIMING CHALLENGE",
  "tag": "Catch the next orbit.",
  "color": "51eddd",
  "glow": "8150eb",
  "scene": "res://games/orbit/orbit.tscn",
  "return_hint": "Button 2 or Esc returns to the menu"
}
```

A new game gets a lightning bolt by default. To add animated art, implement a
sprite in `launcher/mascots.gd`, register its ID in `draw_art` and update the
sprite selection in `launcher/main.gd`. The drawing area is 84 × 64 pixels.
The renderer enlarges it fivefold and caches eight frames per character.

## Share the window

The launcher creates a new game scene for each play, sets `embedded` to
`true` and attaches it to the root window. It hides the menu and stops menu
input. Emit `return_requested` once to release the game and restore the menu.
Avoid changing scenes, quitting the process, or changing window geometry
while embedded. Release any resources or global settings you own on exit.

Use the same area for drawing and input. In the example, `_fit()` scales the
1080 × 838 design to the cabinet's top-left opening and updates it on resize.
On a desktop, check smaller windows too. Wait for the start button to be
released before accepting the first input inside a new game.

## Test a change

Run these from the repository root. Substitute the path to the Godot
executable if needed.

```sh
godot --headless --path launcher --script "$PWD/tests/menu.gd"
ruby tests/web_return.rb
```

The first test checks the available scenes, launches the sample twice, and
checks navigation and return behavior. It also starts a race if Derpy Derby
has been imported. The optional Ruby test needs WEBrick and loopback access.
It uses a temporary site and a simulated browser process.

For a visual change, include a screenshot and note which inputs you tested.
Keep personal configuration, engine binaries, browser profiles and external
game assets out of commits.
