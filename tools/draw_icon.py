"""Draw the After Class app icon on a 32-pixel grid."""

from PIL import Image, ImageDraw

from pixel_art import save_art


def icon():
    image = Image.new("RGBA", (32, 32))
    draw = ImageDraw.Draw(image)
    polygon = draw.polygon
    rect = draw.rectangle

    # Stepped, beveled edges on a classroom chalkboard.
    polygon(
        [(5, 0), (26, 0), (26, 1), (29, 1), (29, 3), (30, 3), (30, 5),
         (31, 5), (31, 26), (30, 26), (30, 28), (29, 28), (29, 30),
         (26, 30), (26, 31), (5, 31), (5, 30), (2, 30), (2, 28),
         (1, 28), (1, 26), (0, 26), (0, 5), (1, 5), (1, 3),
         (2, 3), (2, 1), (5, 1)],
        fill="#142932",
    )
    polygon([(5, 2), (26, 2), (29, 5), (29, 25), (26, 28),
             (5, 28), (2, 25), (2, 5)], fill="#59847b")
    polygon([(5, 4), (26, 4), (28, 6), (28, 25), (25, 28),
             (6, 28), (3, 25), (3, 6)], fill="#214641")
    rect((5, 27, 26, 28), fill="#34645b")
    rect((6, 2, 15, 2), fill="#86aa91")
    rect((5, 7, 10, 7), fill="#34645b")
    rect((6, 9, 7, 9), fill="#34645b")
    rect((24, 25, 26, 25), fill="#34645b")

    # A short gold flight trail behind the cream paper plane.
    rect((5, 20, 8, 21), fill="#dc9b58")
    rect((5, 20, 6, 20), fill="#ffd17c")
    rect((6, 24, 9, 25), fill="#dc9b58")
    rect((6, 24, 8, 24), fill="#ffd17c")
    plane = [(5, 13), (27, 5), (22, 24), (15, 20), (11, 23), (11, 17)]
    polygon([(x + 1, y + 2) for x, y in plane], fill="#142932")
    polygon(plane, fill="#fff0cc")
    polygon([(11, 17), (27, 5), (15, 20), (11, 23)], fill="#9bab90")
    polygon([(15, 20), (27, 5), (22, 24)], fill="#e1c99a")

    return image.resize((1024, 1024), Image.Resampling.NEAREST)


if __name__ == "__main__":
    save_art(icon(), "icon.png")
