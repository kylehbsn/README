"""Draws Cod Almighty's PBR surface sets from scratch: for each material a
colour map, a normal map (OpenGL, +Y up) and a roughness map, all 1024 px and
seamless. Everything is generated here (noise, shapes, Voronoi), so it is ours.

The game installs them as MaterialVariants that replace Roblox's base
materials everywhere (see tools/pbr_project.py and default.project.json).
Most colour maps are near-neutral so a part's Color tints them (a pink house,
a green door); brick keeps its own colours so the mortar stays pale.

Run: python3 tools/make_pbr.py art/pbr [name ...]
"""
import math
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage
from scipy.spatial import cKDTree

OUT = sys.argv[1] if len(sys.argv) > 1 else "art/pbr"
ONLY = set(sys.argv[2:])
N = 1024
os.makedirs(OUT, exist_ok=True)


# ---------------------------------------------------------------- helpers

def noise(w, h, scale, octaves=4, seed=0, persistence=0.5):
    """Tileable value noise, 0..1. `scale` = cells across at the first octave."""
    rng = np.random.default_rng(seed)
    out = np.zeros((h, w))
    amp, total = 1.0, 0.0
    for o in range(octaves):
        cells = max(1, int(scale * (2**o)))
        grid = rng.random((cells, cells))
        ys = np.linspace(0, cells, h, endpoint=False)
        xs = np.linspace(0, cells, w, endpoint=False)
        y0 = np.floor(ys).astype(int)
        x0 = np.floor(xs).astype(int)
        fy = (ys - y0)[:, None]
        fx = (xs - x0)[None, :]
        fy = fy * fy * (3 - 2 * fy)
        fx = fx * fx * (3 - 2 * fx)
        y1 = (y0 + 1) % cells
        x1 = (x0 + 1) % cells
        a = grid[y0][:, x0]
        b = grid[y0][:, x1]
        c = grid[y1][:, x0]
        d = grid[y1][:, x1]
        out += amp * ((a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy)
        total += amp
        amp *= persistence
    return out / total


def blur(a, r):
    return ndimage.gaussian_filter(a, r, mode="wrap")


def normal_map(height, strength):
    gx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) / 2
    gy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) / 2
    nx, ny, nz = -gx * strength, gy * strength, np.ones_like(height)
    length = np.sqrt(nx * nx + ny * ny + nz * nz)
    n = np.stack([nx / length, ny / length, nz / length], -1)
    return ((n * 0.5 + 0.5) * 255).astype(np.uint8)


def cavity(height, radius, amount):
    """Darkens hollows (ambient occlusion baked into the colour)."""
    diff = height - blur(height, radius)
    return np.clip(1 + diff * amount, 0.55, 1.1)


def save(name, colour, height, rough, strength):
    if ONLY and name not in ONLY:
        return
    c = np.clip(colour * 255, 0, 255).astype(np.uint8)
    Image.fromarray(c, "RGB").save(os.path.join(OUT, name + "_color.png"))
    Image.fromarray(normal_map(height, strength), "RGB").save(os.path.join(OUT, name + "_normal.png"))
    r = np.clip(rough * 255, 0, 255).astype(np.uint8)
    Image.fromarray(r, "L").save(os.path.join(OUT, name + "_rough.png"))
    print("wrote", name)


def grey(v, tint=(1.0, 1.0, 1.0)):
    return v[..., None] * np.array(tint)[None, None, :]


