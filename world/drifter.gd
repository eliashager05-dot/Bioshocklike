class_name Drifter
extends Node3D
## Slow endless motion for things in the distance: airships on ellipses, trams on bridges, the great beam.

enum Mode { ORBIT, SHUTTLE, TILT }

@export var mode := Mode.ORBIT
@export var center := Vector3.ZERO
@export var radii := Vector2(400, 250)
@export var target := Vector3.ZERO  ## Far end for SHUTTLE.
@export var period := 180.0
@export var offset := 0.0
@export var level_children: Array[Node3D] = []  ## Stay upright while a TILT moves them.
@export var tilt := Vector2(-3.4, 1.2)  ## Mean angle and swing in degrees.

var _time := 0.0


func _process(delta: float) -> void:
	_time += delta
	var t := TAU * (_time / period + offset)
	match mode:
		Mode.ORBIT:
			position = center + Vector3(sin(t) * radii.x, sin(t * 3.0) * 6.0, cos(t) * radii.y)
			rotation.y = atan2(-cos(t) * radii.x, sin(t) * radii.y)
		Mode.SHUTTLE:
			position = center.lerp(target, 0.5 - 0.5 * cos(t))
		Mode.TILT:
			rotation.z = deg_to_rad(tilt.x + tilt.y * sin(t))
			for child in level_children:
				child.rotation.z = -rotation.z
