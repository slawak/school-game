"""Measure touch targets in rendered CSS pixels and exercise two fingers on the Web export."""
from base64 import b64encode
from pathlib import Path
import sys

from playwright.sync_api import sync_playwright

from pages_server import serve_pages


# Ordinary tap positions in browser CSS pixels, independent of Godot input classes.
# Each profile gives the Math door, Start, Resume, Move right, Jump and Throw.
PHONES = {
    (844, 390): [(260, 139), (113, 38), (291, 107), (248, 307), (725, 270), (649, 347)],
    (667, 375): [(177, 134), (36, 36), (208, 103), (166, 295), (625, 260), (552, 333)],
    (390, 844): [(104, 341), (40, 40), (106, 348), (154, 689), (349, 655), (281, 724)],
}

# Measure the visible pressed fill from a screenshot. Decoding it in a detached
# canvas keeps test dependencies to Playwright and works with a WebGL game canvas.
MEASURE = """
async ({png, points}) => {
    const image = new Image();
    image.src = 'data:image/png;base64,' + png;
    await image.decode();
    const canvas = new OffscreenCanvas(image.width, image.height);
    const context = canvas.getContext('2d');
    context.drawImage(image, 0, 0);
    return points.map(([cx, cy]) => {
        const radius = 37;
        const size = 2 * radius + 1;
        const pixels = context.getImageData(cx - radius, cy - radius, size, size).data;
        let left = size, right = -1, top = size, bottom = -1;
        for (let y = 0; y < size; y++) {
            for (let x = 0; x < size; x++) {
                const i = 4 * (y * size + x);
                if (Math.abs(pixels[i] - 64) > 2 || Math.abs(pixels[i + 1] - 107) > 2 ||
                    Math.abs(pixels[i + 2] - 111) > 2) continue;
                left = Math.min(left, x); right = Math.max(right, x);
                top = Math.min(top, y); bottom = Math.max(bottom, y);
            }
        }
        return Math.max(0, Math.min(right - left + 1, bottom - top + 1));
    });
}
"""


def diameters(page, points):
    # Allow Godot to run its input, physics and drawing steps before sampling.
    page.evaluate("() => new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(resolve)))")
    screenshot = b64encode(page.screenshot(scale="css")).decode("ascii")
    return page.evaluate(MEASURE, {"png": screenshot, "points": points})


def touch(client, kind, contacts):
    client.send("Input.dispatchTouchEvent", {
        "type": kind, "touchPoints": [
            {"id": finger, "x": point[0], "y": point[1]} for finger, point in contacts
        ],
    })


def play(browser, url, size, points):
    width, height = size
    with browser.new_context(viewport={"width": width, "height": height}, device_scale_factor=2,
                             has_touch=True, is_mobile=True) as context:
        errors = []
        page = context.new_page()
        page.on("pageerror", lambda error: errors.append(str(error)))
        page.on("console", lambda message: errors.append(message.text) if message.type == "error" else None)
        page.goto(url)
        page.locator("#status").wait_for(state="detached", timeout=40_000)
        door, start, resume, right, jump, pencil = points
        # The student walks to the selected door in the corridor before class begins.
        page.touchscreen.tap(*door)
        page.wait_for_timeout(1600)
        client = context.new_cdp_session(page)
        controls = [right, jump, pencil]
        # Press slightly off-centre as a thumb would. The painted control and the
        # input target must both reach well beyond the tiny buttons of the old UI.
        first = (0, (right[0] - 22, right[1]))
        second = (1, (jump[0] + 22, jump[1]))
        page.touchscreen.tap(start[0] - 18, start[1])
        touch(client, "touchStart", [first])
        paused = diameters(page, controls)
        assert max(paused) < 20, (size, "Start should pause the game", paused)
        touch(client, "touchEnd", [])
        page.touchscreen.tap(*resume)
        touch(client, "touchStart", [first])
        touch(client, "touchStart", [first, second])
        pressed = diameters(page, controls)
        assert min(pressed[:2]) >= 48 and pressed[2] < 20, (size, "move + jump", pressed)
        touch(client, "touchEnd", [second])
        released = diameters(page, controls)
        assert released[0] >= 48 and max(released[1:]) < 20, (size, "independent release", released)
        touch(client, "touchStart", [first, (2, pencil)])
        action = diameters(page, controls)
        assert min(action[0], action[2]) >= 48 and action[1] < 20, (size, "move + throw", action)
        touch(client, "touchEnd", [])
        assert not errors, errors
        print(f"PASS {width}×{height} touch: pressed diameters {pressed[0]}, {pressed[1]}, "
              f"{action[2]} CSS pixels; Start, Resume, move+jump, release, move+throw")


def main(site):
    with serve_pages(site) as url, sync_playwright() as pw:
        browser = pw.chromium.launch(channel="chromium", args=["--enable-unsafe-swiftshader"])
        try:
            for size, points in PHONES.items():
                play(browser, url + "godot/", size, points)
        finally:
            browser.close()


if __name__ == "__main__":
    main(Path(sys.argv[1]))
