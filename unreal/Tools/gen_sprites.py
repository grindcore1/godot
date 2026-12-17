#!/usr/bin/env python3
"""Generate pixel-art sheets for the capybara bath project.

A capybara collects mandarins while a crocodile patrols the hot tiles.
Palette: warm browns, mandarin orange, croco green, hot-spring steam.
Sheets land in Content/Sprites/Source and are imported by
Content/Python/gen_assets.py inside the editor.

Run:  python3 Tools/gen_sprites.py
"""

from pathlib import Path

from PIL import Image

OUT = Path(__file__).resolve().parent.parent / "Content" / "Sprites" / "Source"
OUT.mkdir(parents=True, exist_ok=True)

# palette — capybara bath, "ваще жоска"
CAPY = (139, 90, 43, 255)          # fur
CAPY_DARK = (101, 66, 32, 255)    # top fur / legs
CAPY_LIGHT = (176, 124, 66, 255)  # muzzle
EYE = (20, 14, 10, 255)
MANDARIN = (250, 140, 20, 255)
MANDARIN_DARK = (200, 96, 8, 255)
MANDARIN_GLOW = (255, 210, 120, 255)
LEAF = (60, 170, 60, 255)
CROCO = (60, 140, 70, 255)
CROCO_DARK = (34, 96, 46, 255)
TOOTH = (240, 240, 230, 255)
CROCO_EYE = (255, 200, 40, 255)
STEAM = (235, 235, 230, 255)
TILE_BASE = (46, 34, 28, 255)
TILE_BAND = (170, 96, 32, 255)
TILE_GLOW = (255, 176, 80, 255)
HOLLOW = (12, 8, 10, 255)

W, H = 32, 48

# Bump on every art revision: this value is stamped as an invisible
# corner pixel on every sheet, busting the engine's content-hash DDC
# cache so derived texture data is rebuilt with current settings.
ART_VERSION = 3


def stamp_version(img):
    img.putpixel((img.width - 1, 0), (0, 0, 0, ART_VERSION % 255 or 1))


def sheet(frames, path):
    img = Image.new("RGBA", (W * len(frames), H), (0, 0, 0, 0))
    for i, frame in enumerate(frames):
        img.paste(frame, (i * W, 0))
    stamp_version(img)
    img.save(path)
    print(f"wrote {path} ({len(frames)} frames)")


def blank():
    return Image.new("RGBA", (W, H), (0, 0, 0, 0))


def rect(img, x, y, w, h, c):
    for row in range(y, y + h):
        for col in range(x, x + w):
            if 0 <= col < W and 0 <= row < H:
                img.putpixel((col, row), c)


def capy_frame(leg_phase=0, bob=0, ears="down", eyes="calm", legs="stand"):
    """One capybara frame. leg_phase -1..1 for the waddle cycle."""
    img = blank()
    body_y = 10 + bob

    # ears
    ear_c = CAPY_DARK if ears == "down" else CAPY
    rect(img, 8, body_y - 3, 4, 4, ear_c)
    rect(img, 21, body_y - 3, 4, 4, ear_c)

    # head + body: one solid brown brick, capybaras are shaped like a loaf
    rect(img, 7, body_y, 19, 22, CAPY)
    rect(img, 7, body_y, 19, 5, CAPY_DARK)           # darker top fur
    rect(img, 6, body_y + 4, 1, 14, CAPY_DARK)       # back contour
    rect(img, 26, body_y + 4, 1, 14, CAPY_DARK)      # belly contour

    # muzzle: blunt and pale, lower right
    rect(img, 19, body_y + 9, 8, 8, CAPY_LIGHT)
    rect(img, 25, body_y + 11, 1, 2, EYE)            # nostril
    rect(img, 23, body_y + 15, 2, 1, EYE)           # mouth line

    # the famous dead-calm eye
    if eyes == "x":
        rect(img, 15, body_y + 7, 3, 3, EYE)
        rect(img, 16, body_y + 8, 1, 1, CAPY)
        rect(img, 18, body_y + 8, 1, 1, CAPY)
    elif eyes == "closed":
        rect(img, 15, body_y + 8, 3, 1, EYE)        # zen
    else:
        rect(img, 15, body_y + 7, 2, 3, EYE)
        rect(img, 15, body_y + 7, 1, 1, (255, 255, 255, 255))

    # steam wisps over the back — the bath is hot
    rect(img, 9, body_y - 6, 2, 3, STEAM)
    rect(img, 13, body_y - 7, 2, 3, STEAM)

    # stubby legs
    leg_top = body_y + 22
    if legs == "tuck":
        rect(img, 9, leg_top, 4, 5, CAPY_DARK)
        rect(img, 20, leg_top, 4, 5, CAPY_DARK)
    elif legs == "split":
        rect(img, 7, leg_top, 4, 8, CAPY_DARK)
        rect(img, 22, leg_top, 4, 8, CAPY_DARK)
    elif legs == "gone":
        pass  # the loaf has left the bath
    elif leg_phase == 0:
        rect(img, 9, leg_top, 4, 10, CAPY_DARK)
        rect(img, 20, leg_top, 4, 10, CAPY_DARK)
    elif leg_phase > 0:
        rect(img, 11, leg_top, 4, 10, CAPY_DARK)
        rect(img, 20, leg_top, 4, 6, CAPY_DARK)
    else:
        rect(img, 9, leg_top, 4, 6, CAPY_DARK)
        rect(img, 18, leg_top, 4, 10, CAPY_DARK)

    return img


