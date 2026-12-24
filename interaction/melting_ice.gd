class_name MeltingIce
extends StaticBody3D
## A frozen passage. Fire opens it for good.

@export var reactive: Reactive
@export var visual: Node3D
@export var interactable: Interactable
@export var region: NavigationRegion3D  ## Navigation behind the ice, off until it is gone. Optional.
@export var link: NavigationLink3D

var _melting := false


func _ready() -> void:
	reactive.triggered.connect(_melt)
	_open_navigation(false)
	interactable.interacted.connect(func(_actor: Node3D) -> void:
		Events.notice_requested.emit("Massives Eis. Hier hilft nur Feuer."))


func _melt(_damage: Damage) -> void:
	if _melting:
		return
	_melting = true
	interactable.enabled = false
	_open_navigation(true)
	Sfx.play_at("steam", global_position + Vector3.UP, 4.0, 0.0)
	for i in 5:
		Fx.vapour(global_position + Vector3(randf_range(-1.2, 1.2), randf_range(0.3, 2.4), 0), Vector3.UP, 10)
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(visual, "scale", Vector3(1.0, 0.02, 0.8), 2.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.parallel().tween_callback(func() -> void: collision_layer = 0).set_delay(1.7)
	tween.tween_callback(queue_free)


func _open_navigation(open: bool) -> void:
	if region:
		region.enabled = open
	if link:
		link.enabled = open


func save_state() -> Variant:
	return null if _melting else true


func load_state(_state: Variant) -> void:
	pass
