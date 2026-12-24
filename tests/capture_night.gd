extends Node
## The city after the revelation and the Crown. Saves pictures to user://capture.
## Run: godot --path . res://tests/capture_night.tscn -- [name prefix ...]   (no prefix = everything)

const CITY := [
	["n01_hall", Vector3(107, 12.1, -306), Vector3(106, 14.5, -280)],
	["n02_plum", Vector3(114.6, 12.1, -287.4), Vector3(116.8, 13.2, -289.2)],
	["n03_station", Vector3(106.6, 2.1, -124.6), Vector3(105.5, 3.4, -133)],
	["n04_garden", Vector3(100, 2.1, -66), Vector3(110, 7, -100)],
	["n05_bridge", Vector3(107, 2.4, -52), Vector3(107, 6, 0)],
	["n06_street", Vector3(110, 0.1, -1), Vector3(150, 4, 0)],
	["n07_scale", Vector3(133.4, 0.1, -3.4), Vector3(136.2, 1.3, -7.4)],
	["n08_gate", Vector3(144, 0.1, 2.0), Vector3(156, 3.4, -0.5)],
	["n09_street_back", Vector3(140, 0.1, -1), Vector3(80, 5, 0)],
]
const CROWN := [
	["k01_foyer", Vector3(0, 0.1, 6.4), Vector3(0, 2.6, -6)],
	["k02_scale", Vector3(-2.0, 0.1, -1.0), Vector3(-5.6, 1.3, -4.0)],
	["k03_desk", Vector3(2.6, 0.1, 2.4), Vector3(5.8, 1.0, -1.5)],
	["k04_works", Vector3(-1.5, 0.1, -7.6), Vector3(1.0, 3.6, -22)],
	["k05_ice", Vector3(-7.6, 0.1, -12.0), Vector3(-12.2, 1.5, -14.2)],
	["k06_coil", Vector3(8.4, 0.1, -12.4), Vector3(12.4, 1.8, -14.2)],
	["k07_weights", Vector3(3.6, 0.1, -23.0), Vector3(9.4, 3.0, -29)],
	["k08_pan", Vector3(-4.2, 0.1, -25.2), Vector3(-7.6, 1.8, -29)],
	["k09_bells", Vector3(8.8, 0.1, -10.6), Vector3(10.0, 2.0, -6.6)],
	["k10_gate", Vector3(2.0, 0.1, -25.0), Vector3(0, 3.2, -32.4)],
	["k11_heart", Vector3(1.5, 0.1, -42.0), Vector3(0, 6.4, -61)],
	["k12_valve", Vector3(1.6, 0.1, -54.6), Vector3(0.2, 1.8, -58)],
	["k13_round", Vector3(-17.0, 0.1, -66), Vector3(4, 5.5, -58)],
	["k14_dome", Vector3(9.0, 0.1, -50), Vector3(-2, 16, -64)],
	["k15_statue", Vector3(6.4, 0.1, -47.6), Vector3(9.65, 2.4, -44.3)],
	["k16_bench", Vector3(8.6, 0.1, -16.4), Vector3(11.6, 1.2, -17.4)],
	["k17_passage", Vector3(0.6, 0.1, -40.6), Vector3(-0.8, 2.0, -34)],
]

var main: Node
var player: Player


func _ready() -> void:
	get_tree().set_meta("automation", true)
	DirAccess.make_dir_recursive_absolute("user://capture")
	AudioServer.set_bus_mute(0, true)
	if OS.has_environment("QUALITY"):  # Compare the picture settings.
		Settings.quality = int(OS.get_environment("QUALITY"))
		Settings.apply()
	if _wanted("n"):
		await _open("res://world/city.scn")
		var city := main.get("level") as City
		city.stage = City.Stage.REVEALED
		city.night.fall()
		city.night.gate.energize()
		await _seconds(0.5)
		_calm()
		for shot: Array in CITY:
			await _shot(shot)
	if _wanted("k"):
		await _open("res://world/crown.scn")
		var crown := main.get("level") as Crown
		player.progress.returned = PackedStringArray(["plum", "quint", "weeper"])
		for circuit: PowerCircuit in [crown.supply, crown.spark, crown.trial, crown.ambush]:
			circuit.energize()
		await _seconds(1.0)
		_calm()
		for shot: Array in CROWN:
			await _shot(shot)
		await _windows(crown)
	get_tree().quit()


func _wanted(kind: String) -> bool:
	var only := Array(OS.get_cmdline_user_args())
	return only.is_empty() or only.any(func(p: String) -> bool: return p.begins_with(kind))


func _open(level: String) -> void:
	if main:
		main.free()
	get_tree().set_meta("start_level", level)
	main = (load("res://world/main.tscn") as PackedScene).instantiate()
	add_child(main)
	await _seconds(1.5)
	player = main.get("player")


## Everybody stands still for the picture.
func _calm() -> void:
	for enemy: Enemy in get_tree().get_nodes_in_group("enemies"):
		if not enemy.dormant:
			enemy.set_physics_process(false)
			enemy.senses.set_physics_process(false)


func _seconds(time: float) -> void:
	await get_tree().create_timer(time).timeout


func _shot(shot: Array) -> void:
	var only := Array(OS.get_cmdline_user_args())
	if not only.is_empty() and not only.any(func(p: String) -> bool: return (shot[0] as String).begins_with(p)):
		return
	player.teleport(Transform3D(Basis.IDENTITY, shot[1]))
	await _seconds(0.3)
	var way: Vector3 = shot[2] - player.view.camera.global_position
	player.view.yaw = atan2(-way.x, -way.z)
	player.view.pitch = atan2(way.y, Vector2(way.x, way.z).length())
	await _seconds(1.0)
	var started := Time.get_ticks_usec()
	for i in 20:
		await RenderingServer.frame_post_draw
	print("%s  %.1f ms/frame" % [shot[0], (Time.get_ticks_usec() - started) / 20000.0])
	_save(shot[0])


func _save(title: String) -> void:
	get_viewport().get_texture().get_image().save_png("user://capture/%s.png" % title)


func _windows(crown: Crown) -> void:
	if not _wanted("k2"):
		return
	player.teleport(Transform3D(Basis.IDENTITY, Vector3(0, 0.05, -44)))
	player.view.yaw = 0.0
	player.view.pitch = 0.06
	crown.boss.global_position = Vector3(1.6, 0.05, -51)
	crown.boss.rotation.y = PI
	Events.boss_appeared.emit(crown.boss)
	Events.subtitle_requested.emit("DIE ERSTE TRÄGERIN", "Ich halte alles. Seit damals.", 9.0)
	await _seconds(0.8)
	_save("k20_boss")
	crown.valve.interacted.emit(player)
	await get_tree().create_timer(0.4, true).timeout
	_save("k21_choice")
	get_tree().paused = false
	crown.boss.queue_free()
	await _seconds(0.2)
	player.progress.gain(14)
	Events.workshop_opened.emit()
	await get_tree().create_timer(0.4, true).timeout
	_save("k22_workshop")
