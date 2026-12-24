"""Rig, skin weights and animation helpers shared by every person in the game.
Bones face +Y. Angles: +X swings limbs forward, -X bends the spine forward and knees back, +Z turns left."""
import math

import bpy
from mathutils import Matrix, Vector

parts = []
_state = {}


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


def rigid(bone):
    return lambda co: {bone: 1.0}


BONES = [("hips", None, (0, 0, 1.0), (0, 0, 1.12)), ("spine", "hips", (0, 0, 1.12), (0, 0, 1.32)), ("chest", "spine", (0, 0, 1.32), (0, 0, 1.55)),
         ("neck", "chest", (0, 0, 1.55), (0, 0, 1.66)), ("head", "neck", (0, 0, 1.66), (0, 0, 1.9))]
for side, s in (("R", 1), ("L", -1)):
    BONES += [("upperarm." + side, "chest", (s * 0.195, 0, 1.485), (s * 0.245, 0, 1.20)), ("forearm." + side, "upperarm." + side, (s * 0.245, 0, 1.20), (s * 0.264, 0.014, 0.945)),
              ("hand." + side, "forearm." + side, (s * 0.264, 0.014, 0.945), (s * 0.268, 0.02, 0.82)),
              ("thigh." + side, "hips", (s * 0.095, 0, 0.98), (s * 0.106, 0.008, 0.54)), ("shin." + side, "thigh." + side, (s * 0.106, 0.008, 0.54), (s * 0.110, -0.01, 0.09)),
              ("foot." + side, "shin." + side, (s * 0.110, -0.01, 0.09), (s * 0.112, 0.15, 0.03))]


def build_rig(body):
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
    _state["rig"] = rig
    return rig


def action(name, frames):
    """frames: {frame: {bone: (x, y, z) degrees about armature axes, "root": (x, y, z) metres}}.
    +X swings limbs forward, -X bends spine forward and knees back, +Z turns left."""
    rig = _state["rig"]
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
