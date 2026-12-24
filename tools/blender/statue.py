"""The founder's monument: a man in a long coat who lifts a glowing vessel; somebody has chiselled his face away.
One unit figure, about 2.1 m tall, scaled up in the level.
Run: blender -b --factory-startup -P tools/blender/statue.py -- assets/models [--preview dir]"""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *  # noqa: E402,F403
from kit import bmesh, bpy, Matrix, Vector  # noqa: E402

out = sys.argv[sys.argv.index("--") + 1]


def folds(count, depth, start=0, phase=0.0):
    """Drapery: ridges that deepen towards the hem."""
    return lambda i, a: 1.0 + (0 if i < start else depth * min(1.0, (i - start) / 4.0)) * (
        math.sin(a * count + phase + 0.5 * math.sin(a * 2)) + 0.4 * math.sin(a * (count * 2 + 1) + 1.3))


def sculpt(name, parts, voxel, target, smooth=3):
    o = join(name, parts)
    remesh = o.modifiers.new("remesh", "REMESH")
    remesh.mode = "VOXEL"
    remesh.voxel_size = voxel
    remesh.use_smooth_shade = True
    relax = o.modifiers.new("smooth", "SMOOTH")
    relax.factor = 0.5
    relax.iterations = smooth
    for m in list(o.modifiers):
        bpy.ops.object.modifier_apply(modifier=m.name)
    reduce = o.modifiers.new("reduce", "DECIMATE")
    reduce.ratio = min(1.0, target / (len(o.data.polygons) * 2.0))
    bpy.ops.object.modifier_apply(modifier="reduce")
    o.data.materials.clear()
    o.data.materials.append(material("porcelain"))
    for f in o.data.polygons:
        f.use_smooth = True
    return o


def arm(points, radii):
    """Smooth sleeve through a few control points (Catmull-Rom)."""
    p = [Vector(q) for q in points]
    p = [p[0] * 2 - p[1]] + p + [p[-1] * 2 - p[-2]]
    rings = []
    for i in range(len(points) - 1):
        for j in range(5):
            t = j / 5
            a, b, c, d = p[i:i + 4]
            q = 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)
            r = radii[i] * (1 - t) + radii[i + 1] * t
            rings.append((q, r * (1 + 0.05 * math.sin(i * 5 + j * 2.6)), r))
    rings.append((p[-2], radii[-1], radii[-1]))
    return loft("Arm", rings, "coat", 24, folds(5, 0.05))


def hand(palm, along, side, spread=0.6, curl=0.3):
    along, side = Vector(along).normalized(), Vector(side).normalized()
    up = along.cross(side).normalized()
    parts = [ball("Palm", Vector(palm) + along * 0.045, (0.042, 0.05, 0.042), "coat")]
    for i in range(4):
        base = Vector(palm) + along * 0.08 + side * (i - 1.5) * 0.022
        d = (along + side * (i - 1.5) * 0.12 * spread).normalized()
        parts.append(tube("Finger", [base, base + d * 0.045 + up * curl * 0.012, base + d * 0.078 + up * curl * 0.045], [0.0125, 0.0115, 0.009], "coat", 10))
    base = Vector(palm) + along * 0.02 - side * 0.035
    parts.append(tube("Thumb", [base, base + (along * 0.5 - side).normalized() * 0.04 + up * 0.012, base + along * 0.06 - side * 0.045 + up * 0.03], [0.015, 0.0135, 0.010], "coat", 10))
    return parts


