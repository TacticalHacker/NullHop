#!/usr/bin/env python3
"""Generates the scenery art in the Glitch Dusk style: a sunset over a world made of cubes.

Original pixel art drawn in code (standard library only), so it can be tweaked and regenerated:

    python3 tools/make_scenery_art.py

Writes PNGs into assets/sprites/scenery/. Every picture is drawn at the game's own pixel size
(one art pixel is one world pixel, like the player sprite), so the game draws them unscaled with
nearest filtering. The floor art is a 36 x 36 middle tile, repeated, with a 36 x 36 cap at each
end (the left cap is the right one mirrored); row 2 is the walkable surface.
"""
import math
import os
import struct
import sys
import zlib

CLEAR = (0, 0, 0, 0)
OUT_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sprites", "scenery")


class Img:
    def __init__(self, w, h, fill=CLEAR):
        self.w, self.h = w, h
        self.px = [[fill] * w for _ in range(h)]

    def put(self, x, y, c):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px[y][x] = c

    def get(self, x, y):
        return self.px[y][x] if 0 <= x < self.w and 0 <= y < self.h else CLEAR

    def solid(self, x, y):
        return self.get(x, y)[3] > 0

    def rect(self, x0, y0, x1, y1, c):
        """Fills x0 <= x < x1, y0 <= y < y1."""
        for y in range(max(0, y0), min(self.h, y1)):
            row = self.px[y]
            for x in range(max(0, x0), min(self.w, x1)):
                row[x] = c

    def disc(self, cx, cy, r, c):
        for y in range(int(cy - r - 1), int(cy + r + 2)):
            for x in range(int(cx - r - 1), int(cx + r + 2)):
                if (x - cx) ** 2 + (y - cy) ** 2 <= r * r + r * 0.6:
                    self.put(x, y, c)

    def line(self, x0, y0, x1, y1, c):
        dx, dy = abs(x1 - x0), -abs(y1 - y0)
        sx, sy = (1 if x0 < x1 else -1), (1 if y0 < y1 else -1)
        err = dx + dy
        while True:
            self.put(x0, y0, c)
            if x0 == x1 and y0 == y1:
                return
            e2 = 2 * err
            if e2 >= dy:
                err += dy
                x0 += sx
            if e2 <= dx:
                err += dx
                y0 += sy

    def recolor(self, fn):
        """fn(x, y, colour) -> colour, applied to solid pixels."""
        for y in range(self.h):
            for x in range(self.w):
                c = self.px[y][x]
                if c[3]:
                    self.px[y][x] = fn(x, y, c)

    def outline(self, c, wrap_left=0):
        """Paints the solid pixels that touch a clear one. wrap_left: treat x < 0 as x + wrap_left."""
        edge = []
        for y in range(self.h):
            for x in range(self.w):
                if not self.solid(x, y):
                    continue
                for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                    if nx < 0 and wrap_left:
                        nx += wrap_left
                    if not self.solid(nx, ny):
                        edge.append((x, y))
                        break
        for x, y in edge:
            self.px[y][x] = c

    def crop(self, x0, y0, w, h):
        out = Img(w, h)
        for y in range(h):
            for x in range(w):
                out.px[y][x] = self.get(x0 + x, y0 + y)
        return out

    def blit(self, other, ox, oy):
        for y in range(other.h):
            for x in range(other.w):
                c = other.px[y][x]
                if c[3] == 255:
                    self.put(ox + x, oy + y, c)
                elif c[3]:
                    b = self.get(ox + x, oy + y)
                    a = c[3] / 255.0
                    if b[3] == 0:
                        self.put(ox + x, oy + y, c)
                    else:
                        self.put(ox + x, oy + y, tuple(int(c[i] * a + b[i] * (1 - a)) for i in range(3)) + (255,))

    def save(self, path):
        os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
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


def mix(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3)) + (255,)


BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


def gradient(stops, height, bands, width=1):
    """A vertical sky strip: colour stops (pos 0..1, colour), stepped into bands with a dither."""
    img = Img(width, height)
    for y in range(height):
        t = y / (height - 1)
        for i in range(len(stops) - 1):
            if stops[i][0] <= t <= stops[i + 1][0]:
                p0, c0 = stops[i]
                p1, c1 = stops[i + 1]
                local = (t - p0) / (p1 - p0) if p1 > p0 else 0
                break
        for x in range(width):
            q = local * bands
            step = int(q)
            if width > 1 and (q - step) * 16 > BAYER[y % 4][x % 4]:
                step += 1
            img.put(x, y, mix(c0, c1, min(step, bands) / bands))
    return img


def wave(x, period, amp, phase=0.0):
    return amp * math.sin(2 * math.pi * (x / period) + phase)