def make_capy_sheets():
    idle = [capy_frame(bob=0, eyes="calm"), capy_frame(bob=1, eyes="closed")]
    sheet(idle, OUT / "T_Capy_Idle.png")

    run = [
        capy_frame(0, 0),
        capy_frame(1, 1),
        capy_frame(0, 0),
        capy_frame(-1, 1),
        capy_frame(0, 0),
        capy_frame(1, 1),
    ]
    sheet(run, OUT / "T_Capy_Run.png")

    sheet([capy_frame(legs="tuck", ears="up")], OUT / "T_Capy_Jump.png")
    sheet([capy_frame(legs="split", ears="up")], OUT / "T_Capy_Fall.png")
    sheet([capy_frame(eyes="x", legs="gone", bob=2)], OUT / "T_Capy_Death.png")


def croco_frame(phase):
    """Crocodile guard: long snout, teeth, a tail that waves."""
    img = blank()

    # head with a long snout, facing right
    rect(img, 6, 8, 22, 12, CROCO)
    rect(img, 6, 8, 22, 3, CROCO_DARK)
    rect(img, 24, 10, 6, 8, CROCO)               # snout tip
    # teeth: white zigzag under the jaw
    for i in range(4):
        rect(img, 15 + i * 3, 18, 2, 2, TOOTH)
    # eye bump
    rect(img, 12, 5, 5, 4, CROCO_DARK)
    rect(img, 13, 6, 3, 2, CROCO_EYE)

    # body
    rect(img, 8, 20, 16, 16, CROCO)
    rect(img, 8, 20, 16, 3, CROCO_DARK)

    # stubby legs
    rect(img, 9, 36, 4, 10, CROCO_DARK)
    rect(img, 19, 36, 4, 10, CROCO_DARK)

    # tail waving by phase
    tail_x = 4 - (phase % 2)
    rect(img, tail_x, 22, 4, 4, CROCO)
    rect(img, tail_x - 2, 23, 2, 2, CROCO_DARK)

    return img


def make_croco_sheet():
    sheet([croco_frame(p) for p in range(4)], OUT / "T_Croco_Walk.png")


def make_mandarin():
    img = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    rect(img, 3, 4, 10, 10, MANDARIN)
    rect(img, 4, 3, 8, 1, MANDARIN)
    rect(img, 2, 6, 1, 6, MANDARIN)
    rect(img, 13, 6, 1, 6, MANDARIN)
    rect(img, 4, 12, 8, 1, MANDARIN_DARK)
    rect(img, 5, 5, 3, 3, MANDARIN_GLOW)         # shine
    rect(img, 7, 1, 2, 3, LEAF)                   # leaf
    rect(img, 9, 2, 2, 2, LEAF)
    # dimple dots, because a mandarin without dots is just an orange
    rect(img, 5, 8, 1, 1, MANDARIN_DARK)
    rect(img, 9, 9, 1, 1, MANDARIN_DARK)
    rect(img, 11, 7, 1, 1, MANDARIN_DARK)
    stamp_version(img)
    img.save(OUT / "T_Mandarin.png")
    print(f"wrote {OUT / 'T_Mandarin.png'} (1 frame)")


