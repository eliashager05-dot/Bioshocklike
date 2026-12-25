extends Node
## Pictures of the Vaelmonts: Corvin, the twins, Ysolde, and what the player takes from them.
## Run: godot --path . res://tests/capture_family.tscn -- [corvin] [twins] [ysolde] [faithful]   (none = all)

var main: Node
var player: Player


func _ready() -> void:
	get_tree().set_meta("automation", true)
	DirAccess.make_dir_recursive_absolute("user://capture")
	AudioServer.set_bus_mute(0, true)
	var wanted := OS.get_cmdline_user_args()
	for part: String in ["corvin", "twins", "faithful", "ysolde"]:
		if wanted.is_empty() or part in wanted:
			await _enter("crown" if part == "ysolde" else "city")
			await call("_" + part)
	get_tree().quit()


func _enter(level: String) -> void:
	if main:
		main.queue_free()
		await get_tree().process_frame
	get_tree().set_meta("start_level", "res://world/%s.scn" % level)
	main = (load("res://world/main.tscn") as PackedScene).instantiate()
	add_child(main)
	await _wait(1.5)
	player = main.get("player")
	player.health.maximum = 90000.0
	player.health.current = 90000.0
	if main.get("level") is City:
		var city := main.get("level") as City
		city.stage = City.Stage.REVEALED
		city.night.fall()
		player.abilities.learn(load("res://data/abilities/telekinesis.tres"))


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _stand(at: Vector3, look: Vector3) -> void:
	player.teleport(Transform3D(Basis.IDENTITY, at))
	player.view.camera.global_position = at + Vector3.UP * 1.66
	_look(look)


func _look(point: Vector3) -> void:
	var way := point - player.view.camera.global_position
	player.view.yaw = atan2(-way.x, -way.z)
	player.view.pitch = atan2(way.y, Vector2(way.x, way.z).length())


func _shot(title: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("user://capture/family_%s.jpg" % title, 0.94)
	print("saved ", title)


func _corvin() -> void:
	var night := (main.get("level") as City).night
	night.call("_on_corvin_zone")
	var corvin := night.corvin
	_stand(Vector3(107, 12.1, -262.6), corvin.global_position + Vector3.UP * 1.6)
	await _wait(2.0)
	_stand(corvin.global_position + Vector3(1.6, 0, -4.2), corvin.global_position + Vector3.UP * 1.5)
	await _wait(0.25)
	await _shot("corvin_0")
	corvin.change_state(&"swarm")
	await _wait(1.5)
	_look(corvin.plates[0].global_position)
	await _wait(0.1)
	await _shot("corvin_1")
	player.abilities.cast()
	await _wait(0.5)
	await _shot("corvin_2")
	print("plates ", corvin.plates.size(), " health ", corvin.health.current)
	for i in 6:
		if not corvin.is_dead():
			corvin.plates.back().come_off()
			await _wait(0.4)
	await _wait(3.5)
	_stand(Vector3(101.5, 12.1, -255.6), night.corvin_left.global_position + Vector3.UP * 1.3)
	await _wait(0.5)
	await _shot("corvin_3")
	await _wait(5.0)
	player.abilities.cast()
	await _wait(0.6)
	await _shot("corvin_4")


func _twins() -> void:
	var city := main.get("level") as City
	city.stage = City.Stage.ALLEY
	_stand(Vector3(140.0, 0.1, 0), Vector3(150, 1.4, 1))
	city.night.call("_on_crown_zone")
	var twins := city.night.twins
	await _wait(1.2)
	await _shot("twins_0")
	_stand(Vector3(145.0, 0.1, 2.0), twins.lyra.chest())
	for i in 2400:
		_look(twins.lyra.chest())
		if twins.phase == Twins.Phase.SONG:
			break
		await get_tree().physics_frame
	await _wait(0.18)
	await _shot("twins_1")
	await _wait(0.9)
	await _shot("twins_2")
	_stand(Vector3(142.0, 0.1, 5.0), twins.lucan.chest())
	twins.call("_on_struck", twins.lucan, twins.lyra)
	await _wait(0.4)
	_look(twins.lucan.chest())
	await _wait(0.1)
	await _shot("twins_3")
	Damage.new(900.0, Damage.Type.PHYSICAL, null).apply_to(twins.lucan)
	await _wait(1.5)
	_look(twins.lyra.chest())
	await _wait(0.2)
	await _shot("twins_4")
	await _wait(3.5)
	print("abilities ", player.abilities.owned.map(func(a: Ability) -> String: return a.title), " risen ", player.progress.risen)


func _faithful() -> void:
	var night := (main.get("level") as City).night
	player.progress.rise(4)
	for i: int in [0, 3, 5]:
		var who := night.faithful[i]
		_stand(who.global_position - who.global_basis.z * 2.6 + Vector3.UP * 0.05, who.global_position + Vector3.UP * 0.9)
		await _wait(1.0)
		await _shot("faithful_%d" % i)


func _ysolde() -> void:
	var crown := main.get("level") as Crown
	crown.call("_on_hall")
	crown.boss.process_mode = Node.PROCESS_MODE_DISABLED
	_stand(Vector3(3.0, 0.05, -67.5), crown.ysolde.global_position + Vector3.UP * 2.6)
	await _wait(1.5)
	await _shot("ysolde_0")
	_stand(Vector3(1.2, 0.05, -72.0), crown.ysolde.mouth())
	await _wait(0.4)
	await _shot("ysolde_1")
	_stand(Vector3(8.0, 0.05, -60.0), crown.ysolde.anchors[0].global_position)
	await _wait(0.4)
	await _shot("ysolde_2")
	player.abilities.learn(load("res://data/abilities/telekinesis.tres"))
	for i in 600:
		if crown.ysolde.anchors[0].loose:
			break
		await get_tree().physics_frame
	player.abilities.cast()
	await _wait(0.5)
	await _shot("ysolde_3")
	_stand(Vector3(-2.5, 0.05, -66.0), crown.ysolde.global_position + Vector3.UP * 3.0)
	for anchor in crown.ysolde.anchors:
		if is_instance_valid(anchor):
			anchor.come_off()
	await _wait(1.55)
	await _shot("ysolde_4")
	await _wait(1.6)
	await _shot("ysolde_5")
	_stand(Vector3(-2.5, 0.05, -50.0), Vector3(0, 1.2, -41))
	for i in 1500:
		if crown.guard.energized:
			break
		await get_tree().physics_frame
	await _wait(3.0)
	player.abilities.cast()
	await _wait(0.25)
	await _shot("ysolde_6")
	await _wait(6.0)
	print("stage ", crown.stage, " cassian ", crown.cassian.visible)
	_stand(Vector3(2.2, 0.05, -53.4), crown.cassian.global_position + Vector3.UP * 1.45)
	await _wait(1.0)
	await _shot("ysolde_7")