# --- floor --------------------------------------------------------------------------------
# The floor is drawn as a 36 x 36 middle tile, repeated, with a 36 x 36 cap at each end (the
# left cap is the right one mirrored). Row 2 is the walkable surface. The art is built as one
# strip (three middles and a cap) so the outline runs across the joins, then cut apart.

TILE = 36
SURFACE = 2


def island_bottom(x):
    """Lowest body row for column x of the middle tile (period 36, so tiles join)."""
    return int(round(27 + wave(x, 36, 2.2) + wave(x, 12, 1.2, 1.3) + wave(x, 18, 0.8, 0.4)))


def island_shape(cap_u=None, x=0, steps=False):
    """(top, bottom) rows for a strip column. cap_u: 0..35 across the cap, else None."""
    top, bottom = SURFACE, island_bottom(x)
    if cap_u is not None:
        u = cap_u
        if u > 31:
            return None
        if u > 28:
            top = SURFACE + (u - 28)
        if u > 4:
            k = (u - 4) / 27.0
            bottom = int(round(bottom - (k ** 1.6) * (bottom - SURFACE - 7)))
        if steps:
            bottom = bottom - bottom % 3
        if bottom <= top + 3:
            bottom = top + 3
    elif steps:
        bottom = bottom - bottom % 3
    return top, bottom


def build_island(painter, outline, extras=None, steps=False):
    strip = Img(TILE * 4, TILE)
    for sx in range(TILE * 4):
        x = sx % TILE
        cap_u = sx - TILE * 3 if sx >= TILE * 3 else None
        shape = island_shape(cap_u, x, steps)
        if shape is None:
            continue
        top, bottom = shape
        for y in range(top, bottom + 1):
            strip.put(sx, y, painter(sx, x, y, y - top, bottom - y, cap_u))
    strip.outline(outline, wrap_left=TILE)
    if extras:
        extras(strip)
    return strip.crop(TILE, 0, TILE, TILE), strip.crop(TILE * 3, 0, TILE, TILE)


# --- shared small drawing helpers --------------------------------------------------------

def text5(img, x, y, s, c):
    """Tiny 3x5 pixel font for a few glyphs."""
    glyphs = {
        ">": ["1..", ".1.", "..1", ".1.", "1.."],
        "_": ["...", "...", "...", "...", "111"],
        "0": ["111", "1.1", "1.1", "1.1", "111"],
        "1": [".1.", "11.", ".1.", ".1.", "111"],
        "{": [".11", ".1.", "1..", ".1.", ".11"],
        "}": ["11.", ".1.", "..1", ".1.", "11."],
        "<": ["..1", ".1.", "1..", ".1.", "..1"],
        "/": ["..1", "..1", ".1.", "1..", "1.."],
        "!": [".1.", ".1.", ".1.", "...", ".1."],
    }
    for ch in s:
        g = glyphs[ch]
        for gy, row in enumerate(g):
            for gx, v in enumerate(row):
                if v == "1":
                    img.put(x + gx, y + gy, c)
        x += 4


