"""Upholstered pieces for the rocket cabin: the pilot seat and a tufted wall pad.
Run: blender -b --factory-startup -P tools/blender/cabin.py -- assets/models [--preview dir]"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *  # noqa: E402,F403
from kit import bmesh, bpy, Matrix, Vector  # noqa: E402

out = sys.argv[sys.argv.index("--") + 1]


def cushion(name, size, transform, mat="leather", tufts=(0, 0), puff=0.35, cuts=22):
    """Rounded, slightly inflated box; tufts pull dimples into its +Z face. Origin at the centre."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=cuts, use_grid_fill=True)
    sx, sy, sz = size
    round_by = min(size) * 0.42
    buttons = [((i + 0.5) / tufts[0] - 0.5, (j + 0.5) / tufts[1] - 0.5) for i in range(tufts[0]) for j in range(tufts[1])]
    if tufts[0] > 1:  # Diamond pattern.
        buttons += [(i / tufts[0] - 0.5, j / tufts[1] - 0.5) for i in range(1, tufts[0]) for j in range(1, tufts[1])]
    for v in bm.verts:
        u, w, top = v.co.x, v.co.y, v.co.z
        p = Vector((u * sx, w * sy, top * sz))
        inner = Vector((max(-sx / 2 + round_by, min(sx / 2 - round_by, p.x)), max(-sy / 2 + round_by, min(sy / 2 - round_by, p.y)),
                        max(-sz / 2 + round_by, min(sz / 2 - round_by, p.z))))
        d = p - inner
        if d.length > 1e-6:
            p = inner + d.normalized() * round_by
        if top > 0.3:
            p.z += sz * puff * (1 - (2 * u) ** 2) * (1 - (2 * w) ** 2)
            for bx, by in buttons:
                r2 = ((u - bx) * sx) ** 2 + ((w - by) * sy) ** 2
                p.z -= 0.024 * math.exp(-r2 / 0.0011) + 0.010 * math.exp(-r2 / 0.006)
        v.co = p
    uv = bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        n = f.normal
        for loop in f.loops:
            c = loop.vert.co
            loop[uv].uv = (c.x, c.y) if abs(n.z) > 0.6 else ((c.x, c.z) if abs(n.y) > 0.6 else (c.y, c.z))
    bmesh.ops.transform(bm, verts=bm.verts, matrix=transform)
    obj = finish(name, bm, mat, 60.0)
    studs = [ball("Stud", transform @ Vector((bx * sx, by * sy, sz / 2 + sz * puff * (1 - (2 * bx) ** 2) * (1 - (2 * by) ** 2) - 0.030)), (0.011, 0.011, 0.011), "brass", 12, 8) for bx, by in buttons]
    return [obj] + studs


def place(x, y, z, pitch=0.0):
    """Cushion frame: its +Z face looks along +Y (Godot -Z) when pitch is 0."""
    return Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(-90 + pitch), 4, "X")


