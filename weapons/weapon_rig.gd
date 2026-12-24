class_name WeaponRig
extends Node3D
## Holds the player's weapons: input, ammunition, hitscan and all procedural viewmodel motion.
## Child of the camera. The model needs nodes named Cylinder, Hammer, Trigger and Barrels (all optional).

const AMMO_NAMES := {"revolver": "Revolverpatronen", "shells": "Schrotpatronen", "flares": "Leuchtpatronen"}

@export var player: Player
@export var interactor: Interactor

var owned: Array[WeaponData] = []
var current: WeaponData
var magazines: Dictionary[WeaponData, int] = {}
var reserve: Dictionary[String, int] = {}
var reloading := false
var power: Dictionary[WeaponData, float] = {}  ## Damage factor from upgrades.

var _model: Node3D
var _cylinder: Node3D
var _hammer: Node3D
var _barrels: Node3D
var _trigger: Node3D
var _cylinder_home := Vector3.ZERO
var _cooldown := 0.0
var _reload_time := 0.0
var _rounds_clicked := 0
var _cylinder_turn := 0.0
var _kick := 0.0
var _kick_velocity := 0.0
var _raise := 0.0  ## 0 = lowered out of view, 1 = ready.
var _sway := Vector2.ZERO
var _last_view := Vector2.ZERO
var _need_release := false


func _physics_process(delta: float) -> void:
	_cooldown -= delta
	if current == null:
		return
	if not player.controls_locked:
		_read_switching()
	var available := not player.controls_locked and interactor.carried == null and _raise > 0.85
	var pressed := Input.is_action_pressed("fire")
	if not available or not pressed:
		_need_release = not available and pressed
	if reloading:
		_reload_time += delta
		_advance_reload()
	elif available:
		if Input.is_action_just_pressed("reload"):
			start_reload()
		elif pressed and not _need_release and _cooldown <= 0.0:
			_need_release = not current.automatic
			_pull_trigger()


func _process(delta: float) -> void:
	if _model == null:
		return
	var view := player.view
	var stowed := interactor.carried != null or player.controls_locked
	_raise = move_toward(_raise, 0.0 if stowed else 1.0, delta * 3.6)

	var now := Vector2(view.yaw, view.pitch)
	var turn := Vector2(angle_difference(_last_view.x, now.x), now.y - _last_view.y)
	_last_view = now
	_sway = (_sway + turn * 0.35).limit_length(0.07) * exp(-9.0 * delta)
	_kick_velocity += (-_kick * 260.0 - _kick_velocity * 21.0) * minf(delta, 0.03)
	_kick += _kick_velocity * minf(delta, 0.03)

	var speed := clampf(player.ground_speed() / player.config.walk_speed, 0.0, 1.6) if player.grounded else 0.0
	var phase := view.bob_phase()
	var bob := Vector3(sin(phase) * 0.006, -absf(cos(phase)) * 0.007, 0.0) * speed * Settings.head_bob
	var breathe := sin(Time.get_ticks_msec() * 0.0014) * 0.0016
	var lowered := 1.0 - smoothstep(0.0, 1.0, _raise)
	var sprint := 1.0 if player.is_sprinting and speed > 1.1 else 0.0
	set_meta("sprint", lerpf(get_meta("sprint", 0.0), sprint, 1.0 - exp(-9.0 * delta)))
	sprint = get_meta("sprint")
	var tilt := _reload_pose()

	position = current.hold_position + bob + Vector3(_sway.x * 0.3, breathe - _sway.y * 0.3, _kick * 0.055) \
			+ Vector3(-0.02, -0.3, 0.05) * lowered + Vector3(-0.03, -0.035, 0.03) * sprint + Vector3(-0.045, 0.035, 0.02) * tilt
	rotation = Vector3(_kick * 0.42 - _sway.y * 1.2 - lowered * 0.7 - sprint * 0.35 + tilt * 0.5,
			_sway.x * 1.2 + sprint * 0.5 + tilt * 0.2, -_sway.x * 0.8 + tilt * 0.55)
	_pose_parts()


