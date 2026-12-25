class_name Enemy
extends CharacterBody3D
## Body of every ground enemy: health, movement, animation and the state machine that drives them.
## Behaviour lives in ai/states, perception in Senses, numbers in EnemyData.

@export var data: EnemyData
@export var route: Array[Vector3] = []
@export var wake_circuit: PowerCircuit  ## If set, the enemy only appears when this circuit is energized.
@export var wake_alerted := true  ## Woken enemies head for the player instead of patrolling.
@export var loot_type := "revolver"
@export var loot_rounds := 4

var target: CharacterBody3D  ## The player, or another enemy once somebody's will has been borrowed.
var senses: Senses
var health: Health
var state_name := &""
var dormant := false
var stun_left := 0.0
var stun_electric := false
var shots_left := 0
var charmed_left := 0.0  ## Seconds it still fights for the player.
var leaping := false  ## In the air on purpose: no steering, no snapping to the floor.
var weightless := false  ## Held in the air by somebody else.

var _states: Dictionary[StringName, EnemyState] = {}
var _state: EnemyState
var _agent: NavigationAgent3D
var _anim: AnimationPlayer
var _language: BodyLanguage
var _glow: StandardMaterial3D
var _face: Face
var _mood := 0.0
var _saved_health := -1.0
var _mood_target := 0.0
var _charge := 0.0
var _last_cry := 0
var _next_attack := 0.0
var _next_lift := 0.0
var _next_flinch := 0.0
var _clock := 0.0
var _step := 0.0
var _stuck := 0.0
var _think := 0.0
var _provoker: Enemy
var _charm_halo: Node3D

static var _attacker: Enemy
static var _next_line := 0


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 64
	collision_mask = 1 | 2 | 4 | 64 | 128
	floor_snap_length = 0.4
	health = Health.new()
	senses = Senses.new()
	_agent = NavigationAgent3D.new()
	health.name = "Health"
	health.maximum = data.health
	add_child(health)
	if _saved_health > 0.0:
		health.current = _saved_health
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	_build_body()
	_agent.radius = 0.4
	_agent.height = 1.9
	_agent.path_desired_distance = 0.45
	_agent.target_desired_distance = 0.4
	add_child(_agent)
	senses.enemy = self
	add_child(senses)
	senses.spotted.connect(_on_spotted)
	senses.heard.connect(_on_heard)
	for entry: Array in [[&"patrol", PatrolState.new()], [&"investigate", InvestigateState.new()], [&"chase", ChaseState.new()],
			[&"attack", AttackState.new()], [&"stunned", StunnedState.new()], [&"lifted", LiftedState.new()]]:
		_states[entry[0]] = entry[1]
	match data.style:
		EnemyData.Style.GUNNER:
			_states[&"chase"] = SkirmishState.new()
			_states[&"attack"] = ShootState.new()
			shots_left = data.shots_per_cover
		EnemyData.Style.LEAPER:
			_states[&"chase"] = CircleState.new()
			_states[&"attack"] = LeapState.new()
		EnemyData.Style.BRUTE:
			_states[&"chase"] = BruteState.new()
			_states[&"attack"] = SlamState.new()
			_states[&"charge"] = ChargeState.new()
	health.guard = _on_guard
	for state: EnemyState in _states.values():
		state.enemy = self
	change_state(&"patrol")
	Events.player_died.connect(_on_player_died)
	if wake_circuit and not wake_circuit.energized:
		_set_dormant(true)
		wake_circuit.energized_changed.connect(_wake)


func _exit_tree() -> void:
	if _attacker == self:
		_attacker = null


func _physics_process(delta: float) -> void:
	_clock += delta
	if health.is_dead() and not dormant and not is_on_floor() and global_position.y > -60.0:  # Whoever dies in the air still comes down.
		velocity = Vector3(0, velocity.y - data.gravity * delta, 0)
		move_and_slide()
	if dormant or health.is_dead():
		return
	_choose_target(delta)
	_state.time += delta
	var next := _state.tick(delta)
	if next != &"":
		change_state(next)
	if not weightless:
		velocity.y = velocity.y - data.gravity * delta if leaping or not is_on_floor() else 0.0
	if is_on_floor() and not leaping:
		Stairs.step_up(self, Vector3(velocity.x, 0.0, velocity.z) * delta, 0.36)
	move_and_slide()
	_footsteps(delta)
	_express()
	_show_mood()
	_mood = move_toward(_mood, maxf(_mood_target, senses.awareness * 0.6), delta * 2.0)
	_glow.emission = Color(0.25, 1.0, 0.6) if is_charmed() else Color(1.0, 0.5, 0.15).lerp(Color(1.0, 0.12, 0.04), _mood)
	_glow.emission_energy_multiplier = 2.2 + 6.0 * _mood + 22.0 * _charge


