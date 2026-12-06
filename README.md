# After Class

A student has six classrooms left before the last bell. Walk the illustrated isometric corridor, pick a subject, jump the gaps in its side-scrolling classroom, then dodge the teacher’s attacks and throw paper planes to earn a class stamp. All six rooms are open from the start. Revisit them in any order.

## Play

**[Play After Class in your browser](https://slawak.github.io/school-game/)**. The browser build needs WebGL 2 and WebAssembly. It runs the same Godot project as the desktop downloads.

- **[Desktop and Web downloads](https://github.com/slawak/school-game/releases)** — Linux/Steam Deck, Windows, macOS, and a self-contained browser export.
- **[Editable source](https://slawak.github.io/school-game/after-class-source.zip)** — includes the Godot project, original artwork, tests, and build scripts.

Stamps and preferences are stored locally on the device or in the browser. Private browsing and clearing site data can remove progress. There are no accounts or server-side game logic.

The project includes original 1920×1080 pixel-art backgrounds, character sheets with 128×160 frames, and 44.1 kHz stereo chiptunes. The corridor and each classroom have their own music, with ten cues for gameplay and menus. The MIT license covers the game's code, art, and audio. The distribution includes Godot's license and third-party notices.

## Controls

| Intent | Keyboard | Standard controller / Steam Deck | Touchscreen |
| --- | --- | --- | --- |
| Walk the corridor | Arrows or WASD | Left stick or D-pad | Direction buttons |
| Enter the nearby door | Enter or Space | West or south face button (Xbox X or A) | Enter |
| Move in class | Left/right arrows or A/D | Left stick or D-pad | Hold left/right |
| Jump | Space, hold for height | South face button (A) | Hold Jump |
| Throw a paper plane | X or J | West face button (X) | Throw |
| Pause | Escape or P | Start/Menu | Pause |
| Choose a Pause option | Up/Down, then Space | D-pad or left stick, then A | Tap the option |
| Toggle fullscreen | F | Pause → Fullscreen on desktop | Pause → Fullscreen |
| Toggle music and sound | M | North face button (Y) | Pause → Sound |

Sound is on by default and remembers your preference. In a browser, click, tap, or press a keyboard key once to start playback if you're playing on a controller. You can mute it under **Pause → Sound**.

Desktop fullscreen is borderless. The native Pause menu also has **Quit game**. In a browser, use a click, tap, or **F** to enter fullscreen because browsers don't accept a controller button as the required gesture.
The Pause menu shows the game version beneath **RECESS**.

Touch controls appear after the first tap, then stay available if you switch to keyboard or controller. In Pause, **Auto** means the game is waiting for the first tap, **On** means it has detected touch input, and **Off** disables the controls. Your preference is saved, and each new session waits for its own first tap before showing the overlay.

For a quick two-thumb test, hold Right with one thumb, press Jump with the other, then release Jump while holding Right. The student should keep running. Landscape gives the widest view of a classroom. Press a button on your gamepad while the game is focused so the browser can discover it.

## The player's loop

1. **Corridor.** Move beside a named door and enter. The view switches from an isometric walk to a side-scrolling platformer.
2. **Classroom.** Short and long jumps clear different distances. Cross gaps and reach a checkpoint before challenging the teacher.
3. **Teacher.** Read the attack pattern, dodge, face the teacher and throw paper planes. Math uses equations, Music uses notes and beats, and Literature uses books and falling pages. In NaWi (science), watch out for bones. In Französisch (French), dodge miniature Eiffel Towers. In Deutsch (German), look out for flying letters.
4. **Report card.** Winning records that subject's stamp and returns you to the corridor. Six different stamps finish the school day with a brief notice that doesn't interrupt play.

## Run or modify the source

### Requirements

Run the commands from the project root in a terminal. On Steam Deck, use **Konsole in Desktop Mode**. All `make` commands require **GNU Make 4.3 or later**.

| Command | What else you need |
| --- | --- |
| `make run`, `make editor` | The **Godot 4.7 editor**. No export templates needed. |
| `make run-desktop` | `unzip`. If the local release ZIP needs building, also install the **Godot 4.7 editor**, its matching template for your OS, and **Python 3**. |
| `make steam-add`, `make steam-remove` | **Steam** and **Python 3**. Adding also needs the Godot editor and matching local export template if the ZIP needs building. On Windows, use an **MSYS2** shell with native Windows Python and Godot on PATH. |
| `make desktop` | The **Godot 4.7 editor**, matching **Linux x86-64, Windows x86-64, and macOS export templates**, and **Python 3**. CI uses Godot 4.7.2. |
| `make web` | The **Godot 4.7 editor** and **Web export templates that match its exact version**. Verified with Godot 4.7.2. |
| `make serve-web` | The Web build requirements, **Python 3** for the local server, and a **WebGL 2** browser to play. |
| `make site`, `make serve-site` | The Web build requirements and **Python 3**. |
| `make test`, `make test-matrix` | **Godot 4.7**. No export templates needed. |

On Steam Deck, you can install Godot from **Discover**. The Makefile finds `godot4`, `godot`, or the Godot Flatpak (`org.godotengine.Godot`). To use a different Godot executable, pass `GODOT=/path/to/godot`.

### Run the native game

```sh
make help         # List all commands
make run          # Play the project with the Godot editor binary
make run-desktop  # Play the packaged release for your OS
make editor       # Open the Godot project for editing
```

Without Make, import `game/project.godot` in Godot 4.7 and click **Run Project** or press **F5**.

To set startup options for a native run, pass them after `--` when launching the executable, or through `ARGS` with Make:

```sh
make run-desktop ARGS="--fullscreen --no-sound"
./after-class-linux-x86_64 -- --fullscreen --no-sound
```

Choose `--fullscreen` or `--windowed`, `--sound` or `--no-sound`, and `--touch-controls` or `--no-touch-controls`. `--touch-controls` shows the overlay immediately. These overrides apply to the current session without changing saved preferences. If you give both values for an option, the last one wins.

`make run-desktop` uses the ZIP in `build/release/`. If it is missing or out of date, Make exports only the package for your OS. It extracts the ZIP to a temporary directory, runs the bundled executable, then cleans up when the game exits.

### Add to Steam on Deck or Windows

Sign in to Steam once, then quit it completely using **Steam → Exit**. On the Deck, run the commands from **Konsole in Desktop Mode**. On Windows, use **MSYS2** and add `PYTHON=python` to the commands if your native Windows Python is named `python` rather than `python3`.

```sh
make steam-add      # Add or update After Class in the Steam library
make steam-remove   # Remove only this checkout's shortcut
```

Reopen Steam or return to Gaming Mode on the Deck. **After Class** appears under non-Steam games and starts in borderless fullscreen with sound enabled, even if your saved sound preference is off. On the Deck it uses the native Linux build, so leave forced Proton compatibility off.

`make steam-add` builds only the package for the current OS if needed and extracts it to a fixed location under `build/steam/`. Rerun it after game changes to refresh that build without adding another shortcut. The shortcut points to an absolute path, so remove it before moving the checkout. Removing it leaves the extracted build and your saves in place.

If Steam is installed in a custom location, set `STEAM_ROOT` to the directory containing `userdata`. If there are multiple profiles, the command lists their numeric folder IDs. Run it again with `STEAM_USER_ID=<id>` to pick one. When the shortcuts file changes, its previous contents are saved alongside it as `shortcuts.vdf.after-class.bak`.

### Build the native downloads

Install matching desktop templates in **Editor → Manage Export Templates**, then run `make desktop` to write three release ZIPs under `build/release/`. You can also use **Project → Export → Export Project** with the **Linux**, **Windows Desktop**, or **macOS** preset and select a release export. The downloads include the Godot runtime. Extract the entire ZIP and run the executable or `.app`.

The Web templates alone cannot build the desktop packages. If Godot reports a missing template, install the desktop templates in the same editor that Make uses. On the Deck, the Flatpak and a native Godot install look in different template folders. A failed export leaves any previous release ZIP in place.

The macOS build supports Intel and Apple Silicon. It is ad-hoc signed but not notarized, so macOS may block it on first launch.

The Linux ZIP also includes `after-class.png` for Steam or desktop shortcuts.

### Rebuild the artwork and sound

Run `make assets` with Python 3, Pillow, DejaVu Sans Mono Bold, and FFmpeg with the `libvorbis` encoder. The artwork lives in `tools/draw_art.py`, `tools/draw_people.py`, and `tools/draw_icon.py`, and `tools/make_audio.py` contains the score and synthesizer. The build writes PNGs to `game/art/` and Oggs to `game/audio/`. The assets are already bundled, so these tools aren't needed to play, test, or export the game.

### Project structure

| To change | Start here |
| --- | --- |
| Scene transitions and term progress | `game/main.tscn` and `game/main.gd` |
| Corridor walking and doors | `game/hall/hall.gd` |
| Level layout, teacher tuning, sprites, and music | The classroom resources in `game/data/` |
| Jumping, attacks, and hit detection | `game/classroom/student.gd`, `teacher.gd`, `projectile.gd`, and `classroom.gd` |
| World rendering, music, and the interface | `game/art/`, `game/classroom/classroom_view.gd`, `game/audio/sound.gd`, and `game/ui/` |
| Controls and saves | Godot's Project Settings → Input Map, `game/input/`, and `game/data/preferences.gd` |

To add a classroom, duplicate a `.tres` in `game/data/` and add it to **Rooms** on the root node of `main.tscn`. Give it a unique **Stamp Key** (existing keys are save identifiers), position its door on the corridor background, then set the platform layout, checkpoint indices, background, teacher sheet, and score. Wider rooms can set their world width and move the teacher and student spawn in the same resource. The three attack names match the volley, falling shot, and ground shot in that order. Tune those attacks in the resource or add a new behavior in `teacher.gd` and a matching look in `art/projectile_art.gd`. Placement beyond the existing stage also means updating the corridor background or bounds. The root scene listens for classroom signals, so adding a room with the existing mechanics doesn't require changing `main.gd`.

### Build and serve the WebAssembly edition

On a fresh Godot install, run `make editor` and open **Editor → Manage Export Templates**. Install the Web templates for that editor version. For this single-threaded preset, Godot looks for `web_nothreads_release.zip` and `web_nothreads_debug.zip` in its template folder. Install them from the same editor you build with because the Steam Deck Flatpak uses a separate template folder from a native Godot install.

```sh
make web         # Export a self-contained build to build/godot/ (also make wasm)
make serve-web   # Build if needed, then serve at http://127.0.0.1:8000/
```

`make serve-web` starts the server only after the export succeeds. If Godot reports `No export template found at the expected path`, install the matching templates in the location it lists, then rerun the command. The default preview port is 8000 because Steam can already use 8080. Use `make serve-web PORT=8001` if 8000 is busy. Keep the entire export folder together when publishing it. Without Make, use **Project → Export → Web** in Godot and name the output `index.html`.

### Preview the published site

```sh
make site        # Stage the site, Godot export, and editable source in build/pages/
make serve-site  # Build and preview the staged site
```

## GitHub Pages and releases

The [publish workflow](.github/workflows/publish.yml) runs the headless Godot playthroughs for all 18 classroom and input combinations, an HTTP smoke test of the packaged site under `/school-game/`, and a Chromium test of Web audio. Pull requests run these checks without publishing. Pushes to `master` deploy the tested site. Set **Settings → Pages → Build and deployment → Source** to **GitHub Actions** once per repository.

To reproduce the web checks and archives locally, run `make test-matrix release-assets`. The site is staged in `build/pages/`, and the Web and source ZIPs are in `build/release/`. Add `desktop` to also build the three native ZIPs. To play the extracted Web ZIP, run `python3 -m http.server 8000 --bind 127.0.0.1` from its extracted folder and open `http://127.0.0.1:8000/`.

To publish a release, update `config/version` in `game/project.godot`, tag the tested commit on `master` with the matching `vMAJOR.MINOR.PATCH` version, and push the tag. The workflow builds all three desktop ZIPs, runs a headless playthrough from the Linux ZIP, and attaches the desktop, Web, and editable source ZIPs once the checks pass. The release does not depend on Pages being enabled.

```sh
git tag -a v0.1.1 -m "After Class v0.1.1"
git push origin v0.1.1
```

## Tests

- `make test` clears all six classrooms, rotating between keyboard, multitouch, and gamepad input.
- `make test-matrix` clears every classroom with each of the three input methods.
- `make test-pages` serves the staged site under `/school-game/` and checks the WebAssembly runtime, Godot game pack, and source download.
- `make test-web-audio` runs the staged game in headless Chromium and checks that hall music starts once after a click, keeps playing without restarting, and responds to pause and mute. In a Python virtual environment, install the test dependencies with `python -m pip install -r tests/requirements-web.txt` and the browser with `python -m playwright install --no-shell chromium`. Run Make with the same Python environment.
- `make test-steam` checks shortcut creation, updates, removal and package extraction with a temporary Steam profile.

The driver in `game/qa/playthrough.gd` uses normal input and observes the game without setting positions or health. It checks pause navigation, the touch overlay, media imports, jumping while moving, and at least two attacks per teacher before earning stamps. The headless tests isolate player saves. Use a phone or Steam Deck for physical controls, rendering, sound, and frame-pacing checks.
