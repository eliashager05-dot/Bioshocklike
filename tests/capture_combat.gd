extends Node
## Renders staged combat moments with the real player, weapon and enemies into user://capture.
## Run: godot --path . res://tests/capture_combat.tscn

var player: Player
var level: WeatherStation


func _ready() -> void:
	get_tree().set_meta("automation", true)
	var main := (load("res://world/main.tscn") as PackedScene).instantiate()
	add_child(main)
	get_tree().current_scene = self
	AudioServer.set_bus_mute(0, true)
	player = main.get("player")
	level = main.get("level")
	level.circuit.energize()
	var enemy := level.get_node("CollectorPump") as Enemy
	enemy.senses.process_mode = Node.PROCESS_MODE_DISABLED
	enemy.route.clear()
	enemy.global_position = Vector3(13.4, 0.02, 9.6)
	enemy.rotation.y = PI
	await get_tree().create_timer(5.0).timeout
	await _stand(Vector3(13.2, 0.05, 12.0), Vector3(13.3, 1.45, 9.6))
	await _shot("30_enemy_idle")
	player.weapons.give(load("res://data/weapons/revolver.tres"), 24)
	await get_tree().create_timer(1.0).timeout
	await _shot("31_revolver")
	Input.action_press("fire")
	await get_tree().physics_frame
	await get_tree().physics_frame
	await _shot("32_shot")
	Input.action_release("fire")
	await get_tree().create_timer(0.8).timeout
	Input.action_press("reload")
	await get_tree().create_timer(0.8).timeout
	Input.action_release("reload")
	await _shot("33_reload")
	await get_tree().create_timer(2.0).timeout
	player.abilities.learn(load("res://data/abilities/shock.tres"))
	enemy.health.heal(200.0)
	enemy.change_state(&"patrol")
	enemy.global_position = Vector3(13.4, 0.02, 9.0)
	await _stand(Vector3(12.9, 0.05, 13.2), Vector3(13.3, 1.2, 9.2))
	await get_tree().create_timer(1.0).timeout
	Input.action_press("cast")
	await get_tree().physics_frame
	await get_tree().physics_frame
	await _shot("34_shock")
	Input.action_release("cast")
	await get_tree().create_timer(3.5).timeout
	enemy.change_state(&"patrol")
	enemy.stun_left = 0.0
	await _stand(Vector3(13.2, 0.05, 11.1), Vector3(13.3, 1.4, 9.2))
	enemy.target = player
	enemy.senses.alert(player.global_position)
	enemy.senses.sees_target = true
	enemy.change_state(&"attack")
	await get_tree().create_timer(0.42).timeout
	await _shot("35_attack")
	await get_tree().create_timer(0.25).timeout
	await _shot("36_hurt")
	Damage.new(999.0, Damage.Type.PHYSICAL, player).apply_to(enemy)
	await get_tree().create_timer(2.2).timeout
	await _stand(Vector3(15.6, 0.05, 9.4), Vector3(13.2, 0.2, 10.4))
	await _shot("37_dead")
	get_tree().quit()


func _stand(position: Vector3, look: Vector3) -> void:
	player.teleport(Transform3D(Basis.IDENTITY, position))
	await get_tree().create_timer(0.3).timeout
	var offset := look - player.view.camera.global_position
	player.view.yaw = atan2(-offset.x, -offset.z)
	player.view.pitch = atan2(offset.y, Vector2(offset.x, offset.z).length())
	await get_tree().create_timer(0.3).timeout


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("user://capture/%s.png" % shot_name)
