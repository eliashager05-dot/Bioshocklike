extends "res://tests/capture_combat.gd"
## Milestone 3 moments: weapons, fire, telekinesis, the ranged enemy, silo arena, control room, menus.
## Run: godot --path . res://tests/capture_arsenal.tscn


func _ready() -> void:
	get_tree().set_meta("automation", true)
	var main := (load("res://world/main.tscn") as PackedScene).instantiate()
	add_child(main)
	get_tree().current_scene = self
	AudioServer.set_bus_mute(0, true)
	player = main.get("player")
	level = main.get("level")
	level.circuit.energize()
	for light in level.silo_lights:
		light.visible = true
	for e: Enemy in get_tree().get_nodes_in_group("enemies"):
		e.senses.process_mode = Node.PROCESS_MODE_DISABLED
	var weigher := level.get_node("WeigherA") as Enemy
	weigher.call("_set_dormant", false)
	weigher.global_position = _ring(95.0, 9.2)
	await get_tree().create_timer(5.0).timeout
	await _stand(Vector3(0, 0.05, -7.6), Vector3(1.4, 0.9, -7.0))
	await _shot("40_lock_shotgun")
	await _stand(_ring(8.0, 9.2), _ring(60.0, 9.0) + Vector3.UP * 0.8)
	await _shot("41_silo_arena")
	await _stand(_ring(70.0, 9.0), weigher.global_position + Vector3.UP * 1.4)
	weigher.face(player.global_position, 99.0)
	await get_tree().create_timer(0.3).timeout
	player.weapons.give(load("res://data/weapons/shotgun.tres"), 24)
	await get_tree().create_timer(1.0).timeout
	await _shot("42_weigher")
	weigher.target = player
	weigher.set_physics_process(false)
	weigher.animate("aim", 0.1, true)
	weigher.set_charge(0.8)
	await get_tree().create_timer(0.6).timeout
	await _shot("43_weigher_aim")
	await _press("fire")
	await _shot("44_shotgun")
	await get_tree().create_timer(0.8).timeout
	Input.action_press("reload")
	await get_tree().create_timer(0.8).timeout
	Input.action_release("reload")
	await _shot("45_shotgun_reload")
	await get_tree().create_timer(1.8).timeout
	weigher.set_physics_process(true)
	weigher.health.current = 80.0
	weigher.set_charge(0.0)
	weigher.change_state(&"patrol")
	player.weapons.give(load("res://data/weapons/flare_gun.tres"), 6)
	await get_tree().create_timer(1.0).timeout
	await _shot("46_flare_gun")
	player.abilities.learn(load("res://data/abilities/fire.tres"))
	await get_tree().create_timer(0.8).timeout
	await _press("cast")
	await get_tree().create_timer(0.12).timeout
	await _shot("47_fire")
	await get_tree().create_timer(0.7).timeout
	await _shot("48_burning")
	Damage.new(999.0, Damage.Type.PHYSICAL, player).apply_to(weigher)
	await _stand(_ring(225.0, 9.0), _ring(228.0, 5.5))
	await _shot("49_basket")
	player.abilities.learn(load("res://data/abilities/telekinesis.tres"))
	await get_tree().create_timer(0.8).timeout
	await _press("cast")
	await get_tree().create_timer(1.0).timeout
	await _shot("50_telekinesis")
	await _press("cast")
	await _stand(_ring(272.0, 8.7), Vector3(-11.6, 1.2, -20))
	await _shot("51_ice")
	(level.get_node("Ice") as Node).free()
	await _stand(Vector3(-13.9, 0.05, -20.0), Vector3(-18.5, 1.1, -19.0))
	await _shot("52_control_room")
	await _stand(_ring(256.5, 14.3), Vector3(0, 2.6, -20))
	await _shot("52b_observation")
	await _stand(Vector3(-17.6, 0.05, -19.0), Vector3(-16.2, 0.9, -16.4))
	await _shot("53_hand_vessel")
	await _stand(_ring(48.0, 9.0), Vector3(5.5, 1.2, -20))
	await _shot("54_bridge_up")
	level.launch.energize()
	await get_tree().create_timer(8.0).timeout
	await _stand(_ring(90.0, 9.6), Vector3(2.8, 1.1, -20))
	await _shot("55_bridge_down")
	Explosion.create(level.get_node("Bridge"), Vector3(4.6, 0.6, -20), 3.0, 0.0, null)
	await get_tree().create_timer(0.1).timeout
	await _shot("56_explosion")
	await get_tree().create_timer(2.5).timeout
	var press := InputEventAction.new()
	press.action = "inventory"
	press.pressed = true
	Input.parse_input_event(press)
	await get_tree().create_timer(0.4).timeout
	await _shot("57_satchel")
	Input.parse_input_event(press.duplicate())
	await get_tree().create_timer(0.3).timeout
	for child in main.get_children():
		if child is Hud:
			(child as Hud).show_start_menu()
	await get_tree().create_timer(0.3).timeout
	await _shot("58_start")
	get_tree().quit()


func _ring(degrees: float, radius: float) -> Vector3:
	var a := deg_to_rad(degrees)
	return Vector3(sin(a) * radius, 0.05, -20 + cos(a) * radius)


func _press(action: String) -> void:
	Input.action_press(action)
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release(action)
