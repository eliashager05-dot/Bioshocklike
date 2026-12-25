class_name Corvin
extends Enemy
## Corvin Vaelmont, "das Eisen": a mountain of scrap around a small man. While he throws his swarm he cannot hold the
## plates; torn off one by one, they leave nothing but him. The heart fails him twice.

signal unmasked(at: Vector3)

const PLATES := 6
const HOLD := 100.0  ## Health behind every plate.
## Bone, centre in body space, yaw of the outer side, size.
const PLACES: Array[Array] = [
	["chest", Vector3(0, 1.36, -0.34), 180.0, Vector3(0.62, 0.52, 0.2)], ["chest", Vector3(0.44, 1.52, 0.0), 90.0, Vector3(0.5, 0.42, 0.2)],
	["chest", Vector3(-0.44, 1.52, 0.0), -90.0, Vector3(0.5, 0.42, 0.2)], ["chest", Vector3(0, 1.4, 0.52), 0.0, Vector3(0.66, 0.6, 0.2)],
	["hips", Vector3(0.18, 0.92, -0.32), 170.0, Vector3(0.42, 0.44, 0.18)], ["hips", Vector3(-0.18, 0.92, -0.32), 190.0, Vector3(0.42, 0.44, 0.18)],
]

@export var helpers: PowerCircuit

var plates: Array[Tearable] = []

var _breaking := false
var _held_until := 0.0
var _seen_failures := 0
var _swarm: Array[MeshInstance3D] = []


func _ready() -> void:
	super()
	_states[&"swarm"] = SwarmState.new()
	_states[&"swarm"].enemy = self
	health.guard = _take
	var left := ceili(health.current / HOLD)
	var skeleton := find_child("Skeleton3D", true, false) as Skeleton3D
	for i in left:
		var place := PLACES[i]
		var bone := skeleton.find_bone(place[0])
		var attachment := BoneAttachment3D.new()
		skeleton.add_child(attachment)
		attachment.bone_idx = bone
		var plate := Tearable.new()
		plate.size = place[3]
		plate.strength = 95.0
		Scrap.dress_plate(plate, plate.size, i)
		attachment.add_child(plate)
		plate.transform = skeleton.get_bone_global_rest(bone).affine_inverse() * Transform3D(Basis(Vector3.UP, deg_to_rad(place[2])), place[1])
		plate.torn.connect(_on_torn)
		plates.append(plate)
	for i in 14:  # What circles around him, and what he throws.
		var bit := Scrap.show_mesh(self, Scrap.gear() if i % 3 else Scrap.box(Vector3(0.5, 0.05, 1.6)), "iron_obj" if i % 2 else "brass_obj")
		bit.scale = Vector3.ONE * (0.1 + 0.03 * (i % 4))
		_swarm.append(bit)
	if dormant:
		_set_dormant(true)  # Hides the new pieces too.
	_offer_plates()


func _process(_delta: float) -> void:
	if dormant or is_dead():
		return
	var throwing := state_name == &"swarm"
	for i in _swarm.size():
		var a := _clock * (1.1 + 0.13 * (i % 5)) * (2.4 if throwing else 1.0) + i * 2.4
		var r := 1.25 + 0.35 * sin(_clock * 0.7 + i) + (0.5 if throwing else 0.0)
		_swarm[i].position = Vector3(sin(a) * r, 1.0 + 0.16 * i * (0.8 if i % 2 else 1.0) + 0.2 * sin(_clock * 1.3 + i * 1.7), cos(a) * r)
		_swarm[i].rotation = Vector3(_clock * 2.0 + i, _clock * 1.4, i)


func _physics_process(delta: float) -> void:
	super(delta)
	_offer_plates()


## The iron only comes off while his power is busy elsewhere.
func _offer_plates() -> void:
	var open := not dormant and _clock >= _held_until and state_name in [&"swarm", &"stunned"]
	for plate in plates:
		plate.loose = open


func _take(damage: Damage) -> void:
	if _breaking:
		return
	damage.amount *= 0.15 if state_name != &"stunned" else 0.35


func _on_torn(plate: Tearable) -> void:
	plates.erase(plate)
	_held_until = _clock + 1.6
	if is_dead():
		return
	_lower(plates.size() * HOLD)


## Brings the health down to what the remaining plates protect.
func _lower(goal: float) -> void:
	if health.current > goal:
		_breaking = true
		var blow := Damage.new((health.current - goal) / 1.0, Damage.Type.PHYSICAL, null)
		blow.over_time = goal > 0.0
		health.take(blow)
		_breaking = false
	if is_dead():
		return
	if plates.size() in [4, 2] and _seen_failures < (1 if plates.size() == 4 else 2):
		_fail()


func _fail() -> void:
	_seen_failures += 1
	Events.subtitle_requested.emit(data.speaker, ["Nein. Nicht jetzt. Das Herz setzt aus. Haltet es am Schlagen!", "Ich spüre meine Hände nicht. Ich habe sie nie gespürt!"][_seen_failures - 1], 4.5)
	stun_electric = false
	stun_left = 4.0
	change_state(&"stunned")
	if _seen_failures == 1 and helpers:
		helpers.energize()


func _on_damaged(damage: Damage) -> void:
	super(damage)
	# Weapons may wear him down past a plate; then that one falls by itself.
	while not _breaking and not is_dead() and plates.size() > ceili(health.current / HOLD):
		plates.back().come_off()


func _on_died(damage: Damage) -> void:
	for plate: Tearable in plates.duplicate():
		plate.come_off()
	for bit in _swarm:
		bit.visible = false
	super(damage)
	Sfx.play_at("explosion", global_position + Vector3.UP, 0.0)
	Fx.shock_ring(global_position + Vector3.UP * 0.1, 6.0, 0.5, Color(1.0, 0.75, 0.4))
	unmasked.emit(global_position)