def voronoi(cells, seed, jitter=0.85):
    """Seamless Voronoi on an N x N tile: per-pixel id, F1 and F2 distances (px)."""
    rng = np.random.default_rng(seed)
    step = N / cells
    pts = []
    for j in range(cells):
        for i in range(cells):
            pts.append(((i + 0.5 + (rng.random() - 0.5) * jitter) * step, (j + 0.5 + (rng.random() - 0.5) * jitter) * step))
    pts = np.array(pts)
    tiled, ids = [], []
    for oy in (-N, 0, N):
        for ox in (-N, 0, N):
            tiled.append(pts + [ox, oy])
            ids.append(np.arange(len(pts)))
    tree = cKDTree(np.concatenate(tiled))
    ids = np.concatenate(ids)
    yy, xx = np.mgrid[0:N, 0:N]
    q = np.stack([xx.ravel() + 0.5, yy.ravel() + 0.5], -1)
    d, k = tree.query(q, k=2)
    return ids[k[:, 0]].reshape(N, N), d[:, 0].reshape(N, N), d[:, 1].reshape(N, N), len(pts)


def cracks(seed, count, length, wobble=0.6):
    """Thin wandering hairline cracks as a 0..1 mask (seamless)."""
    rng = np.random.default_rng(seed)
    m = np.zeros((N, N))
    for _ in range(count):
        x, y = rng.uniform(0, N, 2)
        a = rng.uniform(0, 2 * math.pi)
        for _ in range(int(length)):
            a += rng.normal(0, wobble * 0.3)
            x, y = (x + math.cos(a)) % N, (y + math.sin(a)) % N
            m[int(y), int(x)] = 1
    return np.clip(blur(m, 0.6) * 3, 0, 1)


# ---------------------------------------------------------------- materials

def brick():
    """Stretcher-bond red brick: 24 courses of 8, every brick its own shade,
    rounded arrises, chipped corners, pitted faces and recessed lime mortar."""
    rng = np.random.default_rng(1)
    rows, per = 24, 8
    rh, bw, mortar = N / rows, N / per, 5.0
    yy, xx = np.mgrid[0:N, 0:N].astype(float)
    row = np.floor(yy / rh).astype(int)
    ly = yy - row * rh
    shifted = (xx + (row % 2) * bw / 2) % N
    col = np.floor(shifted / bw).astype(int)
    lx = shifted - col * bw
    bid = row * per + col
    edge = np.minimum.reduce([lx, bw - lx, ly, rh - ly]) - mortar / 2
    count = rows * per
    palette = np.array([[150, 62, 45], [168, 80, 56], [136, 56, 42], [178, 98, 70], [122, 50, 40], [160, 92, 72], [145, 70, 52], [185, 110, 80]]) / 255
    pick = rng.integers(0, len(palette), count)
    shade = rng.uniform(0.86, 1.1, count)
    burnt = rng.random(count) < 0.08
    tone = palette[pick] * shade[:, None]
    tone[burnt] = np.array([95, 45, 40]) / 255 * rng.uniform(0.9, 1.1, (burnt.sum(), 1))
    speck = noise(N, N, 64, 2, seed=2)
    mottle = noise(N, N, 16, 3, seed=3)
    grad = (lx / bw - 0.5) * rng.uniform(-0.12, 0.12, count)[bid]
    colour = tone[bid] * (0.88 + 0.2 * mottle[..., None] + grad[..., None]) * (0.92 + 0.12 * speck[..., None])
    # chipped arrises: the edge wanders in a bit
    chip = (noise(N, N, 48, 3, seed=4) - 0.5) * 3.5
    inside = edge + chip > 0
    face = np.clip((edge + chip) / 3.5, 0, 1)
    face = np.sqrt(face)
    pits = (noise(N, N, 96, 2, seed=5) > 0.78) * 0.08
    height = np.where(inside, 0.55 + 0.45 * face - pits + 0.04 * mottle, 0.25 + 0.08 * noise(N, N, 128, 2, seed=6))
    mortar_c = np.array([0.74, 0.71, 0.66]) * (0.85 + 0.25 * noise(N, N, 80, 3, seed=7))[..., None]
    colour = np.where(inside[..., None], colour, mortar_c)
    # soot and weathering, darker towards the bottom of the tile
    colour *= (0.92 + 0.08 * noise(N, N, 3, 3, seed=8))[..., None]
    colour *= cavity(height, 3, 1.4)[..., None]
    rough = np.where(inside, 0.78 + 0.12 * speck, 0.95)
    save("brick", colour, height, rough, 6)


