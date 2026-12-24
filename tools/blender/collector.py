"""Builds, rigs and animates the Collector ("Abholer"), the first enemy.
Run: blender -b --factory-startup -P tools/blender/collector.py -- assets/models"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *  # noqa: E402,F403
from kit import bmesh, bpy, Matrix, Vector  # noqa: E402

out = sys.argv[sys.argv.index("--") + 1]
WEIGHER = "--weigher" in sys.argv  # The ranged variant: lamp eye, tall hat, no cape, light gun.
reset()
parts = []


def skin(obj, weigh):
    """weigh(co) returns {bone: weight}."""
    for v in obj.data.vertices:
        w = {b: k for b, k in weigh(v.co).items() if k > 0.001}
        total = sum(w.values())
        for bone, k in w.items():
            group = obj.vertex_groups.get(bone) or obj.vertex_groups.new(name=bone)
            group.add([v.index], k / total, "REPLACE")
    parts.append(obj)
    return obj


def ramp(x, a, b):
    t = min(max((x - a) / (b - a), 0.0), 1.0)
    return t * t * (3 - 2 * t)


def spine(co):
    chest = ramp(co.z, 1.22, 1.40)
    mid = ramp(co.z, 1.02, 1.18) * (1 - chest)
    return {"chest": chest, "spine": mid, "hips": 1 - chest - mid}


def coat(co):
    legs = ramp(co.z, 1.02, 0.62) * 0.8
    if legs <= 0:
        return spine(co)
    right = ramp(co.x, -0.09, 0.09)
    return {"hips": 1 - legs, "thigh.R": legs * right, "thigh.L": legs * (1 - right)}


def chain(names, joints, blend=0.06):
    def weigh(co):
        w, rest = {}, 1.0
        for name, z in zip(names[1:], joints):
            k = ramp(co.z, z + blend, z - blend)
            w[name] = k
        result, below = {}, 0.0
        for name in reversed(names[1:]):
            result[name] = max(w[name] - below, 0.0)
            below = max(below, w[name])
        result[names[0]] = 1.0 - below
        return result
    return weigh


rigid = lambda bone: (lambda co: {bone: 1.0})

# --- body -----------------------------------------------------------------------------------------
folds = lambda i, a: 1.0 + max(0, 5 - i) * 0.016 * math.cos(a * 9 + 0.6) + max(0, 4 - i) * 0.012 * math.cos(a * 5)
skin(loft("Coat", [((0, -0.02, 0.42), 0.285, 0.245), ((0, -0.018, 0.56), 0.262, 0.222), ((0, -0.012, 0.72), 0.232, 0.190),
                   ((0, -0.006, 0.88), 0.198, 0.158), ((0, 0, 1.0), 0.172, 0.134), ((0, 0, 1.08), 0.156, 0.120),
                   ((0, 0.004, 1.2), 0.170, 0.128), ((0, 0.006, 1.34), 0.192, 0.138), ((0, 0.0, 1.46), 0.196, 0.124),
                   ((0, 0.0, 1.53), 0.130, 0.098), ((0, 0.005, 1.58), 0.078, 0.078)], "coat", 48, folds), coat)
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
skin(loft("Collar", [((0, 0.002, 1.56), 0.092, 0.092), ((0, -0.004, 1.62), 0.100, 0.104), ((0, -0.014, 1.685), 0.118, 0.124),
                     ((0, -0.014, 1.688), 0.108, 0.114), ((0, 0, 1.58), 0.080, 0.080)], "coat", 32,
          lambda i, a: 1.0 - (0.10 if i in (2, 3) else 0.0) * max(0, math.sin(a)) ** 2, False), rigid("chest"))

for side, s in (("R", 1), ("L", -1)):
    skin(loft("Sleeve" + side, [((s * 0.165, 0, 1.52), 0.050, 0.055), ((s * 0.205, 0, 1.47), 0.066, 0.068), ((s * 0.225, 0, 1.36), 0.058, 0.062),
                                ((s * 0.243, 0, 1.22), 0.052, 0.056), ((s * 0.252, 0.004, 1.10), 0.050, 0.052), ((s * 0.262, 0.012, 0.97), 0.053, 0.055),
                                ((s * 0.264, 0.014, 0.94), 0.056, 0.058)], "coat", 20, None, True),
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
skin(ball("Skull", (0, -0.008, 1.765), (0.084, 0.098, 0.118), "black", 28, 18), head)
skin(tube("Neck", [(0, 0, 1.54), (0, 0, 1.70)], [0.052, 0.050], "black", 16), lambda co: {"neck": 1.0})
mask = ball("Mask", (0, 0.004, 1.758), (0.092, 0.106, 0.128), "porcelain", 40, 28)
bm = bmesh.new()
bm.from_mesh(mask.data)
bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.y < 0.022], context="VERTS")
for v in bm.verts:  # A smooth, almost featureless face: brow, nose ridge, sunken eyes.
    x, z = v.co.x, v.co.z - 1.758
    v.co.y += 0.014 * math.exp(-(x / 0.013) ** 2) * ramp(z, 0.035, -0.01) * ramp(z, -0.055, -0.03)
    for eye in (-0.034, 0.034):
        v.co.y -= 0.017 * math.exp(-(((x - eye) / 0.019) ** 2 + ((z - 0.018) / 0.011) ** 2))
    v.co.y -= 0.007 * math.exp(-((x / 0.022) ** 2 + ((z + 0.068) / 0.005) ** 2))
    v.co.x *= 1.0 - 0.22 * ramp(z, -0.02, -0.12)
bm.normal_update()
bm.to_mesh(mask.data)
bm.free()
skin(mask, head)
if WEIGHER:
    skin(lathe("Lens", (0, 0.088, 1.782), (0, 1, 0), [(0.045, 0), (0.046, 0.030), (0.040, 0.036), (0.034, 0.036), (0.032, 0.026)], "brass", 32), head)
    skin(lathe("LensGlow", (0, 0.108, 1.782), (0, 1, 0), [(0.033, 0), (0.033, 0.006)], "glow", 28), head)
for eye in (() if WEIGHER else (-0.034, 0.034)):
    skin(ball("Eye", (eye, 0.0905, 1.776), (0.0135, 0.0045, 0.0042), "glow", 14, 8), head)
crack = [(0.012, 0.079, 1.868), (0.020, 0.090, 1.846), (0.016, 0.100, 1.826), (0.029, 0.1025, 1.806), (0.036, 0.103, 1.795)]
skin(tube("Seam", crack, [0.0012, 0.0022, 0.0018, 0.0022, 0.0012], "brass", 6), head)
HAT = [(0.09, -0.004), (0.150, -0.008), (0.154, -0.003), (0.146, 0.002), (0.106, 0.008), (0.100, 0.020), (0.104, 0.200), (0.100, 0.212), (0.0, 0.214)]
skin(lathe("Hat", (0, -0.006, 1.842), (0, 0, 1), HAT if WEIGHER else [(0.09, -0.004), (0.212, -0.010), (0.216, -0.004), (0.205, 0.002), (0.108, 0.010), (0.101, 0.022),
                                                 (0.097, 0.095), (0.088, 0.110), (0.0, 0.113)], "coat", 40), head)
skin(lathe("Band", (0, -0.006, 1.856), (0, 0, 1), [(0.100, 0), (0.1055, 0.001), (0.1035, 0.022), (0.098, 0.023)], "cape", 40), head)
skin(plate("Badge", [(0.092, 1.862), (0.103, 1.862), (0.101, 1.892), (0.090, 1.892)], 0.026, "brass", 0.002), head)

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
BONES = [("hips", None, (0, 0, 1.0), (0, 0, 1.12)), ("spine", "hips", (0, 0, 1.12), (0, 0, 1.32)), ("chest", "spine", (0, 0, 1.32), (0, 0, 1.55)),
         ("neck", "chest", (0, 0, 1.55), (0, 0, 1.66)), ("head", "neck", (0, 0, 1.66), (0, 0, 1.9))]
for side, s in (("R", 1), ("L", -1)):
    BONES += [("upperarm." + side, "chest", (s * 0.195, 0, 1.485), (s * 0.245, 0, 1.20)), ("forearm." + side, "upperarm." + side, (s * 0.245, 0, 1.20), (s * 0.264, 0.014, 0.945)),
              ("hand." + side, "forearm." + side, (s * 0.264, 0.014, 0.945), (s * 0.268, 0.02, 0.82)),
              ("thigh." + side, "hips", (s * 0.095, 0, 0.98), (s * 0.106, 0.008, 0.54)), ("shin." + side, "thigh." + side, (s * 0.106, 0.008, 0.54), (s * 0.110, -0.01, 0.09)),
              ("foot." + side, "shin." + side, (s * 0.110, -0.01, 0.09), (s * 0.112, 0.15, 0.03))]
rig = bpy.data.objects.new("Rig", bpy.data.armatures.new("Rig"))
bpy.context.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="EDIT")
for name, parent, a, b in BONES:
    e = rig.data.edit_bones.new(name)
    e.head, e.tail = a, b
    if parent:
        e.parent = rig.data.edit_bones[parent]
bpy.ops.object.mode_set(mode="OBJECT")
body.parent = rig
body.modifiers.new("Armature", "ARMATURE").object = rig
bpy.context.scene.render.fps = 30
rig.animation_data_create()


def action(name, frames):
    """frames: {frame: {bone: (x, y, z) degrees about armature axes, "root": (x, y, z) metres}}.
    +X swings limbs forward, -X bends spine forward and knees back, +Z turns left."""
    act = bpy.data.actions.new(name)
    act.use_fake_user = True
    rig.animation_data.action = act
    for frame, pose in sorted(frames.items()):
        for pb in rig.pose.bones:
            pb.rotation_mode = "QUATERNION"
            rest = pb.bone.matrix_local.to_3x3()
            x, y, z = (math.radians(v) for v in pose.get(pb.name, (0, 0, 0)))
            turn = Matrix.Rotation(z, 3, "Z") @ Matrix.Rotation(y, 3, "Y") @ Matrix.Rotation(x, 3, "X")
            pb.rotation_quaternion = (rest.inverted() @ turn @ rest).to_quaternion()
            pb.keyframe_insert("rotation_quaternion", frame=frame)
            if pb.name == "hips":
                pb.location = rest.inverted() @ Vector(pose.get("root", (0, 0, 0)))
                pb.keyframe_insert("location", frame=frame)
    track = rig.animation_data.nla_tracks.new()
    track.name = name
    track.strips.new(name, int(min(frames)), act)
    track.mute = True
    rig.animation_data.action = None


CARRY = {"upperarm.R": (12, -8, 0), "forearm.R": (42, 0, 0), "hand.R": (-14, 0, 0), "upperarm.L": (4, 9, 0), "forearm.L": (14, 0, 0)}
pose = lambda **k: {**CARRY, **{n.replace("_", "."): v for n, v in k.items()}}

action("idle", {f: pose(spine=(-2 - b, 0, 0), chest=(-3 + b * 1.6, 0, sway), neck=(3 - b, 0, 0), head=(-2, 3 + sway, -sway),
                        thigh_R=(3, -3, 0), thigh_L=(-3, 3, 0), upperarm_R=(12 + b, -8 - b, 0), upperarm_L=(4 + b, 9 + b, 0), root=(0, 0, -0.004 - b * 0.002))
                for f, b, sway in ((0, 0, 0), (22, 1.5, 1.5), (45, 0, 0), (67, 1.5, -1.5), (90, 0, 0))})
action("search", {f: pose(chest=(-6, 0, z * 0.35), neck=(0, 0, z * 0.25), head=(x, 0, z * 0.6), spine=(-4, 0, z * 0.15), thigh_R=(8, -3, 0), shin_R=(-10, 0, 0),
                          thigh_L=(-4, 3, 0), upperarm_R=(26, -10, 0), forearm_R=(54, 0, 0), root=(0, 0, -0.012))
                  for f, z, x in ((0, 0, 0), (18, 42, -5), (34, 46, 4), (56, -44, -4), (72, -48, 5), (90, 0, 0))})


def stride(length, swing, knee, lean, bounce, arms, base):
    """Eight-pose gait cycle: contact, down, pass, up for each leg."""
    frames = {}
    for i in range(9):
        t = math.tau * i / 8
        p = {}
        for side, phase in (("R", 0.0), ("L", math.pi)):
            a = t + phase
            lift = max(0.0, math.sin(a - math.pi * 0.98)) ** 1.0
            p["thigh." + side] = (swing * math.cos(a) + lift * swing * 0.45 + 3, 0, 0)
            p["shin." + side] = (-(6 + knee * lift), 0, 0)
            p["foot." + side] = (max(0.0, math.cos(a)) * 14 - max(0.0, -math.cos(a)) * 18 + lift * 8, 0, 0)
            p["upperarm." + side] = (base[0] - arms * math.cos(a) * (0.35 if side == "R" else 1.0), -8 if side == "R" else 9, 0)
            p["forearm." + side] = (base[1] if side == "R" else base[2] - arms * 0.4 * math.cos(a), 0, 0)
        p["hand.R"] = (base[3], 0, 0)
        p["hips"] = (0, 0, 6 * math.cos(t))
        p["spine"] = (-lean * 0.5, 2 * math.sin(t), -5 * math.cos(t))
        p["chest"] = (-lean * 0.5, 0, -6 * math.cos(t))
        p["neck"] = (lean * 0.4, 0, 0)
        p["head"] = (lean * 0.5, 0, 5 * math.cos(t))
        p["root"] = (0, 0, -bounce * (0.6 + 0.5 * math.cos(2 * t)))
        frames[round(length * i / 8, 3)] = p
    return frames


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
