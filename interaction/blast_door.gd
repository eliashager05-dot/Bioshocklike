class_name BlastDoor
extends Node3D
## Two-part powered blast door with its control panel.

signal opened

@export var left: AnimatableBody3D
@export var right: AnimatableBody3D
@export var panel: Interactable
@export var circuit: PowerCircuit
@export var pressure: PowerCircuit  ## Optional second condition: hydraulic pressure from the pump house.
@export var warning_light: Light3D
@export var travel := 1.55
@export var duration := 6.0

var is_open := false
var _moving := false


func _ready() -> void:
	panel.interacted.connect(_on_panel_used)
	warning_light.visible = false
	set_physics_process(false)


func _physics_process(_delta: float) -> void:
	warning_light.light_energy = 3.0 + 3.0 * sin(Time.get_ticks_msec() * 0.009)
	var player := get_tree().get_first_node_in_group("player") as Player
	if player and player.global_position.distance_to(global_position) < 12.0:
		player.view.add_trauma(0.012)


func _on_panel_used(_actor: Node3D) -> void:
	if not circuit.energized:
		Sfx.play_at("locked", global_position + Vector3.UP, -6.0)
		Events.notice_requested.emit("Die Anzeige bleibt dunkel. Kein Strom.")
		return
	if pressure and not pressure.energized:
		Sfx.play_at("locked", global_position + Vector3.UP, -6.0)
		Events.notice_requested.emit("Strom ist da, aber kein Druck. Die Leitung führt zum Pumpenhaus.")
		return
	if is_open or _moving:
		return
	_moving = true
	panel.enabled = false
	panel.prompt = "Schleuse entriegelt"
	warning_light.visible = true
	set_physics_process(true)
	Sfx.play_at("alarm", global_position + Vector3.UP * 3.0, -4.0, 0.0)
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_interval(1.8)
	tween.tween_callback(func() -> void:
		Sfx.play_at("blast_door", global_position + Vector3.UP, 4.0, 0.0))
	tween.tween_property(left, "position:x", left.position.x - travel, duration) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_property(right, "position:x", right.position.x + travel, duration) \
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func() -> void:
		is_open = true
		_moving = false
		warning_light.visible = false
		set_physics_process(false)
		opened.emit())


func save_state() -> Variant:
	return is_open or _moving


func load_state(state: Variant) -> void:
	is_open = state
	if is_open:
		left.position.x -= travel
		right.position.x += travel
		panel.enabled = false
		panel.prompt = "Schleuse entriegelt"
