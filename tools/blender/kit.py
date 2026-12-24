"""Shared modelling helpers. Units are metres. Models face +Y in Blender, which is -Z in Godot."""
import math

import bmesh
import bpy
from mathutils import Matrix, Vector

# name: (base colour, roughness, metallic, emission strength)
MATERIALS = {
    "coat": ((0.03, 0.034, 0.045), 0.9, 0.0, 0),
    "cape": ((0.045, 0.02, 0.022), 0.9, 0.0, 0),
    "trousers": ((0.02, 0.02, 0.024), 0.95, 0.0, 0),
    "leather": ((0.05, 0.028, 0.018), 0.5, 0.0, 0),
    "porcelain": ((0.72, 0.68, 0.6), 0.22, 0.0, 0),
    "brass": ((0.7, 0.55, 0.3), 0.3, 1.0, 0),
    "steel": ((0.16, 0.165, 0.18), 0.32, 1.0, 0),
    "walnut": ((0.13, 0.06, 0.03), 0.42, 0.0, 0),
    "glow": ((1.0, 0.5, 0.15), 0.4, 0.0, 6),
    "linen": ((0.62, 0.56, 0.47), 0.85, 0.0, 0),
    "shirt": ((0.80, 0.76, 0.68), 0.8, 0.0, 0),
    "silk": ((0.62, 0.5, 0.36), 0.45, 0.0, 0),
    "straw": ((0.72, 0.56, 0.32), 0.8, 0.0, 0),
    "hair": ((0.05, 0.028, 0.016), 0.55, 0.0, 0),
    "paint": ((0.2, 0.03, 0.03), 0.35, 0.0, 0),
    "rag": ((0.4, 0.37, 0.32), 0.9, 0.0, 0),
    "ribbon": ((0.2, 0.03, 0.03), 0.7, 0.0, 0),
    "hand": ((0.62, 0.42, 0.33), 0.55, 0.0, 0),
    "black": ((0.008, 0.008, 0.01), 0.6, 0.0, 0),
}


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def material(name):
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    colour, rough, metal, glow = MATERIALS[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*colour, 1)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if glow:
        b.inputs["Emission Color"].default_value = (*colour, 1)
        b.inputs["Emission Strength"].default_value = glow
    return m


def finish(name, bm, mat, smooth_angle=40.0):
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    limit = math.radians(smooth_angle)
    for f in bm.faces:
        f.smooth = True
    for e in bm.edges:
        e.smooth = not (e.is_manifold and e.calc_face_angle(0.0) > limit)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    mesh.materials.append(material(mat))
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return obj


def loft(name, rings, mat, segments=24, shape=None, caps=True, smooth_angle=50.0, axis=None):
    """Skin over rings [(centre, rx, ry)]. Rings are perpendicular to `axis`, or to the path if None.
    shape(ring_index, angle) returns a radius factor. UVs are in metres."""
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new("UVMap")
    centres = [Vector(r[0]) for r in rings]
    loops, lengths = [], [0.0]
    for i, (_, rx, ry) in enumerate(rings):
        if axis is not None:
            d = Vector(axis)
        else:
            d = (centres[min(i + 1, len(rings) - 1)] - centres[max(i - 1, 0)]).normalized()
        side = Vector((1, 0, 0)) - d * d.x
        side = side.normalized() if side.length > 0.1 else Vector((0, 1, 0))
        other = d.cross(side)
        ring = []
        for s in range(segments):
            a = math.tau * s / segments
            k = shape(i, a) if shape else 1.0
            ring.append(bm.verts.new(centres[i] + side * math.cos(a) * rx * k + other * math.sin(a) * ry * k))
        loops.append(ring)
        if i:
            lengths.append(lengths[-1] + (centres[i] - centres[i - 1]).length + 1e-4)
    around = math.tau * max(max(r[1], r[2]) for r in rings)
    for i in range(len(rings) - 1):
        for s in range(segments):
            t = (s + 1) % segments
            f = bm.faces.new((loops[i][s], loops[i][t], loops[i + 1][t], loops[i + 1][s]))
            for loop, (u, v) in zip(f.loops, ((s, i), (s + 1, i), (s + 1, i + 1), (s, i + 1))):
                loop[uv].uv = (around * u / segments, lengths[v])
    if caps:
        for ring in (loops[0], loops[-1]):
            f = bm.faces.new(ring)
            for loop in f.loops:
                loop[uv].uv = (loop.vert.co.x, loop.vert.co.y)
    return finish(name, bm, mat, smooth_angle)


def lathe(name, base, direction, profile, mat, segments=24, shape=None, caps=True):
    """Revolve (radius, distance) pairs around a line."""
    d = Vector(direction).normalized()
    rings = [(Vector(base) + d * h, max(r, 1e-4), max(r, 1e-4)) for r, h in profile]
    return loft(name, rings, mat, segments, shape, caps, 35.0, d)


def plate(name, outline, width, mat, bevel=0.0015, x=0.0):
    """Extrudes a side profile [(y, z)] symmetrically along X."""
    bm = bmesh.new()
    left = [bm.verts.new((x - width / 2, y, z)) for y, z in outline]
    right = [bm.verts.new((x + width / 2, y, z)) for y, z in outline]
    bm.faces.new(left)
    bm.faces.new(right)
    n = len(outline)
    for i in range(n):
        bm.faces.new((left[i], left[(i + 1) % n], right[(i + 1) % n], right[i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if bevel:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=2, affect="EDGES", clamp_overlap=True)
    uv = bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        for loop in f.loops:
            loop[uv].uv = (loop.vert.co.y, loop.vert.co.z + loop.vert.co.x)
    return finish(name, bm, mat, 35.0)


def tube(name, points, radii, mat, segments=12):
    if not isinstance(radii, (list, tuple)):
        radii = [radii] * len(points)
    return loft(name, [(p, r, r) for p, r in zip(points, radii)], mat, segments)


def ball(name, centre, radii, mat, segments=20, rings=12):
    if not isinstance(radii, (list, tuple)):
        radii = (radii,) * 3
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=segments, v_segments=rings, radius=1.0, calc_uvs=True)
    bmesh.ops.transform(bm, verts=bm.verts, matrix=Matrix.Translation(centre) @ Matrix.Diagonal((*radii, 1)))
    return finish(name, bm, mat, 80.0)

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


def join(name, objects):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objects:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    if len(objects) > 1:
        bpy.ops.object.join()
    objects[0].name = name
    objects[0].data.name = name
    return objects[0]


def fuse(name, objects, voxel, mat, smooth=6, keep=0.35):
    """Melts overlapping blobs into one organic surface (used for gloves)."""
    o = join(name, objects)
    remesh = o.modifiers.new("remesh", "REMESH")
    remesh.mode = "VOXEL"
    remesh.voxel_size = voxel
    remesh.use_smooth_shade = True
    relax = o.modifiers.new("smooth", "SMOOTH")
    relax.factor = 0.5
    relax.iterations = smooth
    reduce = o.modifiers.new("reduce", "DECIMATE")
    reduce.ratio = keep
    for m in list(o.modifiers):
        bpy.ops.object.modifier_apply(modifier=m.name)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.cube_project(cube_size=1.0)
    bpy.ops.object.mode_set(mode="OBJECT")
    o.data.materials.clear()
    o.data.materials.append(material(mat))
    return o


def set_origin(obj, point):
    p = Vector(point)
    obj.data.transform(Matrix.Translation(-p))
    obj.location = p


def export(path, animations=False):
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True, export_apply=not animations,
                              export_animations=animations, export_animation_mode="ACTIONS",
                              export_force_sampling=True, export_tangents=True)
