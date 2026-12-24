class_name RetrievalMachine
extends Node3D
## The archive's calling machine: three number drums and a lever. The right shelf mark brings down one vessel.

signal delivered
signal touched

@export var drums: Array[Node3D] = []
@export var knobs: Array[Interactable] = []
@export var lever: Interactable
@export var lever_arm: Node3D
@export var carriage: Node3D  ## Travels along the shelves and comes down with the vessel.
@export var vessel: Node3D
@export var vessel_use: Interactable
@export var code: Array[int] = [7, 3, 1]

var digits: Array[int] = [0, 0, 0]
var solved := false
var _busy := false


func _ready() -> void:
	for i in knobs.size():
		knobs[i].interacted.connect(_on_turned.bind(i))
		drums[i].rotation.x = _angle(digits[i])
	lever.interacted.connect(_on_called)
	vessel_use.interacted.connect(func(_actor: Node3D) -> void: touched.emit())
	vessel.visible = solved
	vessel_use.enabled = solved
	if solved:
		carriage.position = Vector3.ZERO
		_lock()


func _angle(digit: int) -> float:
	return TAU * digit / 10.0


func _on_turned(_actor: Node3D, index: int) -> void:
	if _busy:
		return
	digits[index] = (digits[index] + 1) % 10
	Sfx.play_at("dial_click", drums[index].global_position, -4.0)
	var goal := _angle(digits[index])
	var from := goal - TAU / 10.0
	create_tween().tween_method(func(a: float) -> void: drums[index].rotation.x = a, from, goal, 0.16)


func _on_called(_actor: Node3D) -> void:
	if _busy or solved:
		return
	_busy = true
	Sfx.play_at("lever", lever_arm.global_position, -2.0)
	var pull := create_tween()
	pull.tween_property(lever_arm, "rotation:x", deg_to_rad(70.0), 0.35)
	pull.tween_property(lever_arm, "rotation:x", 0.0, 0.8)
	await get_tree().create_timer(0.9, false).timeout
	if digits != code:
		Sfx.play_at("locked", global_position, 0.0)
		Events.notice_requested.emit("Fach %d-%d-%d: leer. Oder für Sie gesperrt." % digits)
		_busy = false
		return
	solved = true
	_lock()
	vessel.visible = true
	Sfx.play_at("crane", global_position + Vector3.UP * 4.0, 2.0, 0.0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(carriage, "position", Vector3(0, carriage.position.y, 0), 5.0)
	tween.tween_property(carriage, "position", Vector3.ZERO, 3.6)
	await tween.finished
	Sfx.play_at("chime", global_position, -4.0)
	vessel_use.enabled = true
	delivered.emit()


func _lock() -> void:
	for use: Interactable in knobs + [lever]:
		use.enabled = false
		use.prompt = ""


func save_state() -> Variant:
	return {"digits": digits, "solved": solved}


func load_state(state: Variant) -> void:
	digits.assign(state.digits)
	solved = state.solved