def stone():
    """Dressed limestone: courses of different heights, blocks of different
    lengths, each stone its own tone with tooling, pitting and a few stains."""
    rng = np.random.default_rng(11)
    heights = []
    while sum(heights) < N - 140:
        heights.append(int(rng.choice([96, 112, 128, 144])))
    heights.append(N - sum(heights))
    height = np.zeros((N, N))
    colour = np.zeros((N, N, 3))
    edgefield = np.zeros((N, N))
    y0 = 0
    sid = 0
    mott = noise(N, N, 12, 4, seed=12)
    fine = noise(N, N, 128, 2, seed=13)
    for h in heights:
        widths = []
        while sum(widths) < N - 300:
            widths.append(int(rng.uniform(150, 300)))
        widths.append(N - sum(widths))
        x0 = int(rng.uniform(0, N))
        for w in widths:
            tone = rng.uniform(0.78, 1.02)
            warm = rng.uniform(-0.04, 0.04)
            tint = np.array([1 + warm, 1, 1 - warm]) * tone
            ys = np.arange(y0, y0 + h)
            xs = (np.arange(x0, x0 + w)) % N
            ly = (ys - y0)[:, None].astype(float)
            lx = np.arange(w)[None, :].astype(float)
            lx, ly = np.broadcast_arrays(lx, ly)
            e = np.minimum.reduce([lx + 0.5, w - lx - 0.5, ly + 0.5, h - ly - 0.5])
            edgefield[np.ix_(ys, xs)] = e
            colour[np.ix_(ys, xs)] = tint
            height[np.ix_(ys, xs)] = rng.uniform(-0.05, 0.05) + (lx / w - 0.5) * rng.uniform(-0.06, 0.06) + (ly / h - 0.5) * rng.uniform(-0.06, 0.06)
            x0 = (x0 + w) % N
            sid += 1
        y0 += h
    chip = (noise(N, N, 40, 3, seed=14) - 0.5) * 6
    inside = edgefield + chip > 4
    bevel = np.clip((edgefield + chip - 4) / 6, 0, 1) ** 0.6
    height = np.where(inside, 0.6 + 0.3 * bevel + height + 0.06 * mott + 0.03 * fine, 0.2 + 0.05 * fine)
    colour = colour * (0.84 + 0.2 * mott[..., None]) * (0.94 + 0.1 * fine[..., None])
    joint = np.array([0.66, 0.64, 0.6])
    colour = np.where(inside[..., None], colour, joint[None, None, :] * (0.9 + 0.1 * fine[..., None]))
    # lichen and rain stains
    lichen = np.clip((noise(N, N, 10, 4, seed=15) - 0.68) * 5, 0, 1)
    colour = colour * (1 - lichen[..., None] * 0.25) + lichen[..., None] * np.array([0.55, 0.6, 0.45]) * 0.25
    colour *= cavity(height, 4, 1.2)[..., None]
    rough = np.where(inside, 0.8 + 0.12 * fine, 0.95)
    save("stone", colour * 0.98, height, rough, 5)


def cobble():
    ids, f1, f2, count = voronoi(14, 21, 0.8)
    rng = np.random.default_rng(22)
    tone = rng.uniform(0.7, 1.05, count)
    hue = rng.uniform(-0.05, 0.05, count)
    gap = f2 - f1
    dome = np.clip(gap / 10, 0, 1) ** 0.5
    rim = gap > 2.5
    fine = noise(N, N, 96, 2, seed=23)
    height = np.where(rim, 0.35 + 0.6 * dome * (1 - 0.3 * np.clip(f1 / 40, 0, 1)) + 0.04 * fine, 0.1)
    t = tone[ids]
    colour = np.stack([t * (1 + hue[ids]), t, t * (1 - hue[ids])], -1) * (0.9 + 0.15 * fine[..., None])
    colour = np.where(rim[..., None], colour, np.array([0.35, 0.33, 0.3]))
    colour *= cavity(height, 4, 1.6)[..., None]
    rough = np.where(rim, 0.55 + 0.25 * (1 - dome), 0.98)
    save("cobble", colour * 0.95, height, rough, 7)


