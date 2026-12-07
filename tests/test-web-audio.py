"""Catch unintended music restarts in the shipped Godot WebAudio path."""

from pathlib import Path
import sys

from playwright.sync_api import sync_playwright

from pages_server import serve_pages


MUSIC_PROBE = """
(() => {
    const music = window.musicProbe = {starts: 0, stops: 0, context: null, changedAt: 0};
    const prototype = AudioBufferSourceNode.prototype;
    for (const method of ["start", "stop"]) {
        const original = prototype[method];
        prototype[method] = function (...args) {
            const result = original.apply(this, args);
            // Scores are at least 13 seconds long. Cues are shorter than 2 seconds.
            if (this.buffer?.duration > 10) {
                music[method + "s"] += 1;
                music.context = this.context;
                music.changedAt = this.context.currentTime;
            }
            return result;
        };
    }
})();
"""


def expect_music(page, starts, stops, seconds, phase):
    observe_from = page.evaluate("musicProbe.context?.currentTime ?? 0")
    observed = page.wait_for_function("""({starts, stops, observeFrom, seconds}) => {
        const music = musicProbe;
        // Fail early on restart storms instead of waiting for the tab to run out of memory.
        if (music.starts > starts || music.stops > stops) return [music.starts, music.stops];
        if (music.starts === starts && music.stops === stops && music.context?.state === "running" &&
            music.context.currentTime >= Math.max(observeFrom, music.changedAt) + seconds) {
            return [music.starts, music.stops];
        }
        return false;
    }""", arg={"starts": starts, "stops": stops, "observeFrom": observe_from, "seconds": seconds}).json_value()
    assert observed == [starts, stops], f"{phase}: expected {starts} starts and {stops} stops, got {observed}"


def check_music(page, url):
    page.add_init_script(MUSIC_PROBE)
    page.goto(url)
    # Godot removes the boot overlay once the engine has started.
    page.locator("#status").wait_for(state="detached", timeout=30_000)
    assert page.evaluate("musicProbe.starts") == 0, "Music started without an input gesture"
    # Unlock audio away from the top-corner menus and the classroom doors.
    page.locator("#canvas").click(position={"x": 600, "y": 110})
    expect_music(page, 1, 0, 5, "Hall music without input")

    page.keyboard.press("p")
    expect_music(page, 1, 1, 0.5, "Paused")
    page.keyboard.press("p")
    expect_music(page, 2, 1, 1, "Resumed")

    page.keyboard.press("m")
    expect_music(page, 2, 2, 0.25, "Muted")
    page.keyboard.press("p")
    expect_music(page, 2, 2, 0.25, "Paused while muted")
    page.keyboard.press("m")
    expect_music(page, 2, 2, 0.5, "Sound re-enabled while paused")
    page.keyboard.press("p")
    expect_music(page, 3, 2, 1, "Resumed after re-enabling sound")


def main(site):
    with serve_pages(site) as base, sync_playwright() as playwright:
        # CI has no GPU. Godot's Compatibility renderer still needs WebGL 2.
        browser = playwright.chromium.launch(channel="chromium", args=["--enable-unsafe-swiftshader"])
        page = browser.new_page()
        page.set_default_timeout(15_000)
        errors = []
        console_errors = []
        page.on("pageerror", lambda error: errors.append(str(error)))
        page.on("console", lambda message: console_errors.append(message.text) if message.type == "error" else None)
        try:
            check_music(page, base + "godot/")
            assert not errors, "Browser errors during audio playback"
        except Exception:
            for error in errors + console_errors:
                print(f"Browser: {error}", file=sys.stderr)
            raise
        finally:
            browser.close()
    print("PASS Web audio: initial gesture, uninterrupted hall music, pause/resume and mute/unmute")


if __name__ == "__main__":
    main(Path(sys.argv[1]))