# --- used by states -----------------------------------------------------------------------------

func is_dead() -> bool:
	return health.is_dead()


func eye_height() -> float:
	return 1.7 * data.body_scale


func is_charmed() -> bool:
	return charmed_left > 0.0


## The heavy ones cannot be lifted, and nobody twice in a row.
func can_be_lifted() -> bool:
	return data.stun_resistance < 0.5 and not dormant and not is_dead() and not is_charmed() and _clock >= _next_lift and state_name != &"lifted"


func lift(by: Player) -> void:
	(_states[&"lifted"] as LiftedState).by = by
	if _attacker == self:
		_attacker = null
	change_state(&"lifted")


## Moves the point it hangs at. False once it has slipped out of the grip.
func hold_at(point: Vector3) -> bool:
	if state_name != &"lifted" or is_dead() or not weightless:
		return false
	(_states[&"lifted"] as LiftedState).goal = point
	return true


func let_go(push := Vector3.ZERO) -> void:
	_next_lift = _clock + 4.0
	if state_name == &"lifted" and not is_dead():
		(_states[&"lifted"] as LiftedState).let_go(push)


## Too heavy to move: nailed to the spot for a while. The big ones tear themselves free sooner.
func pin(seconds: float) -> void:
	if is_dead() or dormant:
		return
	leaping = false
	weightless = false
	stun_electric = false
	stun_left = maxf(stun_left, seconds * (0.5 if data.stun_resistance > 0.5 else 1.0))
	velocity = Vector3.ZERO
	change_state(&"stunned")


## Borrowed will: fights the others until the time is up.
func charm(seconds: float) -> void:
	charmed_left = seconds
	target = null
	_think = 0.0
	if _attacker == self:
		_attacker = null
	if _charm_halo == null:
		_charm_halo = Fx.halo()
		_charm_halo.position.y = 1.5
		add_child(_charm_halo)
	change_state(&"patrol")


func _choose_target(delta: float) -> void:
	if is_charmed():
		charmed_left -= delta
		if charmed_left <= 0.0:
			target = null
			_charm_halo.queue_free()
			_charm_halo = null
			stun_left = 1.2
			change_state(&"stunned")
	if is_instance_valid(target) and target is Enemy and ((target as Enemy).is_dead() or (not is_charmed() and not (target as Enemy).is_charmed())):
		target = null
	_think -= delta
	if is_instance_valid(target) and _think > 0.0:
		return
	_think = 0.5
	var wish: CharacterBody3D = null
	if is_charmed():
		var best := 20.0
		for other: Enemy in get_tree().get_nodes_in_group("enemies"):
			var distance := other.global_position.distance_to(global_position)
			if other != self and not other.dormant and not other.is_dead() and not other.is_charmed() and distance < best:
				wish = other
				best = distance
		if wish:
			senses.alert(wish.global_position)
	else:
		if is_instance_valid(_provoker) and _provoker.is_charmed() and not _provoker.is_dead():
			wish = _provoker
		else:
			wish = get_tree().get_first_node_in_group("player") as Player
	if wish != target:
		target = wish
		if wish is Enemy and not state_name in [&"chase", &"stunned"]:
			change_state(&"chase")


func change_state(next: StringName) -> void:
	if _state:
		_state.exit()
	state_name = next
	_state = _states[next]
	_state.time = 0.0
	_state.enter()


func is_hunting() -> bool:
	return state_name in [&"chase", &"attack", &"charge", &"stunned", &"swarm", &"lifted"]


func set_mood(value: float) -> void:
	_mood_target = value


## 0..1: how far a shot is charged; shown by everything that glows on the body.
func set_charge(value: float) -> void:
	_charge = clampf(value, 0.0, 1.0)


