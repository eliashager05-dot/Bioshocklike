class_name CableCar
extends Node3D
## Gondola between two stations. The passenger sits, so looking around stays free during the ride.

signal departed
signal arrived(far_end: bool)

@export var seat: Marker3D
@export var boardings: Array[Interactable] = []  ## One call post at each station.
@export var stops: Array[Vector3] = []  ## Near and far position of the gondola.
@export var exits: Array[Marker3D] = []  ## Where the passenger gets out at each stop.
@export var sag := 5.0
@export var seconds := 24.0
@export var hum: AudioStreamPlayer3D
@export var enabled := false

var far := false
var riding := false

var _time := 0.0
var _rider: Player


func _ready() -> void:
	position = stops[1 if far else 0]
	for i in 2:
		boardings.append(_doorway(i))
	for post in boardings:
		post.interacted.connect(_on_boarded)
	allow(enabled)


## The gondola itself can be used too, not only the post beside it.
func _doorway(stop: int) -> Interactable:
	var body := StaticBody3D.new()
	body.collision_layer = 8
	body.collision_mask = 0
	body.top_level = true
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(3.7, 2.5, 0.1)
	shape.shape = box
	body.add_child(shape)
	var use := Interactable.new()
	body.add_child(use)
	add_child(body)
	var out := signf(stops[stop].z - exits[stop].global_position.z)
	body.global_position = exits[stop].global_position + Vector3(0, 1.25, out * 2.35)
	return use


func allow(open: bool) -> void:
	enabled = open
	for i in boardings.size():
		var here := i % 2 == (1 if far else 0)  # Posts first, then the doorways.
		boardings[i].enabled = open and here
		boardings[i].prompt = "" if not here else ("Einsteigen" if open else "Kabine gesperrt: Gewicht nicht ausgeglichen")


func _on_boarded(actor: Node3D) -> void:
	if riding:
		return
	_rider = actor as Player
	riding = true
	_time = 0.0
	for post in boardings:
		post.enabled = false
		post.prompt = ""
	_rider.sit(seat)
	Sfx.play_at("door", global_position, -4.0)
	departed.emit()


func _physics_process(delta: float) -> void:
	if not riding:
		return
	_time += delta
	var t := smoothstep(0.0, 1.0, clampf((_time - 1.6) / seconds, 0.0, 1.0))
	var way := 1.0 - t if far else t
	position = stops[0].lerp(stops[1], way) + Vector3.DOWN * sag * 4.0 * way * (1.0 - way)
	rotation.z = deg_to_rad(1.3) * sin(_time * 1.1) * sin(PI * t)
	if t > 0.0 and not hum.playing:
		hum.play()
	if _time > seconds + 2.6:
		_arrive()


func _arrive() -> void:
	riding = false
	far = not far
	rotation.z = 0.0
	hum.stop()
	Sfx.play_at("clamp", global_position, -8.0)
	_rider.stand(exits[1 if far else 0].global_position)
	allow(true)
	arrived.emit(far)


func save_state() -> Variant:
	return {"far": far, "enabled": enabled}


func load_state(state: Variant) -> void:
	far = state.far
	enabled = state.enabled
