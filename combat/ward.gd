class_name Ward
extends Node3D
## Active shield on the player (see WardAbility): scrap circles around him and catches what is meant for him.

var data: WardAbility

var _left := 0.0
var _strength := 0.0
var _swallowed := 0.0
var _player: Player
var _shell := MeshInstance3D.new()
var _material := ShaderMaterial.new()
var _flash := 0.0
var _bits: Array[MeshInstance3D] = []
var _turn := 0.0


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
	for i in 16:
		var mesh: Mesh = Scrap.gear() if i % 3 else Scrap.box(Vector3(1.1, 0.14, 2.2))
		var bit := Scrap.show_mesh(self, mesh, ["iron_obj", "brass_obj", "copper_obj"][i % 3])
		bit.scale = Vector3.ONE * (0.045 + 0.012 * (i % 4))
		bit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_bits.append(bit)
	_circle(0.0)
	Sfx.play_ui("ward", -2.0)


func _exit_tree() -> void:
	_shell.queue_free()
	_player.health.guard = Callable()


func _physics_process(delta: float) -> void:
	_left -= delta
	_flash = move_toward(_flash, 0.0, delta * 3.0)
	_circle(delta)
	_material.set_shader_parameter("strength", clampf(_strength / data.strength, 0.0, 1.0) * smoothstep(0.0, 0.8, _left))
	_material.set_shader_parameter("flash", _flash)
	if _left <= 0.0:
		release()


func _circle(delta: float) -> void:
	_turn += delta * (1.7 + 5.0 * _flash)
	var left := ceili(_bits.size() * clampf(_strength / data.strength, 0.0, 1.0))
	for i in _bits.size():
		var a := _turn * (1.0 + 0.12 * (i % 4)) + i * TAU / _bits.size()
		_bits[i].visible = i < left
		_bits[i].position = Vector3(sin(a) * 1.15, 0.75 + 0.95 * fposmod(i * 0.37, 1.0) + 0.08 * sin(_turn * 2.0 + i), cos(a) * 1.15)
		_bits[i].rotation = Vector3(_turn * 1.3 + i, a, _turn + i * 0.7)


func _absorb(damage: Damage) -> void:
	var taken := minf(damage.amount, _strength)
	_strength -= taken
	_swallowed += taken
	damage.amount -= taken
	_flash = 1.0
	_player.view.add_trauma(0.12)
	Sfx.play_ui("impact_metal", -4.0)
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
	Sfx.play_ui("impact_metal", 2.0)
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
