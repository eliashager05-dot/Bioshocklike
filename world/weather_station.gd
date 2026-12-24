class_name WeatherStation
extends Node3D
## Level script of the Kaltenhorn weather station: ambience, power-up sequence, silo reveal.

@export var circuit: PowerCircuit
@export var blast_door: BlastDoor
@export var spawn: Marker3D
@export var silo_lights: Array[Light3D] = []
@export var reveal_zone: RoomZone
@export var snowfall: GPUParticles3D
@export var wind: AudioStreamPlayer
@export var interior_drone: AudioStreamPlayer
@export var music: AudioStreamPlayer
@export var probes: Array[ReflectionProbe] = []

var _zones_inside := 0
var _revealed := false
var _lamp_hinted := false
var _ambience_tween: Tween


func _ready() -> void:
	for child in find_children("*", "RoomZone"):
		var zone := child as RoomZone
		zone.player_entered.connect(_on_zone.bind(1))
		zone.player_left.connect(_on_zone.bind(-1))
	reveal_zone.player_entered.connect(_reveal)
	circuit.energized_changed.connect(_on_power)
	for light in silo_lights:
		light.visible = false
	wind.play()
	interior_drone.play()


func _physics_process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera:
		snowfall.global_position = camera.global_position + Vector3(0.0, 7.0, 0.0)


func _on_zone(change: int) -> void:
	_zones_inside += change
	var inside := _zones_inside > 0
	if inside and not _lamp_hinted:
		_lamp_hinted = true
		Events.notice_requested.emit("[F] Handlampe")
	if _ambience_tween:
		_ambience_tween.kill()
	_ambience_tween = create_tween().set_parallel()
	_ambience_tween.tween_property(wind, "volume_db", -24.0 if inside else -7.0, 1.2)
	_ambience_tween.tween_property(wind, "pitch_scale", 0.72 if inside else 1.0, 1.2)
	_ambience_tween.tween_property(interior_drone, "volume_db", -14.0 if inside else -50.0, 2.0)


func _on_power(_on: bool) -> void:
	Sfx.play_ui("power_up", -4.0)
	# Recapture reflections once the lamps are burning.
	await get_tree().create_timer(4.0, false).timeout
	for probe in probes:
		probe.position.y += 0.001


func _reveal() -> void:
	if _revealed:
		return
	_revealed = true
	music.play()
	var tween := create_tween()
	tween.tween_interval(0.8)
	for light in silo_lights:
		tween.tween_callback(func() -> void:
			light.visible = true
			Sfx.play_at("breaker", light.global_position, 6.0, 0.03))
		tween.tween_interval(0.75)
	tween.tween_interval(3.0)
	tween.tween_callback(func() -> void:
		Events.title_requested.emit("VESPERINE", "Ende von Meilenstein 1. Der Aufstieg folgt."))