## Moves along the navigation mesh. Returns true on arrival. `look` overrides the facing point.
func walk_to(point: Vector3, speed: float, delta: float, look := Vector3.INF) -> bool:
	if _agent.target_position.distance_to(point) > 0.35:
		_agent.target_position = point
	var flat := point - global_position
	flat.y = 0.0
	if flat.length() < 0.45 or _agent.is_navigation_finished():
		stop(delta)
		animate("idle")
		return true
	var next := _agent.get_next_path_position() - global_position
	next.y = 0.0
	var wish := next.normalized() * speed
	velocity.x = lerpf(velocity.x, wish.x, 1.0 - exp(-7.0 * delta))
	velocity.z = lerpf(velocity.z, wish.z, 1.0 - exp(-7.0 * delta))
	face(global_position + next if look == Vector3.INF else look, delta)
	var actual := Vector2(velocity.x, velocity.z).length()
	if speed > data.search_speed * 1.4:
		animate("run", 0.2)
		_anim.speed_scale = clampf(actual / data.run_speed, 0.6, 1.3)
	else:
		animate("walk", 0.25)
		_anim.speed_scale = clampf(actual / 1.2, 0.6, 1.8)
	_handle_obstacles(actual, speed, delta)
	return false


func stop(delta: float) -> void:
	velocity.x = lerpf(velocity.x, 0.0, 1.0 - exp(-10.0 * delta))
	velocity.z = lerpf(velocity.z, 0.0, 1.0 - exp(-10.0 * delta))


func face(point: Vector3, delta: float) -> void:
	var to := point - global_position
	if Vector2(to.x, to.z).length_squared() > 0.01:
		rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-data.turn_rate * delta))


func animate(clip: String, blend := 0.25, restart := false) -> void:
	if restart:
		_anim.stop(true)
	if _anim.current_animation != clip or restart:
		_anim.speed_scale = 1.0
		_anim.play(clip, blend)


func say(lines: PackedStringArray) -> void:
	if lines.is_empty() or Time.get_ticks_msec() < _next_line:
		return
	_next_line = Time.get_ticks_msec() + 4500
	Sfx.play_at(data.voice + "_voice", global_position + Vector3.UP * 1.7, 0.0, 0.1)
	if target and global_position.distance_to(target.global_position) < 22.0:
		var line := lines[randi() % lines.size()]
		Events.subtitle_requested.emit(data.speaker, line, 3.0)
		if _face:
			_face.say(line, 3.0)


func may_attack() -> bool:
	if is_charmed() or target is Enemy:
		return true
	if not is_instance_valid(_attacker) or _attacker.health.is_dead() or not _attacker.is_hunting() \
			or _attacker.stun_left > 0.0:
		_attacker = self
	return _attacker == self


func attack_ready() -> bool:
	return _clock >= _next_attack


func finish_attack() -> void:
	_next_attack = _clock + data.attack_pause * randf_range(0.8, 1.4) * Settings.rules().enemy_pause
	if _attacker == self:
		_attacker = null  # Let somebody else have a turn.


# --- reactions ----------------------------------------------------------------------------------

func _on_spotted() -> void:
	if is_charmed():
		if target:
			change_state(&"chase")
		return
	if not is_hunting():
		say(data.lines_notice)
		change_state(&"chase")
		for other: Enemy in get_tree().get_nodes_in_group("enemies"):
			if other != self and not other.dormant and other.global_position.distance_to(global_position) < 9.0:
				other._on_heard(senses.last_known)


func _on_heard(position: Vector3) -> void:
	if health.is_dead() or dormant or is_hunting() or is_charmed():
		return
	senses.last_known = position
	if state_name != &"investigate":
		say(data.lines_hear)
	change_state(&"investigate")


func _on_damaged(damage: Damage) -> void:
	if not damage.over_time and damage.direction != Vector3.ZERO:
		_language.hit(damage.direction, damage.position, clampf(damage.amount * 0.09, 1.0, 6.0) / data.girth)
	if stun_electric and damage.type != Damage.Type.SHOCK and not health.is_dead():
		health.current = maxf(health.current - damage.amount * 0.5, 0.0)  # Shocked bodies take 50 % more.
	if health.is_dead() or damage.over_time:
		return
	if is_instance_valid(damage.source) and damage.source is Player and not is_charmed():
		senses.alert(damage.source.global_position)
	elif is_instance_valid(damage.source) and damage.source is Enemy and not is_charmed():
		_provoker = damage.source
		_think = 0.0
		senses.alert(damage.source.global_position)
	if not is_hunting() and senses.awareness >= 1.0 and not is_charmed():
		change_state(&"chase")
	if Time.get_ticks_msec() - _last_cry > 120:
		_last_cry = Time.get_ticks_msec()
		Sfx.play_at(data.voice + "_hurt", global_position + Vector3.UP * 1.6, -3.0, 0.12)
	if state_name == &"charge" or leaping:
		return  # Nothing stops it halfway.
	if damage.stun * (1.0 - data.stun_resistance) > 0.15:
		stun_electric = damage.type == Damage.Type.SHOCK
		stun_left = maxf(stun_left, damage.stun * (1.0 - data.stun_resistance))
		change_state(&"stunned")
	elif not stun_electric and data.stun_resistance < 0.5 and (damage.critical or (state_name != &"attack" and _clock >= _next_flinch)):
		_next_flinch = _clock + data.flinch_pause
		stun_left = 0.42
		change_state(&"stunned")


