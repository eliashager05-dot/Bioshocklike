class_name Fountain
extends Node3D
## Water that mirrors its surroundings, with jets and spray. Only works while somebody is near enough to see it.

const NEAR := 48.0
const STEPS := [0, 14, 30]  ## Of a reflected ray, for each picture setting.

@export var surfaces: Array[MeshInstance3D] = []
@export var spray: GPUParticles3D
@export var probe: ReflectionProbe  ## Photographs the surroundings once; whatever the screen cannot show comes from there.

var _clock := 0.0
var _awake := false
var _last := Vector3.INF


func _ready() -> void:
	add_to_group("fountains")
	probe.visible = false
	if spray:
		spray.emitting = false
		spray.visible = false
	Settings.changed.connect(_adapt)
	_adapt()


func _process(delta: float) -> void:
	_clock -= delta
	if _clock > 0.0:
		return
	_clock = 0.4
	var camera := get_viewport().get_camera_3d()
	var still := global_position.is_equal_approx(_last)  # The whole city glides in at first.
	_last = global_position
	var awake := camera != null and is_visible_in_tree() and (still or _awake) and camera.global_position.distance_to(global_position) < NEAR
	if awake == _awake:
		return
	_awake = awake
	if awake:
		probe.visible = true
	if spray:
		spray.visible = awake
		spray.emitting = awake


## Takes the picture for the mirror again, after the light has changed.
func refresh() -> void:
	if _awake:
		probe.position.y += 0.01 if probe.position.y < 7.0 else -0.01
	elif probe:
		probe.visible = false


func _adapt() -> void:
	for surface in surfaces:
		(surface.get_surface_override_material(0) as ShaderMaterial).set_shader_parameter("steps", STEPS[clampi(Settings.quality, 0, 2)])
	if spray:
		spray.amount_ratio = [0.35, 0.7, 1.0][clampi(Settings.quality, 0, 2)]