def seat():
    reset()
    parts = []
    lying = lambda z, y, pitch=0.0: Matrix.Translation((0, y, z)) @ Matrix.Rotation(math.radians(pitch), 4, "X")
    parts += cushion("SeatPad", (0.60, 0.60, 0.17), lying(0.40, -0.02, 4), tufts=(3, 3), puff=0.22)
    back = place(0, -0.37, 0.90, 12)
    parts += cushion("BackPad", (0.56, 0.86, 0.15), back @ Matrix.Rotation(math.pi, 4, "Z"), tufts=(3, 4), puff=0.25)
    parts += cushion("HeadPad", (0.36, 0.20, 0.13), place(0, -0.49, 1.44, 12), puff=0.4, cuts=14)
    # Walnut shell with an arched top.
    shell = [(-0.33, 0.30), (0.33, 0.30)]
    outline = [(-0.335, 0.36)] + [(-0.335 + 0.0 * i, 0.36 + i * 0.1) for i in range(1, 9)] + [(0.335 * -math.cos(math.pi * i / 16), 1.22 + 0.36 * math.sin(math.pi * i / 16)) for i in range(0, 17)] + [(0.335, 0.36 + i * 0.1) for i in range(8, 0, -1)] + [(0.335, 0.36)]
    bm = bmesh.new()
    lean = lambda z: -0.44 - (z - 0.9) * math.tan(math.radians(12))
    front = [bm.verts.new((x, lean(z), z)) for x, z in outline]
    rear = [bm.verts.new((x * 1.02, lean(z) - 0.045, z)) for x, z in outline]
    bm.faces.new(front)
    bm.faces.new(rear)
    for i in range(len(outline)):
        j = (i + 1) % len(outline)
        bm.faces.new((front[i], front[j], rear[j], rear[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    uv = bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        for loop in f.loops:
            loop[uv].uv = (loop.vert.co.x, loop.vert.co.z)
    parts.append(finish("Shell", bm, "walnut", 35.0))
    parts.append(tube("Rim", [(x * 1.01, lean(z) - 0.02, z) for x, z in outline], 0.013, "brass", 10))
    parts += cushion("Base", (0.64, 0.62, 0.09), lying(0.285, -0.03, 4), "walnut", puff=0.0, cuts=8)
    for s in (1, -1):
        arm = [(s * 0.375, -0.42, 0.60), (s * 0.378, -0.30, 0.635), (s * 0.380, -0.05, 0.64), (s * 0.378, 0.13, 0.635), (s * 0.372, 0.21, 0.61), (s * 0.370, 0.235, 0.575)]
        parts.append(loft("Arm", [(p, r * 1.35, r) for p, r in zip(arm, (0.020, 0.030, 0.034, 0.036, 0.030, 0.014))], "walnut", 18))
        parts.append(tube("Post", [(s * 0.375, 0.13, 0.62), (s * 0.372, 0.15, 0.45), (s * 0.31, 0.12, 0.31)], 0.015, "brass", 10))
        parts.append(tube("Post", [(s * 0.375, -0.28, 0.62), (s * 0.35, -0.28, 0.32)], 0.015, "brass", 10))
        strap = [(s * 0.12, -0.52, 1.33), (s * 0.13, -0.372, 1.24), (s * 0.15, -0.262, 1.00), (s * 0.18, -0.205, 0.75), (s * 0.20, -0.160, 0.60), (s * 0.17, -0.09, 0.545), (s * 0.05, -0.015, 0.535)]
        parts.append(loft("Strap", [(p, 0.026, 0.005) for p in strap], "cape", 12))
        parts.append(plate("Slide", [(-0.250, 0.90), (-0.236, 0.90), (-0.254, 0.96), (-0.268, 0.96)], 0.066, "brass", 0.002, s * 0.158))
    parts.append(lathe("Buckle", (0, 0.0, 0.525), (0, 0.06, 1), [(0.045, 0), (0.050, 0.004), (0.050, 0.014), (0.043, 0.020), (0.014, 0.021), (0.012, 0.028), (0.0, 0.029)], "brass", 32))
    parts.append(lathe("Column", (0, -0.03, 0), (0, 0, 1), [(0.34, 0), (0.35, 0.012), (0.33, 0.026), (0.16, 0.045), (0.10, 0.08), (0.095, 0.19), (0.15, 0.235), (0.16, 0.25)], "steel", 40))
    for i in range(8):
        a = math.tau * i / 8
        parts.append(ball("Bolt", (math.cos(a) * 0.29, -0.03 + math.sin(a) * 0.29, 0.031), (0.016, 0.016, 0.010), "brass", 10, 6))
    join("Seat", parts)
    export(os.path.join(out, "seat.glb"))


def pad():
    reset()
    join("Pad", cushion("Pad", (0.74, 0.62, 0.08), Matrix.Rotation(math.radians(-90), 4, "X"), tufts=(3, 2), puff=0.5))
    export(os.path.join(out, "wall_pad.glb"))


pad()
seat()
if "--preview" in sys.argv:
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "MATERIAL"
    scene.display.shading.show_cavity = True
    scene.render.resolution_x, scene.render.resolution_y = 560, 560
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    scene.collection.objects.link(cam)
    scene.camera = cam
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = 2.0
    for tag, where in (("front", (1.6, 3.0, 1.9)), ("back", (-2.4, -2.4, 1.8))):
        cam.location = Vector(where)
        cam.rotation_euler = (Vector((0, -0.1, 0.8)) - cam.location).to_track_quat("-Z", "Y").to_euler()
        scene.render.filepath = os.path.join(sys.argv[sys.argv.index("--preview") + 1], "seat_%s.png" % tag)
        bpy.ops.render.render(write_still=True)
print("cabin done")