def make_tile():
    """Hot bath tiles: warm stone, orange glow in the seam, one eye."""
    img = Image.new("RGBA", (64, 64))
    rect(img, 0, 0, 64, 64, TILE_BASE)
    rect(img, 0, 0, 64, 6, TILE_BAND)
    rect(img, 0, 0, 64, 2, TILE_GLOW)             # hot top light
    rect(img, 31, 2, 1, 62, (26, 18, 14, 255))    # seam
    # steam rising from the floor
    rect(img, 12, 10, 2, 6, STEAM)
    rect(img, 48, 14, 2, 5, STEAM)
    # the bath watches back
    rect(img, 44, 32, 8, 5, HOLLOW)
    rect(img, 45, 33, 2, 2, TILE_GLOW)
    rect(img, 50, 33, 2, 2, TILE_GLOW)
    stamp_version(img)
    img.save(OUT / "T_Tile.png")
    print(f"wrote {OUT / 'T_Tile.png'} (1 frame)")


def make_background():
    """Mandarin sunset over the bath: amber sky, a mandarin sun,
    steam columns, and a distant crocodile that is definitely not hunting."""
    BW, BH = 2304, 432
    img = Image.new("RGBA", (BW, BH))

    # sky gradient: deep brown zenith to amber horizon
    for y in range(BH):
        t = y / BH
        c = (
            int(30 + 140 * t),
            int(15 + 75 * t),
            int(20 + 20 * t),
            255,
        )
        for x in range(0, BW):
            img.putpixel((x, y), c)

    # the mandarin sun, with a leaf
    mx, my, r = 360, 150, 64
    for y in range(my - r, my + r):
        for x in range(mx - r, mx + r):
            if (x - mx) ** 2 + (y - my) ** 2 <= r * r:
                img.putpixel((x, y), (250, 140, 20, 255))
    for y in range(my - r - 6, my - r):
        for x in range(mx - 2, mx + 6):
            img.putpixel((x, y), (60, 170, 60, 255))
    # dimple dots on the sun
    for dx, dy in ((-20, -8), (14, 10), (-4, 24), (22, -18)):
        img.putpixel((mx + dx, my + dy), (200, 96, 8, 255))
        img.putpixel((mx + dx + 1, my + dy), (200, 96, 8, 255))

    # steam columns rising from the far end
    import random
    rng = random.Random(7001)
    for col in range(8):
        sx = 1200 + col * 130 + rng.randint(-20, 20)
        for y in range(BH - 150, BH - 40, 3):
            drift = rng.randint(-3, 3)
            for w in range(3):
                img.putpixel((min(sx + drift + w, BW - 1), y), (235, 235, 230, 170))

    # distant crocodile silhouette along the horizon
    for x in range(900, 1500):
        h = 14 if (x % 90) < 55 else 8
        for y in range(BH - h - 90, BH - 90):
            img.putpixel((x, y), (20, 40, 25, 255))
    # its eye bump
    for y in range(BH - 110, BH - 102):
        for x in range(1330, 1342):
            img.putpixel((x, y), (20, 40, 25, 255))

    # floating mandarin silhouettes
    for fx, fy, fr in ((760, 80, 9), (1500, 60, 7), (1900, 110, 11), (1100, 140, 6)):
        for y in range(fy - fr, fy + fr):
            for x in range(fx - fr, fx + fr):
                if (x - fx) ** 2 + (y - fy) ** 2 <= fr * fr:
                    img.putpixel((x, y), (200, 96, 8, 200))

    # horizon haze
    for y in range(BH - 96, BH - 84):
        for x in range(0, BW):
            px = img.getpixel((x, y))
            img.putpixel((x, y), (255, 176, 80, 90))

    stamp_version(img)
    img.save(OUT / "T_Background.png")
    print(f"wrote {OUT / 'T_Background.png'} (1 frame)")


if __name__ == "__main__":
    make_capy_sheets()
    make_croco_sheet()
    make_mandarin()
    make_tile()
    make_background()
    print("done ->", OUT)
