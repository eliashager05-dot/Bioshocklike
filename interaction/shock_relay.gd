class_name ShockRelay
extends Node3D
## A burnt-out relay that only a jolt of electricity can close. Energizes `output`.

@export var reactive: Reactive
@export var interactable: Interactable
@export var supply: PowerCircuit
@export var output: PowerCircuit
@export var lamp: Light3D


func _ready() -> void:
	reactive.triggered.connect(_on_shocked)
	if output.energized:
		_show_closed()
	interactable.interacted.connect(func(_actor: Node3D) -> void:
		Sfx.play_at("locked", global_position, -8.0)
		Events.notice_requested.emit("Die Spule ist durchgebrannt. Sie bräuchte einen kräftigen Stromstoß."))


func _on_shocked(_damage: Damage) -> void:
	if output.energized:
		return
	if not supply.energized:
		Events.notice_requested.emit("Das Relais zuckt, aber im Netz ist kein Strom.")
		return
	_show_closed()
	Sfx.play_at("lever", global_position, 2.0)
	output.energize()


func _show_closed() -> void:
	interactable.enabled = false
	interactable.prompt = "Relais: GESCHLOSSEN"
	lamp.light_color = Color(0.3, 1.0, 0.4)


func _process(_delta: float) -> void:
	if not output.energized:
		lamp.light_energy = 0.9 if fmod(Time.get_ticks_msec() * 0.001, 1.4) < 0.12 else 0.05
	else:
		lamp.light_energy = 1.0
