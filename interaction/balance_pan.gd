class_name BalancePan
extends Node3D
## Large scale: weighs the carryables lying on its pan and reports when they match the target.
## The weights are memories somebody handed in; what is on the label is what the player lets hang there.

signal balanced

const SETTLE := 0.8

@export var area: Area3D
@export var needle: Node3D
@export var beam: Node3D  ## Tilts a little with the load.
@export var target := 25.0
@export var span := 40.0  ## Load at which the needle hits the stop.

var solved := false
var load_now := 0.0

var _shown := 0.0
var _still := 0.0


func _ready() -> void:
	if solved:
		_shown = target


func _physics_process(delta: float) -> void:
	load_now = 0.0
	for body in area.get_overlapping_bodies():
		if body is Carryable:
			load_now += body.mass
	if solved:
		load_now = target
	_shown = lerpf(_shown, load_now, 1.0 - exp(-3.5 * delta))
	needle.rotation.z = deg_to_rad(110.0 - 220.0 * clampf(_shown / span, 0.0, 1.0))
	beam.rotation.z = deg_to_rad(clampf((_shown - target) * 0.35, -8.0, 8.0))
	if solved:
		return
	_still = _still + delta if is_equal_approx(load_now, target) else 0.0
	if _still > SETTLE:
		solved = true
		Sfx.play_at("clamp", global_position, -6.0)
		balanced.emit()


func save_state() -> Variant:
	return solved


func load_state(state: Variant) -> void:
	solved = state
