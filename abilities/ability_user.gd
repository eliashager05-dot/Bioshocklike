class_name AbilityUser
extends Node3D
## The player's left hand: owns abilities, spends Residuum, animates the casting gesture.

@export var player: Player
@export var interactor: Interactor
@export var hand_model: PackedScene
@export var maximum := 100.0
@export var regeneration := 5.0
@export var regeneration_delay := 2.5

var owned: Array[Ability] = []
var current: Ability
var energy := 100.0

var _cooldown := 0.0
var _rest := 0.0
var _gesture := 9.0
var _raise := 0.0
var _hand: Node3D
var _glow := OmniLight3D.new()


func _ready() -> void:
	_hand = hand_model.instantiate()
	add_child(_hand)
	MaterialLibrary.dress(_hand, true)
	_hand.visible = false
	_glow.omni_range = 1.6
	_glow.light_energy = 0.0
	_glow.position = Vector3(0, 0.03, -0.09)
	add_child(_glow)


func _physics_process(delta: float) -> void:
	_cooldown -= delta
	_rest += delta
	if _rest > regeneration_delay and energy < maximum and current:
		_set_energy(energy + regeneration * Settings.rules().residuum_recovery * delta)
	if current == null:
		return
	if not player.hands_free():
		current.cancel(player)
		return
	current.update(player, _hand_position(), delta)
	if interactor.carried == null:
		if Input.is_action_just_pressed("cast"):
			cast()
		elif Input.is_action_just_pressed("ability_next") and owned.size() > 1:
			select(owned[(owned.find(current) + 1) % owned.size()])
			_gesture = 0.05
			Sfx.play_ui("ability_switch", -14.0)


func learn(ability: Ability) -> void:
	if ability not in owned:
		owned.append(ability)
	_hand.visible = true
	select(ability)
	_set_energy(maximum)
	_gesture = 0.0


func select(ability: Ability) -> void:
	if current and current != ability:
		current.cancel(player)
	current = ability
	_glow.light_color = ability.color
	Events.ability_changed.emit(ability)


func cast() -> void:
	if _cooldown > 0.0:
		return
	if energy < current.current_cost():
		Sfx.play_ui("cast_empty", -8.0)
		Events.notice_requested.emit("Zu wenig Residuum.")
		_cooldown = 0.4
		return
	var price := current.current_cost()
	if current.execute(player, _hand_position()):
		_cooldown = current.cooldown
		if price > 0.0:
			_rest = 0.0
		_gesture = 0.0
		_set_energy(energy - price)
		player.view.kick(0.8, 0.4)
		Events.noise_made.emit(player.global_position, current.loudness, player)
		player.progress.strain(price)


func _hand_position() -> Vector3:
	return global_transform * Vector3(0.0, 0.05, -0.12)


func _set_energy(value: float) -> void:
	energy = clampf(value, 0.0, maximum)
	Events.energy_changed.emit(energy, maximum)


func _process(delta: float) -> void:
	if current == null:
		return
	_gesture += delta
	var stowed := interactor.carried != null or not player.hands_free()
	_raise = move_toward(_raise, 0.0 if stowed else 1.0, delta * 3.5)
	var push := smoothstep(0.0, 0.06, _gesture) * (1.0 - smoothstep(0.18, 0.6, _gesture))
	var low := 1.0 - smoothstep(0.0, 1.0, _raise)
	var phase := player.view.bob_phase()
	var bob := Vector3(sin(phase) * 0.005, -absf(sin(phase)) * 0.006, 0) * clampf(player.ground_speed() / 3.4, 0.0, 1.5) * Settings.head_bob
	position = Vector3(-0.2, -0.2, -0.36) + Vector3(0.055, 0.075, -0.09) * push + Vector3(0, -0.28, 0.05) * low + bob
	rotation = Vector3(-0.35 + push * 0.45 - low * 0.6, -0.2 + push * 0.1, 0.22 - push * 0.15)
	_glow.light_energy = 0.12 + push * 2.0 + maxf(0.0, sin(Time.get_ticks_msec() * 0.013)) * 0.06
	if push < 0.05 and energy >= current.cost and randf() < delta * 1.2:
		_glow.light_energy = 0.7


func refill() -> void:
	_set_energy(maximum)


func save_state() -> Dictionary:
	return {"energy": energy, "maximum": maximum, "current": current.resource_path if current else "",
			"owned": owned.map(func(a: Ability) -> String: return a.resource_path)}


func load_state(state: Dictionary) -> void:
	maximum = state.maximum
	for entry: String in state.owned:
		learn(load(entry))
	if not (state.current as String).is_empty():
		select(load(state.current))
	_set_energy(state.energy)
