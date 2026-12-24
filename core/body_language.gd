class_name BodyLanguage
extends SkeletonModifier3D
## Procedural layer on top of the clips, for every figure with the common skeleton: the head follows what the figure
## looks at, hits push the body away from where they came from, and bodies lean into turns and starts.

const REACH_YAW := deg_to_rad(68.0)
const REACH_PITCH := deg_to_rad(32.0)
const STIFFNESS := 130.0
const DAMPING := 13.0

var gaze := Vector3.INF  ## World point to look at. INF: straight ahead.
var velocity := Vector3.ZERO  ## World velocity of the figure, for leaning.
var calm := false  ## Fades everything out (death, bowing).

var _body: Node3D
var _spine := -1
var _chest := -1
var _neck := -1
var _head := -1
var _look := Vector2.ZERO  ## Yaw, pitch.
var _push := Vector3.ZERO  ## Rotation vector of the upper body in its own space.
var _swing := Vector3.ZERO
var _lean := Vector2.ZERO
var _speed := Vector3.ZERO
var _weight := 1.0


## `body` is the node that turns with the figure and faces -Z.
static func give(model: Node, body: Node3D) -> BodyLanguage:
	var skeleton := model.find_child("Skeleton3D", true, false) as Skeleton3D
	var language := BodyLanguage.new()
	language._body = body
	language._spine = skeleton.find_bone("spine")
	language._chest = skeleton.find_bone("chest")
	language._neck = skeleton.find_bone("neck")
	language._head = skeleton.find_bone("head")
	skeleton.add_child(language)
	return language


## `way` is the world direction the hit travels, `at` where it landed. Side hits also twist the shoulders.
func hit(way: Vector3, at: Vector3, strength: float) -> void:
	var local := _body.global_basis.orthonormalized().inverse() * way
	var side := _body.to_local(at).x
	_swing += Vector3(local.z, clampf(side * 4.0, -1.0, 1.0) * -local.z * 0.8, -local.x) * strength


func _process_modification_with_delta(delta: float) -> void:
	if delta <= 0.0:
		return
	delta = minf(delta, 0.05)
	_weight = move_toward(_weight, 0.0 if calm else 1.0, delta * 5.0)
	# Spring back to the clip.
	_swing += (-_push * STIFFNESS - _swing * DAMPING) * delta
	_push = (_push + _swing * delta).limit_length(0.55)
	# Lean from acceleration, in body space.
	var pull := (_body.global_basis.orthonormalized().inverse() * (velocity - _speed) / delta).limit_length(12.0)
	_speed = velocity
	_lean = _lean.lerp(Vector2(pull.z, -pull.x) * 0.018, 1.0 - exp(-7.0 * delta))
	var skeleton := get_skeleton()
	var wish := Vector2.ZERO
	if gaze != Vector3.INF:
		var to := _body.to_local(gaze) - _body.to_local(skeleton.to_global(skeleton.get_bone_global_pose(_head).origin))
		var yaw := atan2(-to.x, -to.z)
		if absf(yaw) < deg_to_rad(115.0):  # Nobody looks through the back of their own head.
			wish = Vector2(clampf(yaw, -REACH_YAW, REACH_YAW), clampf(atan2(to.y, Vector2(to.x, to.z).length()), -REACH_PITCH, REACH_PITCH))
	_look = _look.lerp(wish, 1.0 - exp(-6.0 * delta))
	if _weight <= 0.0:
		return
	var bend := Vector3(_push.x + _lean.x, _push.y, _push.z + _lean.y) * _weight
	_turn(skeleton, _spine, bend * 0.45)
	_turn(skeleton, _chest, bend * 0.55)
	var look := _look * _weight
	_turn(skeleton, _neck, Vector3(look.y, look.x, 0.0) * 0.4 - bend * 0.3)
	_turn(skeleton, _head, Vector3(look.y, look.x, 0.0) * 0.6)


func _turn(skeleton: Skeleton3D, bone: int, rotation_vector: Vector3) -> void:
	if bone < 0 or rotation_vector.length_squared() < 0.00001:
		return
	# From body space into skeleton space, so models may be turned or scaled inside their figure.
	var space := (skeleton.global_basis.inverse() * _body.global_basis).orthonormalized()
	var axis := (space * rotation_vector.normalized()).normalized()
	var pose := skeleton.get_bone_global_pose(bone)
	pose.basis = Basis(axis, rotation_vector.length()) * pose.basis
	skeleton.set_bone_global_pose(bone, pose)
