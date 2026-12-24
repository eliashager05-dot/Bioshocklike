"""Sculpts the faces of Vesperine: head, eyes, hair and expressions of one person per file.
Needs the free Blender extension MPFB (extensions.blender.org) with the pack "MakeHuman System Assets" (both CC0 for what they produce).
Run: blender -b -P tools/blender/face.py -- assets/models/faces [--only name,name] [--preview dir]
The head sits in the rest pose of the common skeleton (humanoid.py), so any face fits any citizen."""
import importlib
import json
import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402
import humanoid  # noqa: E402
from face_recipes import KEYS, PEOPLE  # noqa: E402

SERVICES = "bl_ext.user_default.mpfb.services."
Human = importlib.import_module(SERVICES + "humanservice").HumanService
Target = importlib.import_module(SERVICES + "targetservice").TargetService
Location = importlib.import_module(SERVICES + "locationservice").LocationService
TARGETS = Location.get_mpfb_data("targets")
ASSETS = Location.get_user_data()
out = sys.argv[sys.argv.index("--") + 1]
only = sys.argv[sys.argv.index("--only") + 1].split(",") if "--only" in sys.argv else list(PEOPLE)
EYE_Z = {True: 1.731, False: 1.734}  # Height of the eyes for men and women on the common skeleton.
TEXTURES = os.path.join(os.path.dirname(os.path.abspath(out)), "..", "textures", "faces")
LIBRARY = {}  # Materials for tools/build_faces.gd.
MANIFEST = os.path.join(os.path.dirname(os.path.abspath(__file__)), "faces.json")
COLLAR = {True: 0.050, False: 0.0445}  # Neck radius that disappears in every collar.


def ramp(x, a, b):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def load(human, path, weight, name):
    Target.load_target(human, os.path.join(TARGETS, path + ".target.gz"), weight=weight, name=name)


def key_points(human, values):
    """Vertex positions of the base mesh for a set of shape key values."""
    blocks = human.data.shape_keys.key_blocks
    n = len(human.data.vertices)

    def co(block):
        a = np.empty(n * 3)
        block.data.foreach_get("co", a)
        return a.reshape(-1, 3)
    base = co(blocks[0])
    total = base.copy()
    for b in blocks[1:]:
        v = values.get(b.name, b.value)
        if abs(v) > 1e-5:
            total += (co(b) - base) * v
    return total


def world(o):
    a = np.empty(len(o.data.vertices) * 3)
    o.data.vertices.foreach_get("co", a)
    m = np.array(o.matrix_world)
    return a.reshape(-1, 3) @ m[:3, :3].T + m[:3, 3]


def polygons(o):
    uv = o.data.uv_layers[0].data
    return [(tuple(p.vertices), [tuple(uv[i].uv) for i in p.loop_indices]) for p in o.data.polygons]


def picture(name, path, box=None, size=1024, grey=False, opaque=False):
    """Loads a texture, optionally cut to box (u0, v0, u1, v1) or turned into strands without a colour of their own."""
    done = os.path.join(TEXTURES, name + (".jpg" if opaque else ".png"))
    if os.path.exists(done) and box is None:  # Shared between people.
        return bpy.data.images.load(done)
    source = bpy.data.images.load(path, check_existing=False)
    w, h = source.size
    a = np.empty(w * h * 4, dtype=np.float32)
    source.pixels.foreach_get(a)
    a = a.reshape(h, w, 4)
    if box:
        a = a[int(box[1] * h):int(math.ceil(box[3] * h)), int(box[0] * w):int(math.ceil(box[2] * w))]
    if grey:
        light = a[..., :3] @ np.array([0.3, 0.59, 0.11], dtype=np.float32)
        solid = a[..., 3] > 0.5
        low, high = np.percentile(light[solid], [4, 96])
        light = np.clip((light - low) / max(high - low, 1e-3), 0, 1) * 0.72 + 0.28
        a = np.dstack([light, light, light, a[..., 3]])
    if opaque:
        a = a.copy()
        a[..., 3] = 1.0
    image = bpy.data.images.new(name, a.shape[1], a.shape[0], alpha=not opaque)
    image.pixels.foreach_set(np.ascontiguousarray(a, dtype=np.float32).ravel())
    if max(image.size) > size:
        k = size / max(image.size)
        image.scale(max(4, int(image.size[0] * k)), max(4, int(image.size[1] * k)))
    image.filepath_raw = os.path.join(TEXTURES, name + (".jpg" if opaque else ".png"))
    image.file_format = "JPEG" if opaque else "PNG"
    image.save(quality=93) if opaque else image.save()
    return image


