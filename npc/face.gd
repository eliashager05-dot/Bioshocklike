class_name Face
extends Node
## A living face on any figure with the common skeleton: it blinks, looks with its eyes, moves its lips to the words
## it says and shows a mood. The meshes come from tools/blender/face.py.

const EYE_YAW := deg_to_rad(26.0)
const EYE_PITCH := deg_to_rad(16.0)
const NEAR := 16.0  ## Metres. Further away nobody can see a face move.
const MOODS: Array[StringName] = [&"smile", &"sad", &"stern", &"alarm"]
const LIPS: Array[StringName] = [&"open", &"wide", &"round", &"press"]
## Which lips a letter makes: weights for LIPS.
const LETTERS: Dictionary[String, Vector4] = {
	"a": Vector4(0.95, 0, 0, 0), "ä": Vector4(0.6, 0.4, 0, 0), "e": Vector4(0.3, 0.55, 0, 0), "i": Vector4(0.1, 0.8, 0, 0), "o": Vector4(0.35, 0, 0.75, 0), "ö": Vector4(0.15, 0, 0.8, 0),
	"u": Vector4(0.05, 0, 1.0, 0), "ü": Vector4(0, 0, 0.95, 0), "m": Vector4(0, 0, 0, 1), "b": Vector4(0, 0, 0, 1), "p": Vector4(0, 0, 0, 1), "f": Vector4(0.05, 0.2, 0, 0.6), "w": Vector4(0.05, 0, 0.35, 0.4),
	"l": Vector4(0.35, 0.2, 0, 0), "r": Vector4(0.35, 0.1, 0.1, 0), "s": Vector4(0.08, 0.5, 0, 0), "t": Vector4(0.15, 0.35, 0, 0), " ": Vector4(0, 0, 0, 0.1), ".": Vector4.ZERO, ",": Vector4.ZERO}

var mood: StringName = &""  ## One of MOODS, or empty.
var mood_strength := 0.45
var gaze := Vector3.INF  ## World point the eyes rest on.
var distance := 0.0  ## To the player; kept by the owner.
var closed := false  ## The dead: eyes shut, mouth still.

var _face: MeshInstance3D
var _shape: Dictionary[StringName, int] = {}
var _value: Dictionary[StringName, float] = {}
var _eyes: Array[Node3D] = []
var _eye_rest: Array[Transform3D] = []
var _look := Vector2.ZERO
var _dart := Vector2.ZERO
var _dart_wait := 0.0
var _blink_wait := randf_range(0.5, 4.0)
var _blink := 0.0
var _text := ""
var _seconds := 1.0
var _spoken := -1.0


## Takes the mask off `model` and puts the face of `scene` on it. `keep_hat` decides about the hat.
static func give(model: Node, scene: PackedScene, keep_hat := true) -> Face:
	var skeleton := model.find_child("Skeleton3D", true, false) as Skeleton3D
	for unwanted: String in (["Mask"] if keep_hat else ["Mask", "Hat"]):
		var node := model.find_child(unwanted, true, false)
		if node:
			node.get_parent().remove_child(node)
			node.queue_free()
	var source := scene.instantiate()
	MaterialLibrary.dress(source)
	var face := Face.new()
	face.name = "FaceMotion"
	for part: String in ["Face", "Hair", "Glasses", "Porcelain"]:
		var mesh := source.find_child(part, true, false) as MeshInstance3D
		if mesh == null:
			continue
		mesh.owner = null
		mesh.get_parent().remove_child(mesh)
		skeleton.add_child(mesh)
		mesh.skeleton = NodePath("..")
		if part != "Face":
			mesh.visibility_range_end = 170.0
		else:
			face._face = mesh
	var socket := BoneAttachment3D.new()
	socket.bone_name = "head"
	skeleton.add_child(socket)
	var rest := skeleton.get_bone_global_rest(skeleton.find_bone("head")).affine_inverse()
	for side: String in ["EyeL", "EyeR"]:
		var eye := source.find_child(side, true, false) as Node3D
		var at := rest * eye.transform
		eye.owner = null
		eye.get_parent().remove_child(eye)
		socket.add_child(eye)
		eye.transform = at
		for mesh: MeshInstance3D in ([eye] if eye is MeshInstance3D else []) + eye.find_children("*", "MeshInstance3D", true, false):
			mesh.visibility_range_end = 45.0
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		face._eyes.append(eye)
		face._eye_rest.append(at)
	var person := scene.resource_path.get_file().get_basename()
	for node: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for i in node.mesh.get_surface_count():
			var own := node.mesh.surface_get_material(i)
			if own and own.resource_name == "hand":
				node.set_surface_override_material(i, load(MaterialLibrary.DIR + "face_hand_%s.tres" % person))
	source.free()
	for i in face._face.mesh.get_blend_shape_count():
		face._shape[face._face.mesh.get_blend_shape_name(i)] = i
	model.add_child(face)
	return face