def glitch_dusk():
    OUT = (40, 22, 58, 255)
    MO_HI, MO, MO_DK = (226, 244, 120, 255), (168, 210, 76, 255), (104, 150, 70, 255)
    C_HI, C, C_DK, C_DEEP = (158, 136, 190, 255), (120, 100, 154, 255), (90, 72, 124, 255), (66, 50, 98, 255)
    PINK, CYAN = (255, 70, 196, 255), (70, 236, 255, 255)
    a = {}

    def cube_color(x, y, up):
        bx, by = x % 9, (y - 5) % 9
        c = C if up > 5 else C_DK
        if bx == 0 or by == 0:
            c = C_DEEP if up > 3 else OUT
        elif bx == 1 or by == 1:
            c = C_HI if up > 5 else C
        cell = noise(x // 9, (y - 5) // 9, 41)
        if cell > 88 and bx > 1 and by > 1:
            c = PINK if (x + y) % 2 else CYAN
        return c

    def paint(sx, x, y, depth, up, cap_u):
        drip = 4 if noise(x, 0, 43) < 70 else 6
        if depth == 0:
            return MO_HI
        if depth < 3:
            return MO
        if depth < drip:
            return MO_DK
        return cube_color(x, y, up)

    def extras(strip):
        for sx in range(strip.w):
            x = sx % TILE
            if strip.solid(sx, SURFACE) and noise(x, 7, 44) > 82:
                strip.put(sx, SURFACE - 1, MO)
            col_bottom = max([y for y in range(TILE) if strip.solid(sx, y)], default=-1)
            if col_bottom > 0 and noise(x // 3, 9, 45) > 80:
                strip.put(sx, col_bottom + 1, C_DEEP)
                strip.put(sx, col_bottom + 2, C_DEEP)

    a["island_mid"], a["island_cap"] = build_island(paint, OUT, extras, steps=True)

    # Overhead bar: a corrupted block, magenta static with scan lines and a split edge.
    bar = Img(36, 36)
    for y in range(36):
        for x in range(36):
            n = noise(x, y, 46)
            c = (200, 40, 150, 255) if n > 40 else (150, 24, 120, 255)
            if n > 92:
                c = (255, 200, 240, 255)
            if y % 4 == 0:
                c = (110, 16, 96, 255)
            bar.put(x, y, c)
    for y in range(4, 32):
        bar.put(1, y, CYAN)
    bar.rect(0, 0, 36, 2, (255, 120, 220, 255))
    for y0 in (10, 22):
        shift = 3
        row = [bar.get(x, y0) for x in range(36)]
        for yy in range(y0, y0 + 3):
            for x in range(36):
                bar.put(x, yy, row[(x - shift) % 36] if yy == y0 else bar.get((x - shift) % 36, yy))
    bar.rect(0, 0, 1, 36, OUT)
    bar.rect(0, 35, 36, 36, OUT)
    a["bar"] = bar

    def cube_tree(h, salt):
        w = 40 if h > 60 else 34
        t = Img(w, h)
        cx = w // 2
        T_HI, T, T_DK = (120, 230, 210, 255), (60, 180, 178, 255), (40, 120, 140, 255)
        t.rect(cx - 3, h - 24, cx + 3, h, (150, 96, 110, 255))
        t.rect(cx - 3, h - 24, cx - 2, h, (190, 130, 140, 255))
        t.rect(cx - 5, h - 2, cx + 5, h, (120, 72, 96, 255))
        s = 8
        rows = [(h - 30, (-1, 0, 1)), (h - 30 - s, (-2, -1, 0, 1, 2)), (h - 30 - 2 * s, (-2, -1, 0, 1)), (h - 30 - 3 * s, (-1, 0, 1)), (h - 30 - 4 * s, (0,))]
        for ry, cols in rows:
            for k in cols:
                x0 = cx - s // 2 + k * s + (2 if ry % 16 == 0 else 0)
                if ry < 0:
                    continue
                t.rect(x0, ry, x0 + s, ry + s, T)
                t.rect(x0, ry, x0 + s, ry + 1, T_HI)
                t.rect(x0, ry, x0 + 1, ry + s, T_HI)
                t.rect(x0, ry + s - 1, x0 + s, ry + s, T_DK)
                if noise(k, ry, salt) > 85:
                    t.rect(x0 + 3, ry + 3, x0 + 5, ry + 5, PINK)
        t.outline(OUT)
        return t

    a["tree"], a["tree_small"] = cube_tree(70, 47), cube_tree(58, 48)

    sign = Img(22, 30)
    sign.rect(8, 8, 13, 30, C)
    sign.rect(8, 8, 9, 30, C_HI)
    sign.rect(6, 27, 15, 30, C_DK)
    ORANGE, ORANGE_HI, ORANGE_DK = (255, 176, 104, 255), (255, 226, 170, 255), (222, 120, 84, 255)
    sign.rect(1, 3, 15, 11, ORANGE)
    sign.rect(1, 3, 15, 4, ORANGE_HI)
    sign.rect(1, 10, 15, 11, ORANGE_DK)
    for i in range(5):
        sign.rect(15 + i, 2 + i, 16 + i, 12 - i, ORANGE if i < 4 else ORANGE_DK)
    sign.rect(4, 6, 14, 8, OUT)
    sign.rect(0, 5, 1, 9, CYAN)
    sign.outline(OUT)
    a["signpost"] = sign

    tuft = Img(11, 13)
    for x0, top, c in ((2, 6, CYAN), (5, 1, PINK), (8, 4, (180, 160, 255, 255))):
        for y in range(top, 13):
            half = max(0, (y - top) // 3)
            for dx in range(-min(half, 1), min(half, 1) + 1):
                tuft.put(x0 + dx, y, c)
        tuft.put(x0, top, (255, 255, 255, 255))
    tuft.outline(OUT)
    a["grass"] = tuft

    rock = Img(16, 12)
    rock.rect(2, 4, 13, 12, C)
    rock.rect(2, 4, 13, 5, C_HI)
    rock.rect(8, 1, 15, 8, C_DK)
    rock.rect(8, 1, 15, 2, C_HI)
    rock.put(5, 8, PINK)
    rock.outline(OUT)
    a["rock"] = rock

    ruins = Img(60, 48)

    def cube(x0, y0, shade=C):
        ruins.rect(x0, y0, x0 + 9, y0 + 9, shade)
        ruins.rect(x0, y0, x0 + 9, y0 + 1, C_HI)
        ruins.rect(x0, y0, x0 + 1, y0 + 9, C_HI)
        ruins.rect(x0, y0 + 8, x0 + 9, y0 + 9, C_DEEP)

    # A crumbled wall of cubes, stepping down to the right. It stands partly behind the portal.
    for col, height in enumerate((5, 4, 4, 3, 2, 1)):
        for row in range(height):
            cube(2 + col * 9, 39 - row * 9, C if row < height - 1 else C_DK)
    ruins.put(24, 33, CYAN)
    ruins.put(7, 16, PINK)
    ruins.outline(OUT)
    a["ruins"] = ruins

    col = Img(16, 40)
    for i, y in enumerate(range(4, 40, 9)):
        off = 1 if i % 2 else 0
        col.rect(3 + off, y, 12 + off, y + 9, C)
        col.rect(3 + off, y, 12 + off, y + 1, C_HI)
        col.rect(3 + off, y, 4 + off, y + 9, C_HI)
    col.rect(5, 0, 11, 4, C_DK)
    col.put(7, 22, PINK)
    col.outline(OUT)
    a["column"] = col

    portal = Img(62, 66)
    for y in range(66):
        for x in range(62):
            inside = 12 <= x < 50 and 4 <= y < 62
            frame = inside and (x < 17 or x >= 45 or y < 9)
            if frame:
                c = C_HI if (x // 5 + y // 5) % 2 else C
                portal.put(x, y, c)
            elif inside:
                n = noise(x // 2, y // 2, 49)
                c = (255, 255, 255, 255) if n > 80 else CYAN if n > 55 else PINK if n > 30 else (120, 60, 200, 255)
                if (y // 3) % 5 == 0:
                    c = mix(c, (255, 255, 255, 255), 0.4)
                portal.put(x, y, c)
    portal.rect(8, 60, 54, 66, C_DK)
    portal.rect(8, 60, 54, 61, C_HI)
    for k in range(6):
        portal.rect(4 + noise(k, 1, 50) % 54, noise(k, 2, 50) % 50, 4 + noise(k, 1, 50) % 54 + 3, noise(k, 2, 50) % 50 + 3, C_HI if k % 2 else C)
    portal.outline(OUT)
    a["portal"] = portal

    a["sky"] = gradient([(0.0, (72, 50, 140)), (0.45, (206, 92, 156)), (0.8, (255, 160, 128)), (1.0, (255, 206, 140))], 360, 12)

    clouds = Img(640, 360)
    CL, CL_SH = (255, 214, 206, 255), (238, 150, 172, 255)

    def block_cloud(cx, cy, w, salt):
        rows = 3 + noise(cx, cy, salt) % 2
        for r in range(rows):
            rw = int(w * (0.5 + 0.5 * math.sin((r + 1) / (rows + 1) * math.pi)))
            x0, y0 = cx - rw // 2 + (noise(r, salt, 51) % 9) - 4, cy + r * 6
            clouds.rect(x0, y0, x0 + rw, y0 + 6, CL if r < rows - 1 else CL_SH)
            clouds.rect(x0, y0 + 5, x0 + rw, y0 + 6, CL_SH)
            if noise(r, salt, 52) > 50:
                clouds.rect(x0 - 2, y0 + 2, x0, y0 + 4, CYAN)
                clouds.rect(x0 + rw, y0 + 1, x0 + rw + 2, y0 + 3, PINK)

    for i, (x, y, w) in enumerate(((90, 50, 100), (330, 30, 130), (540, 70, 90), (210, 130, 60), (450, 150, 70), (20, 170, 40))):
        block_cloud(x, y, w, i + 3)
    FAR, NEAR = (232, 128, 160, 255), (196, 96, 150, 255)
    for x in range(640):
        h1 = 296 + (int(wave(x // 12 * 12, 200, 14) + wave(x // 12 * 12, 70, 6)) // 4) * 4
        h2 = 324 + (int(wave(x // 8 * 8, 150, 10, 1.5)) // 4) * 4
        for y in range(h1, 360):
            clouds.put(x, y, FAR)
        for y in range(h2, 360):
            clouds.put(x, y, NEAR)
    a["clouds"] = clouds
    return a


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else OUT_DIR
    art = glitch_dusk()
    for name, img in sorted(art.items()):
        if not name.startswith("_"):
            img.save(os.path.join(out, name + ".png"))
            print("wrote", os.path.relpath(os.path.join(out, name + ".png")))


if __name__ == "__main__":
    main()
