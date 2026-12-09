# After Class

Aliens in the attic have infected the school. Trace their signal through 15 rooms, cure classmates and recover the staff's abilities. The last encounter is with the aliens themselves.

**First Bell** introduces a fresh campaign in the corridor. You can move immediately. In the attic finale, the Alien Core has 24 HP. At 16 and 8 HP its weakness and resistance rotate to the next discipline. Watch the HUD, then use Up or Down to select a matching special. A resisted special still deals damage. Defeat plays a falling tone, followed by a rising cue when you regain control at the checkpoint. Winning the final encounter brings you back to the corridor for **Last Bell**.

To play locally, extract the Web ZIP into an empty folder and run `python3 -m http.server 8000 --bind 127.0.0.1` there. Open **http://127.0.0.1:8000/**. Python serves static files. The browser runs the game and saves progress. To serve an editable checkout, run `make serve-site` with Godot and its matching Web export templates installed.

## Published upstream game

The [upstream GitHub Pages site](https://slawak.github.io/school-game/) follows the published master branch. The game runs in a browser with WebGL 2 and WebAssembly.

- **[Desktop and Web downloads](https://github.com/slawak/school-game/releases)** — Linux/Steam Deck, Windows, macOS, and a self-contained browser export.
- **[Published upstream source](https://slawak.github.io/school-game/after-class-source.zip)** — the version deployed from master.

On Steam Deck, **After Class Playtests** lets you download and play a tagged release or a native PR build from one Gaming Mode tile. If you already use `make steam-add`, the official release in the launcher uses your current campaign. Follow the [Steam Deck migration and updater guide](docs/steam-deck-launcher.md).

Stamps and preferences are stored locally on the device or in the browser. Private browsing and clearing site data can remove progress. There are no accounts or server-side game logic.

The project includes original 1920×1080 pixel-art backgrounds, character sheets with 128×160 frames, and 44.1 kHz stereo chiptunes. The new spaces have their own scenery and characters. The score reuses the school’s existing looping themes, with twelve cues for gameplay and menus. The MIT license covers the game's code, art, and audio. The distribution includes Godot's license and third-party notices.

## Controls

| Intent | Keyboard | Standard controller / Steam Deck | Touchscreen |
| --- | --- | --- | --- |
| Walk the corridor | Arrows or WASD | Left stick or D-pad | Direction buttons |
| Enter the nearby door | Enter or Space | West or south face button (Xbox X or A) | Enter |
| Move in class | Left/right arrows or A/D | Left stick or D-pad | Hold left/right |
| Jump | Space, hold for height | South face button (A) | Hold Jump |
| Throw a pencil | X or J | West face button (X) | Throw |
| Hold crouch | C | East face button (B) | Hold Duck |
| Cycle unlocked special | Up/Down or W/S in class | D-pad up/down, or tilt the left stick deliberately up/down | Up/Down |
| Use special | V | Right shoulder (RB) | Special |
| Open the game menu | Escape or P | Xbox **View**, the left button with two rectangles | ▶ Menu, upper left |
| Progress and statistics | Tab | Xbox **Menu**, the right button with three lines | Stats, upper right |
| Choose a menu option | Arrow keys or WASD, then Space | D-pad or left stick in four directions, then A | Tap the option |
| Toggle fullscreen | F | Pause → Fullscreen on desktop | Pause → Fullscreen |
| Toggle music and sound | M | North face button (Y) | Pause → Sound |

Sound is on by default and remembers your preference. In a browser, click, tap, or press a keyboard key once to start playback if you're playing on a controller. You can mute it under **Pause → Sound**.

In a classroom, tilt the left stick at least 70% vertically to switch powers. The vertical component must be at least 1.4 times the horizontal component. Holding the stick switches once. Bring it within 35% of vertical center to rearm. The D-pad, keyboard and touchscreen switch powers with one press. In two-column menus, left and right move across columns. A shorter column selects its closest available row.

Desktop fullscreen is borderless. The native Pause menu also has **Quit game**. In a browser, use a click, tap, or **F** to enter fullscreen because browsers don't accept a controller button as the required gesture.
The Pause menu shows the game version beneath **RECESS**.

Touch controls appear after the first tap, then stay available if you switch to keyboard or controller. In Pause, **Auto** means the game is waiting for the first tap, **On** means it has detected touch input, and **Off** disables the controls. Your preference is saved, and each new session waits for its own first tap before showing the overlay.

For a quick two-thumb test, hold Right with one thumb, press Jump with the other, then release Jump while holding Right. The student should keep running. On an 844 × 390 landscape viewport, the movement and action buttons are about 66 CSS pixels across. On a 390 × 844 portrait viewport, they are about 59 CSS pixels across and sit below the playfield. Press a button on your gamepad while the game is focused so the browser can discover it.

## The player's loop

1. **Choose the open door.** The corridor marks completed, available and locked rooms. New rooms open in order; cleared rooms can be revisited. Take the stairs after clearing the whole floor.
2. **Find the pupils.** Each room opens with a safe stretch of furniture to climb. Move past the entry screen to encounter athletes who charge, science pupils who throw vials, musicians who send notes, and actors who dash. Ages affect size and stamina. Every room has a continuous floor.
3. **Face the carrier twice.** Read the boss's cue, dodge the attack and strike during recovery. The boss escapes at the midpoint. Follow them past the second pupil group and watch for a different opening move in the final fight. The second victory cures a human carrier or, in the attic, defeats the invaders.
4. **Build the student's abilities.** The first human clear awards one rank in Science (antidote mist), Arts & humanities (resonance chord) or Sports (relay ball). First ranks unlock powers. Weak and resistant affinities apply to specials; even a resisted hit against a shield deals damage. Replaying a room cannot duplicate its reward.

| Station | Required rooms, in order |
| --- | --- |
| School I | Math, Music, Literature |
| School II | NaWi, French, German |
| Activity floor | Aula, team sports, athletics |
| Administration | Secretary, infirmary, canteen, headmaster |
| Cellar | Janitor |
| Attic | Alien Core |

### Reading the boss

Each room has three named moves. The midpoint opens with the first move and the final fight opens with the third. For example, Professor Delta introduces the duckable Equation volley, then opens the rematch with Coordinate lock.

| What you see | How to dodge | Where to try it |
| --- | --- | --- |
| The boss leaps toward a marked landing spot. Two low waves travel outward on impact. | Jump as the wave reaches you. | Music’s Bass drum, the canteen’s Tray slam, the aliens’ Gravity well |
| The boss marks a lane, lowers their body and rushes along the floor. | Jump over the moving boss or get above the lane on furniture. | Team Sports’ Fast break, the janitor’s Floor buffer |
| A projectile passes low, turns around, and comes back head-high. | Jump the outbound pass, then duck the return. | Literature’s Returning volume, Music’s Echo refrain |
| A narrow column marks your position and locks before it fires. | Step out of the marked strip. | Math’s Coordinate lock, the Aula spotlight, the aliens’ Tractor beam |

The other three moves are high volleys, falling projectiles, and ground sweeps. The shield drops during recovery, giving you time to counterattack.

**Old saves.** The six original stamp identifiers still count, including stamps earned out of order. Ranks are reconstructed from those stamps. The first missing room determines the frontier. On a previously completed six-room save the next room is the Aula. The report shows progress, power ranks, pupil cures, retries and special casts. Restart requires confirmation and clears campaign records while preserving sound and touch preferences.

### What changed after playtesting

| What the player could do or miss | Change in this campaign |
| --- | --- |
| Walk straight into any of the six old rooms | Only the next uncleared room opens. Cleared rooms remain available for practice. |
| Fall through gaps between sections | All 15 rooms have a continuous floor. Chairs, desks and other furniture provide height and cover. |
| Finish a room by beating a stationary teacher once | A moving carrier retreats at the midpoint. The stamp and power rank arrive only after the final encounter. |
| Stand at the entrance and cure distant pupils with pencils | Pencils travel about 332 pixels and stop at raised furniture. Crossing the room changes which targets are in reach. |
| Miss why an attack did little damage | The encounter header names the boss's weakness and resistance. A shield and dodge instruction precede the attack, and the recovery prompt marks the opening. Weak specials deal 1.65× damage, resisted specials 0.60×, and shielding multiplies either by 0.25. |
| Trigger the ending again by replaying a cleared room | The ending notice follows the first attic victory. Replays can add pupil cures to statistics while leaving stamps and ranks unchanged. |

## Run or modify the source

### Requirements

Run the commands from the project root in a terminal. On Steam Deck, use **Konsole in Desktop Mode**. All `make` commands require **GNU Make 4.3 or later**.

| Command | What else you need |
| --- | --- |
| `make run`, `make editor` | The **Godot 4.7 editor**. No export templates needed. |
| `make run-desktop` | `unzip`. If the local release ZIP needs building, also install the **Godot 4.7 editor**, its matching template for your OS, and **Python 3**. |
| `make steam-add`, `make steam-remove` | **Steam** and **Python 3**. Adding also needs the Godot editor and matching local export template if the ZIP needs building. On Windows, use an **MSYS2** shell with native Windows Python and Godot on PATH. |
| `make desktop` | The **Godot 4.7 editor**, matching **Linux x86-64, Windows x86-64, and macOS export templates**, and **Python 3**. CI uses Godot 4.7.2. |
| `make linux`, `make launcher-package` | The **Godot 4.7 editor**, the matching **Linux x86-64 export template**, and **Python 3**. These produce the game ZIP and launcher ZIP respectively. |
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

Use these commands for a Steam shortcut that launches a particular source checkout. For tagged releases and native PR updates from Gaming Mode, follow the [one-time launcher installation](docs/steam-deck-launcher.md#install-once-in-desktop-mode).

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
| Steam Deck launcher, install and update sources | `launcher/ui/`, `launcher/install.py`, and `launcher/service.py` |

To add a room, duplicate a `.tres` from `game/data/` and insert it in the root scene's ordered Rooms list. Assign a unique stable stamp key, a floor index and a door position on that floor. Set its weakness, resistance, reward, theme and artwork. Place four pupil stations along a continuous floor with raised furnishings, and keep both checkpoints clear. Pair three entries in `boss_moves` with three captions in `attack_names`, in the same order. Only human room clears grant ranks.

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

The [publish workflow](.github/workflows/publish.yml) runs all 45 room/input combinations, HTTP checks on the packaged site, and Chromium tests for touch and audio. Eligible PRs come from branches in the same repository and target the default branch, directly or through a chain of open PRs. After checks pass, the run summary links to the numbered Pages preview at `<project Pages URL>/pr/<number>/`. Subsequent commits update that URL. Closing a PR or moving it outside the eligible chain removes its online preview. Fork PRs receive read-only checks.

The project’s `playtests.json` lists eligible PRs with a tested Linux game package, including the PR number and commit. Each new-style preview also publishes `pr/<number>/after-class-launcher-linux-x86_64.zip` so Deck users can install the launcher before a tag includes it. A PR built by the earlier Web-only workflow can keep its Web preview and joins the native list after a successful build with the new workflow.

The project root serves the tested `master` build. The publisher keeps the stable build and open previews on a separate `pages-state` branch, then deploys them together. The first preview also builds the current `master` to populate the root. Each numbered preview has a separate browser save, so restarting a preview leaves the main campaign and other previews intact.

**One-time repository setup.** Select **Settings → Pages → Build and deployment → Source → GitHub Actions**. Under **Settings → Environments → github-pages → Deployment branches and tags**, allow the default branch (`master` upstream) and the branch pattern `refs/pull/*/merge`. The publishing job needs write access to Pages and to the `pages-state` branch.

To reproduce the web checks and archives locally, run `make test-matrix release-assets`. The site is staged in `build/pages/`, and the Web and source ZIPs are in `build/release/`. Add `desktop` to also build the three native ZIPs. To play the extracted Web ZIP, run `python3 -m http.server 8000 --bind 127.0.0.1` from its extracted folder and open `http://127.0.0.1:8000/`.

To publish a release, update `config/version` in `game/project.godot`, tag the tested commit on `master` with the matching `vMAJOR.MINOR.PATCH` version, and push the tag. The workflow builds all three desktop ZIPs, runs a headless playthrough from the Linux ZIP, and attaches the desktop, launcher, Web, and editable source ZIPs once the checks pass. The release does not depend on Pages being enabled. The native launcher uses GitHub's latest published release for its release row. Merging a PR alone leaves that row on the existing tag.

```sh
git tag -a v0.1.1 -m "After Class v0.1.1"
git push origin v0.1.1
```

## Tests

- `make test` clears all 15 rooms, rotating between keyboard, multitouch, and gamepad input.
- `make test-matrix` clears every classroom with each of the three input methods.
- `make test-pages` serves the staged site under `/school-game/` and checks the WebAssembly runtime, Godot game pack, and source download.
- `make test-web-audio` runs the staged game in headless Chromium and checks that hall music starts once after a click, keeps playing without restarting, and responds to pause and mute. In a Python virtual environment, install the test dependencies with `python -m pip install -r tests/requirements-web.txt` and the browser with `python -m playwright install --no-shell chromium`. Run Make with the same Python environment.
- `make test-web-touch` plays the exported game in Chromium at two landscape phone sizes and one portrait size. It taps away from the button centers, checks a simultaneous move and jump, releases one finger, and throws while moving. It uses the same browser test environment as the audio check.
- `make test-steam` checks shortcut creation, updates, removal and package extraction with a temporary Steam profile.
- `make test-launcher` checks the Deck install, release and PR selection, source changes, interrupted downloads, offline play and launch handoff with disposable configuration and saves.

For a fast edit–play loop, change one room resource or script, run `make run` and enter the room from an existing save. Run `make test` before rebuilding the Web edition. Use `make test-matrix` after changing inputs or progression. The headless tests isolate player saves.

The driver in `game/qa/playthrough.gd` sends normal input without setting player positions or health. It follows doors and stairs, fights both encounters and checks the resulting stamps. The mixed run also dodges actual projectiles and replays a room. The save fixture tests legacy stamps and confirmed reset. Native input simulation and Chromium touch emulation cover action wiring; a physical phone or Steam Deck is still needed to judge thumb reach and frame pacing.
