extends Node
## Short-lived combat visuals (autoload "Fx"): impacts, decals, muzzle flash, lightning, amber vapour.

const MAX_DECALS := 48

var _decals: Array[Decal] = []
var _hole: Texture2D
var _dot: Texture2D
var _last_impact := 0
var _arc_material: StandardMaterial3D
var _quads: Dictionary[Array, QuadMesh] = {}  ## Every kind of particle is built once and then shared.
var _kept: Array[Material] = []  ## Godot drops a shader with its last material and would compile it again for the next shot.
var _fade: GradientTexture1D


func _ready() -> void:
	_hole = _radial([[0.0, Color(0.01, 0.01, 0.01, 1)], [0.22, Color(0.02, 0.02, 0.02, 1)], [0.34, Color(0.1, 0.09, 0.08, 0.75)], [1.0, Color(0.1, 0.09, 0.08, 0)]])
	_dot = _radial([[0.0, Color.WHITE], [0.35, Color(1, 1, 1, 0.7)], [1.0, Color(1, 1, 1, 0)]])
	_arc_material = StandardMaterial3D.new()
	_arc_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_arc_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_arc_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_arc_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_arc_material.albedo_color = Color(1.6, 2.6, 5.0)
	var keeper := Decal.new()  # Holds the bullet hole in the decal atlas; rebuilding that costs a visible hitch.
	keeper.texture_albedo = _hole
	keeper.position.y = -5000.0
	add_child(keeper)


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
	if Time.get_ticks_msec() - _last_impact > 35:
		_last_impact = Time.get_ticks_msec()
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
		glow: float, gravity := 6.0, spread := 38.0) -> void:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = seconds
	p.one_shot = true
	p.explosiveness = 0.95
	var process := _process_material()
	process.direction = direction
	process.spread = spread
	process.initial_velocity_min = speed * 0.3
	process.initial_velocity_max = speed
	process.gravity = Vector3.DOWN * gravity
	process.damping_min = 1.0
	process.damping_max = 3.0
	p.process_material = process
	p.draw_pass_1 = _particle_quad(color, size, glow)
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
	var id := node.get_instance_id()  # The node may be gone with its level by then.
	get_tree().create_timer(seconds, false).timeout.connect(func() -> void:
		if is_instance_id_valid(id):
			(instance_from_id(id) as Node).queue_free())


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


func sparks(position: Vector3, normal: Vector3, color: Color) -> void:
	_burst(position, normal, 26, color, 0.022, 5.0, 0.6, 7.0)
	_flash(position + normal * 0.1, color, 5.0, 7.0, 0.25)


func explosion(position: Vector3, radius: float) -> void:
	_burst(position, Vector3.UP, 90, Color(1.0, 0.38, 0.08, 0.6), 0.75, radius * 3.0, 0.55, 2.6, -1.5, 180.0)
	_burst(position, Vector3.UP, 30, Color(1.0, 0.7, 0.35, 0.8), 0.5, radius * 1.4, 0.3, 4.0, 0.0, 180.0)
	_burst(position, Vector3.UP, 60, Color(1.0, 0.75, 0.35), 0.03, radius * 4.0, 1.1, 9.0, 8.0, 180.0)
	_burst(position, Vector3.UP, 34, Color(0.09, 0.085, 0.08, 0.6), 0.7, radius * 1.4, 2.4, 0.0, -0.8, 180.0)
	_flash(position + Vector3.UP * 0.3, Color(1.0, 0.6, 0.28), 14.0, radius * 4.5, 0.45)


## Looping flames; add the result to the burning node.
func flames(height := 1.0) -> GPUParticles3D:
	var p := _emitter(34, 0.75, Color(1.0, 0.42, 0.1), 0.2, 5.0)
	var process := p.process_material as ParticleProcessMaterial
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(0.2, height * 0.6, 0.2)
	process.direction = Vector3.UP
	process.spread = 14.0
	process.initial_velocity_min = 0.5
	process.initial_velocity_max = 1.6
	process.gravity = Vector3.UP * 1.2
	p.position.y = height * 0.9
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.5, 0.18)
	light.light_energy = 2.5
	light.omni_range = 5.5
	p.add_child(light)
	return p


func trail(color: Color, size: float) -> GPUParticles3D:
	var p := _emitter(40, 0.45, color, size * 1.6, 5.0)
	var process := p.process_material as ParticleProcessMaterial
	process.spread = 180.0
	process.initial_velocity_max = 0.4
	process.gravity = Vector3.ZERO
	return p


## Dust pulled towards a held object (telekinesis).
func halo() -> GPUParticles3D:
	var p := _emitter(26, 0.7, Color(0.7, 0.55, 1.0), 0.03, 5.0)
	var process := p.process_material as ParticleProcessMaterial
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process.emission_sphere_radius = 0.45
	process.gravity = Vector3.ZERO
	process.radial_accel_min = -2.0
	process.radial_accel_max = -1.0
	return p