def founder():
    reset()
    parts = []
    # Legs in contrapposto, boots, a low rock under the forward foot.
    for hip, knee, foot, toe in (((-0.10, 0, 1.0), (-0.13, 0.05, 0.53), (-0.15, -0.02, 0.07), (-0.18, 0.16, 0.05)),
                                 ((0.10, 0, 1.0), (0.17, 0.20, 0.60), (0.20, 0.17, 0.20), (0.24, 0.35, 0.18))):
        hip, knee, foot, toe = map(Vector, (hip, knee, foot, toe))
        parts.append(loft("Leg", [(hip, 0.115, 0.12), (hip.lerp(knee, 0.5), 0.10, 0.105), (knee, 0.076, 0.08), (knee.lerp(foot, 0.3), 0.08, 0.085), (knee.lerp(foot, 0.55), 0.072, 0.072), (foot, 0.06, 0.062)], "coat", 20, folds(6, 0.035)))
        parts.append(loft("Boot", [(foot - (toe - foot) * 0.35, 0.045, 0.05), (foot, 0.062, 0.066), (foot.lerp(toe, 0.6), 0.055, 0.045), (toe, 0.04, 0.026)], "coat", 16))
    random.seed(4)
    for i in range(16):
        a = random.uniform(0, math.tau)
        parts.append(ball("Rock", (0.2 + math.cos(a) * 0.12, 0.22 + math.sin(a) * 0.13, random.uniform(0.0, 0.07)), (random.uniform(0.08, 0.15), random.uniform(0.08, 0.15), random.uniform(0.05, 0.08)), "coat", 8, 6))
    parts.append(loft("Base", [((0, 0.04, -0.06), 0.46, 0.42), ((0, 0.04, 0.0), 0.45, 0.41), ((0, 0.04, 0.03), 0.40, 0.37)], "coat", 28, lambda i, a: 1 + 0.03 * math.sin(a * 7)))
    # Body, waistcoat, coat skirt blown back.
    parts.append(loft("Torso", [((0, 0, 0.95), 0.165, 0.125), ((0, 0.01, 1.08), 0.16, 0.12), ((0.0, 0.025, 1.24), 0.19, 0.135), ((0.0, 0.02, 1.40), 0.215, 0.14), ((0.0, 0.0, 1.52), 0.17, 0.11), ((0, 0.0, 1.58), 0.08, 0.08)], "coat", 32))
    skirt = [((0, -0.01, 1.10), 0.185, 0.145), ((0, -0.03, 0.98), 0.215, 0.18), ((-0.01, -0.07, 0.82), 0.26, 0.215), ((-0.03, -0.12, 0.64), 0.31, 0.25), ((-0.06, -0.18, 0.46), 0.36, 0.28), ((-0.10, -0.24, 0.30), 0.40, 0.30)]

    def open_front(i, a):
        front = max(0.0, math.sin(a))  # +Y half of the ring.
        return folds(8, 0.06, 1)(i, a) * (1.0 - min(1.0, i / 2.5) * 0.66 * front ** 1.6)
    parts.append(loft("Skirt", skirt, "coat", 72, open_front))
    for s in (-1, 1):  # Lapels and the edges of the open coat.
        parts.append(tube("Edge", [(s * 0.05, 0.10, 1.53), (s * 0.115, 0.165, 1.40), (s * 0.075, 0.175, 1.24), (s * 0.03, 0.15, 1.10), (s * 0.12, 0.13, 0.92), (s * 0.22, 0.09, 0.72)], [0.02, 0.03, 0.026, 0.02, 0.024, 0.02], "coat", 10))
    for z in (1.16, 1.25, 1.34):
        parts.append(ball("Button", (0.0, 0.17, z), 0.013, "coat", 10, 8))
    # Collar, neck, head without a face, swept hair.
    parts.append(loft("Collar", [((0, -0.01, 1.52), 0.12, 0.105), ((0, -0.02, 1.60), 0.098, 0.092), ((0, -0.03, 1.645), 0.105, 0.098)], "coat", 28))
    parts.append(tube("Neck", [(0, 0.0, 1.54), (0.01, 0.015, 1.70)], [0.062, 0.058], "coat", 16))
    head = Vector((0.015, 0.03, 1.80))
    turn = Matrix.Translation(head) @ Matrix.Scale(1.14, 4) @ Matrix.Rotation(math.radians(-14), 4, "Z") @ Matrix.Rotation(math.radians(9), 4, "X")
    parts.append(loft("Head", [(turn @ Vector((0, y, z)), rx, ry) for y, z, rx, ry in ((0.028, -0.125, 0.036, 0.04), (0.02, -0.10, 0.056, 0.066), (0.01, -0.05, 0.070, 0.086), (0, 0.01, 0.077, 0.097), (-0.005, 0.06, 0.075, 0.095), (-0.01, 0.10, 0.056, 0.072), (-0.01, 0.125, 0.02, 0.03))], "coat", 28))
    for i in range(13):
        a = math.radians(-160 + i * 26.6)
        root = turn @ Vector((math.sin(a) * 0.055, 0.045 - 0.05 * abs(math.sin(a * 0.5)), 0.095))
        mid = turn @ Vector((math.sin(a) * 0.09, -0.05, 0.075 + 0.02 * math.cos(a)))
        tip = turn @ Vector((math.sin(a) * 0.075 - 0.01, -0.125, 0.0 + 0.03 * math.cos(a * 2)))
        parts.append(tube("Hair", [root, mid, tip], [0.022, 0.026, 0.012], "coat", 8))
    for s in (-1, 1):
        parts.append(ball("Ear", turn @ Vector((s * 0.078, -0.005, -0.02)), (0.012, 0.02, 0.03), "coat", 10, 8))
    # Right arm lifts the vessel, left hand rests on the heart.
    parts.append(arm([(0.17, 0.0, 1.47), (0.27, 0.05, 1.56), (0.36, 0.12, 1.70), (0.385, 0.17, 1.86), (0.39, 0.20, 1.98)], [0.075, 0.074, 0.066, 0.052, 0.046]))
    parts.append(loft("Cuff", [((0.388, 0.185, 1.93), 0.058, 0.058), ((0.392, 0.207, 2.0), 0.064, 0.064)], "coat", 20))
    parts += hand((0.392, 0.21, 2.0), (0.02, 0.25, 1), (1, 0, 0), 1.6, 0.9)
    parts.append(loft("Vessel", [((0.40, 0.25, 2.075), 0.03, 0.03), ((0.40, 0.25, 2.10), 0.075, 0.075), ((0.40, 0.25, 2.17), 0.095, 0.095), ((0.40, 0.25, 2.24), 0.075, 0.075), ((0.40, 0.25, 2.27), 0.035, 0.035), ((0.40, 0.25, 2.29), 0.045, 0.045), ((0.40, 0.25, 2.33), 0.012, 0.012)], "coat", 28))
    parts.append(arm([(-0.17, 0.0, 1.47), (-0.265, 0.02, 1.36), (-0.275, 0.06, 1.20), (-0.19, 0.17, 1.24), (-0.105, 0.205, 1.31)], [0.075, 0.074, 0.064, 0.054, 0.045]))
    parts.append(loft("Cuff", [((-0.135, 0.195, 1.285), 0.056, 0.056), ((-0.088, 0.21, 1.325), 0.06, 0.06)], "coat", 20))
    parts += hand((-0.085, 0.21, 1.33), (1, 0.05, 0.55), (-0.5, 0, 1), 0.7, -0.2)
    # Cape over the left shoulder, carried off by a wind from the front.
    bm = bmesh.new()
    rows, cols = 22, 26
    grid = []
    for r in range(rows + 1):
        v = r / rows
        line = []
        for c in range(cols + 1):
            u = c / cols
            x = -0.24 + 0.50 * u - 0.55 * v * (1.0 - 0.25 * u)
            y = -0.10 - 0.05 * math.sin(math.pi * u) - 0.42 * v ** 1.3
            z = 1.53 + 0.06 * math.sin(math.pi * u) - 1.18 * v + 0.16 * v * v * (1 - u)
            ripple = 0.045 * v ** 0.7 * math.sin(u * 21 + v * 2.5) + 0.02 * v * math.sin(u * 47)
            line.append(bm.verts.new((x, y + ripple, z)))
        grid.append(line)
    for r in range(rows):
        for c in range(cols):
            bm.faces.new((grid[r][c], grid[r][c + 1], grid[r + 1][c + 1], grid[r + 1][c]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.034)
    parts.append(finish("Cape", bm, "coat"))
    parts.append(tube("Clasp", [(-0.22, -0.06, 1.52), (-0.12, 0.09, 1.55), (0.02, 0.125, 1.51), (0.16, 0.07, 1.53), (0.24, -0.06, 1.53)], [0.03, 0.022, 0.018, 0.022, 0.03], "coat", 10))
    statue = sculpt("Founder", parts, 0.0075, 34000, 2)
    # The face: cut flat and hacked with a chisel.
    bm = bmesh.new()
    bm.from_mesh(statue.data)
    into = turn.inverted()
    for v in bm.verts:
        p = into @ v.co
        if p.y > 0.055 and abs(p.x) < 0.075 and -0.12 < p.z < 0.075:
            cut = 0.058 + 0.009 * math.sin(p.x * 160 + p.z * 90) * math.sin(p.z * 140 - p.x * 60)
            if p.y > cut:
                p.y = cut
                v.co = turn @ p
    bm.to_mesh(statue.data)
    bm.free()
    export(os.path.join(out, "founder.glb"))


def preview(tag, where, target, scale):
    if "--preview" not in sys.argv:
        return
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.show_cavity = True
    scene.render.resolution_x, scene.render.resolution_y = 700, 900
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    scene.collection.objects.link(cam)
    scene.camera = cam
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = scale
    cam.location = Vector(where)
    cam.rotation_euler = (Vector(target) - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = os.path.join(sys.argv[sys.argv.index("--preview") + 1], tag + ".png")
    bpy.ops.render.render(write_still=True)


founder()
preview("founder_front", (1.6, 5, 1.0), (0, 0, 1.12), 2.6)
preview("founder_side", (-5, 2.2, 1.6), (0, 0, 1.12), 2.6)
print("statue done")
