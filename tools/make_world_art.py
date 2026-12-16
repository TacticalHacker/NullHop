#!/usr/bin/env python3
"""Generates the world art: sky, clouds, floating-island ground, spikes, barrier, goal flag.

Original pixel art drawn in code (standard library only), so it can be tweaked and regenerated:

    python3 tools/make_world_art.py [--preview preview.png]

Writes PNGs into assets/sprites/world/ and assets/sprites/backdrop/.
"""
import os
import struct
import sys
import zlib

TILE = 18
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sprites")


class Img:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.px = [[(0, 0, 0, 0)] * w for _ in range(h)]

    def put(self, x, y, c):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px[y][x] = c

    def get(self, x, y):
        return self.px[y][x] if 0 <= x < self.w and 0 <= y < self.h else (0, 0, 0, 0)

    def save(self, path):
        os.makedirs(os.path.dirname(path), exist_ok=True)
        raw = bytearray()
        for row in self.px:
            raw.append(0)
            for p in row:
                raw.extend(p)

        def chunk(kind, data):
            body = kind + data
            return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body) & 0xFFFFFFFF)

        png = (
            b"\x89PNG\r\n\x1a\n"
            + chunk(b"IHDR", struct.pack(">IIBBBBB", self.w, self.h, 8, 6, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(bytes(raw), 9))
            + chunk(b"IEND", b"")
        )
        with open(path, "wb") as f:
            f.write(png)


def noise(x, y, salt=0):
    """Deterministic 0..99 hash, so regenerating gives identical art."""
    n = (x * 374761393 + y * 668265263 + salt * 2147483647) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return (n ^ (n >> 16)) % 100


# --- palette ---------------------------------------------------------------------
GRASS = (74, 214, 109, 255)
GRASS_LIGHT = (150, 244, 140, 255)
GRASS_DARK = (36, 150, 76, 255)
DIRT = (150, 98, 64, 255)
DIRT_DARK = (118, 74, 50, 255)
DIRT_LIGHT = (190, 138, 94, 255)
ROCK_OUTLINE = (66, 42, 40, 255)


def dirt_pixel(x, y, depth=0.0):
    n = noise(x % TILE, y, 1)
    c = DIRT
    if n < 14:
        c = DIRT_DARK
    elif n > 90:
        c = DIRT_LIGHT
    if depth > 0:
        c = tuple(int(c[i] * (1 - 0.35 * depth) + ROCK_OUTLINE[i] * 0.35 * depth) for i in range(3)) + (255,)
    return c


def grass_top():
    img = Img(TILE, TILE)
    for x in range(TILE):
        depth = 5 + (2 if x % 6 in (1, 2) else 0) + (1 if x % 6 == 4 else 0)
        for y in range(TILE):
            if y < depth:
                img.put(x, y, GRASS_LIGHT if y == 0 else (GRASS_DARK if y == depth - 1 else GRASS))
            else:
                img.put(x, y, dirt_pixel(x, y))
    return img


def dirt():
    img = Img(TILE, TILE)
    for x in range(TILE):
        for y in range(TILE):
            img.put(x, y, dirt_pixel(x, y + 7))
    return img


def rock_bottom():
    """Dirt that tapers into rocky points: the underside of a floating island."""
    img = Img(TILE, TILE)
    for x in range(TILE):
        tip = abs((x % 9) - 4)  # 0 at the middle of each point
        limit = 8 + (4 - tip) * 2 + 1
        for y in range(TILE):
            if y < limit:
                edge = y >= limit - 1
                img.put(x, y, ROCK_OUTLINE if edge else dirt_pixel(x, y + 14, depth=y / TILE))
    return img


def spikes():
    img = Img(TILE, 12)
    light, dark, outline = (222, 230, 244, 255), (150, 164, 190, 255), (40, 46, 70, 255)
    for base in (0, 9):
        for y in range(12):
            half = (y * 4.5) / 11.0
            for x in range(9):
                dx = x - 4
                if abs(dx) <= half:
                    edge = abs(dx) > half - 1 or y == 11
                    img.put(base + x, y, outline if edge else (light if dx < 0 else dark))
    return img


def barrier():
    """A glowing hazard-stripe bar: dark steel with magenta diagonal stripes."""
    img = Img(TILE, 36)
    base, stripe, glow = (34, 18, 54, 255), (226, 64, 255, 255), (255, 170, 255, 255)
    for y in range(36):
        for x in range(TILE):
            c = stripe if (x + y) % 18 < 8 else base
            if y in (0, 35):
                c = glow
            elif y in (1, 34):
                c = (150, 40, 200, 255)
            img.put(x, y, c)
    return img


def flag():
    img = Img(24, 72)
    pole, gold, base = (214, 220, 232, 255), (255, 214, 64, 255), (120, 126, 146, 255)
    for y in range(6, 72):
        img.put(2, y, pole)
        img.put(3, y, (150, 158, 178, 255))
    for dy in range(-3, 4):
        for dx in range(-3, 4):
            if dx * dx + dy * dy <= 9:
                img.put(3 + dx, 3 + dy, gold)
    for y in range(8, 28):
        # a pennant that tapers to the right and ripples
        length = int(19 - (y - 8) * 0.55)
        for x in range(length):
            wave = 1 if (x // 4) % 2 else 0
            yy = y + wave
            shade = (255, 82, 96, 255) if y < 17 else (214, 48, 74, 255)
            img.put(4 + x, yy, shade)
    for x in range(8):
        img.put(x - 1 + 1, 70, base)
        img.put(x - 1 + 1, 71, base)
    return img


def sky():
    img = Img(4, 180)
    top, bottom = (66, 160, 255), (214, 240, 255)
    for y in range(180):
        t = (y // 6) / 29.0  # 30 visible bands: a retro stepped gradient
        c = tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3)) + (255,)
        for x in range(4):
            img.put(x, y, c)
    return img


def clouds(width, height, specs, alpha):
    """Tileable cloud strip. specs: (cx, cy, scale). Each cloud is drawn at -w, 0, +w to wrap."""
    mask = [[False] * width for _ in range(height)]
    blobs = [(-14, 2, 8), (-4, -4, 11), (8, -2, 10), (18, 3, 7), (0, 4, 9)]
    for cx, cy, s in specs:
        for wrap in (-width, 0, width):
            for bx, by, r in blobs:
                px, py, rr = cx + wrap + bx * s, cy + by * s, r * s
                for y in range(int(py - rr), int(py + rr) + 1):
                    for x in range(int(px - rr), int(px + rr) + 1):
                        if (x - px) ** 2 + (y - py) ** 2 <= rr * rr and y <= cy + 6 * s:
                            if 0 <= y < height:
                                mask[y][x % width] = True
    img = Img(width, height)
    for y in range(height):
        for x in range(width):
            if mask[y][x]:
                below = mask[y + 3][x] if y + 3 < height else False
                c = (255, 255, 255, alpha) if below else (206, 226, 250, alpha)
                img.put(x, y, c)
    return img


def preview(images, path, scale=4):
    gap = 8
    w = sum(i.w for i in images) + gap * (len(images) + 1)
    h = max(i.h for i in images) + gap * 2
    canvas = Img(w, h)
    for y in range(h):
        for x in range(w):
            canvas.px[y][x] = (92, 148, 220, 255)
    x0 = gap
    for img in images:
        for y in range(img.h):
            for x in range(img.w):
                p = img.px[y][x]
                if p[3]:
                    canvas.put(x0 + x, gap + y, p)
        x0 += img.w + gap
    big = Img(w * scale, h * scale)
    for y in range(h * scale):
        for x in range(w * scale):
            big.px[y][x] = canvas.px[y // scale][x // scale]
    big.save(path)


def main(argv):
    world = os.path.join(ROOT, "world")
    backdrop = os.path.join(ROOT, "backdrop")
    made = {
        os.path.join(world, "grass_top.png"): grass_top(),
        os.path.join(world, "dirt.png"): dirt(),
        os.path.join(world, "rock_bottom.png"): rock_bottom(),
        os.path.join(world, "spikes.png"): spikes(),
        os.path.join(world, "barrier.png"): barrier(),
        os.path.join(world, "flag.png"): flag(),
        os.path.join(backdrop, "sky.png"): sky(),
        os.path.join(backdrop, "clouds_far.png"): clouds(
            320, 180, [(40, 30, 1), (150, 62, 1), (250, 26, 1), (300, 112, 1), (95, 106, 1)], 190
        ),
        os.path.join(backdrop, "clouds_near.png"): clouds(
            320, 180, [(60, 62, 2), (225, 74, 2)], 235
        ),
    }
    for path, img in made.items():
        img.save(path)
        print("wrote", os.path.relpath(path))
    if "--preview" in argv:
        out = argv[argv.index("--preview") + 1]
        keep = [made[os.path.join(world, n)] for n in ("grass_top.png", "dirt.png", "rock_bottom.png", "spikes.png", "barrier.png", "flag.png")]
        preview(keep, out)
        print("wrote", out)


if __name__ == "__main__":
    main(sys.argv)
