"""Builds the first-person revolver (with gloved right hand) and the casting left hand.
Run: blender -b --factory-startup -P tools/blender/viewmodels.py -- assets/models"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *  # noqa: E402,F403
from kit import bmesh, bpy, Matrix, Vector  # noqa: E402

out = sys.argv[sys.argv.index("--") + 1]


def forearm(points):
    sleeve = tube("Sleeve", points[1:], [0.043, 0.047, 0.056, 0.062][:len(points) - 1], "coat", 24)
    a, b = Vector(points[1]), Vector(points[2])
    d = (b - a).normalized()
    cuff = lathe("Cuff", a - d * 0.006, d, [(0.036, 0), (0.049, 0.002), (0.05, 0.03), (0.046, 0.034)], "cape", 28)
    stud = ball("Stud", a + d * 0.016 + Vector((-0.047, 0, 0.012)), 0.0055, "brass", 12, 8)
    return [sleeve, cuff, stud]


# --- right hand around a pistol grip, shared by all one-handed guns ---
def right_hand():
    hand = []
    for k in range(3):  # Middle, ring and little finger wrap from the right across the front.
        z = -0.016 - k * 0.0185
        back = -0.010 - k * 0.0078
        r = 0.0098 - k * 0.0006
        pts = [(0.024, back - 0.030, z), (0.0285, back - 0.006, z), (0.0225, back + 0.0215, z - 0.001), (0.002, back + 0.0300, z - 0.002),
               (-0.0185, back + 0.0205, z - 0.001), (-0.0235, back + 0.002, z)]
        hand.append(tube("Finger", pts, [r * 1.12, r * 1.08, r * 1.04, r, r * 0.95, r * 0.7], "leather", 14))
        for p in (pts[1], pts[2], pts[4], pts[5]):
            hand.append(ball("Joint", p, r * 1.04, "leather", 14, 8))
    index = [(0.022, -0.040, -0.001), (0.0265, -0.008, 0.001), (0.0245, 0.017, -0.005), (0.0115, 0.0335, -0.011), (0.000, 0.0355, -0.012)]
    hand.append(tube("Index", index, [0.011, 0.0102, 0.0096, 0.0088, 0.0066], "leather", 14))
    hand += [ball("Joint", p, r, "leather", 14, 8) for p, r in ((index[1], 0.0106), (index[2], 0.0099), (index[3], 0.0088), (index[4], 0.0078))]
    thumb = [(0.010, -0.060, -0.024), (-0.012, -0.050, 0.000), (-0.0225, -0.030, 0.009), (-0.0225, -0.004, 0.0085), (-0.0215, 0.010, 0.006)]
    hand.append(tube("Thumb", thumb, [0.017, 0.0142, 0.0116, 0.0102, 0.0076], "leather", 14))
    hand += [ball("Joint", p, r, "leather", 14, 8) for p, r in ((thumb[1], 0.0146), (thumb[2], 0.0118), (thumb[4], 0.0088))]
    hand += [ball("Palm", c, s, "leather", 20, 12) for c, s in (
        ((0.016, -0.050, -0.016), (0.017, 0.024, 0.022)), ((0.017, -0.057, -0.040), (0.019, 0.023, 0.026)),
        ((0.013, -0.068, -0.058), (0.021, 0.025, 0.023)))]
    arm = [(0.013, -0.066, -0.050), (0.018, -0.108, -0.074), (0.026, -0.165, -0.103), (0.040, -0.290, -0.160), (0.060, -0.460, -0.235)]
    hand.append(tube("Wrist", arm[:3], [0.024, 0.0285, 0.032], "leather", 20))
    fuse("Glove", hand, 0.0019, "leather", 5)
    join("Arm", forearm(arm))


# --- revolver ---
def revolver():
    reset()
    steel = []
    steel.append(plate("Frame", [(-0.030, 0.020), (-0.020, 0.040), (0.004, 0.047), (0.062, 0.047), (0.066, 0.040),
                                 (0.066, 0.004), (0.058, -0.004), (0.010, -0.006), (0.000, -0.014), (-0.014, -0.012),
                                 (-0.026, 0.004)], 0.0165, "steel", 0.002))
    octagon = lambda i, a: 1.0 / max(math.cos((a % (math.pi / 4)) - math.pi / 8), 0.5) * math.cos(math.pi / 8)
    steel.append(lathe("Barrel", (0, 0.060, 0.034), (0, 1, 0), [(0.0128, 0), (0.0128, 0.012), (0.0112, 0.016), (0.0104, 0.148),
                                                              (0.0116, 0.150), (0.0116, 0.158), (0.0062, 0.159), (0.0058, 0.120)], "steel", 32, octagon))
    steel.append(lathe("Rod", (0, 0.062, 0.015), (0, 1, 0), [(0.0052, 0), (0.0052, 0.092), (0.0068, 0.094), (0.0068, 0.104), (0.003, 0.106)], "steel", 16))
    steel.append(plate("Lug", [(0.062, 0.028), (0.176, 0.028), (0.160, 0.019), (0.062, 0.017)], 0.006, "steel", 0.001))
    steel.append(plate("Sight", [(0.196, 0.043), (0.212, 0.043), (0.209, 0.053), (0.204, 0.053)], 0.0028, "steel", 0.0005))
    steel.append(plate("Rear", [(0.000, 0.046), (0.010, 0.046), (0.009, 0.051), (0.002, 0.051)], 0.010, "steel", 0.0006))
    steel.append(tube("Guard", [(0, 0.052, -0.003), (0, 0.054, -0.016), (0, 0.044, -0.027), (0, 0.026, -0.030), (0, 0.010, -0.024),
                                (0, 0.004, -0.010)], 0.0026, "steel", 10))
    steel.append(ball("Bead", (0, 0.2065, 0.0535), 0.0019, "brass", 10, 6))
    for side in (-1, 1):  # Fan ornament on the side plates.
        for i in range(5):
            a = math.radians(-60 + i * 30)
            p = Vector((side * 0.0086, -0.004, 0.022))
            steel.append(tube("Fan", [p + Vector((0, math.sin(a) * 0.004, math.cos(a) * 0.004)),
                                      p + Vector((0, math.sin(a) * 0.012, math.cos(a) * 0.012))], 0.0008, "brass", 6))
        steel.append(lathe("Pin", (side * 0.0075, 0.052, 0.004), (side, 0, 0), [(0.0035, 0), (0.0035, 0.0016), (0.002, 0.002)], "brass", 12))
    body = join("Body", steel)

    flutes = lambda i, a: 1.0 if i in (0, 1, 2, 6, 7) else 1.0 - 0.14 * max(0.0, math.cos(a * 6)) ** 3
    drum = [lathe("Drum", (0, 0.0125, 0.0245), (0, 1, 0), [(0.012, 0), (0.0195, 0.0006), (0.0202, 0.010), (0.0202, 0.018), (0.0202, 0.026),
                                                       (0.0202, 0.034), (0.0202, 0.0425), (0.0190, 0.044), (0.006, 0.0445)], "steel", 72, flutes)]
    for i in range(6):
        a = math.tau * i / 6
        p = Vector((math.sin(a) * 0.0128, 0.0118, 0.0245 + math.cos(a) * 0.0128))
        drum.append(lathe("Round", p, (0, 1, 0), [(0.0052, -0.0012), (0.0052, 0.0014)], "brass", 14))
        drum.append(lathe("Bore", p + Vector((0, 0.0452, 0)), (0, 1, 0), [(0.0046, 0), (0.0046, 0.0004)], "black", 14))
    drum = join("Cylinder", drum)
    set_origin(drum, (0, 0.034, 0.0245))

    hammer = plate("Hammer", [(-0.020, 0.024), (-0.013, 0.048), (-0.026, 0.057), (-0.031, 0.054), (-0.023, 0.045), (-0.030, 0.026)], 0.0062, "steel", 0.001)
    set_origin(hammer, (0, -0.022, 0.024))
    trigger = plate("Trigger", [(0.022, -0.002), (0.030, -0.002), (0.031, -0.012), (0.026, -0.022), (0.0235, -0.021), (0.0255, -0.012)], 0.0055, "steel", 0.0009)
    set_origin(trigger, (0, 0.026, -0.002))

    grip = loft("Grip", [((0, -0.018, 0.012), 0.0095, 0.014), ((0, -0.020, -0.010), 0.0130, 0.0155), ((0, -0.027, -0.035), 0.0152, 0.0170),
                         ((0, -0.037, -0.060), 0.0158, 0.0185), ((0, -0.048, -0.084), 0.0165, 0.0210), ((0, -0.052, -0.094), 0.0125, 0.0160)],
                "walnut", 24, None, True, 60)

    right_hand()
    export(os.path.join(out, "revolver.glb"))


def side_by_side(name, bore, length, brass, x_offsets):
    """Break-action gun on the revolver's grip. "Barrels" tips down around its hinge when reloading."""
    reset()
    metal = "brass" if brass else "steel"
    parts = [plate("Frame", [(-0.030, 0.020), (-0.022, 0.040), (0.000, 0.052), (0.040, 0.050), (0.074, 0.022), (0.074, 0.004),
                             (0.058, -0.006), (0.010, -0.006), (0.000, -0.014), (-0.014, -0.012), (-0.026, 0.004)], 0.030, metal, 0.003)]
    parts.append(tube("Guard", [(0, 0.052, -0.003), (0, 0.054, -0.016), (0, 0.044, -0.027), (0, 0.026, -0.030), (0, 0.010, -0.024),
                                (0, 0.004, -0.010)], 0.0026, "steel", 10))
    parts.append(lathe("Hinge", (-0.018, 0.068, 0.010), (1, 0, 0), [(0.007, 0), (0.007, 0.036)], "steel", 16))
    for x in x_offsets:
        parts.append(plate("Cock", [(-0.012, 0.040), (-0.004, 0.062), (-0.016, 0.070), (-0.020, 0.066), (-0.013, 0.058), (-0.021, 0.042)], 0.006, "steel", 0.001, x))
    join("Body", parts)
    z = 0.036
    barrels = []
    for x in x_offsets:
        barrels.append(lathe("Barrel", (x, 0.040, z), (0, 1, 0), [(bore * 0.6, 0), (bore * 1.5, 0.0005), (bore * 1.5, 0.05), (bore * 1.28, 0.075),
                                                                (bore * 1.22, length - 0.01), (bore * 1.32, length - 0.008), (bore * 1.32, length),
                                                                (bore, length + 0.0005), (bore * 0.97, length - 0.06)], metal, 32))
        barrels.append(lathe("Shell", (x, 0.0385, z), (0, 1, 0), [(bore * 1.05, 0), (bore * 1.1, 0.0015), (bore * 1.1, 0.004)], "brass", 24))
    if len(x_offsets) > 1:
        barrels.append(plate("Rib", [(0.045, z + 0.010), (0.045, z + 0.016), (0.04 + length, z + 0.013), (0.04 + length, z + 0.008)], 0.007, "steel", 0.0008))
        barrels.append(ball("Bead", (0, 0.034 + length, z + 0.0155), 0.0024, "brass", 10, 6))
        barrels.append(loft("Forend", [((0, 0.082, 0.018), 0.017, 0.013), ((0, 0.10, 0.017), 0.020, 0.016), ((0, 0.17, 0.018), 0.019, 0.015),
                                       ((0, 0.22, 0.022), 0.014, 0.010)], "walnut", 24, None, True, 60))
    else:
        barrels.append(lathe("Band", (0, 0.105, z), (0, 1, 0), [(bore * 1.25, 0), (bore * 1.42, 0.002), (bore * 1.42, 0.012), (bore * 1.25, 0.014)], "steel", 28))
        barrels.append(plate("Sight", [(0.03 + length, z + bore * 1.2), (0.038 + length, z + bore * 1.2), (0.036 + length, z + bore * 1.2 + 0.008)], 0.003, "steel", 0.0004))
    set_origin(join("Barrels", barrels), (0, 0.068, 0.010))
    trigger = plate("Trigger", [(0.022, -0.002), (0.030, -0.002), (0.031, -0.012), (0.026, -0.022), (0.0235, -0.021), (0.0255, -0.012)], 0.0055, "steel", 0.0009)
    set_origin(trigger, (0, 0.026, -0.002))
    loft("Grip", [((0, -0.018, 0.014), 0.0125, 0.018), ((0, -0.021, -0.010), 0.0140, 0.0165), ((0, -0.028, -0.035), 0.0155, 0.0175),
                  ((0, -0.038, -0.060), 0.0160, 0.0190), ((0, -0.050, -0.086), 0.0175, 0.0230), ((0, -0.054, -0.096), 0.0130, 0.0170)],
         "walnut", 24, None, True, 60)
    right_hand()
    export(os.path.join(out, name + ".glb"))


