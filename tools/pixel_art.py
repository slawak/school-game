"""Draw original pixel art at its output resolution from logical coordinates."""

from pathlib import Path
from shutil import copyfile

from PIL import ImageDraw

ROOT = Path(__file__).resolve().parents[1]
BACKGROUND_SIZE = (960, 540)
BACKGROUND_SCALE = 2
SPRITE_SIZE = (32, 40)
SPRITE_SCALE = 4


class PixelDraw:
    def __init__(self, image, scale):
        self.scale = scale
        self.draw = ImageDraw.Draw(image)
        self.draw.fontmode = "1"

    def point(self, point):
        return tuple(round(value * self.scale) for value in point)

    def bounds(self, box):
        x, y, r, b = self.point(box)
        return x, y, r + self.scale - 1, b + self.scale - 1

    def line(self, points, *, fill, width=1):
        if isinstance(points[0], (int, float)):
            points = list(zip(points[::2], points[1::2]))
        self.draw.line([self.point(p) for p in points], fill=fill, width=round(width * self.scale))

    def polygon(self, points, *, fill):
        self.draw.polygon([self.point(p) for p in points], fill=fill)

    def rectangle(self, box, *, fill=None, outline=None, width=1):
        self.draw.rectangle(self.bounds(box), fill=fill, outline=outline, width=round(width * self.scale))

    def ellipse(self, box, *, fill):
        self.draw.ellipse(self.bounds(box), fill=fill)

    def text(self, point, text, *, font, fill):
        self.draw.text(self.point(point), text, font=font, fill=fill)


def save_art(image, name):
    native = ROOT / "game" / "art" / name
    arcade = ROOT / "dist" / "play" / "art" / name
    for path in (native, arcade):
        path.parent.mkdir(parents=True, exist_ok=True)
    image.save(native, optimize=True)
    copyfile(native, arcade)