func give(weapon: WeaponData, rounds: int) -> void:
	if weapon not in owned:
		owned.append(weapon)
		magazines[weapon] = weapon.magazine
	add_ammo(weapon.ammo_type, rounds)
	equip(weapon)


func add_ammo(type: String, rounds: int) -> void:
	reserve[type] = reserve.get(type, 0) + rounds
	_report()


func equip(weapon: WeaponData) -> void:
	if weapon == current:
		return
	if _model:
		_model.queue_free()
	current = weapon
	reloading = false
	_raise = 0.0
	_model = weapon.model.instantiate()
	add_child(_model)
	MaterialLibrary.dress(_model, true)
	_cylinder = _model.find_child("Cylinder", true, false)
	_hammer = _model.find_child("Hammer", true, false)
	_barrels = _model.find_child("Barrels", true, false)
	_trigger = _model.find_child("Trigger", true, false)
	if _cylinder:
		_cylinder_home = _cylinder.position
	Sfx.play_ui("weapon_raise", -8.0)
	Events.weapon_changed.emit(weapon.title)
	_report()


func _read_switching() -> void:
	for i in owned.size():
		if Input.is_action_just_pressed("weapon_%d" % (i + 1)):
			equip(owned[i])
	if owned.size() > 1:
		var step := int(Input.is_action_just_pressed("weapon_next")) - int(Input.is_action_just_pressed("weapon_previous"))
		if step != 0:
			equip(owned[posmod(owned.find(current) + step, owned.size())])


func start_reload() -> void:
	if reloading or current == null or magazines[current] >= current.magazine or reserve.get(current.ammo_type, 0) <= 0:
		return
	reloading = true
	_reload_time = 0.0
	_rounds_clicked = 0
	Sfx.play_ui(current.open_sound, -6.0)


func muzzle_position() -> Vector3:
	return global_transform * current.muzzle_offset


func _pull_trigger() -> void:
	if magazines[current] <= 0:
		Sfx.play_ui("dry_fire", -4.0)
		_cooldown = 0.3
		if reserve.get(current.ammo_type, 0) > 0:
			start_reload()
		return
	magazines[current] -= 1
	_cooldown = current.fire_interval
	_cylinder_turn += TAU / 6.0
	_kick_velocity += current.kick
	player.view.kick(current.recoil.x, randf_range(-current.recoil.y, current.recoil.y))
	Sfx.play_ui(current.fire_sound, 0.0)
	Fx.muzzle(muzzle_position(), player.view.forward())
	Events.noise_made.emit(player.global_position, current.loudness, player)
	if current.projectile:
		_launch()
	else:
		_shoot_rays()
	_report()


func _launch() -> void:
	var from := muzzle_position()
	var camera := player.view.camera
	var aim := camera.global_position + player.view.forward() * 25.0
	# Start inside the body if the muzzle already pokes through a wall.
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, from, 1)
	if not player.get_world_3d().direct_space_state.intersect_ray(query).is_empty():
		from = camera.global_position
	Projectile.launch(current.projectile, from, aim - from, player, 1 | 4 | Hitbox.LAYER)


func _shoot_rays() -> void:
	var hits := 0
	var critical := false
	var killed := false
	for i in current.pellets:
		var result: Variant = _shoot_ray()
		if result != null:
			hits += 1
			critical = critical or result.critical
			killed = killed or result.killed
	if hits > 0:
		Events.hit_confirmed.emit(critical, killed)


