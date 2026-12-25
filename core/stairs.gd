class_name Stairs
extends RefCounted
## Stair stepping shared by the player and walking enemies.


## Lifts a body onto low ledges: probe up, forward and down, then move up by the found height.
static func step_up(body: CharacterBody3D, motion: Vector3, height: float) -> void:
	if motion.length_squared() < 0.000001 or not body.test_move(body.global_transform, motion):
		return
	var lift := Vector3.UP * height
	if body.test_move(body.global_transform, lift):
		return
	var raised := body.global_transform.translated(lift)
	var probe := motion.normalized() * maxf(motion.length(), 0.06)
	if body.test_move(raised, probe):
		return
	var hit := KinematicCollision3D.new()
	if not body.test_move(raised.translated(probe), -lift, hit):
		return
	if hit.get_angle() > body.floor_max_angle or hit.get_collider() is RigidBody3D:
		return
	var rise := height - hit.get_travel().length()
	if rise > 0.004:  # Even a lip of two centimetres stops a round body.
		body.global_position.y += rise + 0.002
