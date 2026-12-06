# After Class

A student has three classrooms left before the last bell. Walk the illustrated isometric corridor, pick a subject, jump the gaps in its side-scrolling classroom, then dodge the teacher’s attacks and throw paper planes to earn a class stamp. All three rooms are open from the start. Revisit them in any order.

## Play

**[Open After Class on GitHub Pages](https://slawak.github.io/school-game/)** selects Godot on WebGL 2 devices and the lightweight arcade elsewhere.

- **[Browser arcade](https://slawak.github.io/school-game/play/)** — a small, dependency-free Canvas 2D edition with controls for keyboard, controller, and touch.
- **[Godot edition](https://slawak.github.io/school-game/godot/)** — a self-contained export that serves its own WebAssembly runtime and game pack.
- **[Reusable source](https://slawak.github.io/school-game/after-class-source.zip)** — includes the two implementations, original artwork, tests and build scripts. The MIT license covers this project's code and illustrations. The distribution includes Godot's license and third-party notices.
- **[GitHub releases](https://github.com/slawak/school-game/releases)** — download the native Godot game for Linux/Steam Deck, Windows, or macOS, plus the Web build and editable source.

Both editions run gameplay and physics on the player's device. Subject stamps are stored locally, separately for each edition and browser. Private browsing and clearing site data can remove progress. There are no accounts or database credentials to provision. The two editions share the setting and art, with different level geometry, movement tuning and attack timing.

Both editions use the same 1920×1080 pixel-art backgrounds, character sheets with 128×160 frames, and original 44.1 kHz stereo chiptunes. The corridor and each classroom have their own music, with ten cues for gameplay and menus. The music and effects use no third-party samples and are royalty-free under this project's MIT license.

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

Touch controls appear after the first tap, then stay available if you switch to keyboard or controller. In Pause, **Auto** means the game is waiting for the first tap, **On** means it has detected touch input, and **Off** disables the controls. Your preference is saved, and each new session waits for its own first tap before showing the overlay.

For a quick two-thumb test, hold Right with one thumb, press Jump with the other, then release Jump while holding Right. The student should keep running. Landscape gives the widest view of a classroom. Press a button on your gamepad while the game is focused so the browser can discover it.

## The player's loop

1. **Corridor.** Move beside a named door and enter. The view switches from an isometric walk to a side-scrolling platformer.
2. **Classroom.** Short and long jumps clear different distances. Cross gaps and reach a checkpoint before challenging the teacher.
3. **Teacher.** Read the attack pattern, dodge, face the teacher and throw paper planes. Math uses equations, music uses notes and beats, and literature uses books and falling pages.
4. **Report card.** Winning records that subject's stamp. Return to the corridor for another subject. Three different stamps finish the school day.

## Run or modify the source

### Requirements

Run the commands from the project root in a terminal. On Steam Deck, use **Konsole in Desktop Mode**. All `make` commands require **GNU Make 4.3 or later**.

| Command | What else you need |
| --- | --- |
| `make run`, `make editor` | The **Godot 4 editor**. No export templates needed. |
| `make run-desktop` | `unzip`. If the local release ZIP needs building, also install the **Godot 4 editor**, its matching template for your OS, and **Python 3**. |
| `make desktop` | The **Godot 4 editor**, matching **Linux x86-64, Windows x86-64, and macOS export templates**, and **Python 3**. CI uses Godot 4.7.2. |
| `make web` | The **Godot 4 editor** and **Web export templates that match its exact version**. Verified with Godot 4.7.2. |
| `make serve-web` | The Web build requirements, **Python 3** for the local server, and a **WebGL 2** browser to play. |
| `make serve-arcade`, `make site`, `make serve-site` | **Python 3**. No local Godot installation needed. |
| `make test` | **Godot 4** for the headless playthrough and **Node.js 18 or later** for the Canvas tests. No export templates needed. |

On Steam Deck, you can install Godot from **Discover**. The Makefile finds `godot4`, `godot`, or the Godot Flatpak (`org.godotengine.Godot`). To use a different Godot executable, pass `GODOT=/path/to/godot`.

### Run the native game

```sh
make help         # List all commands
make run          # Play the project with the Godot editor binary
make run-desktop  # Play the packaged release for your OS
make editor       # Open the Godot project for editing
```

Without Make, import `game/project.godot` in Godot 4 and click **Run Project** or press **F5**. Edit `game/main.gd` for gameplay and `game/art.gd` for rendering.

To set startup options for a native run, pass them after `--` when launching the executable, or through `ARGS` with Make:

```sh
make run-desktop ARGS="--fullscreen --no-sound"
./after-class-linux-x86_64 -- --fullscreen --no-sound
```

Choose `--fullscreen` or `--windowed`, `--sound` or `--no-sound`, and `--touch-controls` or `--no-touch-controls`. `--touch-controls` shows the overlay immediately. These overrides apply to the current session without changing saved preferences. If you give both values for an option, the last one wins.

`make run-desktop` uses the ZIP in `build/release/`. If it is missing or out of date, Make exports only the package for your OS. It extracts the ZIP to a temporary directory, runs the bundled executable, then cleans up when the game exits.

### Build the native downloads

Install matching desktop templates in **Editor → Manage Export Templates**, then run `make desktop` to write three release ZIPs under `build/release/`. You can also use **Project → Export → Export Project** with the **Linux**, **Windows Desktop**, or **macOS** preset and select a release export. The downloads include the Godot runtime. Extract the entire ZIP and run the executable or `.app`.

The macOS build supports Intel and Apple Silicon. It is ad-hoc signed but not notarized, so macOS may block it on first launch.

### Rebuild the artwork and sound

Run `make assets` with Python 3, Pillow, DejaVu Sans Mono Bold, and FFmpeg with the `libvorbis` encoder. The artwork lives in `tools/draw_art.py` and `tools/draw_people.py`, and `tools/make_audio.py` contains the score and synthesizer. The build writes identical PNGs and Oggs into `game/` and `dist/play/`. The assets are already bundled, so these tools aren't needed to play, test, or export the game.

The Canvas edition is in `dist/play/`. Its simulation and input live in `game.js`; its graphics live in `draw.js`. It can ship on its own. Changes to movement or attacks in one edition must be ported explicitly to the other.

### Build and serve the WebAssembly edition

On a fresh Godot install, run `make editor` and open **Editor → Manage Export Templates**. Install the Web templates for that editor version. For this single-threaded preset, Godot looks for `web_nothreads_release.zip` and `web_nothreads_debug.zip` in its template folder. Install them from the same editor you build with because the Steam Deck Flatpak uses a separate template folder from a native Godot install.

```sh
make web         # Export a self-contained build to build/godot/ (also make wasm)
make serve-web   # Build if needed, then serve at http://127.0.0.1:8000/
```

`make serve-web` starts the server only after the export succeeds. If Godot reports `No export template found at the expected path`, install the matching templates in the location it lists, then rerun the command. The default preview port is 8000 because Steam can already use 8080. Use `make serve-web PORT=8001` if 8000 is busy. Keep the entire export folder together when publishing it. Without Make, use **Project → Export → Web** in Godot and name the output `index.html`.

### Preview the lightweight arcade or the published site

```sh
make serve-arcade   # Serve only the Canvas edition, no Godot or templates needed
make site           # Build the hosted game pack and source ZIP in dist/
make serve-site     # Build and preview dist/ at http://127.0.0.1:8000/
```

The hosted Godot launcher in `dist/godot/` downloads the engine from the Godot demo site. Use `make web` for an export that serves its own engine. Publish `dist/` on an HTTPS static host to keep the edition picker, lightweight arcade, and source download together.

## GitHub Pages and releases

The [publish workflow](.github/workflows/publish.yml) runs the full Canvas test matrix, the headless Godot playthrough, and an HTTP smoke test of the packaged site under `/school-game/`. Pull requests run these checks without publishing. Pushes to `master` deploy the tested site. Set **Settings → Pages → Build and deployment → Source** to **GitHub Actions** once per repository.

To reproduce the web checks and archives locally, run `make test release-assets`. The site is staged in `build/pages/`, and the Web and source ZIPs are in `build/release/`. Add `desktop` to also build the three native ZIPs. To play the extracted Web ZIP, run `python3 -m http.server 8000 --bind 127.0.0.1` from its extracted folder and open `http://127.0.0.1:8000/`.

To publish a release, tag a tested commit on `master` with a new `vMAJOR.MINOR.PATCH` version and push the tag. The workflow builds all three desktop ZIPs, runs a headless playthrough from the Linux ZIP, and attaches the desktop, Web, and editable source ZIPs once the checks pass. The release does not depend on Pages being enabled.

```sh
git tag -a v0.1.1 -m "After Class v0.1.1"
git push origin v0.1.1
```

## The agent's test loop

The driver observes a snapshot, chooses ordinary player actions, advances frames and inspects the result. It walks to the doors, jumps before the gaps and aims at each teacher. A passing run requires the game itself to award the stamps. A snapshot provides game state for decisions; it does not set a student's position or a teacher's health.

1. Edit one mechanic, such as jump height, attack speed or the touch layout.
2. Run `make test-arcade` (Node 18+) for a quick Canvas playthrough or `make test-matrix` for all nine classroom × input combinations. `make test-audio` checks the shared assets and music and cue playback logic. These tests run without a graphics driver.
3. Run `make test-godot` for the headless GDScript playthrough with isolated saves, or `make test` for both the Canvas matrix and Godot. Neither test suite needs Web export templates.
4. Inspect the first failed action and game state, change the relevant implementation, and rerun. Finish with a real phone and Deck for touch-target placement, browser startup, controller mapping and frame pacing.

### Recorded test results

The Canvas playthrough passed all **nine subject × input combinations**. Reproduce the full matrix with `node tests/playthrough.mjs --matrix`. The tests observed both attacks from every teacher, separate touch releases while moving, checkpoint recovery, a controller stick dead zone, pause/resume, and stamps and the sound setting surviving a simulated reload. Door-tap coordinates passed at three stage sizes: 390×600, 844×285 and 960×540. Offscreen render checks inspected the corridor and classroom frames. These tests do not measure display latency or physical-device performance.

Run `make test-godot` to replay Math with keyboard input, Music with multitouch, and Literature with a gamepad. The driver in `game/qa/playthrough.gd` skips player saves and reports its results in the terminal.

The published Godot 4.7.1 WebAssembly runtime passed all three classrooms in headless mode: Math on keyboard at physics tick 905, Music on two synthetic touch contacts at tick 1937, and Literature on a simulated gamepad at tick 2860. Each run required observing at least two teacher attacks. The test browser had no WebGL 2, so the Godot rendering path was not visually verified. In that same browser, the public Canvas edition rendered the corridor and Math classroom and responded to jumping. Physical phones and Steam Deck controls remain untested.
