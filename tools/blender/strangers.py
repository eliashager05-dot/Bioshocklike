"""Builds, rigs and animates two enemies of the city: the Weightless ("Der Leichte") and, with --heavy, the Bearer
("Der Träger"). Same skeleton and clip names as the Collector, plus crouch/leap or roar/slam.
Run: blender -b --factory-startup -P tools/blender/strangers.py -- assets/models [--heavy] [--preview dir]"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *  # noqa: E402,F403
from kit import bmesh, bpy, Vector  # noqa: E402
from humanoid import *  # noqa: E402,F403
from humanoid import parts  # noqa: E402

out = sys.argv[sys.argv.index("--") + 1]
HEAVY = "--heavy" in sys.argv
reset()
head, chest, hips = rigid("head"), rigid("chest"), rigid("hips")


if HEAVY:
    # A walking strongroom: leather and iron over a barrel of a body, four vessels in a frame on the back.
    fold = lambda i, a: 1.0 + max(0, 4 - i) * 0.010 * math.cos(a * 7)
    skin(loft("Apron", [((0, 0.0, 0.40), 0.335, 0.285), ((0, 0.0, 0.62), 0.330, 0.280), ((0, 0.0, 0.86), 0.315, 0.262), ((0, 0.01, 1.02), 0.310, 0.258)],
              "coat", 44, fold), coat)
    skin(loft("Trunk", [((0, 0.01, 0.94), 0.300, 0.250), ((0, 0.02, 1.08), 0.335, 0.285), ((0, 0.02, 1.24), 0.352, 0.292), ((0, 0.01, 1.40), 0.350, 0.270),
                        ((0, 0, 1.52), 0.290, 0.215), ((0, 0, 1.60), 0.170, 0.150)], "leather", 44), spine)
    def trunk(z, deg, out_):  # On the breastplate, which follows the barrel of the body.
        a, k = math.radians(deg), ramp(z, 1.36, 1.56)
        d = Vector((math.cos(a) * 0.9, math.sin(a), 0.35 * k)).normalized()
        return Vector((math.cos(a) * (0.350 - 0.075 * k), 0.018 + math.sin(a) * (0.292 - 0.055 * k), z)) + d * out_, d
    wide = lambda z: 52 - 16 * ramp(z, 1.36, 1.52) - 8 * ramp(z, 1.16, 1.04)
    skin(sheet("Breast", 40, 26, lambda u, v: trunk(1.03 + 0.49 * v, 90 + wide(1.03 + 0.49 * v) * (1 - 2 * u), 0.012 + 0.020 * math.sin(math.pi * v) * (1 - abs(1 - 2 * u)) ** 0.7), "steel", 0.012), spine)
    for z in (1.055, 1.27, 1.49):
        for t in (-0.94, -0.5, 0.5, 0.94):
            p, d = trunk(z, 90 + wide(z) * t, 0.024 if abs(t) > 0.9 else 0.034)
            skin(ball("Rivet", tuple(p), (0.011, 0.011, 0.011), "brass", 10, 6), spine)
    for z in (1.12, 1.28, 1.44):
        for x in (-0.165, 0.165):
            skin(ball("Rivet", (x, 0.300 - abs(z - 1.26) * 0.18, z), (0.015, 0.012, 0.015), "brass", 10, 6), spine)
    skin(lathe("Belt", (0, 0.01, 0.985), (0, 0, 1), [(0.29, 0), (0.335, 0.005), (0.335, 0.075), (0.29, 0.08)], "brass", 44, lambda i, a: 1.0 - 0.15 * math.sin(a) ** 2), hips)
    skin(lathe("Gorget", (0, 0, 1.53), (0, 0, 1), [(0.235, -0.02), (0.225, 0.03), (0.165, 0.07), (0.150, 0.13), (0.135, 0.13)], "brass", 36), chest)
    for side, s in (("R", 1), ("L", -1)):
        skin(loft("Arm" + side, [((s * 0.27, 0, 1.52), 0.090, 0.100), ((s * 0.315, 0, 1.44), 0.120, 0.125), ((s * 0.335, 0, 1.28), 0.105, 0.110), ((s * 0.345, 0, 1.19), 0.090, 0.095),
                                 ((s * 0.355, 0.01, 1.08), 0.105, 0.108), ((s * 0.360, 0.014, 0.93), 0.092, 0.096)], "leather", 22), chain(["upperarm." + side, "forearm." + side], [1.20]))
        skin(ball("Pauldron" + side, (s * 0.310, 0, 1.485), (0.150, 0.155, 0.115), "steel", 28, 16), rigid("upperarm." + side))
        skin(lathe("PauldronRim" + side, (s * 0.325, 0, 1.42), (s * 0.35, 0, -1), [(0.128, 0), (0.146, 0.004), (0.146, 0.024), (0.128, 0.028)], "brass", 28), rigid("upperarm." + side))
        skin(lathe("Gauntlet" + side, (s * 0.358, 0.012, 1.10), (0, 0, -1), [(0.10, 0), (0.122, 0.01), (0.112, 0.17), (0.125, 0.19), (0.10, 0.195)], "steel", 26), rigid("forearm." + side))
        fist = [ball("Fist", (s * 0.362, 0.03, 0.80), (0.085, 0.105, 0.100), "steel", 22, 14)]
        for k in range(4):
            fist.append(ball("Knuckle", (s * 0.362, 0.105 - k * 0.048, 0.735), (0.075, 0.028, 0.040), "steel", 14, 8))
        fist.append(ball("Thumb", (s * 0.310, 0.09, 0.80), (0.035, 0.045, 0.060), "steel", 14, 8))
        skin(join("Hand" + side, fist), rigid("hand." + side))
        skin(loft("Leg" + side, [((s * 0.140, 0, 1.0), 0.140, 0.150), ((s * 0.150, 0, 0.78), 0.132, 0.140), ((s * 0.155, 0, 0.54), 0.108, 0.118), ((s * 0.158, -0.005, 0.30), 0.105, 0.115)],
                  "trousers", 22), chain(["thigh." + side, "shin." + side], [0.54]))
        skin(ball("Knee" + side, (s * 0.156, 0.075, 0.54), (0.085, 0.060, 0.090), "steel", 18, 12), rigid("shin." + side))
        skin(loft("Boot" + side, [((s * 0.158, -0.005, 0.40), 0.122, 0.132), ((s * 0.158, -0.005, 0.20), 0.112, 0.125), ((s * 0.158, 0.01, 0.08), 0.118, 0.155), ((s * 0.158, 0.02, 0.0), 0.130, 0.175)],
                  "leather", 22), chain(["shin." + side, "foot." + side], [0.10], 0.04))
        skin(lathe("Sole" + side, (s * 0.158, 0.03, 0.0), (0, 0, 1), [(0.0, 0), (0.150, 0.0), (0.155, 0.05), (0.13, 0.055)], "steel", 26, lambda i, a: 1.0 + 0.32 * abs(math.sin(a))), rigid("foot." + side))
    # Diver's helmet. Behind the port somebody still looks out.
    def opened(o, y, r):
        bm = bmesh.new()
        bm.from_mesh(o.data)
        bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.y > y and math.hypot(v.co.x, v.co.z - 1.737) < r], context="VERTS")
        bm.to_mesh(o.data)
        bm.free()
        return o
    HELM = [(0.135, 0), (0.158, 0.012), (0.170, 0.03), (0.178, 0.06), (0.182, 0.09), (0.183, 0.12), (0.180, 0.15), (0.174, 0.18), (0.165, 0.21), (0.150, 0.235), (0.132, 0.257), (0.110, 0.275), (0.076, 0.291), (0.04, 0.30), (0.0, 0.303)]
    skin(opened(lathe("Helmet", (0, 0, 1.62), (0, 0, 1), HELM, "brass", 72), 0.05, 0.112), head)
    inner = opened(lathe("Lining", (0, 0, 1.62), (0, 0, 1), [(x * 0.95, z * 0.985) for x, z in HELM], "leather", 72), 0.05, 0.112)
    inner.data.flip_normals()
    skin(inner, head)
    skin(lathe("Port", (0, 0.105, 1.737), (0, 1, 0), [(0.128, 0), (0.132, 0.020), (0.132, 0.055), (0.122, 0.072), (0.104, 0.072), (0.100, 0.050), (0.100, 0.0)], "steel", 48, None, False), head)
    skin(lathe("PortRim", (0, 0.105, 1.737), (0, 1, 0), [(0.120, 0.070), (0.119, 0.078), (0.108, 0.078), (0.106, 0.070)], "brass", 48, None, False), head)
    for k in range(12):
        a = math.tau * (k + 0.5) / 12
        skin(ball("Bolt", (math.cos(a) * 0.1275, 0.166, 1.737 + math.sin(a) * 0.1275), (0.0075, 0.007, 0.0075), "brass", 10, 6), head)
    for x in (-0.062, 0.062):
        half = math.sqrt(0.110 ** 2 - x * x)
        skin(tube("Bar", [(x, 0.176 + 0.034 * math.cos(t * math.pi / 2) ** 0.7, 1.737 + half * t) for t in [k / 8 - 1 for k in range(17)]], 0.0055, "brass", 10), head)
    for s in (1, -1):  # Little side windows, lit from inside.
        skin(lathe("SidePort", (s * 0.168, -0.010, 1.760), (s, 0, 0.1), [(0.050, 0), (0.052, 0.018), (0.044, 0.026), (0.036, 0.026), (0.035, 0.012)], "steel", 28, None, False), head)
        skin(lathe("SideLight", (s * 0.176, -0.010, 1.761), (s, 0, 0.1), [(0.036, 0), (0.030, 0.008), (0.0, 0.012)], "glow", 24), head)
        skin(tube("SideBar", [(s * 0.192, -0.048, 1.762), (s * 0.204, -0.010, 1.764), (s * 0.192, 0.028, 1.762)], 0.004, "brass", 6), head)
        skin(tube("Hose", [(s * 0.090, -0.150, 1.690), (s * 0.130, -0.235, 1.660), (s * 0.150, -0.300, 1.560), (s * 0.145, -0.370, 1.500)], 0.020, "leather", 14), lambda co: {"head": ramp(co.z, 1.60, 1.69), "chest": 1 - ramp(co.z, 1.60, 1.69)})
    skin(tube("Crest", [(0, 0.080, 1.893), (0, 0.040, 1.925), (0, -0.030, 1.934), (0, -0.090, 1.905), (0, -0.135, 1.850)], [0.006, 0.013, 0.015, 0.013, 0.006], "steel", 12), head)
    # On the breastplate: a gauge that shows how much is being carried, and the number of the carrier.
    p, d = trunk(1.375, 72, 0.030)
    right = Vector((d.y, -d.x, 0)).normalized()
    over = right.cross(d)
    skin(lathe("Gauge", tuple(p), tuple(d), [(0.052, -0.01), (0.055, 0.012), (0.048, 0.020), (0.043, 0.020), (0.042, 0.010)], "brass", 36, None, False), spine)
    skin(lathe("Dial", tuple(p + d * 0.010), tuple(d), [(0.043, 0), (0.0, 0.0005)], "porcelain", 30), spine)
    for k in range(9):
        a = math.radians(-40 + k * 32.5)
        q = p + d * 0.0115 + (right * math.cos(a) + over * math.sin(a)) * 0.034
        skin(tube("Tick", [q, q + (right * math.cos(a) + over * math.sin(a)) * 0.006], 0.0010, "black", 4), spine)
    skin(tube("Needle", [p + d * 0.0130 - (right + over * 0.4) * 0.008, p + d * 0.0130 + (right + over * 0.4) * 0.029], [0.0018, 0.0008], "paint", 6), spine)
    skin(sheet("Number", 16, 4, lambda u, v: trunk(1.10 + 0.075 * v, 116 - 26 * (1 - u) + 8, 0.040), "brass", 0.004), spine)
    # Frame with four vessels: the only soft part.
    for x in (-0.145, 0.145):
        for z in (1.02, 1.34):
            skin(lathe("Vessel", (x, -0.385, z), (0, 0, 1), [(0.05, -0.02), (0.088, 0), (0.090, 0.03), (0.080, 0.035)], "brass", 22), chest)
            skin(lathe("Core", (x, -0.385, z + 0.03), (0, 0, 1), [(0.066, 0), (0.078, 0.04), (0.078, 0.17), (0.060, 0.21)], "glow", 20), chest)
            skin(lathe("Lid", (x, -0.385, z + 0.235), (0, 0, 1), [(0.074, 0), (0.080, 0.006), (0.06, 0.03), (0.0, 0.045)], "brass", 22), chest)
        skin(tube("Post", [(x * 1.75, -0.36, 0.98), (x * 1.75, -0.36, 1.66)], 0.016, "steel", 8), chest)
    for z in (0.99, 1.31, 1.64):
        skin(tube("Rail", [(-0.254, -0.36, z), (0, -0.40, z), (0.254, -0.36, z)], 0.015, "steel", 8), chest)
        skin(tube("Brace", [(-0.20, -0.20, z), (-0.254, -0.36, z)], 0.014, "steel", 8), chest)
        skin(tube("Brace", [(0.20, -0.20, z), (0.254, -0.36, z)], 0.014, "steel", 8), chest)
else:
    # Somebody who has given away nearly everything. Cords and scrap iron keep the rest on the ground.
    rag = lambda i, a: 1.0 + max(0, 3 - i) * 0.05 * math.cos(a * 7 + 1.0) + max(0, 2 - i) * 0.04 * math.cos(a * 13)
    skin(loft("Shirt", dense([((0, -0.01, 0.66), 0.180, 0.150), ((0, -0.008, 0.80), 0.165, 0.132), ((0, 0, 0.98), 0.140, 0.108), ((0, 0, 1.10), 0.118, 0.090), ((0, 0.004, 1.24), 0.140, 0.104),
                        ((0, 0.002, 1.38), 0.160, 0.112), ((0, 0, 1.48), 0.158, 0.096), ((0, 0, 1.54), 0.090, 0.072)]), "rag", 88, lambda i, a: rag(i / 4, a) * (1 + 0.012 * math.sin(i * 0.9 + math.cos(a) * 4) + 0.008 * math.cos(a * 12)), False, 180), coat)
    skin(loft("Body", [((0, 0, 0.90), 0.105, 0.080), ((0, 0, 1.10), 0.092, 0.070), ((0, 0, 1.36), 0.135, 0.090), ((0, 0, 1.52), 0.075, 0.060)], "black", 20), spine)
    skin(ball("Hollow", (0, 0.075, 1.33), (0.050, 0.046, 0.075), "glow", 18, 12), spine)
    skin(ball("HollowBack", (0, -0.082, 1.31), (0.040, 0.034, 0.090), "glow", 18, 12), spine)
    for i in range(4):  # Ribs of wire around the hollow.
        z = 1.265 + i * 0.045
        skin(tube("Rib", [(-0.115, 0.055, z), (-0.05, 0.118, z - 0.01), (0, 0.126, z), (0.05, 0.118, z - 0.01), (0.115, 0.055, z)], 0.0055, "brass", 6), spine)
    for z, tilt in ((1.04, 0.02), (1.075, -0.02), (1.11, 0.01)):
        loop = [(math.cos(a) * 0.135, math.sin(a) * 0.106, z + tilt * math.cos(a)) for a in [math.tau * k / 20 for k in range(21)]]
        skin(tube("Cord", loop, 0.0075, "walnut", 6), spine)
    for x, y, low, r in ((0.13, 0.05, 0.52, 0.042), (-0.12, 0.07, 0.60, 0.034), (0.03, -0.125, 0.48, 0.046), (-0.10, -0.08, 0.66, 0.030)):
        side = "thigh.R" if x > 0 else "thigh.L"
        hang = lambda co, side=side: {"hips": 0.55, side: 0.45}
        skin(tube("Line", [(x, y, 1.05), (x * 1.15, y * 1.2, (low + 1.05) / 2), (x * 1.2, y * 1.3, low + r)], 0.005, "walnut", 5), hang)
        skin(ball("Weight", (x * 1.2, y * 1.3, low), (r, r, r * 1.15), "steel", 14, 10), hang)
    for side, s in (("R", 1), ("L", -1)):
        skin(loft("Arm" + side, [((s * 0.150, 0, 1.440), 0.028, 0.030), ((s * 0.200, 0, 1.415), 0.034, 0.038), ((s * 0.232, 0, 1.24), 0.030, 0.032), ((s * 0.245, 0, 1.18), 0.032, 0.033),
                                 ((s * 0.262, 0.012, 0.95), 0.022, 0.024)], "hand", 20), chain(["upperarm." + side, "forearm." + side], [1.20]))
        skin(loft("Sleeve" + side, dense([((s * 0.095, 0, 1.462), 0.026, 0.040), ((s * 0.150, 0, 1.470), 0.044, 0.054), ((s * 0.198, 0, 1.436), 0.056, 0.060), ((s * 0.232, 0, 1.28), 0.066, 0.068), ((s * 0.244, 0, 1.12), 0.074, 0.076)]),
                  "rag", 48, lambda i, a: crease(i, a) * (1 + max(i - 12, 0) * 0.016 * math.cos(a * 6)), False, 180), chain(["upperarm." + side, "forearm." + side], [1.20]))
        hand = [ball("Palm", (s * 0.266, 0.016, 0.885), (0.018, 0.034, 0.048), "hand", 14, 10)]
        for k in range(4):  # Too long, and ending in hooks.
            y = 0.044 - k * 0.019
            hand.append(tube("Finger", [(s * 0.268, y, 0.85), (s * 0.276, y + 0.006, 0.78), (s * 0.262, y + 0.012, 0.715), (s * 0.232, y + 0.016, 0.685)], [0.009, 0.008, 0.007, 0.0015], "hand", 8))
        hand.append(tube("Thumb", [(s * 0.260, 0.042, 0.88), (s * 0.244, 0.072, 0.83), (s * 0.226, 0.074, 0.79)], [0.010, 0.008, 0.002], "hand", 8))
        skin(join("Hand" + side, hand), rigid("hand." + side))
        skin(loft("Leg" + side, [((s * 0.080, 0, 1.0), 0.068, 0.070), ((s * 0.092, 0.004, 0.78), 0.052, 0.056), ((s * 0.104, 0.008, 0.55), 0.036, 0.042), ((s * 0.107, -0.004, 0.36), 0.036, 0.042),
                                 ((s * 0.110, -0.010, 0.10), 0.024, 0.028)], "trousers", 18), chain(["thigh." + side, "shin." + side], [0.54]))
        skin(loft("Foot" + side, [((s * 0.110, -0.050, 0.030), 0.024, 0.026), ((s * 0.110, 0.01, 0.050), 0.030, 0.040), ((s * 0.112, 0.09, 0.028), 0.034, 0.022), ((s * 0.112, 0.165, 0.016), 0.018, 0.010)],
                  "hand", 16), rigid("foot." + side))
        skin(lathe("Shackle" + side, (s * 0.109, -0.008, 0.125), (0, 0, 1), [(0.030, 0), (0.044, 0.003), (0.044, 0.030), (0.030, 0.033)], "steel", 18), rigid("shin." + side))

body = join("Stranger", parts)
print("triangles:", sum(len(p.vertices) - 2 for p in body.data.polygons))
rig = build_rig(body)

REST = ({"upperarm.R": (8, -20, 0), "forearm.R": (24, 0, 0), "upperarm.L": (8, 20, 0), "forearm.L": (24, 0, 0), "head": (6, 0, 0), "chest": (-6, 0, 0)} if HEAVY else
        {"upperarm.R": (18, -16, 0), "forearm.R": (46, 0, 0), "hand.R": (20, 0, 0), "upperarm.L": (18, 16, 0), "forearm.L": (46, 0, 0), "hand.L": (20, 0, 0),
         "spine": (-12, 0, 0), "chest": (-14, 0, 0), "head": (18, 0, 0), "thigh.R": (16, -4, 0), "shin.R": (-26, 0, 0), "thigh.L": (12, 4, 0), "shin.L": (-22, 0, 0)})
pose = lambda **k: {**REST, **({} if HEAVY else {"root": (0, 0, -0.035)}), **{n.replace("_", "."): v for n, v in k.items()}}
b0 = 0 if HEAVY else 1

action("idle", {f: pose(chest=(-6 - 8 * b0 + b * 2, 0, s), head=(6 + 12 * b0 - b, s * 2.5, -s * 2), upperarm_R=(8 + 10 * b0 + b, -20 + 4 * b0 - b * 2, 0), upperarm_L=(8 + 10 * b0 - b, 20 - 4 * b0 + b * 2, 0),
                        root=(0.006 * s, 0, -0.035 * b0 + 0.012 * b * b0)) for f, b, s in ((0, 0, 0), (18, 1.5, 2.5), (36, 0, 0), (54, 1.5, -2.5), (72, 0, 0))})
action("search", {f: pose(chest=(-8 - 8 * b0, 0, z * 0.4), neck=(0, 0, z * 0.3), head=(4 + 14 * b0, z * 0.3 * b0, z * 0.6)) for f, z in ((0, 0), (16, 40), (30, 44), (50, -42), (66, -46), (80, 0))})


def lean(frames, extra):
    for p in frames.values():
        for bone, add in extra.items():
            p[bone] = tuple(a + b for a, b in zip(p.get(bone, (0, 0, 0)), add))
    return frames


if HEAVY:
    action("walk", lean(stride(44, 22, 34, 6, 0.035, 12, (8, 24, 24, 0)), {"upperarm.R": (0, -14, 0), "upperarm.L": (0, 14, 0), "thigh.R": (0, -5, 0), "thigh.L": (0, 5, 0)}))
    action("run", lean(stride(26, 34, 58, 26, 0.06, 26, (18, 60, 60, 0)), {"upperarm.R": (0, -18, 0), "upperarm.L": (0, 18, 0), "thigh.R": (0, -5, 0), "thigh.L": (0, 5, 0)}))
    up = dict(spine=(8, 0, 0), chest=(14, 0, 0), head=(-8, 0, 0), upperarm_R=(158, -14, 0), forearm_R=(40, 0, 0), upperarm_L=(158, 14, 0), forearm_L=(40, 0, 0), thigh_R=(8, -8, 0), thigh_L=(-6, 8, 0),
              shin_R=(-10, 0, 0), shin_L=(-8, 0, 0), root=(0, -0.05, 0))
    down = dict(hips=(-14, 0, 0), spine=(-26, 0, 0), chest=(-30, 0, 0), head=(34, 0, 0), upperarm_R=(64, -4, 0), forearm_R=(10, 0, 0), upperarm_L=(64, 4, 0), forearm_L=(10, 0, 0),
                thigh_R=(74, -12, 0), shin_R=(-84, 0, 0), thigh_L=(58, 12, 0), shin_L=(-88, 0, 0), foot_R=(12, 0, 0), foot_L=(12, 0, 0), root=(0, 0.10, -0.36))
    action("slam", {0: pose(), 14: pose(**up), 21: pose(**{**up, "chest": (18, 0, 0)}), 27: pose(**down), 38: pose(**down), 56: pose()})
    action("attack", {0: pose(), 14: pose(**up), 27: pose(**down), 50: pose()})
    wide = dict(spine=(6, 0, 0), chest=(16, 0, 0), head=(-20, 0, 0), upperarm_R=(-8, -58, 0), forearm_R=(66, 0, 0), upperarm_L=(-8, 58, 0), forearm_L=(66, 0, 0), thigh_R=(14, -10, 0), shin_R=(-20, 0, 0),
                thigh_L=(-8, 10, 0), shin_L=(-10, 0, 0), root=(0, 0, -0.03))
    action("roar", {0: pose(), 12: pose(**wide), 18: pose(**{**wide, "head": (-24, 0, 8)}), 24: pose(**{**wide, "head": (-22, 0, -8)}), 32: pose(**{**wide, "chest": (-14, 0, 0), "head": (6, 0, 0)}), 60: pose(**{**wide, "chest": (-14, 0, 0), "head": (6, 0, 0)})})
else:
    action("walk", lean(stride(38, 20, 46, 14, 0.02, 8, (22, 50, 50, 20)), {"head": (14, 0, 0), "spine": (-10, 0, 0), "thigh.R": (8, 0, 0), "thigh.L": (8, 0, 0), "shin.R": (-14, 0, 0), "shin.L": (-14, 0, 0)}))
    action("run", lean(stride(18, 44, 86, 30, -0.05, 14, (-34, 20, 20, 10)), {"head": (18, 0, 0), "upperarm.R": (0, -24, 0), "upperarm.L": (0, 24, 0), "root": (0, 0, 0.06)}))
    low = dict(hips=(-18, 0, 0), spine=(-26, 0, 0), chest=(-24, 0, 0), head=(52, 0, 0), upperarm_R=(-38, -26, 0), forearm_R=(20, 0, 0), upperarm_L=(-38, 26, 0), forearm_L=(20, 0, 0), thigh_R=(98, -14, 0),
               shin_R=(-126, 0, 0), thigh_L=(92, 14, 0), shin_L=(-122, 0, 0), foot_R=(26, 0, 0), foot_L=(26, 0, 0), root=(0, -0.02, -0.48))
    action("crouch", {0: pose(), 7: pose(**low), 13: pose(**{**low, "head": (56, 6, 5)}), 19: pose(**{**low, "head": (50, -6, -5)}), 25: pose(**low), 60: pose(**low)})
    fly = dict(hips=(-30, 0, 0), spine=(10, 0, 0), chest=(14, 0, 0), head=(26, 0, 0), upperarm_R=(150, -30, 0), forearm_R=(34, 0, 0), hand_R=(-20, 0, 0), upperarm_L=(150, 30, 0), forearm_L=(34, 0, 0),
               hand_L=(-20, 0, 0), thigh_R=(-24, -6, 0), shin_R=(-46, 0, 0), thigh_L=(20, 6, 0), shin_L=(-80, 0, 0), root=(0, 0, 0))
    grab = {**fly, "chest": (-14, 0, 0), "upperarm_R": (84, 8, 0), "upperarm_L": (84, -8, 0), "forearm_R": (50, 0, 0), "forearm_L": (50, 0, 0), "thigh_R": (50, -6, 0), "thigh_L": (62, 6, 0), "hips": (4, 0, 0)}
    action("leap", {0: pose(**low), 4: pose(**fly), 14: pose(**fly), 20: pose(**grab), 50: pose(**grab)})
    action("attack", {0: pose(), 8: pose(**fly), 14: pose(**grab), 26: pose()})

action("hit", {0: pose(), 3: pose(spine=(14, 0, -8), chest=(12, 0, -14), head=(-12, 0, 10), upperarm_R=(34, -36, 0), upperarm_L=(30, 38, 0), root=(0, -0.06, -0.03)), 15: pose()})
shake = {}
for i in range(13):
    k, j = (-1) ** i, math.sin(i * 2.3)
    shake[i * 3] = pose(spine=(2 + 3 * j, 4 * k, 0), chest=(4 - 4 * k, 0, 5 * j), head=(10 + 6 * k, 8 * j, 6 * k), upperarm_R=(24 + 5 * k, -34 - 4 * j, 0), forearm_R=(76 + 7 * j, 0, 0),
                        upperarm_L=(26 - 6 * k, 34 + 4 * j, 0), forearm_L=(80 - 7 * k, 0, 0), thigh_R=(24 + 2 * k, -6, 0), shin_R=(-44, 0, 0), thigh_L=(20 - 2 * k, 6, 0), shin_L=(-40, 0, 0), root=(0.004 * k, 0, -0.08))
shake[36] = shake[0]
action("shock", shake)
low_z = -0.70 if HEAVY else -0.86
knees = dict(thigh_R=(6, -8, 0), thigh_L=(2, 8, 0), shin_R=(-92, 0, 0), shin_L=(-90, 0, 0), foot_R=(-38, 0, 0), foot_L=(-38, 0, 0))
flat = dict(thigh_R=(4, -10, 0), thigh_L=(2, 11, 0), shin_R=(-8, 0, 0), shin_L=(-14, 0, 0), foot_R=(-52, 0, 0), foot_L=(-50, 0, 0))
lying = dict(hips=(-84, 0, 0), spine=(-3, 0, 0), chest=(4, 0, 0), neck=(6, 0, 0), head=(16, 0, 34), upperarm_R=(70, -40, 0), forearm_R=(22, 0, 0), hand_R=(-8, 0, 0), upperarm_L=(18, 40, 0), forearm_L=(26, 0, 0),
             hand_L=(0, 0, 0), root=(0, 0.30, low_z), **flat)
action("death", {
    0: pose(), 7: pose(spine=(10, 0, 6), chest=(14, 0, 10), head=(-20, 0, -8), upperarm_R=(20, -40, 0), upperarm_L=(18, 44, 0), root=(0, -0.05, -0.04)),
    18: pose(spine=(-6, 0, 0), chest=(-10, 0, 4), head=(-14, 0, 0), upperarm_R=(8, -22, 0), upperarm_L=(6, 22, 0), root=(0, -0.02, -0.49), **knees),
    26: pose(spine=(-10, 0, 0), chest=(-14, 0, 6), head=(-20, 0, 0), root=(0, 0, -0.50), **knees), 36: pose(**lying), 40: pose(**{**lying, "hips": (-82, 0, 0)}), 46: pose(**lying)})
export(os.path.join(out, "bearer.glb" if HEAVY else "light.glb"), True)

if "--preview" in sys.argv:
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "MATERIAL"
    scene.display.shading.show_cavity = True
    scene.render.resolution_x, scene.render.resolution_y = 380, 440
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    scene.collection.objects.link(cam)
    scene.camera = cam
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = 2.7
    shots = [("idle", 0, 1), ("idle", 0, -1), ("walk", 8, 1), ("run", 5, 1)] + ([("slam", 21, 1), ("slam", 30, 1), ("roar", 18, 1)] if HEAVY else [("crouch", 13, 1), ("leap", 8, 1), ("leap", 24, 1)]) + [("death", 46, 1)]
    for n, (name, frame, side) in enumerate(shots):
        where = Vector((2.0, 3.2 * side, 1.5))
        cam.location = where
        cam.rotation_euler = (Vector((0, 0, 1.0)) - where).to_track_quat("-Z", "Y").to_euler()
        rig.animation_data.action = bpy.data.actions[name]
        if hasattr(rig.animation_data, "action_slot") and bpy.data.actions[name].slots:
            rig.animation_data.action_slot = bpy.data.actions[name].slots[0]
        scene.frame_set(frame)
        scene.render.filepath = os.path.join(sys.argv[sys.argv.index("--preview") + 1], "%s_%d.png" % ("h" if HEAVY else "l", n))
        bpy.ops.render.render(write_still=True)