revolver()
side_by_side("shotgun", 0.0098, 0.40, False, (-0.0135, 0.0135))
side_by_side("flare_gun", 0.0165, 0.17, True, (0.0,))

# --- casting left hand ----------------------------------------------------------------------------
reset()
hand = [ball("Palm", c, s, "leather", 20, 12) for c, s in (
    ((0, 0, 0), (0.036, 0.0145, 0.040)), ((0.004, -0.004, -0.026), (0.030, 0.017, 0.026)), ((0, 0.002, 0.024), (0.038, 0.012, 0.018)))]
for x, lean, length, r in ((0.031, 0.26, 0.072, 0.0096), (0.0105, 0.07, 0.082, 0.0100), (-0.0105, -0.09, 0.077, 0.0096), (-0.029, -0.27, 0.060, 0.0086)):
    p = Vector((x, 0.003, 0.034))
    pts, bend = [p], 0.12
    for part in (0.46, 0.32, 0.26):
        p = p + Vector((math.sin(lean) * length * part, math.sin(bend) * length * part, math.cos(bend) * math.cos(lean) * length * part))
        pts.append(p)
        bend += 0.42
    hand.append(tube("Finger", pts, [r * 1.15, r * 1.05, r * 0.98, r * 0.72], "leather", 14))
    hand += [ball("Joint", q, r * s, "leather", 14, 8) for q, s in zip(pts, (1.15, 1.1, 1.02, 0.84))]
thumb = [(0.018, 0.000, -0.028), (0.044, 0.010, -0.012), (0.063, 0.022, 0.008), (0.071, 0.033, 0.026)]
hand.append(tube("Thumb", thumb, [0.0175, 0.0135, 0.0112, 0.008], "leather", 14))
hand += [ball("Joint", p, r, "leather", 14, 8) for p, r in ((thumb[1], 0.0138), (thumb[2], 0.0116), (thumb[3], 0.0092))]
arm = [(0.002, -0.004, -0.040), (0.000, -0.018, -0.078), (-0.004, -0.055, -0.135), (-0.014, -0.150, -0.250), (-0.030, -0.290, -0.400)]
hand.append(tube("Wrist", arm[:3], [0.026, 0.0275, 0.031], "leather", 20))
fuse("Glove", hand, 0.0021, "leather", 5)
join("Arm", forearm(arm))
export(os.path.join(out, "left_hand.glb"))
print("viewmodels done")
