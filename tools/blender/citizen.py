"""Builds, rigs and animates the residents of Vesperine. They wear smooth porcelain "evening faces".
Run: blender -b --factory-startup -P tools/blender/citizen.py -- assets/models [--man] [--preview dir]"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *  # noqa: E402,F403
from kit import bmesh, bpy, Vector  # noqa: E402
from humanoid import *  # noqa: E402,F403
from humanoid import parts  # noqa: E402

out = sys.argv[sys.argv.index("--") + 1]
MAN = "--man" in sys.argv
reset()


def gown(co):
    legs = ramp(co.z, 1.02, 0.55) * 0.75
    if legs <= 0:
        return spine(co)
    right = ramp(co.x, -0.13, 0.13)
    return {"hips": 1 - legs, "thigh.R": legs * right, "thigh.L": legs * (1 - right)}


# The sitting pose only suits trousers: the gown would need its own cloth rig.

# --- clothes --------------------------------------------------------------------------------------
if MAN:
    vent = lambda i, a: 1.0 + max(0, 4 - i) * 0.012 * math.cos(a * 6 + 0.4)
    skin(loft("Coat", [((0, -0.012, 0.60), 0.222, 0.185), ((0, -0.010, 0.74), 0.208, 0.170), ((0, -0.004, 0.92), 0.186, 0.148),
                       ((0, 0, 1.06), 0.160, 0.124), ((0, 0.004, 1.20), 0.174, 0.132), ((0, 0.006, 1.34), 0.194, 0.140),
                       ((0, 0, 1.46), 0.194, 0.122), ((0, 0, 1.53), 0.126, 0.094), ((0, 0.005, 1.58), 0.074, 0.074)], "linen", 44, vent), coat)
    skin(loft("Vest", [((0, 0.062, 1.08), 0.074, 0.082), ((0, 0.066, 1.24), 0.082, 0.088), ((0, 0.060, 1.40), 0.072, 0.090), ((0, 0.046, 1.50), 0.050, 0.070)],
              "cape", 24), spine)
    skin(ball("Knot", (0, 0.094, 1.545), (0.026, 0.016, 0.020), "paint", 14, 8), rigid("chest"))
    for x in (-0.034, 0.034):
        skin(ball("Bow", (x, 0.090, 1.546), (0.026, 0.010, 0.020), "paint", 14, 8), rigid("chest"))
    skin(tube("Chain", [(-0.05, 0.130, 1.16), (-0.02, 0.138, 1.135), (0.03, 0.137, 1.15), (0.055, 0.128, 1.18)], 0.0035, "brass", 6), spine)
else:
    pleat = lambda i, a: 1.0 + max(0, 6 - i) * 0.0095 * math.cos(a * 14 + 0.3) + max(0, 5 - i) * 0.010 * math.cos(a * 5 + 1.0)
    skin(loft("Gown", [((0, -0.055, 0.035), 0.330, 0.335), ((0, -0.045, 0.20), 0.292, 0.290), ((0, -0.030, 0.42), 0.245, 0.235),
                       ((0, -0.018, 0.66), 0.205, 0.190), ((0, -0.010, 0.86), 0.178, 0.158), ((0, -0.004, 1.00), 0.156, 0.132),
                       ((0, 0, 1.11), 0.124, 0.102), ((0, 0.006, 1.22), 0.140, 0.116), ((0, 0.012, 1.33), 0.160, 0.134),
                       ((0, 0.004, 1.44), 0.160, 0.110), ((0, 0, 1.52), 0.104, 0.082), ((0, 0.004, 1.57), 0.058, 0.060)], "linen", 56, pleat), gown)
    skin(lathe("Sash", (0, 0, 1.085), (0, 0, 1), [(0.118, 0), (0.131, 0.004), (0.129, 0.055), (0.118, 0.060)], "cape", 40, lambda i, a: 1.0 - 0.17 * math.sin(a) ** 2), spine)
    skin(loft("Shawl", [((0, -0.018, 1.25), 0.285, 0.185), ((0, -0.012, 1.36), 0.268, 0.172), ((0, -0.004, 1.45), 0.222, 0.146),
                        ((0, 0, 1.52), 0.150, 0.112), ((0, 0.002, 1.56), 0.082, 0.082)], "cape", 44,
              lambda i, a: 1.0 + (4 - i) * 0.010 * math.cos(a * 9), False),
         lambda co: {"chest": 1 - ramp(abs(co.x), 0.13, 0.24) * 0.5, "upperarm.R" if co.x > 0 else "upperarm.L": ramp(abs(co.x), 0.13, 0.24) * 0.5})
    skin(ball("Brooch", (0, 0.108, 1.475), (0.018, 0.010, 0.022), "brass", 16, 10), rigid("chest"))

wide = 1.0 if MAN else 0.80
for side, s in (("R", 1), ("L", -1)):
    skin(loft("Sleeve" + side, [((s * 0.120, 0, 1.485), 0.040, 0.046), ((s * 0.172, 0, 1.468), 0.050, 0.056), ((s * 0.205, 0, 1.43), 0.056 * wide, 0.060 * wide), ((s * 0.222, 0, 1.36), 0.055 * wide, 0.058 * wide),
                                ((s * 0.242, 0, 1.22), 0.049 * wide, 0.052 * wide), ((s * 0.252, 0.004, 1.10), 0.046 * wide, 0.048 * wide),
                                ((s * 0.262, 0.012, 0.96), 0.046 * wide, 0.048 * wide)], "linen", 20), chain(["upperarm." + side, "forearm." + side], [1.20]))
    skin(lathe("Cuff" + side, (s * 0.263, 0.013, 0.985), (0, 0, -1), [(0.03, 0), (0.050 * wide + 0.004, 0.003), (0.052 * wide + 0.004, 0.040), (0.030, 0.043)], "cape", 22), rigid("forearm." + side))
    hand = [ball("Palm", (s * 0.268, 0.018, 0.875), (0.019, 0.037, 0.046), "porcelain")]
    for k in range(4):
        y = 0.045 - k * 0.0185
        hand.append(tube("Finger", [(s * 0.270, y, 0.845), (s * 0.272, y + 0.004, 0.806), (s * 0.266, y + 0.008, 0.772), (s * 0.258, y + 0.010, 0.752)],
                         [0.0098, 0.0092, 0.0084, 0.006], "porcelain", 10))
    hand.append(tube("Thumb", [(s * 0.262, 0.042, 0.880), (s * 0.252, 0.064, 0.852), (s * 0.248, 0.068, 0.826)], [0.0125, 0.0102, 0.0075], "porcelain", 10))
    hand.append(tube("Wrist", [(s * 0.264, 0.014, 0.97), (s * 0.266, 0.016, 0.89)], [0.025, 0.024], "porcelain", 14))
    skin(fuse("Hand" + side, hand, 0.005, "porcelain", 3), rigid("hand." + side))
    if MAN:
        skin(loft("Leg" + side, [((s * 0.092, 0, 1.0), 0.092, 0.098), ((s * 0.098, 0.004, 0.80), 0.084, 0.090), ((s * 0.104, 0.006, 0.56), 0.068, 0.074),
                                 ((s * 0.108, -0.002, 0.34), 0.062, 0.070), ((s * 0.110, 0.0, 0.08), 0.060, 0.074)], "trousers", 20), chain(["thigh." + side, "shin." + side], [0.54]))
    skin(loft("Shoe" + side, [((s * 0.110, -0.078, 0.034), 0.036, 0.030), ((s * 0.110, 0.0, 0.052), 0.044, 0.046), ((s * 0.112, 0.09, 0.034), 0.046, 0.031),
                              ((s * 0.112, 0.160, 0.026), 0.034, 0.022), ((s * 0.112, 0.190, 0.020), 0.012, 0.010)], "leather", 18), rigid("foot." + side))

# --- head and evening face --------------------------------------------------------------------------
head = rigid("head")
skin(tube("Neck", [(0, 0, 1.52), (0, 0.002, 1.70)], [0.050 if MAN else 0.042, 0.046 if MAN else 0.040], "porcelain", 18), lambda co: {"neck": 1.0})
if MAN:
    skin(lathe("Collar", (0, 0.002, 1.555), (0, 0, 1), [(0.054, 0), (0.059, 0.002), (0.056, 0.045), (0.052, 0.046)], "linen", 28), rigid("neck"))
skin(ball("Hair", (0, -0.016, 1.772), (0.090, 0.098, 0.116), "hair", 30, 20), head)
if not MAN:
    skin(ball("Bun", (0, -0.112, 1.745), (0.050, 0.042, 0.048), "hair", 22, 14), head)
    for s in (1, -1):
        skin(ball("Curl", (s * 0.078, 0.020, 1.758), (0.020, 0.034, 0.052), "hair", 16, 12), head)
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

if MAN:
    skin(lathe("Hat", (0, -0.010, 1.838), (0, 0, 1), [(0.09, -0.004), (0.158, -0.004), (0.161, 0.000), (0.158, 0.005), (0.102, 0.007), (0.100, 0.012), (0.099, 0.082), (0.094, 0.088), (0, 0.089)],
               "linen", 44), head)
    skin(lathe("Band", (0, -0.010, 1.848), (0, 0, 1), [(0.098, 0), (0.1030, 0.001), (0.1022, 0.034), (0.097, 0.035)], "cape", 40), head)
else:
    tilt = Vector((0.10, 0.10, 1)).normalized()
    skin(lathe("Hat", (0.006, -0.016, 1.846), tilt, [(0.07, 0.0), (0.176, -0.016), (0.181, -0.012), (0.174, -0.006), (0.098, 0.008), (0.092, 0.018), (0.080, 0.062), (0.05, 0.080), (0, 0.084)],
               "linen", 48, lambda i, a: 1.0 + (0.03 * math.cos(a * 3 + 1) if i in (1, 2, 3) else 0)), head)
    skin(lathe("Band", (0.007, -0.015, 1.856), tilt, [(0.093, 0), (0.0985, 0.001), (0.0940, 0.022), (0.088, 0.023)], "cape", 40), head)
    for i in range(5):
        a = 0.5 + i * 0.33
        skin(ball("Flower", (0.006 + math.cos(a) * 0.100, -0.016 + math.sin(a) * 0.100, 1.862 + 0.006 * (i % 2)), (0.020, 0.020, 0.018), "paint" if i % 2 else "porcelain", 12, 8), head)

body = join("Citizen", parts)
print("citizen triangles:", sum(len(p.vertices) - 2 for p in body.data.polygons))
rig = build_rig(body)

FOLD = {"upperarm.R": (22, 14, 0), "forearm.R": (62, 0, 34), "upperarm.L": (22, -14, 0), "forearm.L": (60, 0, -34)} if not MAN else \
       {"upperarm.R": (6, -6, 0), "forearm.R": (12, 0, 0), "upperarm.L": (-14, 10, 0), "forearm.L": (34, 0, -40)}
SWAY = ((0, 0, 0), (25, 1.4, 1.6), (50, 0, 0.4), (75, 1.4, -1.6), (100, 0, 0))
action("idle", {f: {**FOLD, "spine": (-1 - b, 0, 0), "chest": (b * 1.4, 0, s), "neck": (2 - b, 0, s), "head": (-1 + b, 2.0 + s * 1.4, s * 4),
                    "thigh.R": (1, -2, 0), "thigh.L": (-1, 2, 0), "root": (s * 0.003, 0, -0.003 - b * 0.002)} for f, b, s in SWAY})
if MAN:
    action("sit", {f: {**FOLD, "root": (0, 0, -0.47), "spine": (-4 - b, 0, 0), "chest": (b * 1.2 + 4, 0, s), "neck": (4, 0, s * 2), "head": (-2 + b, s, s * 5),
                       "thigh.R": (86, -5, 0), "thigh.L": (84, 5, 0), "shin.R": (-84, 0, 0), "shin.L": (-88, 0, 0),
                       "upperarm.R": (34, 6, 0), "forearm.R": (38, 0, 20), "upperarm.L": (30, -6, 0), "forearm.L": (44, 0, -20)} for f, b, s in SWAY})
action("bow", {f: {"spine": (-5, 0, 0), "chest": (-7 + b * 0.4, 0, 0), "neck": (-14, 0, 0), "head": (-22, 0, 0), "root": (0, 0, -0.003),
                    "upperarm.R": (2, 5, 0), "forearm.R": (4, 0, 0), "upperarm.L": (2, -5, 0), "forearm.L": (4, 0, 0)} for f, b, s in SWAY})
walk = stride(36, 21 if MAN else 15, 34 if MAN else 24, 1, 0.016, 13 if MAN else 0, (4, 14, 14, 0))
if not MAN:
    for p in walk.values():
        p.update(FOLD)
action("walk", walk)
export(os.path.join(out, "citizen_man.glb" if MAN else "citizen_woman.glb"), True)

if "--preview" in sys.argv:
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "MATERIAL"
    scene.display.shading.show_cavity = True
    scene.render.resolution_x, scene.render.resolution_y = 420, 560
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    scene.collection.objects.link(cam)
    scene.camera = cam
    cam.data.type = "ORTHO"
    for tag, clip, frame, scale, target, place in (("bow", "bow", 0, 2.2, 0.98, (3.2, 1.0, 1.4)), ("body", "idle", 0, 2.2, 0.98, (1.6, 3.2, 1.4)), ("walk", "walk", 9, 2.2, 0.98, (3.2, 1.0, 1.4)), ("face", "idle", 0, 0.42, 1.76, (0.6, 2.4, 1.85))):
        act = bpy.data.actions[clip]
        rig.animation_data.action = act
        if hasattr(rig.animation_data, "action_slot") and act.slots:
            rig.animation_data.action_slot = act.slots[0]
        scene.frame_set(frame)
        cam.data.ortho_scale = scale
        cam.location = Vector(place)
        cam.rotation_euler = (Vector((0, 0, target)) - cam.location).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = os.path.join(sys.argv[sys.argv.index("--preview") + 1], "citizen_%s_%s.png" % ("man" if MAN else "woman", tag))
        bpy.ops.render.render(write_still=True)
print("citizen done")
