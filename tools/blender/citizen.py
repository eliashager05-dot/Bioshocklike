"""Builds, rigs and animates the residents of Vesperine. They wear smooth porcelain "evening faces".
Run: blender -b --factory-startup -P tools/blender/citizen.py -- assets/models [--kind KIND] [--preview dir]
KIND: woman (gown and flower hat), lady (walking suit), woman_sit (gown on a chair), man (morning coat), worker (apron and cap), boy (cap, for the monument)"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *  # noqa: E402,F403
from kit import bmesh, bpy, finish, Matrix, Vector  # noqa: E402
from humanoid import *  # noqa: E402,F403
from humanoid import parts  # noqa: E402

out = sys.argv[sys.argv.index("--") + 1]
KIND = sys.argv[sys.argv.index("--kind") + 1] if "--kind" in sys.argv else "woman"
MAN = KIND in ("man", "worker", "boy")
SIT = KIND == "woman_sit"
reset()
D = math.radians


# --- tailoring: every garment is a patch of the same body surface, lifted a little ------------------
def surface(rings):
    """rings: [(z, centre y, rx, ry)] upwards. Returns at(z, degrees, lift) -> (point, outward). 90 degrees is the front."""
    def at(z, deg, lift=0.0):
        i = 0
        while i < len(rings) - 2 and z > rings[i + 1][0]:
            i += 1
        a, b = rings[i], rings[i + 1]
        t = min(max((z - a[0]) / (b[0] - a[0]), 0.0), 1.0)
        before, after = rings[max(i - 1, 0)], rings[min(i + 2, len(rings) - 1)]
        v = []
        for k in (1, 2, 3):
            m0 = (b[k] - before[k]) / max(b[0] - before[0], 1e-4) * (b[0] - a[0])
            m1 = (after[k] - a[k]) / max(after[0] - a[0], 1e-4) * (b[0] - a[0])
            v.append((2 * t ** 3 - 3 * t ** 2 + 1) * a[k] + (t ** 3 - 2 * t ** 2 + t) * m0 + (3 * t ** 2 - 2 * t ** 3) * b[k] + (t ** 3 - t ** 2) * m1)
        out_dir = Vector((math.cos(D(deg)), math.sin(D(deg)), 0))
        return Vector((out_dir.x * v[1], v[0] + out_dir.y * v[2], z)) + out_dir * lift, out_dir
    return at


def sheet(name, nu, nv, fn, mat, thick=0.004, closed=False, smooth=50.0):
    """Cloth with thickness. fn(u, v) -> (point, outward), u and v in 0..1. UVs are in metres."""
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    cols = nu if closed else nu + 1
    grid = [[fn(i / nu, j / nv) for i in range(cols)] for j in range(nv + 1)]
    outer = [[bm.verts.new(p) for p, _ in row] for row in grid]
    inner = [[bm.verts.new(p - d * thick) for p, d in row] for row in grid] if thick else None
    middle = grid[nv // 2]
    us = [0.0]
    for i in range(nu):
        us.append(us[-1] + (middle[(i + 1) % cols][0] - middle[i][0]).length)
    vs = [0.0]
    for j in range(nv):
        vs.append(vs[-1] + (grid[j + 1][0][0] - grid[j][0][0]).length)

    def face(a, b, c, d, t):
        if len({a, b, c, d}) == 4:
            f = bm.faces.new((a, b, c, d))
            for loop, w in zip(f.loops, t):
                loop[uv].uv = w

    for j in range(nv):
        for i in range(nu):
            k = (i + 1) % cols
            t = [(us[i], vs[j]), (us[i + 1], vs[j]), (us[i + 1], vs[j + 1]), (us[i], vs[j + 1])]
            face(outer[j][i], outer[j][k], outer[j + 1][k], outer[j + 1][i], t)
            if thick:
                face(inner[j][k], inner[j][i], inner[j + 1][i], inner[j + 1][k], t)
    if thick:
        for j in (0, nv):
            for i in range(nu):
                k = (i + 1) % cols
                face(outer[j][k], outer[j][i], inner[j][i], inner[j][k], [(us[i], vs[j])] * 4)
        if not closed:
            for i in (0, nu):
                for j in range(nv):
                    face(outer[j][i], outer[j + 1][i], inner[j + 1][i], inner[j][i], [(us[i], vs[j])] * 4)
    return finish(name, bm, mat, smooth)


def steps(z, table):
    """Smooth lookup in [(z, value)] sorted upwards."""
    if z <= table[0][0]:
        return table[0][1]
    for (a, x), (b, y) in zip(table, table[1:]):
        if z <= b:
            return x + (y - x) * ramp(z, a, b)
    return table[-1][1]


def around(at, name, z0, z1, mat, weigh, lift=0.0, gap=None, nu=48, nv=16, thick=0.004, wave=None):
    """A garment all the way round, open at the front by gap(z) degrees to each side."""
    def fn(u, v):
        z = z0 + (z1 - z0) * v
        g = gap(z) if gap else 0.0
        deg = 90 + g + (360 - 2 * g) * u
        return at(z, deg, lift + (wave(deg, z) if wave else 0.0))
    return skin(sheet(name, nu, nv, fn, mat, thick, gap is None), weigh)


def patch(at, name, z0, z1, a0, a1, mat, weigh, lift=0.006, nu=8, nv=10, thick=0.004):
    """A piece between two heights and two edges; a0 and a1 may be numbers or functions of z."""
    edge = lambda a, z: a(z) if callable(a) else a
    return skin(sheet(name, nu, nv, lambda u, v: at(z0 + (z1 - z0) * v, edge(a0, z0 + (z1 - z0) * v) * (1 - u) + edge(a1, z0 + (z1 - z0) * v) * u, lift), mat, thick), weigh)


def ruffle(at, name, z0, z1, mat, weigh, lift=0.012, waves=44, depth=0.009, nu=176, a0=0, a1=360):
    whole = a1 - a0 >= 360
    return skin(sheet(name, nu, 3, lambda u, v: at(z0 + (z1 - z0) * v, a0 + (a1 - a0) * u, lift * (1.25 - v * 0.8) + depth * (1.05 - v) * math.sin(u * math.tau * waves)),
                      mat, 0, whole), weigh)


def button(at, z, deg, lift, weigh, mat="brass", r=0.0075):
    p, d = at(z, deg, lift)
    skin(ball("Button", p, (r, r, r), mat, 10, 6), weigh)


def rose(p, facing, r, mat):
    d = Vector(facing).normalized()
    petals = lambda i, a: 1.0 + 0.13 * math.cos(a * 5 + i * 0.7)
    skin(lathe("Rose", p, d, [(r * 0.3, 0), (r, r * 0.35), (r * 0.98, r * 0.5), (r * 0.6, r * 0.32), (r * 0.66, r * 0.72), (r * 0.36, r * 0.5), (r * 0.36, r * 0.85), (0, r * 0.7)], mat, 20, petals), rigid("head"))


def plume(points, width, mat, bone="head", up=(0, 0, 1)):
    """An ostrich feather along a curve: a barbed ribbon with a droop."""
    pts = [Vector(p) for p in points]

    def spot(t):
        a, b, c = pts
        return a * (1 - t) ** 2 + b * 2 * t * (1 - t) + c * t * t

    def fn(u, v):
        d = (spot(min(v + 0.02, 1)) - spot(max(v - 0.02, 0))).normalized()
        side = d.cross(Vector(up)).normalized()
        lift = side.cross(d).normalized()
        s = u * 2 - 1
        w = width * math.sin(math.pi * (0.12 + 0.80 * v)) ** 0.6 * (0.88 + 0.12 * math.cos(v * 75))
        return spot(v) + side * s * w - lift * abs(s) ** 1.6 * w * 0.8 + d * abs(s) * width * 0.4, lift
    skin(sheet("Plume", 6, 40, fn, mat, 0.003), rigid(bone))


def bow(centre, width, height, bone, tails=None):
    """A tied ribbon: two folded loops, a knot and, if wanted, two tails that end at (z, y)."""
    c = Vector(centre)
    for s in (1, -1):
        def loop(u, v, s=s):
            out_ = math.sin(math.pi * u) ** 0.75
            tall = height * (0.34 + 0.66 * out_) * (v * 2 - 1)
            fold = 0.0030 * math.cos(v * math.pi * 5) * (1.1 - out_)
            return c + Vector((s * width * out_ * (1 - 0.07 * abs(v * 2 - 1)), 0.004 + 0.011 * math.sin(math.tau * u) * -1 + fold - 0.012 * out_, tall - 0.006 * out_)), Vector((0, 1, 0))
        skin(sheet("Bow", 22, 10, loop, "ribbon", 0.0012, False, 180), rigid(bone))
        if tails:
            def tail(u, v, s=s):
                z = c.z + (tails[0] - c.z) * v
                w = 0.006 + 0.011 * v
                x = s * (0.004 + 0.022 * v) + (u * 2 - 1) * w
                notch = 0.012 * v * abs(u * 2 - 1)
                return Vector((x, c.y + (tails[1] - c.y) * v ** 0.8 + 0.004 + 0.0025 * math.sin(u * 9 + v * 5), z - notch)), Vector((0, 1, 0))
            skin(sheet("Tail", 8, 14, tail, "ribbon", 0.0012, False, 180), rigid("chest"))
    skin(loft("Knot", [(c + Vector((0, 0.010, -0.013)), 0.007, 0.006), (c + Vector((0, 0.012, -0.007)), 0.0095, 0.009), (c + Vector((0, 0.012, 0.007)), 0.0095, 0.009), (c + Vector((0, 0.010, 0.013)), 0.007, 0.006)], "ribbon", 20, lambda i, a: 1 + 0.07 * math.cos(a * 6)), rigid(bone))


def dense(rings, k=4):
    """More rings along the same smooth course, for cloth that bends."""
    result = []
    get = lambda i: rings[min(max(i, 0), len(rings) - 1)]
    mix = lambda a, b, c, d, t: 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)
    for i in range(len(rings) - 1):
        for j in range(k):
            t = j / k
            q = [get(i + o) for o in (-1, 0, 1, 2)]
            result.append((tuple(mix(*(r[0][n] for r in q), t) for n in range(3)), mix(*(r[1] for r in q), t), mix(*(r[2] for r in q), t)))
    return result + [rings[-1]]


def crease(i, a):
    """Slanting wrinkles, as arms make in cloth."""
    return 1 + 0.022 * math.sin(i * 0.95 + math.cos(a) * 2.6) + 0.012 * math.sin(i * 1.7 - a * 2)


def gown(co):
    legs = ramp(co.z, 1.02, 0.55) * 0.75
    if legs <= 0:
        return spine(co)
    right = ramp(co.x, -0.13, 0.13)
    return {"hips": 1 - legs, "thigh.R": legs * right, "thigh.L": legs * (1 - right)}


def seated(co):
    return spine(co) if co.z > 1.03 else {"hips": 1.0}


# --- clothes ----------------------------------------------------------------------------------------
if MAN:
    body = surface([(0.90, -0.004, 0.150, 0.122), (1.04, 0, 0.148, 0.112), (1.18, 0.002, 0.158, 0.118), (1.32, 0.006, 0.178, 0.130), (1.42, 0.002, 0.186, 0.120),
                    (1.49, -0.004, 0.160, 0.098), (1.54, -0.004, 0.098, 0.078), (1.58, 0, 0.066, 0.066)])
    skin(loft("Pelvis", [((0, 0, 0.80), 0.10, 0.09), ((0, 0, 0.88), 0.158, 0.125), ((0, 0, 1.0), 0.150, 0.114), ((0, 0, 1.08), 0.146, 0.110)], "trousers", 32), rigid("hips"))
    if KIND == "man":
        skin(sheet("Shirt", 72, 14, lambda u, v: body(1.12 + 0.45 * v, 48 + 84 * u, 0.0018 * abs(math.cos(u * 14 * math.pi))), "shirt", 0.004, False, 80), spine)
        vee = lambda z: steps(z, [(1.25, 0.5), (1.50, 30)])
        around(body, "Vest", 0.99, 1.50, "silk", spine, 0.007, vee, 48, 16)
        for i in range(5):
            button(body, 1.03 + i * 0.05, 90, 0.013, spine)
        skin(tube("Chain", [body(1.13, 108, 0.012)[0], body(1.095, 99, 0.017)[0], body(1.09, 92, 0.017)[0], body(1.12, 84, 0.013)[0]], 0.0032, "brass", 6), spine)
        outer = surface([(0.60, -0.030, 0.224, 0.186), (0.74, -0.020, 0.214, 0.172), (0.92, -0.008, 0.196, 0.150), (1.06, 0, 0.164, 0.127), (1.18, 0.003, 0.172, 0.131), (1.32, 0.007, 0.194, 0.144),
                         (1.42, 0.003, 0.200, 0.133), (1.49, -0.003, 0.172, 0.110), (1.54, -0.004, 0.110, 0.090), (1.57, -0.002, 0.082, 0.080)])
        front = lambda z: steps(z, [(0.60, 96), (0.92, 46), (1.08, 16), (1.20, 17), (1.50, 31), (1.57, 38)])  # Cut away over the thighs.
        folds = lambda deg, z: 0.010 * ramp(z, 1.0, 0.6) * math.cos(D(deg) * 7)
        around(outer, "Coat", 0.60, 1.565, "linen", coat, 0.0, front, 56, 30, 0.007, folds)
        for s in (1, -1):
            width = lambda z: steps(z, [(1.10, 1), (1.36, 23), (1.44, 27), (1.445, 17), (1.56, 24)])
            patch(outer, "Lapel", 1.10, 1.56, lambda z: 90 - s * (front(z) - 1), lambda z: 90 - s * (front(z) + width(z)), "cape", spine, 0.010, 6, 22, 0.006)
            patch(outer, "Flap", 0.955, 1.0, 90 - s * 62, 90 - s * 100, "linen", coat, 0.010, 8, 2, 0.006)
            for z in (1.06, 1.12):
                button(outer, z, 90 - s * (front(z) + 9), 0.006, spine, "brass", 0.009)
            for z in (0.99, 1.02):
                button(outer, z, 270 - s * 14, 0.006, spine, "brass", 0.009)
        patch(outer, "Hanky", 1.345, 1.40, 128, 146, "shirt", spine, 0.008, 6, 3)
        rose(outer(1.45, 48, 0.014)[0], (0.5, 0.9, 0.2), 0.020, "paint")
        parts[-1].vertex_groups.clear()
        skin(parts.pop(), rigid("chest"))
        skin(loft("Ascot", [((0, 0.066, 1.565), 0.022, 0.016), ((0, 0.084, 1.53), 0.034, 0.020), ((0, 0.112, 1.46), 0.040, 0.018), ((0, 0.128, 1.38), 0.030, 0.012), ((0, 0.128, 1.32), 0.012, 0.008)], "ribbon", 20,
                  lambda i, a: 1 + 0.06 * math.cos(a * 6)), rigid("chest"))
        skin(ball("Pin", (0, 0.112, 1.505), (0.008, 0.006, 0.008), "brass", 12, 8), rigid("chest"))
        around(outer, "CoatCollar", 1.535, 1.60, "cape", rigid("chest"), 0.008, lambda z: 62, 30, 5, 0.007)
    else:
        around(body, "Shirt", 0.98, 1.575, "shirt", spine, 0.0, None, 180, 18, 0, lambda deg, z: 0.0020 * abs(math.cos((deg - 90) * 0.105)) if abs((deg + 180) % 360 - 270) < 42 else 0.0)
        for i in range(5):
            button(body, 1.24 + i * 0.055, 90, 0.004, spine, "black", 0.0055)
        vee = lambda z: steps(z, [(1.10, 0.5), (1.24, 8), (1.44, 32), (1.50, 50)])
        around(body, "Vest", 0.96, 1.485, "linen", spine, 0.009, vee, 48, 18, 0.005, lambda deg, z: 0.0)
        for i in range(4):
            button(body, 0.995 + i * 0.045, 90, 0.014, spine)
        if KIND == "worker":
            apron = surface([(0.42, 0.010, 0.215, 0.175), (0.70, 0.004, 0.204, 0.160), (0.94, 0, 0.190, 0.142), (1.05, 0, 0.162, 0.126), (1.30, 0.006, 0.192, 0.146)])
            skin(sheet("Apron", 30, 24, lambda u, v: apron(0.42 + 0.62 * v, 20 + 140 * u, 0.006 * (1 - v) * math.cos(u * 30)), "shirt", 0.004), coat)
            around(apron, "Strings", 1.02, 1.05, "cape", spine, 0.004, None, 48, 2)
            patch(apron, "Pocket", 0.74, 0.90, 66, 114, "cape", coat, 0.008, 10, 4)
            bow((0, 0.090, 1.545), 0.062, 0.021, "chest")
            for s in (1, -1):
                skin(tube("Loop", [(0, -0.130, 1.035), (s * 0.05, -0.150, 1.06), (s * 0.085, -0.145, 1.02), (s * 0.03, -0.138, 1.025)], 0.010, "cape", 8), spine)
                skin(tube("End", [(0, -0.132, 1.035), (s * 0.03, -0.158, 0.94), (s * 0.045, -0.172, 0.84)], [0.010, 0.014, 0.018], "cape", 8), coat)
else:
    body = surface([(0.98, -0.006, 0.140, 0.122), (1.05, 0, 0.116, 0.100), (1.11, 0.002, 0.110, 0.093), (1.20, 0.008, 0.126, 0.108), (1.30, 0.016, 0.148, 0.132), (1.36, 0.014, 0.152, 0.130),
                    (1.44, 0.002, 0.150, 0.104), (1.50, -0.002, 0.118, 0.082), (1.54, 0, 0.066, 0.060), (1.58, 0.002, 0.047, 0.048)])
    weight = seated if SIT else gown
    if SIT:
        fold = lambda i, a: 1.0 + 0.012 * i * math.cos(a * 9 + 0.6)
        skin(loft("Skirt", [((0, -0.010, 1.10), 0.112, 0.096), ((0, 0.0, 1.03), 0.150, 0.130), ((0, 0.06, 0.965), 0.190, 0.120), ((0, 0.20, 0.945), 0.205, 0.095), ((0, 0.38, 0.945), 0.205, 0.090),
                            ((0, 0.49, 0.915), 0.205, 0.100), ((0, 0.545, 0.82), 0.215, 0.105), ((0, 0.56, 0.68), 0.235, 0.130), ((0, 0.565, 0.53), 0.262, 0.165)], "linen", 72, fold), seated)
        hem = surface([(0.50, 0.565, 0.262, 0.165), (0.62, 0.563, 0.248, 0.148), (0.72, 0.56, 0.236, 0.130)])
        ruffle(hem, "Hem", 0.515, 0.58, "shirt", seated)
        ruffle(hem, "Hem2", 0.575, 0.635, "silk", seated)
    else:
        skirt = surface([(0.02, -0.055, 0.330, 0.335), (0.20, -0.048, 0.290, 0.290), (0.42, -0.034, 0.240, 0.235), (0.66, -0.022, 0.200, 0.190), (0.86, -0.014, 0.176, 0.160), (0.98, -0.006, 0.150, 0.132), (1.08, 0, 0.114, 0.098)])
        pleats = lambda deg, z: 0.026 * ramp(z, 0.95, 0.1) * math.cos(D(deg) * 13 + 0.3) + 0.012 * ramp(z, 0.8, 0.1) * math.cos(D(deg) * 5)
        around(skirt, "Skirt", 0.02, 1.085, "linen", gown, 0.0, None, 104, 22, 0, pleats)
        if KIND == "woman":
            ruffle(skirt, "Hem", 0.02, 0.10, "shirt", gown, 0.024)
            ruffle(skirt, "Hem2", 0.095, 0.17, "silk", gown, 0.022)
            low = lambda deg: 0.50 + 0.17 * abs(math.sin(D(deg - 90) * 1.5)) - 0.10 * ramp(math.sin(D(deg)), 0.0, -1.0)
            over = lambda u, v, k=0.0: skirt(low(360 * u) + (1.075 - low(360 * u)) * v, 360 * u, 0.020 + 0.016 * (1 - v) * math.cos(u * math.tau * 9) + 0.014 * math.sin(v * math.pi) * abs(math.sin(D(360 * u - 90) * 1.5)))
            skin(sheet("Overskirt", 96, 14, over, "silk", 0.004, True), gown)
            skin(sheet("Lace", 176, 2, lambda u, v: skirt(low(360 * u) - 0.045 * (1 - v), 360 * u, 0.026 + 0.008 * math.sin(u * math.tau * 44)), "shirt", 0, True), gown)
            for deg in (30, 150, 270):  # Where the drapery is caught up.
                p, d = skirt(low(deg) + 0.02, deg, 0.045)
                rose(p, d, 0.034, "paint")
                skin(parts.pop(), gown)
        else:
            for z in (0.14, 0.20, 0.24):
                around(skirt, "Band", z, z + (0.045 if z < 0.15 else 0.016), "cape", gown, 0.005, None, 104, 2, 0.003, pleats)
    if KIND == "lady":
        patch(body, "Blouse", 1.10, 1.56, 45, 135, "shirt", spine, 0.004, 18, 16)
        ruffle(body, "Jabot", 1.22, 1.27, "shirt", spine, 0.014, 5, 0.007, 40, 80, 100)
        ruffle(body, "Jabot2", 1.27, 1.33, "shirt", spine, 0.014, 5, 0.007, 40, 74, 106)
        jacket = surface([(0.86, -0.014, 0.206, 0.186), (0.96, -0.008, 0.172, 0.150), (1.05, 0, 0.130, 0.114), (1.11, 0.002, 0.121, 0.104), (1.20, 0.008, 0.137, 0.119), (1.30, 0.016, 0.159, 0.143), (1.36, 0.014, 0.163, 0.141),
                          (1.44, 0.002, 0.161, 0.115), (1.50, -0.002, 0.129, 0.093), (1.55, 0, 0.076, 0.070)])
        front = lambda z: steps(z, [(0.86, 40), (1.04, 6), (1.14, 5), (1.44, 34), (1.55, 48)])
        around(jacket, "Jacket", 0.86, 1.545, "linen", gown, 0.0, front, 64, 28, 0.006, lambda deg, z: 0.012 * ramp(z, 1.0, 0.86) * math.cos(D(deg) * 10))
        for s in (1, -1):
            width = lambda z: steps(z, [(1.14, 1), (1.36, 24), (1.42, 30), (1.425, 19), (1.54, 26)])
            patch(jacket, "Lapel", 1.14, 1.54, lambda z: 90 - s * (front(z) - 1), lambda z: 90 - s * (front(z) + width(z)), "silk", spine, 0.009, 6, 22, 0.005)
            for z in (1.02, 1.07, 1.12):
                button(jacket, z, 90 - s * 16, 0.004, spine, "brass", 0.009)
            patch(jacket, "Edge", 0.862, 1.10, lambda z: 90 - s * (front(z) - 0.5), lambda z: 90 - s * (front(z) + 5), "cape", gown, 0.004, 2, 12, 0.003)
        around(jacket, "Collar", 1.52, 1.585, "silk", rigid("chest"), 0.006, lambda z: 66, 28, 5, 0.006)
    else:
        gathers = lambda deg, z: 0.005 * math.cos(D(deg) * 22) * ramp(z, 1.44, 1.30) * ramp(z, 1.10, 1.2)
        around(body, "Bodice", 1.03, 1.53, "linen", spine, 0.004, None, 88, 22, 0, gathers)
        patch(body, "Yoke", 1.36, 1.555, lambda z: 90 - steps(z, [(1.36, 14), (1.45, 52), (1.55, 90)]), lambda z: 90 + steps(z, [(1.36, 14), (1.45, 52), (1.55, 90)]), "shirt", spine, 0.009, 24, 10)
        shoulder = lambda u: 1.36 + 0.09 * abs(math.sin(D(360 * u + 90)))
        skin(sheet("Bertha", 132, 4, lambda u, v: body(shoulder(u) + 0.075 * v, 360 * u, 0.050 - 0.034 * v + 0.009 * (1 - v) * math.sin(u * math.tau * 26)), "shirt", 0, True),
             lambda co: {"chest": 1.0})
        around(body, "Sash", 1.045, 1.125, "cape", spine, 0.009, None, 64, 5, 0.004, lambda deg, z: 0.003 * math.cos(z * 260))
        skin(ball("Buckle", (0, 0.108, 1.085), (0.026, 0.008, 0.034), "brass", 20, 12), spine)
        for s in (1, -1):
            skin(ball("SashBow", (s * 0.062, -0.120, 1.085), (0.062, 0.022, 0.040), "cape", 18, 12), spine)
            if not SIT:
                skin(sheet("SashEnd", 4, 14, lambda u, v: skirt(1.07 - 0.42 * v, 270 + s * (4 + 9 * v) + (u - 0.5) * (12 + 10 * v), 0.034 + 0.008 * math.sin(v * 9 + s)), "cape", 0.003), gown)
        skin(ball("Brooch", (0, 0.062, 1.575), (0.014, 0.007, 0.018), "brass", 16, 10), rigid("neck"))

# --- arms, legs --------------------------------------------------------------------------------------
puff = KIND in ("woman", "woman_sit", "lady")
for side, s in (("R", 1), ("L", -1)):
    arm = chain(["upperarm." + side, "forearm." + side], [1.20])
    if puff:
        big = 1.0 if KIND != "lady" else 0.82
        gather = lambda i, a: 1.0 + (0.05 * math.cos(a * 9) if 1 <= i <= 4 else 0.0)
        skin(loft("Sleeve" + side, dense([((s * 0.105, 0, 1.475), 0.036, 0.040), ((s * 0.150, 0, 1.472), 0.058 * big, 0.062 * big), ((s * 0.196, 0, 1.440), 0.080 * big, 0.084 * big), ((s * 0.222, 0, 1.375), 0.082 * big, 0.086 * big),
                                    ((s * 0.236, 0, 1.305), 0.062 * big, 0.066 * big), ((s * 0.243, 0, 1.245), 0.040, 0.043), ((s * 0.247, 0, 1.195), 0.037, 0.040), ((s * 0.254, 0.004, 1.10), 0.034, 0.036), ((s * 0.262, 0.012, 0.975), 0.029, 0.031)]),
                  "linen", 72, lambda i, a: gather(i / 4, a) * crease(i, a), True, 180), arm)
        skin(lathe("Armband" + side, (s * 0.241, 0, 1.262), (s * 0.02, 0, -0.1), [(0.03, 0), (0.049, 0.004), (0.050, 0.020), (0.03, 0.024)], "cape", 24), rigid("upperarm." + side))
        skin(lathe("Cuff" + side, (s * 0.261, 0.011, 0.992), (0.02 * s, 0.03, -1), [(0.026, 0), (0.034, 0.003), (0.050, 0.038), (0.047, 0.040), (0.026, 0.006)], "shirt", 60, lambda i, a: 1.0 + (0.10 * math.cos(a * 12) if i in (2, 3) else 0)), rigid("forearm." + side))
    elif KIND == "man":
        skin(loft("Sleeve" + side, dense([((s * 0.100, 0, 1.462), 0.030, 0.046), ((s * 0.155, 0, 1.462), 0.046, 0.060), ((s * 0.194, 0, 1.432), 0.055, 0.065), ((s * 0.220, 0, 1.36), 0.054, 0.060),
                                    ((s * 0.240, 0, 1.22), 0.048, 0.052), ((s * 0.252, 0.004, 1.10), 0.044, 0.047), ((s * 0.262, 0.012, 0.965), 0.040, 0.043)]), "linen", 40, crease, True, 180), arm)
        skin(lathe("Turn" + side, (s * 0.258, 0.008, 1.03), (0.02 * s, 0.03, -1), [(0.03, 0), (0.0465, 0.003), (0.0455, 0.064), (0.034, 0.066)], "cape", 26), rigid("forearm." + side))
        skin(lathe("Cuff" + side, (s * 0.262, 0.012, 0.972), (0.02 * s, 0.03, -1), [(0.026, 0), (0.036, 0.002), (0.036, 0.024), (0.030, 0.026)], "shirt", 24), rigid("forearm." + side))
        skin(ball("Link", (s * 0.298, 0.014, 0.957), (0.005, 0.006, 0.006), "brass", 8, 6), rigid("forearm." + side))
    else:
        skin(loft("Sleeve" + side, dense([((s * 0.100, 0, 1.460), 0.030, 0.044), ((s * 0.155, 0, 1.458), 0.046, 0.056), ((s * 0.194, 0, 1.428), 0.054, 0.061), ((s * 0.222, 0, 1.36), 0.058, 0.061),
                                    ((s * 0.238, 0, 1.25), 0.056, 0.059), ((s * 0.245, 0, 1.175), 0.050, 0.053)]), "shirt", 44, lambda i, a: (1 + 0.004 * i * math.cos(a * 7)) * crease(i, a), True, 180), arm)
        skin(lathe("Roll" + side, (s * 0.244, 0, 1.205), (s * 0.03, 0, -1), [(0.03, 0), (0.054, 0.004), (0.056, 0.022), (0.052, 0.026), (0.055, 0.030), (0.053, 0.050), (0.03, 0.053)], "shirt", 26), arm)
        skin(tube("Forearm" + side, [(s * 0.246, 0, 1.18), (s * 0.254, 0.005, 1.08), (s * 0.263, 0.013, 0.95)], [0.036, 0.035, 0.025], "hand", 18), rigid("forearm." + side))
    glove = "shirt" if KIND in ("woman", "woman_sit", "man") else "leather" if KIND == "lady" else "hand"
    hand = [ball("Palm", (s * 0.268, 0.018, 0.878), (0.017, 0.036, 0.046), "porcelain")]
    for k in range(4):
        y = 0.047 - k * 0.0200
        long = (0.94, 1.0, 0.96, 0.80)[k]
        hand.append(tube("Finger", [(s * 0.270, y, 0.850), (s * 0.273, y + 0.003, 0.850 - 0.042 * long), (s * 0.268, y + 0.006, 0.850 - 0.074 * long), (s * 0.257, y + 0.008, 0.850 - 0.096 * long)],
                         [0.0094, 0.0088, 0.0080, 0.0058], "porcelain", 10))
    hand.append(tube("Thumb", [(s * 0.262, 0.042, 0.885), (s * 0.252, 0.066, 0.856), (s * 0.247, 0.071, 0.828)], [0.0125, 0.0100, 0.0072], "porcelain", 10))
    hand.append(tube("Wrist", [(s * 0.264, 0.014, 0.975), (s * 0.266, 0.016, 0.89)], [0.024, 0.023], "porcelain", 14))
    skin(fuse("Hand" + side, hand, 0.0042, glove, 2, 0.2), rigid("hand." + side))
    lift, ahead = (0.47, 0.50) if SIT else (0.0, 0.0)
    foot = rigid("hips" if SIT else "foot." + side)
    if MAN:
        crease = lambda i, a: 1.0 + 0.05 * max(0.0, math.sin(a)) ** 8
        skin(loft("Leg" + side, [((s * 0.080, 0, 0.98), 0.080, 0.100), ((s * 0.094, 0.002, 0.88), 0.084, 0.096), ((s * 0.100, 0.004, 0.74), 0.077, 0.086), ((s * 0.105, 0.006, 0.54), 0.066, 0.072),
                                 ((s * 0.108, -0.002, 0.34), 0.061, 0.067), ((s * 0.110, 0.0, 0.10), 0.058, 0.070), ((s * 0.110, 0.012, 0.055), 0.057, 0.078)], "trousers", 28, crease), chain(["thigh." + side, "shin." + side], [0.54]))
    skin(loft("Shoe" + side, [((s * 0.110, -0.080 + ahead, 0.040 + lift), 0.030, 0.026), ((s * 0.110, -0.050 + ahead, 0.052 + lift), 0.040, 0.044), ((s * 0.110, 0.0 + ahead, 0.056 + lift), 0.042, 0.050), ((s * 0.111, 0.06 + ahead, 0.044 + lift), 0.045, 0.038),
                              ((s * 0.112, 0.115 + ahead, 0.034 + lift), 0.047, 0.029), ((s * 0.112, 0.165 + ahead, 0.029 + lift), 0.036, 0.023), ((s * 0.112, 0.192 + ahead, 0.025 + lift), 0.014, 0.012)], "leather", 22), foot)
    skin(plate("Sole" + side, [(-0.088 + ahead, lift), (-0.088 + ahead, 0.020 + lift), (-0.03 + ahead, 0.020 + lift), (-0.02 + ahead, 0.010 + lift), (0.05 + ahead, 0.004 + lift), (0.18 + ahead, 0.012 + lift), (0.17 + ahead, lift), (0.03 + ahead, -0.002 + lift), (-0.02 + ahead, lift)],
               0.074, "black", 0.002, s * 0.111), foot)
    if KIND == "man":  # Spats.
        skin(loft("Spat" + side, [((s * 0.110, 0.070, 0.050), 0.049, 0.036), ((s * 0.110, 0.030, 0.066), 0.050, 0.050), ((s * 0.110, 0.0, 0.085), 0.052, 0.058)], "shirt", 24, None, False), foot)

# --- head and evening face --------------------------------------------------------------------------
head = rigid("head")
skin(tube("Neck", [(0, 0, 1.52), (0, 0.002, 1.70)], [0.050 if MAN else 0.041, 0.047 if MAN else 0.039], "porcelain", 22), rigid("neck"))
if MAN:
    skin(lathe("Collar", (0, 0.002, 1.550), (0, 0, 1), [(0.056, 0), (0.063, 0.002), (0.058, 0.062), (0.054, 0.063)], "shirt", 32), rigid("neck"))
    for s in (1, -1):  # Turned-down points.
        skin(sheet("Wing", 3, 4, lambda u, v: (Vector((s * (0.006 + 0.040 * u), 0.066 - 0.010 * u + 0.012 * v * (1 - u), 1.608 - 0.036 * v * (1 - 0.55 * u))), Vector((0, 1, 0))), "shirt", 0.003), rigid("neck"))
elif KIND != "lady":
    skin(lathe("LaceCollar", (0, 0.002, 1.545), (0, 0, 1), [(0.047, 0), (0.051, 0.002), (0.048, 0.058), (0.056, 0.078), (0.053, 0.079), (0.044, 0.058)], "shirt", 72, lambda i, a: 1.0 + (0.045 * math.cos(a * 18) if i in (3, 4) else 0)), rigid("neck"))
else:
    skin(lathe("Stock", (0, 0.002, 1.540), (0, 0, 1), [(0.048, 0), (0.053, 0.002), (0.049, 0.060), (0.045, 0.061)], "shirt", 32), rigid("neck"))
    bow((0, 0.068, 1.560), 0.066, 0.024, "neck", (1.44, 0.122))

SKULL = Vector((0, -0.012, 1.772))
skin(ball("Hair", SKULL, (0.086, 0.096, 0.112), "hair", 30, 20), head)


def lock(a, b, bulge, radii, count=7):
    """A strand over the skull from a to b, lifted by bulge in the middle."""
    a, b = Vector(a), Vector(b)
    pts = []
    for i in range(count):
        t = i / (count - 1)
        p = a.lerp(b, t) - SKULL
        q = Vector((p.x / 0.088, p.y / 0.098, p.z / 0.114)).normalized()
        pts.append(SKULL + Vector((q.x * 0.088, q.y * 0.098, q.z * 0.114)) * (1.0 + bulge * math.sin(math.pi * min(t * 1.15 + 0.08, 1.0))))
    skin(tube("Lock", pts, radii, "hair", 8), head)


if MAN:
    for i in range(18):  # Combed back from the temples to the nape.
        a = math.pi * (i + 0.5) / 18
        lock((math.cos(a) * 0.086, 0.045, 1.775 + math.sin(a) * 0.10), (math.cos(a) * 0.050, -0.095, 1.690 + math.sin(a) * 0.02), 0.03, [0.006, 0.012, 0.014, 0.014, 0.013, 0.010, 0.003])
    for s in (1, -1):
        skin(tube("Sideburn", [(s * 0.083, 0.018, 1.80), (s * 0.084, 0.022, 1.76), (s * 0.079, 0.030, 1.715)], [0.009, 0.012, 0.005], "hair", 10), head)
        skin(ball("Ear", (s * 0.090, -0.004, 1.752), (0.009, 0.019, 0.031), "porcelain", 16, 12), head)
else:
    for i in range(22):  # Swept up over a pad into the knot.
        a = math.pi * (-0.10 + 1.20 * (i + 0.5) / 22)
        lock((math.cos(a) * 0.080, 0.050, 1.765 + math.sin(a) * 0.104), (math.cos(a) * 0.020, -0.090, 1.835 + math.sin(a) * 0.015), 0.24, [0.006, 0.015, 0.018, 0.018, 0.016, 0.013, 0.008])
    for i in range(12):
        a = math.pi * (1.12 + 0.76 * (i + 0.5) / 12)
        lock((math.cos(a) * 0.072, -0.030 + math.sin(a) * 0.055, 1.695), (math.cos(a) * 0.020, -0.092, 1.835), 0.06, [0.005, 0.012, 0.014, 0.014, 0.013, 0.011, 0.007])
    for r, z in ((0.040, 0.0), (0.030, 0.020), (0.016, 0.034)):  # The knot, coiled.
        ring = [Vector((math.cos(a) * r, 0, math.sin(a) * r)) for a in [math.tau * k / 20 for k in range(21)]]
        skin(tube("Coil", [Vector((0, -0.110 - z, 1.800)) + p for p in ring], 0.016, "hair", 8), head)
    for s in (1, -1):
        curl = [(s * (0.082 + 0.006 * math.sin(t * 2.2)), 0.040 + 0.008 * math.cos(t * 2.2), 1.748 - t * 0.013) for t in range(7)]
        skin(tube("Curl", curl, [0.004, 0.007, 0.008, 0.008, 0.007, 0.005, 0.002], "hair", 8), head)
        skin(ball("Pearl", (s * 0.086, 0.016, 1.690), (0.008, 0.008, 0.011), "porcelain", 12, 8), head)
mask = ball("Mask", (0, 0.006, 1.756), (0.083, 0.098, 0.122), "porcelain", 64, 44)
bm = bmesh.new()
bm.from_mesh(mask.data)
bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.y < 0.026], context="VERTS")
for v in bm.verts:
    x, z = v.co.x, v.co.z - 1.756
    v.co.x *= 1.0 - 0.26 * ramp(z, -0.015, -0.12)
    v.co.y += 0.017 * math.exp(-(x / 0.0105) ** 2) * ramp(z, 0.030, -0.018) * ramp(z, -0.036, -0.022)  # nose
    v.co.y += 0.005 * math.exp(-((x / 0.05) ** 2 + ((z - 0.038) / 0.012) ** 2))  # brow
    v.co.y += 0.007 * math.exp(-((x / 0.017) ** 2 + ((z + 0.052) / 0.010) ** 2))  # lips
    v.co.y += 0.006 * math.exp(-((x / 0.022) ** 2 + ((z + 0.090) / 0.016) ** 2))  # chin
    for eye in (-0.032, 0.032):
        v.co.y -= 0.011 * math.exp(-(((x - eye) / 0.020) ** 2 + ((z - 0.016) / 0.014) ** 2))
        v.co.y += 0.005 * math.exp(-(((x - eye) / 0.013) ** 2 + ((z - 0.013) / 0.008) ** 2))  # closed lid
        v.co.y += 0.004 * math.exp(-(((x - eye * 1.25) / 0.018) ** 2 + ((z + 0.024) / 0.018) ** 2))  # cheek
bm.normal_update()
bm.to_mesh(mask.data)
bm.free()


def on_face(x, z, lift=0.0008):
    hit, at, normal, _ = mask.ray_cast(Vector((x, 0.4, 1.756 + z)), Vector((0, -1, 0)))
    return at + normal * lift if hit else Vector((x, 0.09, 1.756 + z))


bpy.context.view_layer.update()
for s in (1, -1):
    lash = [on_face(s * (0.032 + dx), 0.008 - 0.0042 * math.cos(dx / 0.017 * 1.5)) for dx in (-0.016, -0.011, -0.0055, 0, 0.0055, 0.011, 0.017)]
    skin(tube("Lash", lash, [0.0006, 0.0012, 0.0015, 0.0017, 0.0017, 0.0015, 0.0006], "hair", 6), head)
    brow = [on_face(s * (0.032 + dx), 0.040 + 0.0055 * math.cos((dx - 0.004) / 0.022 * 1.4)) for dx in (-0.018, -0.010, -0.002, 0.006, 0.014, 0.021)]
    skin(tube("Brow", brow, [0.0008, 0.0015, 0.0017, 0.0015, 0.0011, 0.0004], "hair", 6), head)
for z, r in ((-0.0485, 0.0026), (-0.0555, 0.0032)):
    lip = [on_face(x, z + (0.0022 * math.cos(x / 0.006) if z > -0.05 else 0.0045 * (x / 0.02) ** 2)) for x in (-0.020, -0.013, -0.0065, 0, 0.0065, 0.013, 0.020)]
    skin(tube("Lip", lip, [0.0006, r * 0.7, r, r * 0.9, r, r * 0.7, 0.0006], "paint", 8), head)
rim = [on_face(math.sin(a) * 0.074 * (1 - 0.2 * ramp(math.cos(a) * 0.115, 0.0, -0.12)), math.cos(a) * 0.108) for a in [math.tau * i / 36 for i in range(37)]]
skin(tube("Edge", rim, 0.0016, "brass", 6), head)
skin(mask, head)
if KIND in ("man", "worker"):  # A waxed moustache, worn over the face like everything else.
    for s in (1, -1):
        whisker = [on_face(s * x, z, lift) for x, z, lift in ((0.002, -0.036, 0.005), (0.013, -0.036, 0.007), (0.025, -0.042, 0.007), (0.036, -0.043, 0.006), (0.044, -0.036, 0.006), (0.047, -0.028, 0.007))]
        skin(tube("Moustache", whisker, [0.0060, 0.0078, 0.0068, 0.0045, 0.0028, 0.0010], "hair", 10), head)

# --- hats -------------------------------------------------------------------------------------------
hats = len(parts)
if KIND == "man":
    skin(lathe("Hat", (0, -0.012, 1.842), (0, 0, 1), [(0.088, -0.004), (0.146, -0.002), (0.150, 0.003), (0.146, 0.007), (0.104, 0.008), (0.101, 0.014), (0.098, 0.080), (0.105, 0.148), (0.101, 0.153), (0, 0.155)],
               "linen", 48, lambda i, a: 1.0 + (0.05 * math.cos(a) ** 2 if 1 <= i <= 3 else 0)), head)
    skin(lathe("Band", (0, -0.012, 1.852), (0, 0, 1), [(0.098, 0), (0.1045, 0.001), (0.1025, 0.038), (0.096, 0.039)], "cape", 44), head)
elif KIND in ("worker", "boy"):
    skin(loft("Cap", [((0, -0.010, 1.836), 0.095, 0.106), ((0, -0.007, 1.846), 0.107, 0.118), ((0, -0.004, 1.856), 0.117, 0.129), ((0, -0.001, 1.867), 0.122, 0.135), ((0, 0.000, 1.878), 0.120, 0.133), ((0, -0.002, 1.888), 0.110, 0.123), ((0, -0.006, 1.896), 0.090, 0.101), ((0, -0.010, 1.902), 0.050, 0.056), ((0, -0.010, 1.904), 0.004, 0.004)],
              "linen", 40, lambda i, a: 1.0 + (0.012 * math.cos(a * 8) if 1 <= i <= 4 else 0), True, 180, (0, 0, 1)), head)
    skin(sheet("Peak", 16, 4, lambda u, v: (Vector((math.cos(D(25 + 130 * u)) * (0.092 + 0.020 * v), -0.010 + math.sin(D(25 + 130 * u)) * (0.100 + 0.058 * v), 1.846 - 0.016 * v * v)), Vector((0, 0, 1))), "cape", 0.005), head)
    skin(ball("CapButton", (0, -0.010, 1.906), (0.010, 0.010, 0.006), "linen", 12, 8), head)
elif KIND == "lady":
    tilt = Vector((0.05, 0.16, 1)).normalized()
    base = Vector((0, -0.006, 1.876))
    skin(lathe("Hat", base, tilt, [(0.07, -0.002), (0.158, -0.002), (0.161, 0.002), (0.158, 0.006), (0.094, 0.008), (0.092, 0.014), (0.090, 0.066), (0.085, 0.072), (0, 0.073)], "straw", 48), head)
    skin(lathe("Band", base + tilt * 0.010, tilt, [(0.090, 0), (0.0955, 0.001), (0.0945, 0.040), (0.088, 0.041)], "cape", 44), head)
    for s in (1, -1):
        skin(ball("HatBow", base + Vector((0.098, s * 0.030, 0.026)), (0.012, 0.034, 0.024), "cape", 16, 10), head)
    plume([base + Vector((0.095, 0.0, 0.03)), base + Vector((0.13, -0.06, 0.16)), base + Vector((0.10, -0.21, 0.14))], 0.030, "silk")
else:
    tilt = Vector((0.13, 0.10, 1)).normalized()
    base = Vector((0.004, -0.010, 1.880))
    skin(lathe("Hat", base, tilt, [(0.07, -0.004), (0.205, -0.012), (0.212, -0.008), (0.204, -0.003), (0.100, 0.006), (0.094, 0.014), (0.088, 0.056), (0.066, 0.076), (0, 0.082)],
               "linen", 64, lambda i, a: 1.0 + (0.035 * math.cos(a * 3 + 1) if i in (1, 2, 3) else 0)), head)
    skin(lathe("Band", base + tilt * 0.008, tilt, [(0.095, 0), (0.1005, 0.001), (0.0960, 0.030), (0.090, 0.031)], "cape", 44), head)
    for i in range(6):
        a = 0.2 + i * 0.42
        rose(base + Vector((math.cos(a) * 0.118, math.sin(a) * 0.118, 0.012 - 0.013 * math.cos(a))), (math.cos(a) * 0.7, math.sin(a) * 0.7, 1), 0.030 if i % 2 else 0.036, ("paint", "shirt", "silk")[i % 3])
    for k, (dx, dz) in enumerate(((0.0, 0.0), (-0.05, 0.03), (0.04, -0.02))):
        plume([base + Vector((-0.06 + dx * 0.4, -0.03, 0.05)), base + Vector((-0.10 + dx, -0.10, 0.17 + dz)), base + Vector((-0.08 + dx * 1.6, -0.25, 0.09 + dz))], 0.040, "shirt" if k != 1 else "silk")

for part in parts[hats:]:  # Real heads are a little lower than masks.
    part.data.transform(Matrix.Translation((0, 0, -0.012)))
for part in parts:  # Heads sit a little lower on the neck.
    group = part.vertex_groups.get("head")
    if group and len(part.vertex_groups) == 1:
        part.data.transform(Matrix.Translation((0, 0, -0.038 if MAN else -0.034)))
MASK = ("Neck", "Hair", "Lock", "Sideburn", "Ear", "Coil", "Curl", "Pearl", "Mask", "Lash", "Brow", "Lip", "Edge", "Moustache")  # Everything a real face replaces.
hat = [p for p in parts[hats:]]
masked = [p for p in parts[:hats] if p.name.split(".")[0] in MASK]
extra = [join(n, o) for n, o in (("Mask", masked), ("Hat", hat)) if o]
body = join("Citizen", [p for p in parts[:hats] if p not in masked])
print("done triangles", KIND, sum(len(p.vertices) - 2 for p in body.data.polygons))
rig = build_rig(body)
for o in extra:
    o.parent = rig
    o.modifiers.new("Armature", "ARMATURE").object = rig

FOLD = {"upperarm.R": (22, 14, 0), "forearm.R": (62, 0, 34), "upperarm.L": (22, -14, 0), "forearm.L": (60, 0, -34)} if not MAN else \
       {"upperarm.R": (6, -6, 0), "forearm.R": (12, 0, 0), "upperarm.L": (-14, 10, 0), "forearm.L": (34, 0, -40)}
if KIND == "worker":
    FOLD = {"upperarm.R": (-16, -10, 0), "forearm.R": (30, 0, 36), "upperarm.L": (-16, 10, 0), "forearm.L": (30, 0, -36)}
SWAY = ((0, 0, 0), (25, 1.4, 1.6), (50, 0, 0.4), (75, 1.4, -1.6), (100, 0, 0))
if SIT:
    LAP = {"upperarm.R": (30, 8, 0), "forearm.R": (52, 0, 38), "upperarm.L": (30, -8, 0), "forearm.L": (50, 0, -38)}
    action("sit", {f: {**LAP, "root": (0, 0, -0.47), "spine": (-2 - b, 0, 0), "chest": (b * 1.2 + 2, 0, s), "neck": (2, 0, s * 2), "head": (-2 + b, 2 + s, s * 5)} for f, b, s in SWAY})
else:
    action("idle", {f: {**FOLD, "spine": (-1 - b, 0, 0), "chest": (b * 1.4, 0, s), "neck": (2 - b, 0, s), "head": (-1 + b, 2.0 + s * 1.4, s * 4),
                        "thigh.R": (1, -2, 0), "thigh.L": (-1, 2, 0), "root": (s * 0.003, 0, -0.003 - b * 0.002)} for f, b, s in SWAY})
    if MAN:
        action("sit", {f: {**FOLD, "root": (0, 0, -0.47), "spine": (-4 - b, 0, 0), "chest": (b * 1.2 + 4, 0, s), "neck": (4, 0, s * 2), "head": (-2 + b, s, s * 5),
                           "thigh.R": (86, -5, 0), "thigh.L": (84, 5, 0), "shin.R": (-84, 0, 0), "shin.L": (-88, 0, 0),
                           "upperarm.R": (34, 6, 0), "forearm.R": (38, 0, 20), "upperarm.L": (30, -6, 0), "forearm.L": (44, 0, -20)} for f, b, s in SWAY})
    action("bow", {f: {"spine": (-5, 0, 0), "chest": (-7 + b * 0.4, 0, 0), "neck": (-14, 0, 0), "head": (-22, 0, 0), "root": (0, 0, -0.003),
                        "upperarm.R": (2, 5, 0), "forearm.R": (4, 0, 0), "upperarm.L": (2, -5, 0), "forearm.L": (4, 0, 0)} for f, b, s in SWAY})
    # Startled: ducks behind both forearms.
    bend = 0 if not MAN else 0.28 if KIND == "worker" else 1  # An apron does not follow the knees.
    legs = {"thigh.R": (30 * bend, -3, 0), "thigh.L": (26 * bend, 3, 0), "shin.R": (-52 * bend, 0, 0), "shin.L": (-48 * bend, 0, 0)} if MAN else {}
    action("cower", {f: {"root": (0, 0, -0.055 * bend - 0.004), "spine": (-9 - b, 0, 0), "chest": (-10 + b * 1.6, 0, s), "neck": (-8, 0, 0), "head": (-14 + b * 2, 0, 0), **legs,
                         "upperarm.R": (62 + b, 16, 0), "forearm.R": (98, 0, 30), "upperarm.L": (56 - b, -16, 0), "forearm.L": (104, 0, -30)} for f, b, s in SWAY})
    walk = stride(36, 21 if MAN else 15, 34 if MAN else 24, 1, 0.016, 13 if MAN else 0, (4, 14, 14, 0))
    if not MAN:
        for p in walk.values():
            p.update(FOLD)
    action("walk", walk)
export(os.path.join(out, "citizen_%s.glb" % KIND), True)

if "--preview" in sys.argv:
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "MATERIAL"
    show = {"linen": (0.45, 0.62, 0.6), "silk": (0.85, 0.7, 0.45), "shirt": (0.92, 0.9, 0.85), "cape": (0.35, 0.1, 0.12), "hair": (0.25, 0.13, 0.07), "porcelain": (0.9, 0.85, 0.78), "brass": (0.8, 0.6, 0.2), "paint": (0.6, 0.08, 0.1), "trousers": (0.16, 0.16, 0.2), "leather": (0.25, 0.13, 0.08), "black": (0.05, 0.05, 0.05)}
    for m in bpy.data.materials:
        m.diffuse_color = (*show.get(m.name, (0.5, 0.5, 0.5)), 1)
    scene.display.shading.show_cavity = True
    scene.render.resolution_x, scene.render.resolution_y = 630, 840
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    scene.collection.objects.link(cam)
    scene.camera = cam
    cam.data.type = "ORTHO"
    for tag, clip, frame, scale, target, place in ([("sit", "sit", 0, 2.2, 0.75, (2.6, 2.2, 1.4))] if SIT else [("body", "idle", 0, 2.2, 0.98, (1.6, 3.2, 1.4)), ("back", "idle", 0, 2.2, 0.98, (-2.6, -2.4, 1.6)), ("cower", "cower", 0, 2.2, 0.98, (1.6, 3.2, 1.4)), ("walk", "walk", 9, 2.2, 0.98, (3.2, 1.0, 1.4)), ("face", "idle", 0, 0.62, 1.72, (0.9, 2.4, 1.85))]):
        act = bpy.data.actions[clip]
        rig.animation_data.action = act
        if hasattr(rig.animation_data, "action_slot") and act.slots:
            rig.animation_data.action_slot = act.slots[0]
        scene.frame_set(frame)
        cam.data.ortho_scale = scale
        cam.location = Vector(place)
        cam.rotation_euler = (Vector((0, 0, target)) - cam.location).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = os.path.join(sys.argv[sys.argv.index("--preview") + 1], "citizen_%s_%s.png" % (KIND, tag))
        bpy.ops.render.render(write_still=True)
print("citizen done")
