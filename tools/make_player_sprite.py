#!/usr/bin/env python3
"""Generates the player sprite sheet (assets/sprites/player.png).

Original pixel art, drawn in code so the character can be tweaked and regenerated.
Standard library only. Usage:

    python3 tools/make_player_sprite.py [output.png] [--preview preview.png]

Sheet: 8 frames of 16 x 24 px in one row, feet on the bottom row of each cell.
Frame order (must match scripts/entities/player.gd):
    0 idle | 1-4 run | 5 jump | 6 fall | 7 duck
"""
import struct
import sys
import zlib

CELL_W, CELL_H, FRAMES = 16, 24, 8

PALETTE = {
    "G": (46, 229, 157, 255),   # hoodie
    "g": (20, 163, 108, 255),   # hoodie shade
    "S": (241, 194, 125, 255),  # skin
    "E": (20, 22, 40, 255),     # eyes
    "P": (74, 98, 170, 255),    # jeans
    "p": (46, 62, 120, 255),    # jeans shade
    "W": (236, 241, 247, 255),  # shoes
    "w": (140, 152, 172, 255),  # shoe shade
}

HEAD = [
    "..GGGG..",
    ".GGGGGG.",
    ".GSSSSG.",
    ".GSESEG.",
    ".GSSSSG.",
    ".gGSSGg.",
    "..gGGg..",
]
TORSO = [
    ".gGGGGg.",
    ".GGGGGG.",
    ".GGGGGG.",
    ".GGggGG.",
    ".GGGGGG.",
    ".gGGGGg.",
    ".PPPPPP.",
]
ARM_L = ["gG", "gG", "gG", "gG", "SS"]
ARM_R = ["Gg", "Gg", "Gg", "Gg", "SS"]


def blank():
    return [[None] * CELL_W for _ in range(CELL_H)]


def paste(cell, art, x0, y0):
    for dy, row in enumerate(art):
        for dx, ch in enumerate(row):
            x, y = x0 + dx, y0 + dy
            if ch != "." and 0 <= x < CELL_W and 0 <= y < CELL_H:
                cell[y][x] = PALETTE[ch]


def leg(cell, x0, dx, lift, top):
    """A 3 px wide leg from `top` down to a foot that can swing sideways and lift."""
    foot_y = CELL_H - 1 - lift
    span = max(foot_y - top, 1)
    for y in range(top, foot_y + 1):
        shift = round(dx * (y - top) / span)
        if y >= foot_y - 1:
            row = "WWw" if y == foot_y - 1 else "WWW"
            if y == foot_y:
                row = "WWWW"
        else:
            row = "PPp"
        paste(cell, [row], x0 + shift, y)


def figure(bob=0, left=(0, 0), right=(0, 0), arm_l=0, arm_r=0):
    cell = blank()
    paste(cell, HEAD, 4, 1 + bob)
    paste(cell, TORSO, 4, 8 + bob)
    paste(cell, ARM_L, 2, 9 + bob + arm_l)
    paste(cell, ARM_R, 12, 9 + bob + arm_r)
    top = 15 + bob
    leg(cell, 5, left[0], left[1], top)
    leg(cell, 8, right[0], right[1], top)
    return cell


def duck():
    cell = blank()
    paste(cell, HEAD, 5, 12)                       # head dropped and pushed forward
    paste(cell, [TORSO[0], TORSO[3], TORSO[5]], 4, 19)  # squashed torso
    paste(cell, ["gG", "SS"], 2, 19)
    paste(cell, ["Gg", "SS"], 12, 19)
    paste(cell, ["WWWW"], 4, 22)
    paste(cell, ["WWWW"], 9, 22)
    paste(cell, ["wwww"], 4, 23)
    paste(cell, ["wwww"], 9, 23)
    return cell


def build_frames():
    return [
        figure(),                                                        # 0 idle
        figure(0, (-2, 0), (2, 2), -1, 1),                               # 1 run
        figure(-1, (0, 0), (0, 4), 0, 0),                                # 2 run
        figure(0, (2, 2), (-2, 0), 1, -1),                               # 3 run
        figure(-1, (0, 4), (0, 0), 0, 0),                                # 4 run
        figure(-1, (-1, 3), (1, 5), -4, -4),                             # 5 jump
        figure(0, (-1, 1), (1, 1), -2, -2),                              # 6 fall
        duck(),                                                          # 7 duck
    ]


def png_bytes(width, height, pixels):
    raw = bytearray()
    for row in pixels:
        raw.append(0)
        for px in row:
            raw.extend(px if px else (0, 0, 0, 0))

    def chunk(kind, data):
        body = kind + data
        return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body) & 0xFFFFFFFF)

    header = struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0)
    return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header) + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b"")


def sheet(frames, scale=1, bg=None):
    rows = []
    for y in range(CELL_H):
        row = []
        for cell in frames:
            row.extend(cell[y])
        rows.append(row)
    if bg:
        rows = [[px if px else bg for px in row] for row in rows]
    if scale > 1:
        rows = [[px for px in row for _ in range(scale)] for row in rows for _ in range(scale)]
    return rows


def main(argv):
    out = "assets/sprites/player.png"
    preview = None
    args = argv[1:]
    while args:
        a = args.pop(0)
        if a == "--preview":
            preview = args.pop(0)
        else:
            out = a
    frames = build_frames()
    rows = sheet(frames)
    with open(out, "wb") as f:
        f.write(png_bytes(CELL_W * FRAMES, CELL_H, rows))
    print("wrote", out)
    if preview:
        big = sheet(frames, scale=10, bg=(10, 15, 23, 255))
        with open(preview, "wb") as f:
            f.write(png_bytes(CELL_W * FRAMES * 10, CELL_H * 10, big))
        print("wrote", preview)


if __name__ == "__main__":
    main(sys.argv)