## Armour: hits from the front count less, whatever they are made of.
func _on_guard(damage: Damage) -> void:
	if data.front_armour >= 1.0 or damage.over_time or damage.type == Damage.Type.FIRE or not is_instance_valid(damage.source):
		return
	var way := damage.source.global_position - global_position
	way.y = 0.0
	if state_name != &"stunned" and (-global_basis.z).angle_to(way) < deg_to_rad(75.0):
		damage.amount *= data.front_armour


func _on_died(_damage: Damage) -> void:
	if _attacker == self:
		_attacker = null
	state_name = &"dead"
	velocity = Vector3.ZERO
	collision_layer = 0
	if _face:
		_face.die()
	_language.calm = true
	animate("death", 0.1, true)
	Sfx.play_at(data.voice + "_death", global_position + Vector3.UP * 1.5, 0.0)
	Fx.vapour(global_position + Vector3.UP * 1.3, Vector3.UP, 60)
	create_tween().tween_property(_glow, "emission_energy_multiplier", 0.0, 2.5)
	for box in find_children("*", "Hitbox", true, false):
		(box as Hitbox).collision_layer = 0
	leaping = false
	weightless = false
	if _charm_halo:
		_charm_halo.queue_free()
		_charm_halo = null
	if loot_rounds > 0 or data.fragments > 0:
		_leave_loot()


func _on_player_died() -> void:
	if health.is_dead() or dormant:
		return
	senses.awareness = 0.0
	senses.unseen_for = 99.0
	change_state(&"patrol")


func _wake(_on: bool) -> void:
	_set_dormant(false)
	target = get_tree().get_first_node_in_group("player") as Player
	if target and wake_alerted:
		senses.last_known = target.global_position
		change_state(&"investigate")


func _set_dormant(value: bool) -> void:
	dormant = value
	visible = not value
	collision_layer = 0 if value else 64
	for box in find_children("*", "Hitbox", true, false):
		(box as Hitbox).collision_layer = 0 if value else Hitbox.LAYER


func _leave_loot() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 8
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.9, 0.5, 1.7)
	shape.shape = box
	body.add_child(shape)
	var use := Interactable.new()
	use.prompt = "Durchsuchen"
	body.add_child(use)
	add_child(body)
	body.position = Vector3(0, 0.25, -0.75)
	var visitor := get_tree().get_first_node_in_group("player") as Player
	if visitor:
		visitor.add_collision_exception_with(body)  # Bodies on the floor must never trap the player.
	use.interacted.connect(func(actor: Node3D) -> void:
		var player := actor as Player
		if player:
			var found := PackedStringArray()
			if loot_rounds > 0:
				player.weapons.add_ammo(loot_type, Pickup.scaled(loot_rounds))
				found.append("%d %s" % [Pickup.scaled(loot_rounds), WeaponRig.AMMO_NAMES[loot_type]])
			if data.fragments > 0:
				found.append("%d Splitter" % player.progress.gain(data.fragments))
			Events.notice_requested.emit(", ".join(found))
			Sfx.play_ui("pickup", -6.0)
			body.queue_free())


# --- body ---------------------------------------------------------------------------------------

