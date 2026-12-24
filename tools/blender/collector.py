"""Builds, rigs and animates the Collector ("Abholer"), the first enemy.
Run: blender -b --factory-startup -P tools/blender/collector.py -- assets/models"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *  # noqa: E402,F403
from kit import bmesh, bpy, Matrix, Vector  # noqa: E402
from humanoid import *  # noqa: E402,F403
from humanoid import parts  # noqa: E402

out = sys.argv[sys.argv.index("--") + 1]
WEIGHER = "--weigher" in sys.argv  # The ranged variant: lamp eye, tall hat, no cape, light gun.
reset()


def along(points, u, v):
    """A flat strap through points: position and outward direction."""
    f = min(u, 0.9999) * (len(points) - 1)
    i, t = int(f), f - int(f)
    g = lambda k: Vector(points[min(max(k, 0), len(points) - 1)])
    a, b, c, d = g(i - 1), g(i), g(i + 1), g(i + 2)
    p = 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)
    return p + Vector((0, 0, (v - 0.5) * 0.016)), Vector((p.x, p.y, 0)).normalized()


# --- body -----------------------------------------------------------------------------------------
folds = lambda i, a: 1.0 + max(0, 5 - i) * 0.016 * math.cos(a * 9 + 0.6) + max(0, 4 - i) * 0.012 * math.cos(a * 5)
COAT = [((0, -0.02, 0.42), 0.285, 0.245), ((0, -0.018, 0.56), 0.262, 0.222), ((0, -0.012, 0.72), 0.232, 0.190),
                   ((0, -0.006, 0.88), 0.198, 0.158), ((0, 0, 1.0), 0.172, 0.134), ((0, 0, 1.08), 0.156, 0.120),
                   ((0, 0.004, 1.2), 0.170, 0.128), ((0, 0.006, 1.34), 0.192, 0.138), ((0, 0.0, 1.46), 0.196, 0.124),
                   ((0, 0.0, 1.53), 0.130, 0.098), ((0, 0.005, 1.58), 0.078, 0.078)]
skin(loft("Coat", dense(COAT, 3), "coat", 72, lambda i, a: folds(i / 3, a) * (1 + 0.004 * math.sin(i * 1.3 + math.cos(a) * 3)), True, 180), coat)
skin(lathe("Belt", (0, 0, 1.055), (0, 0, 1), [(0.150, 0), (0.166, 0.003), (0.166, 0.045), (0.150, 0.048)], "leather", 40,
           lambda i, a: 1.0 - 0.20 * math.sin(a) ** 2), rigid("hips"))
skin(plate("Buckle", [(0.128, 1.052), (0.140, 1.052), (0.140, 1.108), (0.128, 1.108)], 0.062, "brass", 0.003), rigid("hips"))
for z in (1.18, 1.27, 1.36):
    for x in (-0.05, 0.05):
        skin(ball("Button", (x, 0.128 + (z - 1.18) * 0.07, z), (0.011, 0.007, 0.011), "brass", 12, 8), spine)

cape_folds = lambda i, a: 1.0 + (5 - i) * 0.011 * math.cos(a * 11) if i < 5 else 1.0


def cape(co):
    side = ramp(abs(co.x), 0.17, 0.32) * 0.55
    return {"chest": 1 - side, "upperarm.R" if co.x > 0 else "upperarm.L": side}


if not WEIGHER:
    skin(loft("Cape", [((0, -0.018, 1.17), 0.330, 0.232), ((0, -0.014, 1.27), 0.318, 0.218), ((0, -0.010, 1.38), 0.292, 0.196),
                   ((0, -0.004, 1.47), 0.245, 0.164), ((0, 0, 1.535), 0.165, 0.124), ((0, 0.003, 1.585), 0.092, 0.090)],
          "cape", 48, cape_folds, False), cape)
    skin(loft("CapeLining", [((0, -0.018, 1.172), 0.322, 0.225), ((0, -0.010, 1.38), 0.282, 0.187), ((0, 0, 1.53), 0.155, 0.115)],
          "black", 48, None, False), cape)
skin(loft("Collar", [((0, 0.002, 1.56), 0.092, 0.092), ((0, -0.006, 1.605), 0.096, 0.100), ((0, -0.016, 1.648), 0.108, 0.116),
                     ((0, -0.016, 1.650), 0.100, 0.108), ((0, 0, 1.58), 0.080, 0.080)], "coat", 32,
          lambda i, a: 1.0 - (0.10 if i in (2, 3) else 0.0) * max(0, math.sin(a)) ** 2, False), rigid("chest"))

for side, s in (("R", 1), ("L", -1)):
    skin(loft("Sleeve" + side, dense([((s * 0.105, 0, 1.468), 0.030, 0.046), ((s * 0.160, 0, 1.470), 0.050, 0.064), ((s * 0.202, 0, 1.438), 0.062, 0.071), ((s * 0.226, 0, 1.36), 0.060, 0.066),
                                ((s * 0.243, 0, 1.22), 0.052, 0.056), ((s * 0.252, 0.004, 1.10), 0.050, 0.052), ((s * 0.262, 0.012, 0.97), 0.053, 0.055),
                                ((s * 0.264, 0.014, 0.94), 0.056, 0.058)]), "coat", 36, crease, True, 180),
         chain(["upperarm." + side, "forearm." + side], [1.20]))
    skin(lathe("Cuff" + side, (s * 0.264, 0.014, 0.985), (0, 0, -1), [(0.05, 0), (0.061, 0.003), (0.063, 0.05), (0.052, 0.053)], "cape", 24), rigid("forearm." + side))
    hand = [ball("Palm", (s * 0.268, 0.018, 0.875), (0.022, 0.042, 0.050), "leather")]
    for k in range(4):
        y = 0.048 - k * 0.0205
        pts = [(s * 0.270, y, 0.845), (s * 0.272, y + 0.004, 0.808), (s * 0.258, y + 0.006, 0.786), (s * 0.238, y + 0.005, 0.794)]
        hand.append(tube("Finger", pts, [0.0118, 0.0108, 0.010, 0.0075], "leather", 10))
    hand.append(tube("Thumb", [(s * 0.262, 0.045, 0.880), (s * 0.248, 0.066, 0.852), (s * 0.236, 0.064, 0.822)], [0.0145, 0.012, 0.009], "leather", 10))
    hand.append(tube("Wrist", [(s * 0.264, 0.014, 0.96), (s * 0.266, 0.016, 0.89)], [0.030, 0.029], "leather", 14))
    skin(fuse("Glove" + side, hand, 0.005, "leather", 3), rigid("hand." + side))

    skin(loft("Leg" + side, [((s * 0.092, 0, 1.0), 0.092, 0.098), ((s * 0.098, 0.004, 0.80), 0.082, 0.088), ((s * 0.104, 0.008, 0.56), 0.062, 0.068),
                             ((s * 0.108, -0.004, 0.40), 0.060, 0.066), ((s * 0.110, -0.010, 0.30), 0.056, 0.062)], "trousers", 20),
         chain(["thigh." + side, "shin." + side], [0.54]))
    skin(loft("Boot" + side, [((s * 0.108, -0.006, 0.44), 0.066, 0.072), ((s * 0.109, -0.010, 0.42), 0.070, 0.076), ((s * 0.110, -0.014, 0.28), 0.060, 0.066),
                              ((s * 0.110, -0.012, 0.13), 0.048, 0.058), ((s * 0.110, 0.0, 0.07), 0.050, 0.072), ((s * 0.110, 0.004, 0.0), 0.052, 0.080)],
              "leather", 20), chain(["shin." + side, "foot." + side], [0.10], 0.04))
    skin(loft("Toe" + side, [((s * 0.110, -0.075, 0.035), 0.040, 0.034), ((s * 0.110, 0.02, 0.045), 0.050, 0.044), ((s * 0.112, 0.11, 0.036), 0.052, 0.035),
                             ((s * 0.112, 0.175, 0.028), 0.040, 0.026), ((s * 0.112, 0.200, 0.022), 0.016, 0.014)], "leather", 20), rigid("foot." + side))

# --- head -----------------------------------------------------------------------------------------
head = rigid("head")
hats = len(parts)
if WEIGHER:
    skin(lathe("Lens", (0.0335, 0.092, 1.731), (0, 1, 0), [(0.045, 0), (0.046, 0.030), (0.040, 0.036), (0.034, 0.036), (0.032, 0.026)], "brass", 32, None, False), head)
    skin(lathe("LensGlow", (0.0335, 0.112, 1.731), (0, 1, 0), [(0.033, 0), (0.033, 0.006)], "glow", 28), head)
    strap = [(0.078, 0.066, 1.737), (0.090, 0.0, 1.748), (0.066, -0.080, 1.752), (0.0, -0.108, 1.752), (-0.066, -0.080, 1.752), (-0.088, 0.0, 1.770), (-0.062, 0.070, 1.792), (-0.012, 0.100, 1.775), (0.004, 0.106, 1.756)]
    skin(sheet("LensStrap", 48, 2, lambda u, v: along(strap, u, v), "leather", 0.003), head)
    for k in range(6):  # Screws around the lamp.
        a = math.tau * k / 6
        skin(ball("Screw", (0.0335 + math.cos(a) * 0.0405, 0.125, 1.731 + math.sin(a) * 0.0405), (0.003, 0.003, 0.003), "steel", 8, 6), head)
HAT = [(0.09, -0.004), (0.150, -0.008), (0.154, -0.003), (0.146, 0.002), (0.106, 0.008), (0.100, 0.020), (0.104, 0.200), (0.100, 0.212), (0.0, 0.214)]
skin(lathe("Hat", (0, -0.006, 1.842), (0, 0, 1), HAT if WEIGHER else [(0.09, -0.004), (0.212, -0.010), (0.216, -0.004), (0.205, 0.002), (0.108, 0.010), (0.101, 0.022),
                                                 (0.097, 0.095), (0.088, 0.110), (0.0, 0.113)], "coat", 40), head)
skin(lathe("Band", (0, -0.006, 1.856), (0, 0, 1), [(0.100, 0), (0.1055, 0.001), (0.1035, 0.022), (0.098, 0.023)], "cape", 40), head)
skin(plate("Badge", [(0.092, 1.862), (0.103, 1.862), (0.101, 1.892), (0.090, 1.892)], 0.026, "brass", 0.002), head)

for part in parts[hats:]:
    if part.name.split(".")[0] in ("Hat", "Band", "Badge"):
        part.data.transform(Matrix.Translation((0, 0, -0.014)))

# --- things they carry -----------------------------------------------------------------------------
def torso(z, deg, out_=0.0):
    a = math.radians(deg)
    rings = sorted(COAT, key=lambda r: r[0][2])
    for (c0, x0, y0), (c1, x1, y1) in zip(rings, rings[1:]):
        if c0[2] <= z <= c1[2]:
            t = (z - c0[2]) / (c1[2] - c0[2])
            rx, ry, cy = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, c0[1] + (c1[1] - c0[1]) * t
            d = Vector((math.cos(a) / rx, math.sin(a) / ry, 0)).normalized()
            return Vector((math.cos(a) * rx, cy + math.sin(a) * ry, z)) + d * out_, d
    raise ValueError(z)


def pouch(deg, wide, tall):
    p, d = torso(1.03, deg, 0.030)
    side = Vector((-d.y, d.x, 0))
    for low, high, w, thick, mat in ((-tall, 0.0, 1.0, 0.022, "leather"), (-tall * 0.45, 0.006, 1.06, 0.026, "leather")):
        rows = [(low, 0.72), (low + 0.008, 0.94), ((low + high) / 2, 1.0), (high - 0.006, 1.0), (high, 0.8)]
        bag = loft("Pouch", [((0, 0, z), wide * w * k, thick * k) for z, k in rows], mat, 24, lambda i, a: 1.0 + 0.16 * abs(math.sin(2 * a)))
        bag.data.transform(Matrix((( -side.x, d.x, 0, p.x), (-side.y, d.y, 0, p.y), (0, 0, 1, p.z), (0, 0, 0, 1))))
        skin(bag, rigid("hips"))
    skin(ball("Stud", tuple(p + d * 0.027 + Vector((0, 0, -tall * 0.36))), (0.006, 0.006, 0.006), "brass", 10, 6), rigid("hips"))


pouch(62, 0.036, 0.075)
pouch(125, 0.030, 0.060)
ring_at, out_d = torso(1.03, 28, 0.022)
skin(tube("KeyRing", [ring_at + Vector((0.0, 0, -0.022)) + Vector((-out_d.y * math.cos(a), out_d.x * math.cos(a), math.sin(a))) * 0.022 for a in [math.tau * k / 16 for k in range(17)]], 0.0022, "brass", 6), rigid("hips"))
for k in range(4):  # Keys to other people's houses.
    top = ring_at + Vector((0, 0, -0.044)) + Vector((-out_d.y, out_d.x, 0)) * (k - 1.5) * 0.007
    low = top + Vector((-out_d.y, out_d.x, 0)) * (k - 1.5) * 0.007 + Vector((0, 0, -0.050 - 0.008 * (k % 2)))
    skin(tube("Key", [top, low], 0.0021, "steel" if k % 2 else "brass", 6), rigid("hips"))
    skin(ball("Bit", tuple(low), (0.007, 0.002, 0.005), "steel" if k % 2 else "brass", 6, 4), rigid("hips"))
if WEIGHER:  # A bandolier with samples of what has been weighed.
    belt = lambda u, v: torso(1.255 - 0.185 * math.cos(math.tau * u) + (v - 0.5) * 0.050, 360 * u, 0.012)
    skin(sheet("Bandolier", 72, 3, belt, "leather", 0.005, True), spine)
    for k in range(6):
        p, d = belt((50 + k * 17) / 360, 0.5)
        p = p + d * 0.010
        skin(lathe("Vial", tuple(p - Vector((0, 0, 0.026))), (0, 0, 1), [(0.0, 0), (0.0095, 0.002), (0.0095, 0.038), (0.005, 0.046), (0.005, 0.050)], "glow" if k in (1, 4) else "porcelain", 14), spine)
        skin(lathe("Cork", tuple(p + Vector((0, 0, 0.020))), (0, 0, 1), [(0.0065, 0), (0.0075, 0.002), (0.0075, 0.010), (0.0, 0.012)], "brass", 12), spine)
else:  # The cape is held by a chain between two rosettes.
    for s in (1, -1):
        skin(lathe("Rosette", (s * 0.058, 0.118, 1.500), (s * 0.35, 1, 0.45), [(0.0, 0.010), (0.009, 0.009), (0.013, 0.004), (0.020, 0.003), (0.020, -0.004)], "brass", 20, lambda i, a: 1 + (0.10 * math.cos(a * 8) if i > 2 else 0)), rigid("chest"))
    for sag in (0.018, 0.034):
        chain_ = [(x * 0.055, 0.128 + 0.010 * (1 - x * x), 1.500 - sag * (1 - x * x)) for x in [k / 9 - 1 for k in range(19)]]
        for k, q in enumerate(chain_):
            skin(ball("Link", q, (0.0042, 0.0026, 0.0026) if k % 2 else (0.003, 0.003, 0.0042), "brass", 8, 5), rigid("chest"))

# --- vessel on the back and hooked staff ------------------------------------------------------------
chest = rigid("chest")
skin(lathe("VesselLow", (0, -0.292, 1.10), (0, 0, 1), [(0.04, -0.02), (0.075, 0), (0.078, 0.035), (0.070, 0.042)], "brass", 28), chest)
skin(lathe("VesselTop", (0, -0.292, 1.40), (0, 0, 1), [(0.070, 0), (0.078, 0.006), (0.075, 0.045), (0.035, 0.070), (0.030, 0.095), (0.0, 0.10)], "brass", 28), chest)
skin(lathe("VesselCore", (0, -0.292, 1.142), (0, 0, 1), [(0.056, 0), (0.060, 0.03), (0.060, 0.23), (0.056, 0.258)], "glow", 24), chest)
for i in range(6):
    a = math.tau * i / 6 + 0.3
    p = Vector((math.cos(a) * 0.070, -0.292 + math.sin(a) * 0.070, 1.13))
    skin(tube("Cage", [p, p + Vector((0, 0, 0.28))], 0.0045, "brass", 6), chest)
for z in (1.16, 1.40):
    skin(tube("Strap", [(-0.13, -0.17, z), (0, -0.215, z), (0.13, -0.17, z)], 0.014, "leather", 8), chest)

grip = Vector((0.252, 0.022, 0.815))
staff = [tube("Pole", [grip + Vector((0, -0.62, 0)), grip + Vector((0, 0.62, 0))], 0.0135, "walnut", 12)]
for y in (-0.62, -0.16, 0.12, 0.58):
    staff.append(lathe("Ring", grip + Vector((0, y, 0)), (0, 1, 0), [(0.013, 0), (0.0185, 0.002), (0.0185, 0.026), (0.013, 0.028)], "brass", 16))
hook = [grip + Vector((0, 0.60, 0))]
for i in range(11):
    a = math.radians(-90 + i * 24)
    hook.append(grip + Vector((0, 0.70 + math.cos(a) * 0.085, 0.085 + math.sin(a) * 0.085)))
staff.append(tube("Hook", hook, [0.014, 0.0135, 0.013, 0.0125, 0.012, 0.0115, 0.011, 0.010, 0.0085, 0.0065, 0.004, 0.0015], "steel", 12))
if WEIGHER:
    for o in staff:
        bpy.data.objects.remove(o)
    staff = [lathe("Tube", grip + Vector((0, 0.02, 0.055)), (0, 1, 0), [(0.030, -0.16), (0.036, -0.15), (0.036, 0.05), (0.024, 0.09), (0.022, 0.44), (0.034, 0.50), (0.046, 0.53), (0.040, 0.531), (0.02, 0.48)], "steel", 28),
             lathe("Charge", grip + Vector((0, -0.10, 0.055)), (0, 1, 0), [(0.037, 0), (0.0385, 0.02), (0.0385, 0.09), (0.037, 0.11)], "glow", 24),
             lathe("Mouth", grip + Vector((0, 0.525, 0.055)), (0, 1, 0), [(0.034, 0), (0.034, 0.004)], "glow", 24),
             tube("Handle", [grip + Vector((0, 0, 0.03)), grip + Vector((0, -0.01, -0.05))], 0.016, "walnut", 12),
             tube("Stock", [grip + Vector((0, -0.12, 0.05)), grip + Vector((0, -0.24, 0.02)), grip + Vector((0, -0.34, -0.01))], [0.028, 0.022, 0.034], "walnut", 14)]
    for y in (-0.14, 0.05, 0.10, 0.44):
        staff.append(lathe("Ring", grip + Vector((0, y, 0.055)), (0, 1, 0), [(0.03, 0), (0.041, 0.002), (0.041, 0.014), (0.03, 0.016)], "brass", 24))
skin(join("Staff", staff), rigid("hand.R"))

body = join("Collector", parts)
print("collector triangles:", sum(len(p.vertices) - 2 for p in body.data.polygons))

# --- rig ------------------------------------------------------------------------------------------
rig = build_rig(body)


CARRY = {"upperarm.R": (12, -8, 0), "forearm.R": (42, 0, 0), "hand.R": (-14, 0, 0), "upperarm.L": (4, 9, 0), "forearm.L": (14, 0, 0)}
pose = lambda **k: {**CARRY, **{n.replace("_", "."): v for n, v in k.items()}}

action("idle", {f: pose(spine=(-2 - b, 0, 0), chest=(-3 + b * 1.6, 0, sway), neck=(3 - b, 0, 0), head=(-2, 3 + sway, -sway),
                        thigh_R=(3, -3, 0), thigh_L=(-3, 3, 0), upperarm_R=(12 + b, -8 - b, 0), upperarm_L=(4 + b, 9 + b, 0), root=(0, 0, -0.004 - b * 0.002))
                for f, b, sway in ((0, 0, 0), (22, 1.5, 1.5), (45, 0, 0), (67, 1.5, -1.5), (90, 0, 0))})
action("search", {f: pose(chest=(-6, 0, z * 0.35), neck=(0, 0, z * 0.25), head=(x, 0, z * 0.6), spine=(-4, 0, z * 0.15), thigh_R=(8, -3, 0), shin_R=(-10, 0, 0),
                          thigh_L=(-4, 3, 0), upperarm_R=(26, -10, 0), forearm_R=(54, 0, 0), root=(0, 0, -0.012))
                  for f, z, x in ((0, 0, 0), (18, 42, -5), (34, 46, 4), (56, -44, -4), (72, -48, 5), (90, 0, 0))})


action("walk", stride(34, 23, 42, 4, 0.022, 14, (10, 44, 16, -14)))
action("run", stride(20, 40, 78, 17, 0.05, 30, (28, 78, 62, -30)))
action("attack", {
    0: pose(),
    9: pose(hips=(0, 0, -14), spine=(5, 0, -14), chest=(8, 0, -24), head=(0, 0, 34), upperarm_R=(128, -34, 0), forearm_R=(62, 0, 0), hand_R=(18, 0, 0),
            upperarm_L=(44, 12, 0), forearm_L=(40, 0, 0), thigh_R=(-16, 0, 0), shin_R=(-8, 0, 0), thigh_L=(18, 0, 0), shin_L=(-20, 0, 0), root=(0, -0.05, -0.03)),
    12: pose(hips=(0, 0, -12), spine=(6, 0, -15), chest=(9, 0, -26), head=(0, 0, 36), upperarm_R=(134, -36, 0), forearm_R=(66, 0, 0), hand_R=(20, 0, 0),
             upperarm_L=(46, 12, 0), forearm_L=(42, 0, 0), thigh_R=(-16, 0, 0), shin_R=(-8, 0, 0), thigh_L=(20, 0, 0), shin_L=(-22, 0, 0), root=(0, -0.05, -0.03)),
    16: pose(hips=(0, 0, 16), spine=(-16, 0, 14), chest=(-20, 0, 22), head=(20, 0, -26), upperarm_R=(62, 6, 0), forearm_R=(16, 0, 0), hand_R=(-22, 0, 0),
             upperarm_L=(-24, 14, 0), forearm_L=(26, 0, 0), thigh_R=(-22, 0, 0), shin_R=(-12, 0, 0), thigh_L=(38, 0, 0), shin_L=(-44, 0, 0), root=(0, 0.16, -0.10)),
    21: pose(hips=(0, 0, 18), spine=(-18, 0, 15), chest=(-22, 0, 26), head=(24, 0, -28), upperarm_R=(40, 16, 0), forearm_R=(12, 0, 0), hand_R=(-20, 0, 0),
             upperarm_L=(-20, 14, 0), forearm_L=(24, 0, 0), thigh_R=(-22, 0, 0), shin_R=(-12, 0, 0), thigh_L=(38, 0, 0), shin_L=(-44, 0, 0), root=(0, 0.16, -0.10)),
    34: pose()})
AIM = dict(hips=(0, 0, -10), chest=(-3, 0, -6), head=(0, 0, 14), upperarm_R=(66, -4, 0), forearm_R=(26, 0, 0), hand_R=(-88, 0, 0), upperarm_L=(58, -34, 0), forearm_L=(34, 0, 0),
           thigh_R=(-10, -3, 0), shin_R=(-6, 0, 0), thigh_L=(14, 3, 0), shin_L=(-16, 0, 0), root=(0, 0, -0.02))
if WEIGHER:
    action("aim", {0: pose(), 9: pose(**AIM), 30: pose(**{**AIM, "chest": (-4, 0, -6)}), 40: pose(**AIM)})
    action("shoot", {0: pose(**AIM), 3: pose(**{**AIM, "chest": (6, 0, -12), "upperarm_R": (82, -4, 0), "hand_R": (-78, 0, 0), "root": (0, -0.05, -0.03)}), 12: pose(**AIM), 24: pose()})
action("hit", {0: pose(), 3: pose(spine=(12, 0, -8), chest=(15, 0, -14), head=(-14, 0, 8), upperarm_R=(30, -20, 0), forearm_R=(60, 0, 0), upperarm_L=(34, 24, 0),
                                  forearm_L=(48, 0, 0), thigh_R=(-14, 0, 0), thigh_L=(10, 0, 0), shin_L=(-14, 0, 0), root=(0, -0.06, -0.02)), 15: pose()})
shake = {}
for i in range(13):
    k = (-1) ** i
    j = math.sin(i * 2.3)
    shake[i * 3] = pose(spine=(8 + 3 * j, 4 * k, 0), chest=(10 - 4 * k, 0, 5 * j), neck=(8, 0, 6 * k), head=(12 + 5 * k, 7 * j, 0), upperarm_R=(24 + 5 * k, -26 - 4 * j, 0),
                        forearm_R=(82 + 7 * j, 0, 0), upperarm_L=(26 - 6 * k, 28 + 4 * j, 0), forearm_L=(88 - 7 * k, 0, 0), thigh_R=(10 + 2 * k, -4, 0), shin_R=(-20, 0, 0),
                        thigh_L=(6 - 2 * k, 4, 0), shin_L=(-16, 0, 0), root=(0.004 * k, 0, -0.025))
shake[36] = shake[0]
action("shock", shake)
knees = dict(thigh_R=(6, -5, 0), thigh_L=(2, 5, 0), shin_R=(-92, 0, 0), shin_L=(-90, 0, 0), foot_R=(-38, 0, 0), foot_L=(-38, 0, 0))
flat = dict(thigh_R=(4, -7, 0), thigh_L=(2, 8, 0), shin_R=(-8, 0, 0), shin_L=(-14, 0, 0), foot_R=(-52, 0, 0), foot_L=(-50, 0, 0))
action("death", {
    0: pose(),
    7: pose(spine=(10, 0, 6), chest=(14, 0, 10), head=(-20, 0, -8), upperarm_R=(20, -30, 0), upperarm_L=(18, 34, 0), thigh_L=(16, 0, 0), shin_L=(-30, 0, 0), root=(0, -0.05, -0.04)),
    18: pose(spine=(-6, 0, 0), chest=(-10, 0, 4), head=(-20, 0, 0), upperarm_R=(8, -16, 0), forearm_R=(20, 0, 0), upperarm_L=(6, 16, 0), root=(0, -0.02, -0.49), **knees),
    25: pose(spine=(-10, 0, 0), chest=(-14, 0, 6), head=(-26, 0, 0), upperarm_R=(10, -14, 0), forearm_R=(16, 0, 0), upperarm_L=(8, 14, 0), root=(0, 0.0, -0.50), **knees),
    36: pose(hips=(-84, 0, 0), spine=(-3, 0, 0), chest=(4, 0, 0), neck=(8, 0, 0), head=(18, 0, 34), upperarm_R=(74, -30, 0), forearm_R=(22, 0, 0), hand_R=(-8, 0, 0),
             upperarm_L=(18, 26, 0), forearm_L=(26, 0, 0), root=(0, 0.30, -0.83), **flat),
    40: pose(hips=(-82, 0, 0), spine=(-3, 0, 0), chest=(6, 0, 0), neck=(8, 0, 0), head=(16, 0, 36), upperarm_R=(76, -30, 0), forearm_R=(20, 0, 0), hand_R=(-8, 0, 0),
             upperarm_L=(18, 26, 0), forearm_L=(26, 0, 0), root=(0, 0.30, -0.80), **flat),
    45: pose(hips=(-84, 0, 0), spine=(-3, 0, 0), chest=(4, 0, 0), neck=(8, 0, 0), head=(18, 0, 36), upperarm_R=(74, -30, 0), forearm_R=(20, 0, 0), hand_R=(-8, 0, 0),
             upperarm_L=(18, 26, 0), forearm_L=(26, 0, 0), root=(0, 0.30, -0.83), **flat)})
export(os.path.join(out, "weigher.glb" if WEIGHER else "collector.glb"), True)

# Contact sheet of key poses for quick review.
if "--preview" in sys.argv:
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "MATERIAL"
    scene.display.shading.show_cavity = True
    scene.render.resolution_x, scene.render.resolution_y = 420, 520
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    scene.collection.objects.link(cam)
    scene.camera = cam
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = 2.6
    where = Vector((2.4, 3.0, 1.4))
    cam.location = where
    cam.rotation_euler = (Vector((0, 0, 0.95)) - where).to_track_quat("-Z", "Y").to_euler()
    for name, frame in (("idle", 0), ("walk", 0), ("walk", 8), ("run", 5), ("attack", 12), ("attack", 16), ("shock", 6), ("death", 20), ("death", 45)) + ((("aim", 20), ("shoot", 3)) if WEIGHER else ()):
        rig.animation_data.action = bpy.data.actions[name]
        if hasattr(rig.animation_data, "action_slot") and bpy.data.actions[name].slots:
            rig.animation_data.action_slot = bpy.data.actions[name].slots[0]
        scene.frame_set(frame)
        scene.render.filepath = os.path.join(sys.argv[sys.argv.index("--preview") + 1], "pose_%s_%02d.png" % (name, frame))
        bpy.ops.render.render(write_still=True)
print("collector done")