func _emitter(amount: int, seconds: float, color: Color, size: float, glow: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = amount
	p.lifetime = seconds
	p.local_coords = false
	p.process_material = _process_material()
	p.draw_pass_1 = _particle_quad(color, size, glow)
	return p


func _flash(position: Vector3, color: Color, energy: float, reach: float, seconds: float) -> void:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	_add(light, position)
	create_tween().tween_property(light, "light_energy", 0.0, seconds)
	_free_later(light, seconds + 0.05)


func _process_material() -> ParticleProcessMaterial:
	var process := ParticleProcessMaterial.new()
	process.scale_min = 0.5
	process.scale_max = 1.5
	if _fade == null:
		_fade = GradientTexture1D.new()
		_fade.gradient = Gradient.new()
		_fade.gradient.set_color(0, Color.WHITE)
		_fade.gradient.set_color(1, Color(1, 1, 1, 0))
	process.color_ramp = _fade
	return process


func _particle_quad(color: Color, size: float, glow: float) -> QuadMesh:
	var key := [color, size, glow]
	if _quads.has(key):
		return _quads[key]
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
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(color.r * glow * 0.4, color.g * glow * 0.4, color.b * glow * 0.4, color.a)
	quad.material = m
	_quads[key] = quad
	return quad


func fire_jet(from: Vector3, direction: Vector3, reach: float) -> void:
	from += direction * 0.45
	_burst(from, direction, 70, Color(1.0, 0.36, 0.07, 0.5), 0.2, reach * 2.8, 0.55, 2.2, -1.5, 11.0)
	_burst(from, direction, 26, Color(1.0, 0.7, 0.3), 0.025, reach * 3.0, 0.7, 9.0, 1.0, 18.0)
	_flash(from + direction * 1.6, Color(1.0, 0.55, 0.2), 5.0, 11.0, 0.5)


## Bright ring running outwards along the floor (slam, broken shield).
func shock_ring(position: Vector3, radius: float, seconds: float, color: Color) -> void:
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.86
	mesh.outer_radius = 1.0
	mesh.rings = 48
	mesh.ring_segments = 6
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.albedo_color = Color(color, 0.8)
	mesh.material = material
	var ring := MeshInstance3D.new()
	ring.mesh = mesh
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.scale = Vector3(0.3, 0.6, 0.3)
	_add(ring, position)
	var tween := create_tween().set_parallel()
	tween.tween_property(ring, "scale", Vector3(radius, 0.6, radius), seconds)
	tween.tween_property(material, "albedo_color:a", 0.0, seconds).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_burst(position, Vector3.UP, 40, Color(0.5, 0.46, 0.42, 0.5), 0.35, radius * 0.8, 0.9, 0.0, 1.0, 80.0)
	_flash(position + Vector3.UP * 0.5, color, 5.0, radius * 1.6, seconds)
	_free_later(ring, seconds + 0.05)


## Shows one of everything for a moment in front of the camera, so nothing has to be compiled in the middle of a fight.
## Called behind the menu or while the screen is black.
func prewarm(camera: Camera3D) -> void:
	if DisplayServer.get_name() == "headless" or not _kept.is_empty():
		return  # Once is enough: whatever is kept stays compiled.
	var at := camera.global_position - camera.global_basis.z * 3.0
	var before := get_tree().current_scene.get_child_count()
	for glow: float in [0.0, 2.0]:
		_burst(at, Vector3.UP, 4, Color(0.5, 0.5, 0.5, 0.1), 0.01, 0.1, 0.4, glow)
	arc(at, at + Vector3.UP * 0.1, 0.3)
	shock_ring(at, 0.2, 0.3, Color(0.1, 0.1, 0.1))
	for loop: GPUParticles3D in [flames(), halo(), trail(Color.WHITE, 0.01)]:
		_add(loop, at)
		_free_later(loop, 0.5)
	var shield := ShaderMaterial.new()
	shield.shader = load("res://assets/shaders/ward.gdshader")
	var ember := StandardMaterial3D.new()
	ember.emission_enabled = true
	for material: Material in [shield, ember]:
		var ball := MeshInstance3D.new()
		ball.mesh = SphereMesh.new()
		ball.mesh.surface_set_material(0, material)
		ball.scale = Vector3.ONE * 0.002
		_add(ball, at)
		_free_later(ball, 0.4)
	var scene := get_tree().current_scene
	for i in range(before, scene.get_child_count()):
		var node := scene.get_child(i)
		if node is GPUParticles3D:
			_kept.append((node as GPUParticles3D).process_material)
		elif node is MeshInstance3D and (node as MeshInstance3D).mesh and (node as MeshInstance3D).mesh.get_surface_count() > 0:
			_kept.append((node as MeshInstance3D).mesh.surface_get_material(0))
