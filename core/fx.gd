extends Node
## Short-lived combat visuals (autoload "Fx"): impacts, decals, muzzle flash, lightning, amber vapour.

const MAX_DECALS := 48

var _decals: Array[Decal] = []
var _hole: Texture2D
var _dot: Texture2D
var _arc_material: StandardMaterial3D


func _ready() -> void:
	_hole = _radial([[0.0, Color(0.01, 0.01, 0.01, 1)], [0.22, Color(0.02, 0.02, 0.02, 1)], [0.34, Color(0.1, 0.09, 0.08, 0.75)], [1.0, Color(0.1, 0.09, 0.08, 0)]])
	_dot = _radial([[0.0, Color.WHITE], [0.35, Color(1, 1, 1, 0.7)], [1.0, Color(1, 1, 1, 0)]])
	_arc_material = StandardMaterial3D.new()
	_arc_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_arc_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_arc_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_arc_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_arc_material.albedo_color = Color(1.6, 2.6, 5.0)


func impact(position: Vector3, normal: Vector3, surface: String, parent: Node3D = null) -> void:
	match surface:
		"metal":
			_burst(position, normal, 14, Color(1.0, 0.72, 0.35), 0.014, 4.5, 0.35, 5.0)
		"wood":
			_burst(position, normal, 12, Color(0.3, 0.2, 0.12), 0.022, 2.4, 0.7, 0.0)
		"water":
			_burst(position, normal, 24, Color(0.6, 0.7, 0.8, 0.7), 0.025, 3.2, 0.5, 0.0)
			return
		"snow":
			_burst(position, normal, 22, Color(0.85, 0.92, 1.0), 0.03, 2.2, 0.9, 0.0)
		_:
			_burst(position, normal, 16, Color(0.45, 0.42, 0.38), 0.026, 2.6, 0.7, 0.0)
	Sfx.play_at("impact_bullet_metal" if surface == "metal" else "impact_bullet", position, -5.0, 0.12)
	if parent == null or parent is StaticBody3D or parent is AnimatableBody3D:
		_decal(position, normal, parent)


## Amber vapour instead of blood: what the Collectors carry leaks out of them.
func vapour(position: Vector3, normal: Vector3, amount := 18) -> void:
	_burst(position, normal, amount, Color(1.0, 0.55, 0.18), 0.03, 1.6, 0.9, 3.0, -0.6)


func muzzle(position: Vector3, direction: Vector3) -> void:
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.7, 0.38)
	light.light_energy = 5.0
	light.omni_range = 9.0
	light.shadow_enabled = true
	_add(light, position)
	create_tween().tween_property(light, "light_energy", 0.0, 0.07)
	_free_later(light, 0.09)
	_burst(position + direction * 0.05, direction, 10, Color(1.0, 0.75, 0.4), 0.012, 5.0, 0.12, 8.0)
	_burst(position + direction * 0.08, direction, 8, Color(0.5, 0.5, 0.52, 0.35), 0.07, 0.9, 0.8, 0.0, -0.4)


func arc(from: Vector3, to: Vector3, seconds := 0.22) -> void:
	var bolt := LightningArc.new()
	bolt.from = from
	bolt.to = to
	bolt.seconds = seconds
	bolt.material = _arc_material
	_add(bolt, Vector3.ZERO)
	_burst(to, (from - to).normalized(), 8, Color(0.6, 0.8, 1.0), 0.012, 3.0, 0.3, 6.0)


func _burst(position: Vector3, direction: Vector3, amount: int, color: Color, size: float, speed: float, seconds: float,
		glow: float, gravity := 6.0) -> void:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = seconds
	p.one_shot = true
	p.explosiveness = 0.95
	var process := ParticleProcessMaterial.new()
	process.direction = direction
	process.spread = 38.0
	process.initial_velocity_min = speed * 0.3
	process.initial_velocity_max = speed
	process.gravity = Vector3.DOWN * gravity
	process.damping_min = 1.0
	process.damping_max = 3.0
	process.scale_min = 0.5
	process.scale_max = 1.5
	var fade := GradientTexture1D.new()
	fade.gradient = Gradient.new()
	fade.gradient.set_color(0, Color.WHITE)
	fade.gradient.set_color(1, Color(1, 1, 1, 0))
	process.color_ramp = fade
	p.process_material = process
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.albedo_texture = _dot
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = glow
	quad.material = m
	p.draw_pass_1 = quad
	_add(p, position)
	p.emitting = true
	_free_later(p, seconds + 0.3)


func _decal(position: Vector3, normal: Vector3, parent: Node3D) -> void:
	var d := Decal.new()
	d.texture_albedo = _hole
	d.size = Vector3(0.11, 0.14, 0.11) * randf_range(0.8, 1.2)
	d.cull_mask = 1
	d.normal_fade = 0.4
	d.distance_fade_enabled = true
	d.distance_fade_begin = 18.0
	if parent:
		parent.add_child(d)
	else:
		_add(d, position)
	var side := normal.cross(Vector3.RIGHT if absf(normal.x) < 0.8 else Vector3.FORWARD).normalized()
	d.global_transform = Transform3D(Basis(side, normal, side.cross(normal)).rotated(normal, randf() * TAU), position)
	_decals.append(d)
	if _decals.size() > MAX_DECALS:
		var oldest: Variant = _decals.pop_front()
		if is_instance_valid(oldest):
			(oldest as Node).queue_free()


func _add(node: Node3D, position: Vector3) -> void:
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	get_tree().current_scene.add_child(node)
	node.global_position = position


func _free_later(node: Node, seconds: float) -> void:
	get_tree().create_timer(seconds, false).timeout.connect(func() -> void:
		if is_instance_valid(node):
			node.queue_free())


static func _radial(stops: Array) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array(stops.map(func(s: Array) -> float: return s[0]))
	g.colors = PackedColorArray(stops.map(func(s: Array) -> Color: return s[1]))
	var t := GradientTexture2D.new()
	t.width = 64
	t.height = 64
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return t
