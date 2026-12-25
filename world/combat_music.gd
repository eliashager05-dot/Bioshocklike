class_name CombatMusic
extends AudioStreamPlayer
## Fades in while anybody hunts the player. Drop one into a level; `heat` (0..1) lets the level duck its own music.

@export var loudness := -9.0

var heat := 0.0


func _ready() -> void:
	stream = load("res://assets/audio/combat.res")
	bus = &"Music"


func _physics_process(delta: float) -> void:
	var hunted := get_tree().get_nodes_in_group("enemies").any(func(e: Enemy) -> bool: return e.is_hunting() and not e.dormant) or get_tree().has_group("duel")
	heat = move_toward(heat, 1.0 if hunted else 0.0, delta * (1.2 if hunted else 0.25))
	if heat > 0.0 and not playing:
		play()
	elif heat <= 0.0 and playing:
		stop()
	volume_db = linear_to_db(maxf(heat, 0.001)) + loudness