## Moves the lips to `text` for `seconds`.
func say(text: String, seconds: float) -> void:
	if closed:
		return
	_text = text.to_lower()
	_seconds = maxf(seconds - 0.4, 0.5)
	_spoken = 0.0


func die() -> void:
	closed = true
	mood = &""
	gaze = Vector3.INF
	_spoken = -1.0


## A small lamp under the chin, for a face behind glass.
func light_up(colour: Color, energy: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.light_color = colour
	lamp.light_energy = energy
	lamp.omni_range = 0.34
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 14.0
	lamp.distance_fade_length = 4.0
	_eyes[0].get_parent().add_child(lamp)
	lamp.position = (_eye_rest[0].origin + _eye_rest[1].origin) * 0.5 + Vector3(0, -0.085, -0.085)


func is_speaking() -> bool:
	return _spoken >= 0.0


func _process(delta: float) -> void:
	if distance > NEAR:
		return
	_blink_wait -= delta
	if _blink_wait <= 0.0:
		_blink_wait = randf_range(1.8, 6.0) if randf() > 0.15 else 0.22
		_blink = 1.0
	_blink = maxf(_blink - delta * 6.5, 0.0)
	_apply(&"blink", 0.92 if closed else minf(sin(_blink * PI) * 1.25, 1.0))
	var lips := Vector4.ZERO
	if _spoken >= 0.0:
		_spoken += delta
		if _spoken >= _seconds:
			_spoken = -1.0
		else:
			# Two letters blend into each other, as they do in a mouth.
			var at := _spoken / _seconds * (_text.length() - 1)
			var first := _letter(int(at))
			lips = first.lerp(_letter(int(at) + 1), at - floorf(at)) * 0.85
	for i in LIPS.size():
		_ease(LIPS[i], lips[i], delta, 22.0)
	for m in MOODS:
		_ease(m, (mood_strength if m == mood else 0.0) * (0.6 if _spoken >= 0.0 and m == &"smile" else 1.0), delta, 3.0)
	_turn_eyes(delta)


func _letter(i: int) -> Vector4:
	return LETTERS.get(_text[clampi(i, 0, _text.length() - 1)], Vector4(0.22, 0.12, 0, 0)) if _text else Vector4.ZERO


func _turn_eyes(delta: float) -> void:
	if closed:
		return
	_dart_wait -= delta
	if _dart_wait <= 0.0:  # Eyes never rest on one spot for long.
		_dart_wait = randf_range(0.4, 2.2)
		_dart = Vector2(randf_range(-1, 1), randf_range(-0.5, 0.5)) * deg_to_rad(2.0 if gaze != Vector3.INF else 9.0)
	for i in _eyes.size():
		var socket := _eyes[i].get_parent() as Node3D
		var wish := _dart
		if gaze != Vector3.INF:
			var to := (socket.global_transform * _eye_rest[i]).affine_inverse() * gaze
			if to.z < 0.0:
				wish += Vector2(atan2(-to.x, -to.z), atan2(to.y, Vector2(to.x, to.z).length()))
		wish = Vector2(clampf(wish.x, -EYE_YAW, EYE_YAW), clampf(wish.y, -EYE_PITCH, EYE_PITCH))
		if i == 0:
			_look = _look.lerp(wish, 1.0 - exp(-26.0 * delta))
		_eyes[i].transform = _eye_rest[i] * Transform3D(Basis.from_euler(Vector3(_look.y, _look.x, 0.0)))


func _ease(key: StringName, wish: float, delta: float, speed: float) -> void:
	_apply(key, lerpf(_value.get(key, 0.0), wish, 1.0 - exp(-speed * delta)))


func _apply(key: StringName, value: float) -> void:
	if absf(_value.get(key, -1.0) - value) < 0.002 or not _shape.has(key):
		return
	_value[key] = value
	_face.set_blend_shape_value(_shape[key], value)
