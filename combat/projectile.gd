class_name Projectile
extends Node3D
## Swept-ray projectile: exact at any speed, no physics body needed.

var data: ProjectileData
var source: Node3D
var velocity := Vector3.ZERO
var mask := 1

var _age := 0.0
var _exclude: Array[RID] = []


static func launch(p_data: ProjectileData, from: Vector3, direction: Vector3, p_source: CollisionObject3D, p_mask: int) -> Projectile:
	var p := Projectile.new()
	p.data = p_data
	p.source = p_source
	p.mask = p_mask
	p.velocity = direction.normalized() * p_data.speed
	p._exclude = [p_source.get_rid()]
	p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	p_source.get_tree().current_scene.add_child(p)
	p.global_position = from
	p.reset_physics_interpolation()
	return p


func _ready() -> void:
	var mesh := SphereMesh.new()
	mesh.radius = data.size
	mesh.height = data.size * 2.0
	var material := StandardMaterial3D.new()
	material.albedo_color = data.color
	material.emission_enabled = true
	material.emission = data.color
	material.emission_energy_multiplier = 9.0
	mesh.material = material
	var ball := MeshInstance3D.new()
	ball.mesh = mesh
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ball)
	var light := OmniLight3D.new()
	light.light_color = data.color
	light.light_energy = data.light
	light.omni_range = 8.0
	add_child(light)
	add_child(Fx.trail(data.color, data.size))


func _physics_process(delta: float) -> void:
	_age += delta
	if _age > data.lifetime:
		queue_free()
		return
	velocity.y -= data.gravity * delta
	var next := global_position + velocity * delta
	var query := PhysicsRayQueryParameters3D.create(global_position, next, mask, _exclude)
	query.collide_with_areas = mask & Hitbox.LAYER != 0
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		global_position = next
	else:
		_impact(hit)


func _impact(hit: Dictionary) -> void:
	set_physics_process(false)
	var damage := Damage.new(data.damage, data.damage_type, source if is_instance_valid(source) else null)
	damage.position = hit.position
	damage.direction = velocity.normalized()
	damage.impulse = 5.0
	damage.burn = data.burn
	var hurt := damage.apply_to(hit.collider)
	if hurt and is_instance_valid(source) and source is Player:
		Events.hit_confirmed.emit(damage.critical, Health.of(hit.collider).is_dead())
	Sfx.play_at(data.impact_sound, hit.position, 0.0)
	Fx.sparks(hit.position, hit.normal, data.color)
	if data.explosion_radius > 0.0:
		Explosion.create(self, hit.position + hit.normal * 0.1, data.explosion_radius, data.explosion_damage, damage.source)
	queue_free()
