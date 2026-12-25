class_name BellPuzzle
extends Node3D
## Bells that want to be rung in one particular order. A wrong bell starts over.

signal solved_now

@export var bells: Array[Interactable] = []
@export var swings: Array[Node3D] = []
@export var order: Array[int] = [1, 3, 0, 4, 2]
@export var reward: Array[Node3D] = []  ## Hidden until the melody is complete.

var solved := false

var _next := 0


func _ready() -> void:
	for i in bells.size():
		bells[i].interacted.connect(_on_rung.bind(i))
	_offer(solved)


func _offer(open: bool) -> void:
	for thing in reward:
		if not is_instance_valid(thing):
			continue
		thing.visible = open
		for body: StaticBody3D in thing.find_children("*", "StaticBody3D", true, false):
			body.collision_layer = 8 if open else 0


func _on_rung(_actor: Node3D, index: int) -> void:
	Sfx.play_at("bell%d" % (index + 1), swings[index].global_position, 0.0, 0.0)
	var tween := create_tween()
	for angle: float in [0.35, -0.28, 0.18, -0.1, 0.0]:
		tween.tween_property(swings[index], "rotation:x", angle, 0.28).set_trans(Tween.TRANS_SINE)
	if solved:
		return
	_next = _next + 1 if index == order[_next] else (1 if index == order[0] else 0)
	if _next < order.size():
		return
	solved = true
	await get_tree().create_timer(1.2, false).timeout
	Sfx.play_at("chime", global_position, 2.0)
	Events.notice_requested.emit("Fünf Töne. Das Wiegenlied deiner Mutter. Etwas ist aufgesprungen.")
	_offer(true)
	solved_now.emit()
	SaveGame.request()


func save_state() -> Variant:
	return solved


func load_state(state: Variant) -> void:
	solved = state
