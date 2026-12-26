#!/usr/bin/env python3
"""Generates the app icons from the player sprite (standard library only).

    python3 tools/make_icon.py

Writes:
  icon.png                                   512 x 512, the project icon
  assets/icons/icon_192.png                  Android main icon
  assets/icons/icon_foreground_432.png       Android adaptive icon, foreground (transparent)
  assets/icons/icon_background_432.png       Android adaptive icon, background
  assets/icons/icon_144.png                  web app icon (manifest)
  assets/icons/icon_180.png                  web app icon for the iPhone Home Screen (Apple touch icon)
Run tools/make_player_sprite.py first: the icon reuses frame 0 of assets/sprites/player.png.
"""
import os
import struct
import zlib

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SKY_TOP, SKY_BOTTOM = (66, 160, 255), (214, 240, 255)
GRASS, GRASS_LIGHT, GRASS_DARK = (74, 214, 109), (150, 244, 140), (36, 150, 76)
DIRT, DIRT_DARK = (150, 98, 64), (118, 74, 50)
CLOUD = (255, 255, 255)


def load_png(path):
    data = open(path, "rb").read()
    pos, idat = 8, b""
    while pos < len(data):
        length = struct.unpack(">I", data[pos:pos + 4])[0]
        kind, body = data[pos + 4:pos + 8], data[pos + 8:pos + 8 + length]
        if kind == b"IHDR":
            width, height, depth, ctype = struct.unpack(">IIBB", body[:10])
        elif kind == b"IDAT":
            idat += body
        pos += 12 + length
    assert depth == 8 and ctype == 6, "expected an 8-bit RGBA PNG"
    raw, stride, rows, prev, p = zlib.decompress(idat), width * 4, [], bytearray(width * 4), 0
    for _ in range(height):
        ftype, line = raw[p], bytearray(raw[p + 1:p + 1 + stride])
        p += 1 + stride
        for x in range(stride):
            a = line[x - 4] if x >= 4 else 0
            b, c = prev[x], (prev[x - 4] if x >= 4 else 0)
            if ftype == 1:
                line[x] = (line[x] + a) & 255
            elif ftype == 2:
                line[x] = (line[x] + b) & 255
            elif ftype == 3:
                line[x] = (line[x] + (a + b) // 2) & 255
            elif ftype == 4:
                q = a + b - c
                pa, pb, pc = abs(q - a), abs(q - b), abs(q - c)
                line[x] = (line[x] + (a if pa <= pb and pa <= pc else (b if pb <= pc else c))) & 255
        rows.append([tuple(line[i:i + 4]) for i in range(0, stride, 4)])
        prev = line
    return width, height, rows


def save_png(path, size, pixels):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    raw = bytearray()
    for row in pixels:
        raw.append(0)
        for px in row:
            raw.extend(px)

    def chunk(kind, body):
        block = kind + body
        return struct.pack(">I", len(body)) + block + struct.pack(">I", zlib.crc32(block) & 0xFFFFFFFF)

    png = (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", size, size, 8, 6, 0, 0, 0))
           + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b""))
    with open(path, "wb") as f:
        f.write(png)
    print("wrote", os.path.relpath(path, ROOT))


def background(size):
    """Sky gradient, two soft clouds and a grassy island along the bottom."""
    pix = [[(0, 0, 0, 255)] * size for _ in range(size)]
    for y in range(size):
        t = y / (size - 1)
        color = tuple(int(SKY_TOP[i] + (SKY_BOTTOM[i] - SKY_TOP[i]) * t) for i in range(3)) + (255,)
        for x in range(size):
            pix[y][x] = color
    for cx, cy, r in ((0.25, 0.22, 0.10), (0.34, 0.20, 0.08), (0.17, 0.24, 0.07), (0.78, 0.38, 0.08), (0.70, 0.40, 0.06)):
        px, py, pr = cx * size, cy * size, r * size
        for y in range(int(py - pr), int(py + pr) + 1):
            for x in range(int(px - pr), int(px + pr) + 1):
                if 0 <= x < size and 0 <= y < size and (x - px) ** 2 + (y - py) ** 2 <= pr * pr:
                    pix[y][x] = CLOUD + (255,)
    ground = int(size * 0.70)
    for y in range(ground, size):
        for x in range(size):
            depth = y - ground
            if depth < size * 0.035:
                pix[y][x] = GRASS_LIGHT + (255,)
            elif depth < size * 0.09:
                pix[y][x] = GRASS + (255,)
            elif depth < size * 0.105:
                pix[y][x] = GRASS_DARK + (255,)
            else:
                pix[y][x] = (DIRT_DARK if (x * 7 + y * 13) % 29 == 0 else DIRT) + (255,)
    return pix, ground


def paste_sprite(pix, sprite_rows, scale, foot_y, centre_x):
    """Draws the idle frame (16 x 24 cell at the sheet's left edge) scaled up, feet on foot_y."""
    cell_w, cell_h = 16, 24
    size = len(pix)
    left, top = centre_x - cell_w * scale // 2, foot_y - cell_h * scale
    for sy in range(cell_h):
        for sx in range(cell_w):
            r, g, b, a = sprite_rows[sy][sx]
            if a < 128:
                continue
            for dy in range(scale):
                for dx in range(scale):
                    x, y = left + sx * scale + dx, top + sy * scale + dy
                    if 0 <= x < size and 0 <= y < size:
                        pix[y][x] = (r, g, b, 255)


def main():
    _, _, sprite = load_png(os.path.join(ROOT, "assets", "sprites", "player.png"))
    outputs = {}
    # Full icons: scenery plus the hacker standing on the island.
    for name, size, scale in (("icon.png", 512, 13), ("assets/icons/icon_192.png", 192, 5),
                              ("assets/icons/icon_144.png", 144, 4), ("assets/icons/icon_180.png", 180, 5)):
        pix, ground = background(size)
        paste_sprite(pix, sprite, scale, ground + int(size * 0.02), size // 2)
        outputs[name] = (size, pix)
    # Adaptive icon: the launcher masks and animates the two layers, so keep the figure well
    # inside the centre safe zone (66 of 108 dp).
    bg, ground = background(432)
    outputs["assets/icons/icon_background_432.png"] = (432, bg)
    fg = [[(0, 0, 0, 0)] * 432 for _ in range(432)]
    paste_sprite(fg, sprite, 8, 216 + 96, 216)
    outputs["assets/icons/icon_foreground_432.png"] = (432, fg)
    for name, (size, pix) in outputs.items():
        save_png(os.path.join(ROOT, name), size, pix)


if __name__ == "__main__":
    main()