## Returns {critical, killed} if something living was hit, otherwise null.
func _shoot_ray() -> Variant:
	var camera := player.view.camera
	var moving := clampf(player.ground_speed() / player.config.walk_speed, 0.0, 1.0)
	if not player.grounded:
		moving = 1.5
	var spread := deg_to_rad(lerpf(current.spread_still, current.spread_moving, moving)) * sqrt(randf())
	var direction := -camera.global_basis.z.rotated(camera.global_basis.x, spread).rotated(-camera.global_basis.z, randf() * TAU)
	var from := camera.global_position
	var query := PhysicsRayQueryParameters3D.create(from, from + direction * current.range_m, 1 | 4 | Hitbox.LAYER, [player.get_rid()])
	query.collide_with_areas = true
	var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return null
	var damage := Damage.new(current.damage * power.get(current, 1.0), current.damage_type, player)
	damage.amount *= 1.0 - 0.5 * clampf(inverse_lerp(current.falloff_start, current.range_m, from.distance_to(hit.position)), 0.0, 1.0)
	damage.position = hit.position
	damage.direction = direction
	damage.impulse = current.impulse
	if damage.apply_to(hit.collider):
		Fx.vapour(hit.position, -direction, 26 if damage.critical else 14)
		return {"critical": damage.critical, "killed": Health.of(hit.collider).is_dead()}
	elif not hit.collider is Hitbox:
		Fx.impact(hit.position, hit.normal, (hit.collider as Node).get_meta("surface", "stone"), hit.collider)
	return null


func _advance_reload() -> void:
	var t := _reload_time / current.reload_seconds
	var wanted := mini(current.magazine - magazines[current], reserve.get(current.ammo_type, 0))
	if t > 0.28 and _rounds_clicked < wanted and t > 0.28 + 0.42 * _rounds_clicked / wanted:
		_rounds_clicked += 1
		_cylinder_turn += TAU / 6.0
		Sfx.play_ui("round_insert", -8.0)
	if t >= 0.8 and not get_meta("closed", false):
		set_meta("closed", true)
		Sfx.play_ui(current.close_sound, -4.0)
	if t >= 1.0:
		set_meta("closed", false)
		reserve[current.ammo_type] -= wanted
		magazines[current] += wanted
		reloading = false
		_report()


func _reload_pose() -> float:
	if not reloading:
		return 0.0
	var t := _reload_time / current.reload_seconds
	return smoothstep(0.0, 0.16, t) * (1.0 - smoothstep(0.82, 1.0, t))


func _pose_parts() -> void:
	var open := 0.0
	if reloading:
		var t := _reload_time / current.reload_seconds
		open = smoothstep(0.08, 0.24, t) * (1.0 - smoothstep(0.72, 0.8, t))
	if _cylinder:
		var crane := Vector3(0.0, _cylinder_home.y - 0.021, _cylinder_home.z)
		_cylinder.position = crane + (_cylinder_home - crane).rotated(Vector3.BACK, open * 1.45)
		_cylinder.rotation.z = lerp_angle(_cylinder.rotation.z, _cylinder_turn, 0.35)
	var recovering := clampf(_cooldown / current.fire_interval, 0.0, 1.0)
	if _barrels:
		_barrels.rotation.x = -open * 0.75
	if _hammer:
		_hammer.rotation.x = 0.75 * sin(PI * clampf(recovering * 1.3, 0.0, 1.0)) if recovering < 0.77 else 0.0
	if _trigger:
		_trigger.rotation.x = -0.35 * smoothstep(0.6, 1.0, recovering)


func _report() -> void:
	if current:
		Events.ammo_changed.emit(magazines[current], reserve.get(current.ammo_type, 0))


## Called after a respawn so nobody is stuck without a single round.
func ensure_minimum_ammo() -> void:
	if current and magazines[current] + reserve.get(current.ammo_type, 0) < current.magazine:
		reserve[current.ammo_type] = current.magazine - magazines[current]
	reloading = false
	_report()


func save_state() -> Dictionary:
	return {"reserve": reserve, "current": current.resource_path if current else "", "owned": owned.map(func(w: WeaponData) -> Dictionary:
		return {"path": w.resource_path, "loaded": magazines[w], "power": power.get(w, 1.0)})}


func load_state(state: Dictionary) -> void:
	reserve.assign(state.reserve)
	for entry: Dictionary in state.owned:
		var weapon: WeaponData = load(entry.path)
		owned.append(weapon)
		magazines[weapon] = entry.loaded
		power[weapon] = entry.power
	if not (state.current as String).is_empty():
		equip(load(state.current))
