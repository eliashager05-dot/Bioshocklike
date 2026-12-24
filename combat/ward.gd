class_name Ward
extends Node3D
## Active shield on the player (see WardAbility). Hooks into Health.guard.

var data: WardAbility

var _left := 0.0
var _strength := 0.0
var _swallowed := 0.0
var _player: Player
var _shell := MeshInstance3D.new()
var _material := ShaderMaterial.new()
var _flash := 0.0


func _ready() -> void:
	_player = get_parent() as Player
	_left = data.seconds
	_strength = data.strength
	_player.health.guard = _absorb
	_player.health.died.connect(_on_died)
	var sphere := SphereMesh.new()
	sphere.radius = 0.62
	sphere.height = 1.24
	_material.shader = load("res://assets/shaders/ward.gdshader")
	sphere.material = _material
	_shell.mesh = sphere
	_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_player.view.camera.add_child(_shell)
	Sfx.play_ui("ward", -2.0)


func _exit_tree() -> void:
	_shell.queue_free()
	_player.health.guard = Callable()


func _physics_process(delta: float) -> void:
	_left -= delta
	_flash = move_toward(_flash, 0.0, delta * 3.0)
	_material.set_shader_parameter("strength", clampf(_strength / data.strength, 0.0, 1.0) * smoothstep(0.0, 0.8, _left))
	_material.set_shader_parameter("flash", _flash)
	if _left <= 0.0:
		release()


func _absorb(damage: Damage) -> void:
	var taken := minf(damage.amount, _strength)
	_strength -= taken
	_swallowed += taken
	damage.amount -= taken
	_flash = 1.0
	_player.view.add_trauma(0.12)
	Sfx.play_ui("porcelain", -4.0)
	if _strength <= 0.0:
		release.call_deferred()


func _on_died(_damage: Damage) -> void:
	queue_free()


## Gives everything back to whoever stands close.
func release() -> void:
	if is_queued_for_deletion():
		return
	queue_free()
	name = "WardGone"
	var center := _player.global_position
	Sfx.play_ui("porcelain_break", 0.0)
	Fx.shock_ring(center + Vector3.UP * 0.1, data.wave_radius, 0.35, data.color)
	_player.view.add_trauma(0.3)
	for enemy: Enemy in get_tree().get_nodes_in_group("enemies"):
		var way := enemy.global_position - center
		if enemy.dormant or enemy.is_dead() or enemy.is_charmed() or way.length() > data.wave_radius:
			continue
		var damage := Damage.new(data.wave_base + _swallowed * data.wave_return, Damage.Type.PHYSICAL, _player)
		damage.position = enemy.global_position + Vector3.UP * 1.2
		damage.direction = way.normalized()
		damage.stun = 1.4
		if damage.apply_to(enemy):
			enemy.velocity += way.normalized() * 6.0
			Events.hit_confirmed.emit(false, enemy.is_dead())
	for body: RigidBody3D in get_tree().get_nodes_in_group("carryable"):
		var way := body.global_position - center
		if not body.freeze and way.length() < data.wave_radius:
			body.apply_central_impulse((way.normalized() + Vector3.UP * 0.4) * body.mass * 5.0)
