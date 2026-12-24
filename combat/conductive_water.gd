class_name ConductiveWater
extends Area3D
## Standing water. A shock anywhere in it reaches every body that touches it, the player included.

@export var reactive: Reactive
@export var stun_bonus := 1.5

var _live_until := 0


func _ready() -> void:
	add_to_group("water")
	reactive.triggered.connect(_on_shocked)


func _on_shocked(damage: Damage) -> void:
	var now := Time.get_ticks_msec()
	if now < _live_until:
		return
	_live_until = now + 400
	Sfx.play_at("arc", damage.position, 0.0)
	for body in get_overlapping_bodies():
		if Health.of(body) == null:
			continue
		var hit := Damage.new(damage.amount, Damage.Type.SHOCK, damage.source)
		hit.position = body.global_position + Vector3.UP
		hit.stun = damage.stun + stun_bonus
		hit.apply_to(body)
		Fx.arc(damage.position + Vector3.UP * 0.05, body.global_position + Vector3.UP * 0.4)
	for i in 5:
		var a := damage.position + Vector3(randf_range(-1.6, 1.6), 0.04, randf_range(-1.6, 1.6))
		Fx.arc(damage.position + Vector3.UP * 0.04, a, 0.35)