func _build_body() -> void:
	var shape := CollisionShape3D.new()
	var body_shape := CylinderShape3D.new()
	body_shape.radius = 0.34 * sqrt(data.body_scale * data.girth)
	body_shape.height = 1.85 * data.body_scale
	shape.shape = body_shape
	shape.position.y = 0.925 * data.body_scale
	add_child(shape)
	var model := data.model.instantiate()
	model.scale = Vector3.ONE * data.body_scale
	add_child(model)
	MaterialLibrary.dress(model)
	if not data.faces.is_empty():
		_face = Face.give(model, data.faces[absi(hash(String(name))) % data.faces.size()])
		if data.face_light > 0.0:
			_face.light_up(Color(1.0, 0.62, 0.36), data.face_light)
	_anim = model.find_child("AnimationPlayer", true, false)
	_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	for clip: String in ["idle", "search", "walk", "run", "shock"]:
		_anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	var skeleton := model.find_child("Skeleton3D", true, false) as Skeleton3D
	skeleton.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_PHYSICS
	_language = BodyLanguage.give(model, self)
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var instance := node as MeshInstance3D
		for i in instance.mesh.get_surface_count():
			var m := instance.get_active_material(i)
			if instance.mesh.surface_get_material(i).resource_name == "glow":
				if _glow == null:
					_glow = m.duplicate()
				instance.set_surface_override_material(i, _glow)
	# Bone, centre in body space, size, multiplier, weak point.
	for part: Array in [["chest", Vector3(0, 1.33, 0), Vector3(0.48, 0.48, 0.32), 1.0, false], ["head", Vector3(0, 1.79, 0), Vector3(0.26, 0.32, 0.28), 2.6, true],
			["chest", data.vessel_at, data.vessel_size, 2.2, true], ["hips", Vector3(0, 0.98, 0), Vector3(0.42, 0.26, 0.32), 0.9, false],
			["thigh.R", Vector3(0.1, 0.66, 0), Vector3(0.2, 0.5, 0.24), 0.7, false], ["thigh.L", Vector3(-0.1, 0.66, 0), Vector3(0.2, 0.5, 0.24), 0.7, false],
			["shin.R", Vector3(0.11, 0.26, 0), Vector3(0.17, 0.5, 0.2), 0.6, false], ["shin.L", Vector3(-0.11, 0.26, 0), Vector3(0.17, 0.5, 0.2), 0.6, false]]:
		var bone := skeleton.find_bone(part[0])
		if bone < 0:
			bone = skeleton.find_bone((part[0] as String).replace(".", "_"))
		var attachment := BoneAttachment3D.new()
		skeleton.add_child(attachment)
		attachment.bone_idx = bone
		var box := Hitbox.new()
		box.health = health
		box.multiplier = part[3]
		box.weak_point = part[4]
		var box_shape := CollisionShape3D.new()
		box_shape.shape = BoxShape3D.new()
		(box_shape.shape as BoxShape3D).size = part[2] if part[4] else part[2] * Vector3(data.girth, 1.0, data.girth)
		box.add_child(box_shape)
		attachment.add_child(box)
		box.transform = skeleton.get_bone_global_rest(bone).affine_inverse() * Transform3D(Basis.IDENTITY, part[1])


## Eyes on the target, or on the place where something was heard.
func _express() -> void:
	_language.velocity = velocity
	if state_name == &"stunned" or leaping:
		_language.gaze = Vector3.INF
	elif is_instance_valid(target) and senses.sees_target:
		_language.gaze = target.global_position + Vector3.UP * target.eye_height()
	elif state_name in [&"investigate", &"chase"] and senses.last_known != Vector3.ZERO:
		_language.gaze = senses.last_known + Vector3.UP * 1.4
	else:
		_language.gaze = Vector3.INF


## What the living half of the face shows.
func _show_mood() -> void:
	if _face == null:
		return
	var player := get_viewport().get_camera_3d()
	_face.distance = player.global_position.distance_to(global_position) if player else 0.0
	_face.gaze = _language.gaze
	_face.mood_strength = 0.9
	if is_charmed():
		_face.mood = &"smile"
	elif state_name == &"stunned" or _charge > 0.3:
		_face.mood = &"alarm"
	elif _mood_target > 0.0:
		_face.mood = &"stern"
	else:
		_face.mood = &"sad"


func _footsteps(delta: float) -> void:
	var speed := Vector2(velocity.x, velocity.z).length()
	_step += speed * delta
	if _step > (1.35 if speed > 2.6 else 0.72):
		_step = 0.0
		Sfx.play_at(data.voice + "_step", global_position, -4.0 if speed > 2.6 else -11.0, 0.12)


## Opens closed doors in the way and sidesteps when something else blocks the path.
func _handle_obstacles(actual: float, wanted: float, delta: float) -> void:
	_stuck = _stuck + delta if actual < wanted * 0.35 else 0.0
	for i in get_slide_collision_count():
		var door := (get_slide_collision(i).get_collider() as Node).get_parent() as HingedDoor
		if door and not door.is_open:
			door.force_open(self)
			return
		var prop := get_slide_collision(i).get_collider() as RigidBody3D
		if prop:
			prop.apply_central_impulse(-get_slide_collision(i).get_normal() * minf(prop.mass * 0.6, 14.0))
	if _stuck > 0.8:
		_stuck = 0.0
		velocity += global_basis.x * (1.6 if randf() < 0.5 else -1.6)


## The dead are simply missing from a save.
func save_state() -> Variant:
	return null if health.is_dead() else {"transform": transform, "health": health.current}


func load_state(state: Variant) -> void:
	transform = state.transform
	_saved_health = state.health