def material(name, image=None, colour=(1, 1, 1), rough=0.5, metal=0.0, alpha=False, vertex=False, opacity=1.0):
    if name.startswith("face_"):
        LIBRARY[name] = {"image": os.path.basename(image.filepath_raw or image.filepath) if image else "", "tint": list(colour)}
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    tree = m.node_tree
    b = next(n for n in tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*colour, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if opacity < 1.0:
        b.inputs["Alpha"].default_value = opacity
        m.surface_render_method = "BLENDED"
    if image:
        t = tree.nodes.new("ShaderNodeTexImage")
        t.image = image
        end = t.outputs["Color"]
        if colour != (1, 1, 1) or vertex:
            mix = tree.nodes.new("ShaderNodeMix")
            mix.data_type = "RGBA"
            mix.blend_type = "MULTIPLY"
            mix.inputs[0].default_value = 1.0
            tree.links.new(end, mix.inputs[6])
            if vertex:
                paint = tree.nodes.new("ShaderNodeVertexColor")
                paint.layer_name = "Color"
                tree.links.new(paint.outputs["Color"], mix.inputs[7])
            else:
                mix.inputs[7].default_value = (*colour, 1)
            end = mix.outputs[2]
        tree.links.new(end, b.inputs["Base Color"])
        if alpha:
            tree.links.new(t.outputs["Alpha"], b.inputs["Alpha"])
            m.surface_render_method = "DITHERED"
    return m


class Build:
    """Collects vertices, faces, UVs and one position array per expression."""

    def __init__(self):
        self.points, self.shapes, self.faces, self.uvs, self.slots, self.materials, self.paint = [], {}, [], [], [], [], []
        self.count = 0

    def add(self, points, faces, mat, shapes=None, paint=None):
        used = sorted({v for f, _ in faces for v in f})
        index = {v: i + self.count for i, v in enumerate(used)}
        slot = len(self.materials)
        self.materials.append(mat)
        self.points.append(points[used])
        self.paint.append(paint[used] if paint is not None else np.ones((len(used), 3)))
        for k in KEYS:
            self.shapes.setdefault(k, []).append((shapes[k] if shapes else points)[used])
        for f, uv in faces:
            self.faces.append([index[v] for v in f])
            self.uvs += uv
            self.slots.append(slot)
        self.count += len(used)

    def object(self, name, weigh, expressions):
        mesh = bpy.data.meshes.new(name)
        points = np.concatenate(self.points)
        mesh.from_pydata(points.tolist(), [], self.faces)
        layer = mesh.uv_layers.new(name="UVMap")
        layer.data.foreach_set("uv", np.array(self.uvs, dtype=np.float32).ravel())
        paint = mesh.color_attributes.new("Color", "FLOAT_COLOR", "POINT")
        paint.data.foreach_set("color", np.hstack([np.concatenate(self.paint), np.ones((len(points), 1))]).astype(np.float32).ravel())
        for m in self.materials:
            mesh.materials.append(m)
        mesh.polygons.foreach_set("material_index", self.slots)
        mesh.polygons.foreach_set("use_smooth", [True] * len(self.faces))
        mesh.update()
        o = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(o)
        if expressions:
            o.shape_key_add(name="Basis")
            for k, parts in self.shapes.items():
                o.shape_key_add(name=k).data.foreach_set("co", np.concatenate(parts).ravel())
        for bone, w in weigh(points).items():
            group = o.vertex_groups.new(name=bone)
            for i in np.nonzero(w > 0.002)[0]:
                group.add([int(i)], float(w[i]), "REPLACE")
        return o


def strand(build, points, radii, mat, box, sides=8):
    """A lock of hair along points. box: where in the texture its strands lie, along u and across v."""
    pts = [Vector(p) for p in points]
    verts, faces = [], []
    side = None
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
        side = (side - d * side.dot(d)).normalized() if side else d.orthogonal().normalized()
        up = d.cross(side)
        r = radii[i] if isinstance(radii, (list, tuple)) else radii
        for k in range(sides + 1):
            a = math.tau * k / sides
            verts.append(p + side * math.cos(a) * r + up * math.sin(a) * r)
    row = sides + 1
    uv = lambda i, k: (box[0] + (box[2] - box[0]) * i / (len(pts) - 1), box[1] + (box[3] - box[1]) * abs(k / sides * 2 - 1))
    for i in range(len(pts) - 1):
        for k in range(sides):
            faces.append(((i * row + k, i * row + k + 1, (i + 1) * row + k + 1, (i + 1) * row + k), [uv(i, k), uv(i, k + 1), uv(i + 1, k + 1), uv(i + 1, k)]))
    build.add(np.array([tuple(v) for v in verts]), faces, mat)


def merge_slots(build):
    """One surface per material, however many strands use it."""
    names = []
    for m in build.materials:
        if m not in names:
            names.append(m)
    build.slots = [names.index(build.materials[s]) for s in build.slots]
    build.materials = names


def make(name):
    r = PEOPLE[name]
    man = r["man"]
    bpy.ops.wm.read_homefile(use_empty=True)
    bpy.ops.preferences.addon_enable(module="bl_ext.user_default.mpfb") if "bl_ext.user_default.mpfb" not in bpy.context.preferences.addons else None
    race = {"asian": 0.0, "caucasian": 0.0, "african": 0.0, **r.get("race", {"caucasian": 1.0})}
    human = Human.create_human(macro_detail_dict={"gender": 1.0 if man else 0.0, "age": r["age"], "muscle": r.get("muscle", 0.5), "weight": r.get("weight", 0.5),
                                                  "proportions": 0.6, "height": 0.5, "cupsize": 0.5, "firmness": 0.5, "race": race})
    for path, value in r.get("shape", {}).items():
        folder, _, leaf = path.partition("/")
        for full in ([folder + "/l-" + leaf, folder + "/r-" + leaf] if folder in ("eyes", "cheek", "ears") else [path]):
            load(human, full, value, full.replace("/", "."))
    tribe = max(race, key=race.get)
    for unit in sorted({u for parts in KEYS.values() for u in parts}):
        load(human, "expression/units/%s/%s" % (tribe, unit), 0.0, unit)

    skin_dir = os.path.join(ASSETS, "skins", r["skin"])
    eyes = Human.add_mhclo_asset(os.path.join(ASSETS, "eyes/high-poly/high-poly.mhclo"), human, "Eyes", 0)
    assets = {}
    for kind, file in (("lashes", "eyelashes/" + r.get("lashes", "eyelashes02" if not man else "eyelashes01")), ("brows", "eyebrows/" + r.get("brows", "eyebrow001")), ("teeth", "teeth/teeth_base"), ("tongue", "tongue/tongue01")):
        assets[kind] = Human.add_mhclo_asset(os.path.join(ASSETS, file, os.path.basename(file) + ".mhclo"), human, {"lashes": "Eyelashes", "brows": "Eyebrows"}.get(kind, kind.capitalize()), 0)
    hair = Human.add_mhclo_asset(os.path.join(ASSETS, "hair", r["hair"], r["hair"] + ".mhclo"), human, "Hair", 0) if r.get("hair") else None

    # One set of positions per expression; everything that rides on the face is fitted again each time.
    def state(values):
        for block in human.data.shape_keys.key_blocks[1:]:
            if block.name in values:
                block.value = values[block.name]
        bpy.context.view_layer.update()
        Human.refit(human)
        result = {"skin": key_points(human, {}), **{k: world(o) for k, o in assets.items()}}
        for block in values:
            human.data.shape_keys.key_blocks[block].value = 0.0
        return result
    rest = state({})
    poses = {k: state(units) for k, units in KEYS.items()}
    state({})

    # Into the space of the common skeleton: facing +Y, eyes at the height of the mask they replace.
    eye = world(eyes)
    size = r.get("size", 1.05)
    head_bone = eye.mean(axis=0)
    body_group = human.vertex_groups["body"].index
    is_body = np.array([any(g.group == body_group for g in v.groups) for v in human.data.vertices])
    skull = rest["skin"][is_body & (rest["skin"][:, 2] > head_bone[2] - 0.05)]
    middle = (skull[:, 1].min() + skull[:, 1].max()) / 2

    def place(p):
        q = np.empty_like(p)
        q[:, 0] = -p[:, 0] * size
        q[:, 1] = -(p[:, 1] - middle) * size + 0.002
        q[:, 2] = (p[:, 2] - head_bone[2]) * size + EYE_Z[man]
        # The neck narrows into the collar.
        flat = np.hypot(q[:, 0], q[:, 1] - 0.002) + 1e-6
        k = (1 - ramp(q[:, 2] + np.maximum(q[:, 1], 0) * 0.55, 1.565, 1.622)) * np.where(flat < 0.2, 1.0, 0.0)
        wish = np.minimum(flat, COLLAR[man]) / flat
        q[:, 0] *= 1 + (wish - 1) * k
        q[:, 1] = 0.002 + (q[:, 1] - 0.002) * (1 + (wish - 1) * k)
        return q
    rest = {k: place(v) for k, v in rest.items()}
    poses = {k: {a: place(v) for a, v in p.items()} for k, p in poses.items()}

    # Rouge, lips and shadow around the eyes, taken from where the sculpting targets work.
    paint = np.ones((len(human.data.vertices), 3))

    def region(path):
        load(human, path, 0.0, "probe")
        blocks = human.data.shape_keys.key_blocks
        n = len(human.data.vertices)
        a, b = np.empty(n * 3), np.empty(n * 3)
        blocks[0].data.foreach_get("co", a)
        blocks["probe"].data.foreach_get("co", b)
        human.shape_key_remove(blocks["probe"])
        d = np.linalg.norm((b - a).reshape(-1, 3), axis=1)
        return np.clip(d / max(np.percentile(d[d > 1e-6], 85), 1e-6), 0, 1)
    for paths, colour in ((("mouth/mouth-upperlip-volume-incr", "mouth/mouth-lowerlip-volume-incr"), r.get("lips")), (("cheek/l-cheek-volume-incr", "cheek/r-cheek-volume-incr"), r.get("rouge")),
                          (("eyes/l-eye-eyefold-down", "eyes/r-eye-eyefold-down"), r.get("lids"))):
        if colour:
            w = sum(region(p) for p in paths).clip(0, 1)[:, None]
            paint *= 1 + (np.array(colour) - 1) * w

    paint *= np.array(r.get("pallor", (1, 1, 1)))
    if r.get("porcelain"):  # Where porcelain meets skin, the skin has given up.
        line = np.array(BREAKS[r["porcelain"]])
        q = rest["skin"]
        gap = np.interp(q[:, 2], line[:, 0], line[:, 1]) - q[:, 0] if r["porcelain"] == "half" else np.interp(q[:, 0], line[:, 0], line[:, 1]) - q[:, 2]
        near = np.exp(-(np.maximum(gap, 0) / 0.011) ** 1.4) * ramp(q[:, 1], 0.0, 0.05)
        paint *= 1 + (np.array((0.34, 0.24, 0.27)) - 1) * near[:, None]
    faces = [(f, uv) for f, uv in polygons(human) if is_body[f[0]] and min(rest["skin"][v][2] for v in f) > 1.540 and max(abs(rest["skin"][v][0]) for v in f) < 0.16]
    us = np.array([t for _, uv in faces for t in uv])
    box = (max(us[:, 0].min() - 0.004, 0), max(us[:, 1].min() - 0.004, 0), min(us[:, 0].max() + 0.004, 1), min(us[:, 1].max() + 0.004, 1))
    faces = [(f, [((u - box[0]) / (box[2] - box[0]), (v - box[1]) / (box[3] - box[1])) for u, v in uv]) for f, uv in faces]
    find = lambda folder, end=".png": next(os.path.join(folder, f) for f in sorted(os.listdir(folder)) if f.endswith(end) and "normal" not in f)
    tint = r.get("tint", (0.2, 0.09, 0.035))
    build = Build()
    of = lambda part: {k: poses[k][part] for k in KEYS}
    skin_map = picture(name + "_skin", find(skin_dir), box, 1024, opaque=True)
    pixels = np.empty(len(skin_map.pixels), dtype=np.float32)
    skin_map.pixels.foreach_get(pixels)
    LIBRARY["face_hand_" + name] = {"image": "", "tint": [round(float(c) ** 2.2, 4) for c in np.median(pixels.reshape(-1, 4)[:, :3], axis=0)]}
    build.add(rest["skin"], faces, material("face_skin_" + name, skin_map, rough=0.55, vertex=True), of("skin"), paint)
    build.add(rest["brows"], polygons(assets["brows"]), material("face_brows_" + name, picture(r.get("brows", "eyebrow001"), find(os.path.join(ASSETS, "eyebrows", r.get("brows", "eyebrow001"))), size=256, grey=True), tuple(c * 0.8 for c in tint), 0.7, alpha=True), of("brows"))
    build.add(rest["lashes"], polygons(assets["lashes"]), material("face_lashes_" + r.get("lashes", "eyelashes02" if not man else "eyelashes01"), picture(r.get("lashes", "eyelashes02" if not man else "eyelashes01"), find(os.path.join(ASSETS, "eyelashes", r.get("lashes", "eyelashes02" if not man else "eyelashes01"))), size=256), rough=0.7, alpha=True), of("lashes"))
    build.add(rest["teeth"], polygons(assets["teeth"]), material("face_teeth", picture("teeth", find(os.path.join(ASSETS, "teeth/teeth_base")), size=256, opaque=True), rough=0.25), of("teeth"))
    build.add(rest["tongue"], polygons(assets["tongue"]), material("face_tongue", picture("tongue", find(os.path.join(ASSETS, "tongue/tongue01")), size=128, opaque=True), rough=0.3), of("tongue"))

    def weigh(p):
        jaw = ramp(p[:, 2] + np.clip(p[:, 1], -0.05, 0.08) * 0.9, 1.580, 1.652)
        return {"head": jaw, "neck": 1 - jaw}
    face = build.object("Face", weigh, True)
    top = float(rest["skin"][is_body][:, 2].max())

    # Hair.
    locks = Build()
    head_only = lambda p: {"head": np.ones(len(p))}
    if hair:
        points = place(world(hair))
        # Undo the collar squeeze for long hair: it only applies to skin.
        raw = world(hair)
        points[:, 0], points[:, 1] = -raw[:, 0] * size, -(raw[:, 1] - middle) * size + 0.002
        strands = material("face_hair_" + name, picture(r["hair"], find(os.path.join(ASSETS, "hair", r["hair"])), size=1024, grey=True), tint, 0.45, alpha=True)
        tie = r.get("cut")  # Everything behind this line and off the skull goes, a knot takes its place.
        kept = [(f, uv) for f, uv in polygons(hair) if tie is None or not (np.mean([points[v][1] for v in f]) < tie or (min(points[v][2] for v in f) < 1.650 and points[f[0]][1] < -0.055))]
        locks.add(points, kept, strands)
        if r.get("knot"):
            updo(locks, strands, points, kept, r["knot"], tie)
    beard(locks, name, r, rest["skin"], [f for f, _ in faces], find, tint)
    if locks.points:
        merge_slots(locks)
        locks.object("Hair", head_only, False)

    # Eyes turn on their own.
    eye_points = place(eye)
    iris = picture("eye_" + r.get("eyes", "brown"), os.path.join(ASSETS, "eyes/materials", r.get("eyes", "brown") + "_eye.png"), size=512, opaque=True)
    ball, cornea = material("face_eye_" + r.get("eyes", "brown"), iris, rough=0.12), material("face_cornea", None, (1, 1, 1), 0.02, opacity=0.06)
    centres = {}
    for side, s in (("R", 1), ("L", -1)):
        mine = [(f, uv) for f, uv in polygons(eyes) if eye_points[f[0]][0] * s > 0]
        used = sorted({v for f, _ in mine for v in f})
        c = (eye_points[used].min(axis=0) + eye_points[used].max(axis=0)) / 2
        centres[side] = c
        e = Build()
        clear = lambda uv: sum(u for u, _ in uv) / len(uv) > 0.86 and sum(v for _, v in uv) / len(uv) < 0.14
        e.add(eye_points - c, [q for q in mine if not clear(q[1])], ball)
        shell = [q for q in mine if clear(q[1])]
        if shell:
            e.add(eye_points - c, shell, cornea)
        o = e.object("Eye" + side, lambda p: {}, False)
        o.location = c
    if r.get("porcelain"):
        porcelain(r["porcelain"], rest["skin"], [f for f, _ in faces], centres)
    if r.get("glasses"):
        spectacles(centres, rest["skin"], [f for f, _ in faces], r["glasses"])

    for o in [human, eyes, hair, *assets.values()]:
        if o:
            bpy.data.objects.remove(o)
    skinned = [o for o in bpy.data.objects if o.name in ("Face", "Hair", "Glasses", "Porcelain")]
    rig = humanoid.build_rig(face)
    for o in skinned:
        if o is not face:
            o.parent = rig
            o.modifiers.new("Armature", "ARMATURE").object = rig
    os.makedirs(out, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(out, name + ".glb"), export_format="GLB", export_yup=True, export_animations=False, export_morph=True, export_morph_normal=True,
                              export_skins=True, export_vertex_color="ACTIVE", export_image_format="NONE", export_tangents=False)
    print("done", name, "triangles", {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in bpy.data.objects if o.type == "MESH"}, "top %.3f" % top,
          "hair", None if not locks.points else [round(float(x), 3) for x in (*np.concatenate(locks.points).min(axis=0), *np.concatenate(locks.points).max(axis=0))])
    if "--preview" in sys.argv:
        preview(name, sys.argv[sys.argv.index("--preview") + 1])


def updo(build, mat, points, kept, style, tie):
    """Swept-up hair of the period: soft rolls over the slicked base, a coiled knot, curls at the temples."""
    used = sorted({v for f, _ in kept for v in f})
    p = points[used]
    centre = Vector((0, float((p[:, 1].min() + p[:, 1].max()) / 2), 1.752))
    rx, ry, rz = float(np.abs(p[:, 0]).max()), float((p[:, 1].max() - p[:, 1].min()) / 2), float(p[:, 2].max() - centre.z)
    grain = (0.07, 0.66, 0.21, 0.80)
    knot = Vector((0, tie - 0.002, style.get("height", 1.795)))
    rng = np.random.default_rng(len(used))

    def lock(a, b, bulge, radii, count=9):
        a, b = Vector(a), Vector(b)
        pts = []
        for i in range(count):
            t = i / (count - 1)
            q = a.lerp(b, t) - centre
            q = Vector((q.x / rx, q.y / ry, q.z / rz)).normalized()
            pts.append(centre + Vector((q.x * rx, q.y * ry, q.z * rz)) * (0.97 + bulge * math.sin(math.pi * min(t * 1.05, 1.0)) ** 0.8))
        strand(build, pts, radii, mat, grain)
    n = 34
    for i in range(n):  # From the hairline over a pad to the knot.
        a = math.pi * (-0.06 + 1.12 * (i + 0.5) / n)
        w = 0.9 + 0.25 * rng.random()
        lock((math.cos(a) * rx * 0.97, centre.y + ry * (0.36 + 0.50 * max(math.sin(a), 0) + 0.10 * rng.random()), centre.z + math.sin(a) * rz * (0.80 + 0.05 * rng.random())),
             (math.cos(a) * 0.018, knot.y + 0.01, knot.z + math.sin(a) * 0.012), style.get("volume", 0.16) * (0.85 + 0.3 * rng.random()), [0.004, 0.010 * w, 0.013 * w, 0.014 * w, 0.014 * w, 0.013 * w, 0.012, 0.010, 0.007])
    for i in range(12):  # From the nape upwards.
        a = math.pi * (1.10 + 0.80 * (i + 0.5) / 12)
        lock((math.cos(a) * rx * 0.72, centre.y - ry * 0.45 + math.sin(a) * ry * 0.35, 1.672), (math.cos(a) * 0.016, knot.y + 0.01, knot.z - 0.01), 0.05, [0.003, 0.008, 0.010, 0.011, 0.011, 0.010, 0.009, 0.008, 0.006])
    big = style.get("size", 1.0)
    for radius, back, thick in ((0.036, 0.004, 0.017), (0.027, 0.020, 0.016), (0.014, 0.032, 0.015)):
        for turn in range(3):  # Three plaits per coil.
            ring = []
            for k in range(25):
                a = math.tau * k / 24
                tw = a * 5 + turn * math.tau / 3
                rr = (radius + 0.006 * math.cos(tw)) * big
                ring.append(knot + Vector((math.cos(a) * rr, -(back + 0.006 * math.sin(tw)) * big, math.sin(a) * rr)))
            strand(build, ring, thick * 0.62 * big, mat, grain, 7)
    if style.get("curls", True):
        for s in (1, -1):
            for j in range(3):
                x, y = rx * (0.955 - 0.012 * j), centre.y + ry * (0.36 - 0.10 * j)
                n = 26
                curl = [(s * (x + 0.0045 * u * math.sin(u * 8 + j * 2)), y + 0.0055 * u * math.cos(u * 8 + j * 2), 1.758 - u * (0.066 + 0.014 * j)) for u in [k / n for k in range(n + 1)]]
                strand(build, curl, [0.0021 * math.sin(math.pi * (0.12 + 0.86 * k / n)) ** 0.7 for k in range(n + 1)], mat, grain, 6)


def nearest_front(skin, faces, x, z):
    """Front-most skin point at (x, z)."""
    from mathutils.bvhtree import BVHTree
    tree = nearest_front.__dict__.get("tree")
    if tree is None or nearest_front.owner is not skin:
        tree = nearest_front.tree = BVHTree.FromPolygons([tuple(p) for p in skin], faces)
        nearest_front.owner = skin
    hit, normal, _, _ = tree.ray_cast(Vector((x, 0.4, z)), Vector((0, -1, 0)))
    if hit is None:
        return None, None
    return hit, normal if normal.y > 0 else -normal


def beard(build, name, r, skin, faces, find, tint):
    """Whiskers from many thin tapering hairs. styles: moustache, full, goatee."""
    style = r.get("beard")
    if not style:
        return
    rng = np.random.default_rng(7)
    mat = material("face_beard_" + name, None, tuple(c * 0.9 for c in r.get("beard_tint", tint)), 0.6)
    front, _ = nearest_front(skin, faces, 0.0, 1.70)
    # The mouth is where the profile dips between nose and chin.
    profile = [(z, nearest_front(skin, faces, 0.0, z)[0].y) for z in np.arange(1.625, 1.700, 0.0015)]
    nose = max(profile, key=lambda q: q[1])[0]
    lip_top = min((q for q in profile if nose - 0.026 < q[0] < nose - 0.004), key=lambda q: q[1])[0]
    hairs = []
    if style in ("moustache", "full", "waxed"):
        for i in range(230):
            s = 1 if i % 2 else -1
            u = rng.random()
            x = 0.002 + 0.026 * u
            z = lip_top + 0.001 - 0.006 * u + rng.normal(0, 0.0026)
            p, n = nearest_front(skin, faces, s * x, z)
            if p is None:
                continue
            sweep = Vector((s * (0.65 + 0.5 * u), 0.30, (-0.95 + 0.75 * u) if style != "waxed" else (-0.6 + 0.95 * u)))
            hairs.append((p, n, sweep.normalized(), (0.013 + 0.010 * u) * (0.8 + 0.4 * rng.random())))
    if style in ("full", "goatee"):
        for i in range(int((900 if style == "full" else 420) / max(r.get("beard_length", 0.7), 0.35))):
            a = rng.uniform(-1, 1)
            x = a * (0.066 if style == "full" else 0.020)
            low, high = 1.612 + 0.034 * a * a, lip_top - 0.020 + (0.052 * abs(a) ** 1.8 if style == "full" else 0)
            p, n = nearest_front(skin, faces, x, rng.uniform(low, max(high, low + 0.004)))
            if p is None:
                continue
            hairs.append((p, n, Vector((a * 0.35, 0.22, -1)).normalized(), 0.022 * r.get("beard_length", 0.7) * (0.7 + 0.6 * rng.random())))
    if r.get("porcelain") == "half":
        line = np.array(BREAKS["half"])
        hairs = [q for q in hairs if q[0].x < np.interp(q[0].z, line[:, 0], line[:, 1]) - 0.002]
    thick = 0.0012 if r.get("beard_length", 0.7) > 0.4 else 0.0006
    for p, n, d, length in hairs:
        pts = [p - n * 0.001, p + n * 0.003 + d * length * 0.3, p + n * 0.0035 + d * length * 0.65, p + n * 0.002 + d * length]
        strand(build, pts, [thick * 0.75, thick, thick * 0.75, thick * 0.15], mat, (0, 0, 1, 1), 3)


# Broken porcelain that has grown onto a face. half: the right side, "upper": forehead to nose. Points are (z, x) or (x, z).
BREAKS = {
    "half": [(1.615, 0.020), (1.640, 0.004), (1.652, 0.015), (1.668, 0.006), (1.690, 0.016), (1.704, 0.001), (1.722, 0.008), (1.745, -0.006), (1.762, -0.018), (1.775, -0.013), (1.795, -0.034), (1.815, -0.030), (1.860, -0.052)],
    "upper": [(-0.090, 1.722), (-0.070, 1.700), (-0.050, 1.708), (-0.034, 1.690), (-0.018, 1.701), (-0.004, 1.676), (0.012, 1.690), (0.030, 1.662), (0.046, 1.668), (0.064, 1.640), (0.090, 1.632)],
}


def porcelain(kind, skin, faces, eye):
    line = np.array(BREAKS[kind])
    cut = lambda t: np.interp(t, line[:, 0], line[:, 1])
    xs, zs = np.linspace(-0.100, 0.100, 81), np.linspace(1.605, 1.870, 107)
    raw = np.full((len(zs), len(xs)), -1.0)
    for j, z in enumerate(zs):
        for i, x in enumerate(xs):
            p, _ = nearest_front(skin, faces, float(x), float(z))
            if p is not None:
                raw[j, i] = p.y

    def spread(a, pick):
        pad = np.pad(a, 1, mode="edge")
        return pick([pad[1 + dj:pad.shape[0] - 1 + dj, 1 + di:pad.shape[1] - 1 + di] for dj in (-1, 0, 1) for di in (-1, 0, 1)])
    h = np.maximum(raw, 0.02)
    for _ in range(4):  # Closes eyes and nostrils.
        h = spread(h, lambda s: np.max(s, axis=0))
    for _ in range(7):
        h = spread(h, lambda s: np.mean(s, axis=0))
    h = np.maximum(h, raw) + 0.0035
    if kind == "upper":  # Room for the hair line.
        h += (0.008 * ramp(zs, 1.782, 1.812))[:, None]
    for _ in range(2):
        h = spread(h, lambda s: np.mean(s, axis=0))

    def at(x, z):
        i, j = np.clip((x - xs[0]) / (xs[1] - xs[0]), 0, len(xs) - 1.001), np.clip((z - zs[0]) / (zs[1] - zs[0]), 0, len(zs) - 1.001)
        a, b = int(i), int(j)
        u, v = i - a, j - b
        y = (h[b, a] * (1 - u) + h[b, a + 1] * u) * (1 - v) + (h[b + 1, a] * (1 - u) + h[b + 1, a + 1] * u) * v
        for s, c in eye.items():  # A shallow almond where the eye would be.
            y -= 0.0055 * math.exp(-(((x - c[0]) / 0.016) ** 2 + ((z - c[2]) / 0.007) ** 2))
        return Vector((x, y, z))

    floor = lambda z: 0.030 + (0.008 * float(ramp(z, 1.782, 1.812)) if kind == "upper" else 0.0)

    def edge(z, s):
        x = 0.0
        while x < 0.095 and at(s * (x + 0.001), z).y > floor(z):
            x += 0.001
        return s * x
    n, m = 40, 64
    rows = []
    for j in range(m + 1):
        row = []
        for i in range(n + 1):
            u, v = i / n, j / m
            if kind == "half":
                z = 1.628 + (1.846 - 1.628) * v
                a, b = float(cut(z)), edge(z, 1)
                x = a + (max(b, a + 0.001) - a) * u
            else:
                x = -0.084 + 0.168 * u
                low = float(cut(x))
                z = low + (1.838 - 0.040 * (x / 0.084) ** 2 - low) * v
                x *= min(1.0, abs(edge(z, 1 if x > 0 else -1)) / 0.084)
            row.append(at(x, z))
        rows.append(row)
    b = Build()
    shell = material("porcelain", None, (0.9, 0.86, 0.78), 0.2)
    points, polys = [], []
    for back in (0, 1):
        for row in rows:
            points += [tuple(p - Vector((p.x * 0.02, 0.0022, 0)) * back) for p in row]
    w, off = n + 1, (n + 1) * (m + 1)
    quad = lambda *q: polys.append((q, [(points[k][0] * 5, points[k][2] * 5) for k in q]))
    for j in range(m):
        for i in range(n):
            a = j * w + i
            quad(a + 1, a, a + w, a + w + 1)
            quad(off + a, off + a + 1, off + a + w + 1, off + a + w)
    rim = [i for i in range(w)] + [j * w + n for j in range(1, m + 1)] + [m * w + i for i in range(n - 1, -1, -1)] + [j * w for j in range(m - 1, 0, -1)]
    lip = len(points)  # The broken edge has its own points, so that it stays sharp.
    points += [points[k] for k in rim] + [points[k + off] for k in rim]
    for k in range(len(rim)):
        q = (k + 1) % len(rim)
        quad(lip + k, lip + q, lip + len(rim) + q, lip + len(rim) + k)
    b.add(np.array(points), polys, shell)
    gold = material("brass", None, (0.7, 0.55, 0.3), 0.3, 1.0)
    seams = {"half": [[(-0.024, 1.783), (0.000, 1.791), (0.014, 1.780), (0.033, 1.792), (0.052, 1.786), (0.066, 1.796)], [(0.014, 1.780), (0.018, 1.806), (0.011, 1.826), (0.020, 1.844)], [(0.009, 1.694), (0.026, 1.690), (0.037, 1.697), (0.055, 1.688), (0.064, 1.694)], [(0.037, 1.697), (0.040, 1.676), (0.034, 1.660)]],
             "upper": [[(-0.020, 1.846), (-0.012, 1.820), (-0.024, 1.798), (-0.008, 1.772), (-0.012, 1.752)], [(-0.024, 1.798), (-0.046, 1.790), (-0.062, 1.796)], [(0.030, 1.666), (0.038, 1.690), (0.052, 1.700), (0.062, 1.716)], [(-0.008, 1.772), (0.016, 1.782), (0.030, 1.800)]]}[kind]
    for seam in seams:
        fine = []
        for (x0, z0), (x1, z1) in zip(seam, seam[1:]):
            fine += [at(x0 + (x1 - x0) * k / 5, z0 + (z1 - z0) * k / 5) + Vector((0, 0.0003, 0)) for k in range(5)]
        strand(b, fine, [0.0012 * math.sin(math.pi * (0.08 + 0.86 * k / (len(fine) - 1))) ** 0.5 for k in range(len(fine))], gold, (0, 0, 1, 1), 5)
    light = material("glow", None, (1.0, 0.5, 0.15), 0.4)
    for s, c in eye.items():
        if kind == "upper" or s == "R":  # A slit of light instead of the eye.
            slit = [at(c[0] + t * 0.013, c[2] + 0.0026 * (1 - t * t)) + Vector((0, 0.0006, 0)) for t in np.linspace(-1, 1, 11)]
            strand(b, slit, [0.0021 * (1 - t * t) ** 0.6 + 0.0002 for t in np.linspace(-1, 1, 11)], light, (0, 0, 1, 1), 6)
    merge_slots(b)
    b.object("Porcelain", lambda p: {"head": np.ones(len(p))}, False)


def spectacles(centres, skin, faces, style):
    b = Build()
    frame = material("brass", None, (0.7, 0.55, 0.3), 0.3, 1.0)
    rr = 0.0215
    wide = lambda y, z: max(p[0] for p in skin if abs(p[1] - y) < 0.012 and abs(p[2] - z) < 0.010) + 0.0015
    y = max(c[1] for c in centres.values()) + 0.026
    for s, c in ((1, centres["R"]), (-1, centres["L"])):
        ring = [(c[0] + math.cos(a) * rr, y - abs(math.cos(a) * s * 0.5 + 0.5) * 0.004, c[2] - 0.003 + math.sin(a) * rr * 0.92) for a in [math.tau * k / 28 for k in range(29)]]
        strand(b, ring, 0.0011, frame, (0, 0, 1, 1), 6)
        strand(b, [(c[0] + s * rr, y - 0.004, c[2]), (s * wide(0.045, c[2]), 0.045, c[2] + 0.002), (s * wide(0.015, c[2]), 0.015, c[2] + 0.002), (s * wide(0.0, c[2]), -0.010, c[2] - 0.002)], 0.0010, frame, (0, 0, 1, 1), 6)
    a, c = centres["L"], centres["R"]
    strand(b, [(a[0] + rr, y, a[2]), (0, y + 0.004, a[2] + 0.006), (c[0] - rr, y, c[2])], 0.0011, frame, (0, 0, 1, 1), 6)
    merge_slots(b)
    b.object("Glasses", lambda p: {"head": np.ones(len(p))}, False)


def preview(name, folder):
    s = bpy.context.scene
    s.render.engine = "BLENDER_EEVEE"
    s.render.resolution_x, s.render.resolution_y = 480, 560
    w = bpy.data.worlds.new("w")
    s.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (0.2, 0.2, 0.24, 1)
    aim = lambda o, t: setattr(o, "rotation_euler", (Vector(t) - o.location).to_track_quat("-Z", "Y").to_euler())
    for p, e, c in (((-1.1, 1.6, 2.4), 30, (1, 0.84, 0.64)), ((1.5, 1.0, 1.7), 9, (0.6, 0.75, 1)), ((-0.5, -1.5, 2.4), 34, (1, 0.8, 0.6))):
        light = bpy.data.lights.new("l", "AREA")
        light.energy, light.color, light.size = e, c, 0.8
        o = bpy.data.objects.new("l", light)
        o.location = p
        s.collection.objects.link(o)
        aim(o, (0, 0, 1.72))
    camera = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
    camera.data.lens = 85
    s.collection.objects.link(camera)
    s.camera = camera
    keys = bpy.data.objects["Face"].data.shape_keys.key_blocks
    for tag, angle, mix in (("a", 18, {}), ("b", 75, {}), ("c", -14, {"smile": 1.0, "open": 0.35}), ("d", 10, {"blink": 1.0, "sad": 1.0})):
        for k in keys[1:]:
            k.value = mix.get(k.name, 0.0)
        a = math.radians(angle)
        camera.location = (math.sin(a) * 0.95, math.cos(a) * 0.95, 1.74)
        aim(camera, (0, 0.0, 1.725))
        s.render.filepath = os.path.join(folder, "face_%s_%s.png" % (name, tag))
        bpy.ops.render.render(write_still=True)


os.makedirs(TEXTURES, exist_ok=True)
if os.path.exists(MANIFEST):
    LIBRARY.update(json.load(open(MANIFEST)))
for person in only:
    make(person)
json.dump(LIBRARY, open(MANIFEST, "w"), indent=1, sort_keys=True)