def slate():
    """Roof slates: 16 courses, each slate lifting towards its bottom edge,
    with gaps, chipped tails and a few odd ones out."""
    rng = np.random.default_rng(31)
    rows, per = 16, 12
    rh, sw = N / rows, N / per
    yy, xx = np.mgrid[0:N, 0:N].astype(float)
    row = np.floor(yy / rh).astype(int)
    ly = yy - row * rh
    shifted = (xx + (row % 2) * sw / 2) % N
    col = np.floor(shifted / sw).astype(int)
    lx = shifted - col * sw
    sid = row * per + col
    count = rows * per
    tone = rng.uniform(0.75, 1.05, count)
    tone[rng.random(count) < 0.06] *= 0.8
    tail = (noise(N, N, 64, 2, seed=32) - 0.5) * 3
    gap = np.minimum(lx, sw - lx)
    inside = (gap > 1.6) & (ly < rh - 1.5 + tail)
    fine = noise(N, N, 128, 2, seed=33)
    streak = noise(N, N, 4, 3, seed=34)
    height = np.where(inside, 0.3 + 0.6 * (ly / rh) + 0.04 * fine, 0.15 + 0.2 * (ly / rh))
    colour = grey(tone[sid] * (0.85 + 0.15 * streak) * (0.95 + 0.08 * fine), (0.95, 0.98, 1.04))
    colour = np.where(inside[..., None], colour, colour * 0.45)
    colour *= cavity(height, 2.5, 1.5)[..., None]
    rough = np.where(inside, 0.5 + 0.2 * fine + 0.1 * streak, 0.9)
    save("slate", colour, height, rough, 6)


def clay():
    """Clay pantiles: a rolling S profile across, overlapping courses, every
    tile its own fired shade, with moss in the hollows."""
    rng = np.random.default_rng(41)
    rows, per = 14, 10
    rh, tw = N / rows, N / per
    yy, xx = np.mgrid[0:N, 0:N].astype(float)
    row = np.floor(yy / rh).astype(int)
    ly = yy - row * rh
    col = np.floor(xx / tw).astype(int)
    lx = xx - col * tw
    tid = row * per + col
    count = rows * per
    tone = rng.uniform(0.78, 1.08, count)
    profile = np.sin(lx / tw * 2 * math.pi) * 0.5 + 0.5
    fine = noise(N, N, 128, 2, seed=42)
    height = 0.25 + 0.4 * profile + 0.35 * (ly / rh) + 0.03 * fine
    lip = ly > rh - 3
    height = np.where(lip, height - 0.3, height)
    colour = grey(tone[tid] * (0.9 + 0.12 * fine) * (0.85 + 0.15 * profile), (1.05, 1.0, 0.94))
    moss = np.clip((noise(N, N, 8, 4, seed=43) - 0.6) * 4, 0, 1) * (1 - profile)
    colour = colour * (1 - moss[..., None] * 0.5) + moss[..., None] * np.array([0.45, 0.5, 0.3]) * 0.5
    colour *= cavity(height, 3, 1.3)[..., None]
    rough = 0.7 + 0.15 * fine + 0.1 * moss
    save("clay", colour, height, rough, 6)


