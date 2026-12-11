# macOS cabinet setup

Run the project in a normal window first. The scripts below use the checked-out
files directly. Keep the checkout in a stable location if enabling login startup.

## Launch and controls

```sh
./macos/launch.sh
```

The default executable is `/Applications/Godot.app/Contents/MacOS/Godot`.
Set `GODOT` to an absolute executable path for a different installation.
A standard gamepad uses its usual Godot mapping. For the club's DragonRise
USB stick, run `ARCADE_DRAGONRISE=1 ./macos/launch.sh`. This uses SDL's
USB driver and maps axes 0 and 1 to the left stick and switches 0 and 1
to A and B. The override only affects the launcher process and its children.

On macOS the launcher checks `~/Arcade/Games` for standalone apps.
Set `ARCADE_GAMES_DIR` to select another folder. Put a 420 × 320 PNG beside
an app using the same base name to give it a thumbnail. Apps run as the
signed-in user. Only install trusted apps and restrict who can write to
this folder. Quit the app to return. Embedded games can use the shared
window and implement a dedicated return gesture.

## Optional login startup

```sh
ARCADE_DRAGONRISE=1 ./macos/login.sh install
./macos/login.sh remove
```

Install registers and starts a LaunchAgent for the current user's graphical
session. Remove stops that job and removes its plist. The two commands are
alternatives. Installation captures `GODOT`, `ARCADE_DRAGONRISE`,
`ARCADE_WEB_ROOT` and `ARCADE_GAMES_DIR` from the environment. Remove and
reinstall to change these settings. Logs go to
`~/Library/Logs/EastBayArcade.log`. Existing login items and account settings
stay unchanged. Avoid running two launchers at the same time.

## Optional original web games

![The club cabinet with its separately installed browser games](cabinet.png)

The four browser games in the club cabinet are supplied separately. If you
already have the compatible game site, set `ARCADE_WEB_ROOT` to the absolute
directory containing its `index.html` and assets. The helper expects a site
that accepts the query values `snake`, `frog`, `bunny` and `owl` for `game`.
It uses Chrome in /Applications and /usr/bin/ruby with WEBrick on macOS 15.

The helper serves files on loopback and uses a separate Chrome profile in
`~/Library/Application Support/East Bay Arcade/BrowserProfile`. It injects
a return gesture into the served page in memory. Hold both buttons or Escape
for two seconds. The helper closes only its child browser process. The source
site is unchanged. Browser scores may differ from a preexisting profile.

## Display

The original cabinet rotates the panel 90 degrees in macOS. Its physical
resolution is 2160 × 3840. The visible opening starts at (0, 0) and ends
at pixel (2159, 1674). The menu scales down uniformly on smaller screens.
The remaining area stays black. If adapting the mask, update the panel
constants in the menu and each embedded game, plus the optional browser
bridge. Test from the physical screen since a remote desktop can substitute
a virtual display.
