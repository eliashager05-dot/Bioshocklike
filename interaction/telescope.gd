class_name Telescope
extends Node3D
## Coin telescope on a balcony: swings the view to one sight, zooms in and comments on it.

@export var interactable: Interactable
@export var sight := Vector3.ZERO  ## World position it is aimed at.
@export var speaker := "FERNROHR"
@export var lines: PackedStringArray = []

var _line := 0


func _ready() -> void:
	interactable.interacted.connect(_on_used)


func _on_used(actor: Node3D) -> void:
	var player := actor as Player
	if player.controls_locked:
		return
	player.controls_locked = true
	interactable.enabled = false
	Sfx.play_ui("dial_click", -4.0)
	var view := player.view
	var way := sight - view.camera.global_position
	var from := Vector2(view.yaw, view.pitch)
	var goal := Vector2(atan2(-way.x, -way.z), atan2(way.y, Vector2(way.x, way.z).length()))
	var text := lines[_line % lines.size()]
	_line += 1
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_method(func(t: float) -> void:
		view.yaw = lerp_angle(from.x, goal.x, t)
		view.pitch = lerpf(from.y, goal.y, t)
		view.zoom = smoothstep(0.35, 1.0, t), 0.0, 1.0, 1.8)
	tween.tween_callback(func() -> void: Events.subtitle_requested.emit(speaker, text, 5.0))
	tween.tween_interval(5.0)
	tween.tween_property(view, "zoom", 0.0, 0.9)
	await tween.finished
	player.controls_locked = false
	interactable.enabled = true