def render():
    """Painted render: trowel marks, a slight orange-peel and hairline cracks."""
    big = noise(N, N, 6, 4, seed=51)
    fine = noise(N, N, 160, 2, seed=52)
    trowel = noise(N, N // 1, 24, 3, seed=53)
    trowel = blur(trowel, (1, 6))
    crack = cracks(54, 3, 160) * 0.6
    height = 0.5 + 0.08 * big + 0.12 * trowel + 0.05 * fine - 0.3 * crack
    colour = grey(0.86 + 0.08 * big + 0.04 * trowel + 0.03 * fine) * (1 - 0.15 * crack[..., None])
    colour *= cavity(height, 2, 1.0)[..., None]
    rough = 0.85 + 0.08 * fine
    save("render", colour, height, rough, 3)


def paving():
    """Concrete flags: 4 x 4 slabs, each its own shade and tilt, chipped
    corners, the odd crack, and grit in the joints."""
    rng = np.random.default_rng(61)
    per = 4
    sw = N / per
    yy, xx = np.mgrid[0:N, 0:N].astype(float)
    row = np.floor(yy / sw).astype(int)
    shifted = (xx + (row % 2) * sw / 2) % N
    col = np.floor(shifted / sw).astype(int)
    lx, ly = shifted - col * sw, yy - row * sw
    sid = row * per + col
    count = per * per
    tone = rng.uniform(0.82, 1.03, count)
    tx, ty = rng.uniform(-0.08, 0.08, count), rng.uniform(-0.08, 0.08, count)
    edge = np.minimum.reduce([lx, sw - lx, ly, sw - ly])
    chip = (noise(N, N, 32, 3, seed=62) - 0.5) * 5
    inside = edge + chip > 3
    fine = noise(N, N, 160, 2, seed=63)
    mott = noise(N, N, 10, 4, seed=64)
    crack = cracks(65, 4, 220)
    bev = np.clip((edge + chip - 3) / 4, 0, 1)
    height = np.where(inside, 0.6 + 0.2 * bev + tx[sid] * (lx / sw - 0.5) + ty[sid] * (ly / sw - 0.5) + 0.03 * fine - 0.25 * crack, 0.2)
    colour = grey(tone[sid] * (0.86 + 0.14 * mott) * (0.94 + 0.08 * fine))
    colour = np.where(inside[..., None], colour * (1 - 0.3 * crack[..., None]), np.array([0.45, 0.43, 0.4]))
    gum = (noise(N, N, 64, 2, seed=66) > 0.82) * (noise(N, N, 200, 1, seed=67) > 0.6)
    colour = np.where(gum[..., None] & inside[..., None], colour * 0.82, colour)
    colour *= cavity(height, 3, 1.3)[..., None]
    rough = np.where(inside, 0.82 + 0.1 * fine, 0.95)
    save("paving", colour, height, rough, 5)


def asphalt():
    """Road surface: aggregate chips, worn patches, a patched trench and
    fine cracks."""
    fine = noise(N, N, 256, 1, seed=71)
    mid = noise(N, N, 64, 2, seed=72)
    big = noise(N, N, 4, 4, seed=73)
    rng = np.random.default_rng(74)
    chips = np.zeros((N, N))
    for _ in range(9000):
        x, y = rng.integers(0, N, 2)
        r = rng.integers(1, 3)
        chips[max(0, y - r) : y + r, max(0, x - r) : x + r] = rng.uniform(-1, 1)
    crack = cracks(75, 6, 300, 0.9)
    height = 0.5 + 0.15 * chips + 0.1 * mid - 0.3 * crack
    colour = grey(0.62 + 0.18 * big + 0.12 * chips + 0.06 * fine) * (1 - 0.35 * crack[..., None])
    worn = np.clip((noise(N, N, 3, 3, seed=76) - 0.5) * 2, 0, 1)
    colour *= (1 - 0.1 * worn)[..., None]  # darker, smoother wheel tracks
    colour *= cavity(height, 1.5, 1.2)[..., None]
    rough = 0.82 + 0.1 * fine - 0.08 * (chips > 0.5)
    save("asphalt", colour, height, rough, 4)


def grass():
    """Lawn: clumps of blades in several greens, drier yellow patches and the
    odd clover leaf. Colour is a light green-grey so the part's colour shows."""
    rng = np.random.default_rng(81)
    big = noise(N, N, 5, 4, seed=82)
    dry = np.clip((noise(N, N, 7, 4, seed=83) - 0.55) * 3, 0, 1)
    img = np.zeros((N, N))
    hue = np.zeros((N, N))
    height = np.zeros((N, N))
    for _ in range(60000):
        x, y = rng.uniform(0, N, 2)
        ln = rng.uniform(6, 16)
        a = -math.pi / 2 + rng.normal(0, 0.45)
        v = rng.uniform(0.6, 1.1)
        hh = rng.uniform(0.4, 1)
        for t in np.linspace(0, 1, int(ln)):
            px, py = int(x + math.cos(a) * ln * t) % N, int(y + math.sin(a) * ln * t) % N
            img[py, px] = v * (0.75 + 0.25 * t)
            height[py, px] = max(height[py, px], hh * t)
            hue[py, px] = rng.uniform(-1, 1) if t == 0 else hue[py, px]
    base = blur(img, 0.5)
    shade = 0.55 + 0.5 * base + 0.15 * big
    g = np.stack([shade * (0.92 + 0.2 * dry), shade * 1.02, shade * (0.85 - 0.1 * dry)], -1)
    height = blur(height, 0.6) + 0.2 * big
    g *= cavity(height, 3, 1.5)[..., None]
    rough = 0.9 + 0.08 * dry
    save("grass", np.clip(g, 0, 1), height, rough, 4)


def hedge():
    """Clipped privet: overlapping small leaves with deep gaps between."""
    rng = np.random.default_rng(91)
    colour = np.full((N, N, 3), 0.42)
    height = np.zeros((N, N))
    yy, xx = np.mgrid[-8:9, -8:9]
    for _ in range(26000):
        x, y = rng.integers(0, N, 2)
        r = rng.uniform(3, 7)
        a = rng.uniform(0, math.pi)
        u = (xx * math.cos(a) + yy * math.sin(a)) / r
        v = (-xx * math.sin(a) + yy * math.cos(a)) / (r * 0.5)
        m = (u * u + v * v) < 1
        dome = np.sqrt(np.clip(1 - u * u - v * v, 0, 1))
        hh = rng.uniform(0.3, 1)
        tone = rng.uniform(0.55, 1.0)
        ys, xs = (y + yy[m]) % N, (x + xx[m]) % N
        top = hh + 0.15 * dome[m]
        upd = top > height[ys, xs]
        height[ys[upd], xs[upd]] = top[upd]
        colour[ys[upd], xs[upd]] = np.array([0.95, 1.15, 0.88]) * tone * (0.75 + 0.35 * dome[m][upd])[:, None]
    colour *= cavity(height, 4, 1.8)[..., None]
    rough = 0.75 + 0.2 * (1 - height)
    save("hedge", np.clip(colour, 0, 1), height, rough, 7)


def sand():
    warp = noise(N, N, 3, 3, seed=101)
    yy, xx = np.mgrid[0:N, 0:N].astype(float)
    ripple = np.sin((yy + warp * 120) / N * 2 * math.pi * 14 + xx / N * 2 * math.pi * 2) * 0.5 + 0.5
    grains = noise(N, N, 256, 1, seed=102)
    big = noise(N, N, 5, 4, seed=103)
    rng = np.random.default_rng(104)
    pebbles = np.zeros((N, N))
    for _ in range(140):
        x, y = rng.integers(0, N, 2)
        r = rng.integers(2, 5)
        pebbles[max(0, y - r) : y + r, max(0, x - r) : x + r] = rng.uniform(0.5, 1.2)
    height = 0.35 * ripple + 0.15 * grains + 0.2 * big + 0.3 * pebbles
    colour = grey(0.86 + 0.08 * big + 0.08 * grains - 0.05 * ripple, (1.02, 1.0, 0.95))
    colour = np.where(pebbles[..., None] > 0, colour * 0.75, colour)
    rough = 0.92 + 0.06 * grains
    save("sand", colour, height, rough, 3)


def planks():
    """Deck boards: eight boards across, long grain, staggered butt joints,
    nail heads, a knot now and then and dark gaps."""
    rng = np.random.default_rng(111)
    per = 8
    bw = N / per
    yy, xx = np.mgrid[0:N, 0:N].astype(float)
    board = np.floor(yy / bw).astype(int)
    ly = yy - board * bw
    joint = rng.uniform(0, N, per)
    seg = ((xx - joint[board]) % N) < N / 2
    pid = board * 2 + seg
    tone = rng.uniform(0.78, 1.05, per * 2)
    grain = noise(N, N // 1, 6, 4, seed=112)
    grain = np.sin((ly + grain * 60 + noise(N, N, 2, 2, seed=113) * 80) * 0.6) * 0.5 + 0.5
    streak = blur(noise(N, N, 128, 2, seed=114), (0.5, 12))
    gap = np.minimum(ly, bw - ly) < 2.5
    butt = (((xx - joint[board]) % (N / 2)) < 2.5)
    edge = gap | butt
    height = np.where(edge, 0.1, 0.6 + 0.08 * grain + 0.1 * streak + 0.1 * np.clip(np.minimum(ly, bw - ly) / 10, 0, 1))
    colour = grey(tone[pid] * (0.78 + 0.14 * grain + 0.14 * streak), (1.06, 1.0, 0.9))
    for _ in range(14):  # knots
        cx, cy = rng.uniform(0, N), rng.uniform(0, N)
        d = np.sqrt(((xx - cx + N / 2) % N - N / 2) ** 2 / 4 + ((yy - cy + N / 2) % N - N / 2) ** 2)
        colour *= (1 - 0.35 * np.exp(-d / 5))[..., None]
    # nail heads near each butt joint
    for b in range(per):
        for j in (joint[b], (joint[b] + N / 2) % N):
            for dy in (bw * 0.25, bw * 0.75):
                x, y = int(j + 8) % N, int(b * bw + dy)
                colour[y - 2 : y + 3, x - 2 : x + 3] = 0.3
                height[y - 2 : y + 3, x - 2 : x + 3] = 0.55
    colour = np.where(edge[..., None], colour * 0.35, colour)
    colour *= cavity(height, 2, 1.2)[..., None]
    rough = np.where(edge, 0.95, 0.7 + 0.15 * streak)
    save("planks", colour, height, rough, 5)


def wood():
    grain = noise(N, N, 3, 4, seed=121)
    rings = np.sin((np.mgrid[0:N, 0:N][0] + grain * 200) * 0.35) * 0.5 + 0.5
    streak = blur(noise(N, N, 160, 2, seed=122), (0.5, 10))
    height = 0.5 + 0.1 * rings + 0.15 * streak
    colour = grey(0.8 + 0.1 * rings + 0.12 * streak, (1.05, 1.0, 0.92))
    rough = 0.55 + 0.2 * streak
    save("wood", colour, height, rough, 2)


def concrete():
    big = noise(N, N, 5, 4, seed=131)
    fine = noise(N, N, 200, 2, seed=132)
    rng = np.random.default_rng(133)
    pores = np.zeros((N, N))
    for _ in range(2500):
        x, y = rng.integers(0, N, 2)
        pores[y, x] = 1
    pores = np.clip(blur(pores, 0.8) * 6, 0, 1)
    stain = np.clip((noise(N, N, 6, 4, seed=134) - 0.6) * 3, 0, 1)
    height = 0.5 + 0.1 * big + 0.06 * fine - 0.3 * pores
    colour = grey(0.84 + 0.1 * big + 0.05 * fine - 0.2 * stain) * (1 - 0.4 * pores[..., None])
    rough = 0.85 + 0.1 * fine
    save("concrete", colour, height, rough, 3)


def metal():
    """Painted iron: a slight orange-peel, a few chips and rust-dark specks."""
    peel = noise(N, N, 220, 2, seed=141)
    big = noise(N, N, 6, 4, seed=142)
    chips = (noise(N, N, 90, 2, seed=143) > 0.9).astype(float)
    height = 0.5 + 0.05 * peel - 0.2 * chips
    colour = grey(0.9 + 0.05 * big + 0.03 * peel) * (1 - 0.25 * chips[..., None])
    rough = 0.38 + 0.12 * big + 0.4 * chips
    save("metal", colour, height, rough, 2)


def earth():
    big = noise(N, N, 6, 5, seed=151)
    clods = noise(N, N, 48, 3, seed=152)
    rng = np.random.default_rng(153)
    stones = np.zeros((N, N))
    for _ in range(400):
        x, y = rng.integers(0, N, 2)
        r = rng.integers(2, 6)
        stones[max(0, y - r) : y + r, max(0, x - r) : x + r] = rng.uniform(0.5, 1)
    height = 0.4 * clods + 0.2 * big + 0.4 * stones
    colour = grey(0.72 + 0.2 * clods + 0.1 * big)
    colour = np.where(stones[..., None] > 0, colour * (0.75 + 0.2 * stones[..., None]), colour)
    colour *= cavity(height, 3, 1.5)[..., None]
    rough = 0.95 - 0.2 * (stones > 0)
    save("earth", np.clip(colour, 0, 1), height, rough, 5)


def granite():
    rng = np.random.default_rng(161)
    fine = noise(N, N, 300, 1, seed=162)
    c = np.full((N, N, 3), 0.78)
    flecks = rng.random((N, N))
    c[flecks < 0.18] = [0.35, 0.35, 0.37]
    c[(flecks > 0.18) & (flecks < 0.26)] = [0.92, 0.88, 0.86]
    c[(flecks > 0.26) & (flecks < 0.3)] = [0.8, 0.66, 0.62]
    c = ndimage.uniform_filter(c, (2, 2, 1), mode="wrap")
    height = 0.5 + 0.1 * fine
    rough = 0.45 + 0.2 * fine
    save("granite", c, height, rough, 1.5)


for fn in [brick, stone, cobble, slate, clay, render, paving, asphalt, grass, hedge, sand, planks, wood, concrete, metal, earth, granite]:
    if not ONLY or fn.__name__ in ONLY:
        fn()


def cotton():
    """Plain-weave cotton: tiny over-under threads, a little slub and fuzz."""
    yy, xx = np.mgrid[0:N, 0:N].astype(float)
    period = 8
    warp = np.sin(xx / period * 2 * math.pi) * 0.5 + 0.5
    weft = np.sin(yy / period * 2 * math.pi) * 0.5 + 0.5
    over = ((np.floor(xx / period) + np.floor(yy / period)) % 2)
    height = np.where(over > 0, warp, weft) * 0.6 + 0.2 * noise(N, N, 64, 2, seed=171)
    slub = blur(noise(N, N, 128, 2, seed=172), (0.5, 4))
    colour = grey(0.86 + 0.08 * height + 0.06 * slub)
    rough = 0.92 + 0.05 * slub
    save("cotton", colour, height, rough, 2)


def denim():
    """Denim twill: diagonal ribs with paler weft showing, some fading."""
    yy, xx = np.mgrid[0:N, 0:N].astype(float)
    rib = np.sin((xx + yy) / 6 * 2 * math.pi) * 0.5 + 0.5
    fade = noise(N, N, 6, 4, seed=181)
    fleck = noise(N, N, 256, 1, seed=182)
    height = 0.5 + 0.35 * rib + 0.1 * fleck
    colour = grey(0.72 + 0.18 * rib + 0.12 * fade + 0.08 * fleck)
    rough = 0.88 + 0.08 * fleck
    save("denim", colour, height, rough, 2.5)


for fn in [cotton, denim]:
    if not ONLY or fn.__name__ in ONLY:
        fn()
