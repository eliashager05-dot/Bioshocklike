class_name HingedDoor
extends Node3D
## Swinging door. Opens away from whoever uses it. Origin is the hinge; the leaf extends along +X.

@export var leaf: AnimatableBody3D
@export var interactable: Interactable
@export var open_angle := 100.0
@export var duration := 1.1
@export var locked := false
@export var locked_text := "Verschlossen."
@export var bolt_side := 0  ## If locked: +1/-1 = side (local Z) from which the bolt can be opened.

var is_open := false
var _target := 0.0
var _tween: Tween


func _ready() -> void:
	interactable.interacted.connect(_on_interacted)
	_refresh_prompt()


## Enemies do not care about bolts.
func force_open(actor: Node3D) -> void:
	if is_open:
		return
	if locked:
		locked = false
		Sfx.play_at("door_burst", global_position + Vector3.UP, 4.0)
		Events.noise_made.emit(global_position, 20.0, self)
		_swing(actor, 0.28)
	else:
		_swing(actor, duration * 0.7)


func _on_interacted(actor: Node3D) -> void:
	if locked:
		if bolt_side != 0 and int(signf(to_local(actor.global_position).z)) == bolt_side:
			locked = false
			Sfx.play_at("lever", global_position + Vector3.UP, -6.0)
		else:
			Sfx.play_at("locked", global_position + Vector3.UP, -4.0)
			Events.notice_requested.emit(locked_text)
			return
	_swing(actor, duration)


func _swing(actor: Node3D, seconds: float) -> void:
	var side := signf(to_local(actor.global_position).z)
	is_open = not is_open
	_target = deg_to_rad(open_angle) * (side if side != 0.0 else 1.0) if is_open else 0.0
	Sfx.play_at("door", global_position + Vector3.UP, -4.0)
	if _tween:
		_tween.kill()
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(leaf, "rotation:y", _target, seconds)
	_refresh_prompt()


func _refresh_prompt() -> void:
	interactable.prompt = "Tür schließen" if is_open else "Tür öffnen"


func save_state() -> Variant:
	return {"open": is_open, "locked": locked, "angle": _target}


func load_state(state: Variant) -> void:
	is_open = state.open
	locked = state.locked
	_target = state.angle
	leaf.rotation.y = _target
