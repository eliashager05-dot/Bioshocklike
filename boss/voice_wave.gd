class_name VoiceWave
extends Node3D
## A voice that can be seen: rings running over the ground. It hurts whoever stands in its way, and the only one
## who has no defence against it is the singer's twin.

signal struck(who: Node3D)

const SPEED := 13.0
const REACH := 34.0

var way := Vector3.FORWARD
var tint := Color.WHITE
var player: Player
var twin: Vaelmont

var _gone := 0.0
var _hit_player := false
var _rings: Array[MeshInstance3D] = []


static func sing(parent: Node3D, from: Vaelmont, to: Vaelmont, at: Player, direction: Vector3, color: Color) -> VoiceWave:
	var wave := VoiceWave.new()
	wave.way = direction
	wave.tint = color
	wave.player = at
	wave.twin = to
	parent.add_child(wave)
	wave.global_position = Vector3(from.global_position.x, from.global_position.y + 1.15, from.global_position.z)
	wave.look_at(wave.global_position + direction)
	wave.reset_physics_interpolation()
	return wave


func _ready() -> void:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(tint * 1.6, 0.85)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in 5:
		var torus := TorusMesh.new()
		torus.outer_radius = 1.0
		torus.inner_radius = 0.8 + 0.025 * i
		torus.rings = 40
		torus.ring_segments = 6
		torus.material = material
		var ring := MeshInstance3D.new()
		ring.mesh = torus
		ring.rotation.x = PI * 0.5
		ring.position.z = i * 0.55
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ring)
		_rings.append(ring)
	var light := OmniLight3D.new()
	light.light_color = tint
	light.light_energy = 2.5
	light.omni_range = 6.0
	add_child(light)
	add_child(Fx.trail(tint, 0.16))


func _physics_process(delta: float) -> void:
	var to_twin := twin.global_position - global_position
	to_twin.y = 0.0
	# Family hears family: close to the twin the voice bends towards it.
	if to_twin.length() < 9.0 and way.dot(to_twin.normalized()) > 0.6:
		way = way.slerp(to_twin.normalized(), 1.0 - exp(-6.0 * delta)).normalized()
		look_at(global_position + way)
	global_position += way * SPEED * delta
	_gone += SPEED * delta
	for i in _rings.size():
		var size := 0.75 + 0.35 * sin(_gone * 1.6 - i * 0.9)
		_rings[i].scale = Vector3.ONE * size
	if not _hit_player and is_instance_valid(player):
		var off := player.global_position - global_position
		if Vector2(off.x, off.z).length() < 1.15 and off.y < 0.9 and off.y > -2.4:
			_hit_player = true
			struck.emit(player)
	if to_twin.length() < 1.5:
		struck.emit(twin)
		queue_free()
	elif _gone > REACH:
		queue_free()
