extends Node
## Autosave (autoload "SaveGame"). Any level node with save_state() is stored by its path. When a
## save is applied, nodes missing from it were taken, destroyed or killed, so they are removed.
## Loading happens before the level enters the tree: nodes only restore variables in load_state()
## and build their look from them in _ready().

const VERSION := 4
const OLDEST := 3  ## Still readable. Nodes marked with the meta "since" are newer than such a save and stay.

var path := "user://save.json"

var _wanted := false
var _check := 0.0


func exists() -> bool:
	return not read().is_empty()


## Saves as soon as the player is alive, standing and not being hunted.
func request() -> void:
	_wanted = true


func forget_request() -> void:
	_wanted = false


func _process(delta: float) -> void:
	_check -= delta
	if not _wanted or _check > 0.0:
		return
	_check = 0.4
	var player := get_tree().get_first_node_in_group("player") as Player
	if player and is_safe(player):
		_wanted = false
		var level := get_tree().get_first_node_in_group("level") as Node3D
		player.set_checkpoint(Transform3D(Basis(Vector3.UP, player.view.yaw), player.global_position))
		if write(level, player):
			Events.saved.emit()


func is_safe(player: Player) -> bool:
	return not player.is_dead() and player.grounded and not get_tree().has_group("duel") and not get_tree().get_nodes_in_group("enemies").any(
			func(e: Enemy) -> bool: return e.is_hunting() and not e.is_charmed())


func write(level: Node, player: Player) -> bool:
	var nodes := {}
	for node in _persistent(level):
		var state: Variant = node.call("save_state")
		if state != null:
			nodes[String(level.get_path_to(node))] = var_to_str(state)
	var data := {"version": VERSION, "level": level.scene_file_path, "nodes": nodes, "player": var_to_str(player.save_state())}
	# Write beside the old file first, so a crash never leaves half a save behind.
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		push_warning("Save failed: %s" % error_string(FileAccess.get_open_error()))
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	if not _parse(path).is_empty():  # The last good save stays as a second chance.
		DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(path + ".bak"))
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(path + ".tmp"), ProjectSettings.globalize_path(path)) == OK


## The save, or the one before it if the newest file is damaged.
func read() -> Dictionary:
	var data := _parse(path)
	return data if not data.is_empty() or not FileAccess.file_exists(path) else _parse(path + ".bak")


func _parse(from: String) -> Dictionary:
	if not FileAccess.file_exists(from):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(from)) != OK or not json.data is Dictionary:
		return {}
	var data: Dictionary = json.data
	return data if int(data.get("version", 0)) in range(OLDEST, VERSION + 1) and data.has("nodes") and data.has("player") else {}


## Call on a freshly instantiated level that is not in the tree yet.
func apply_level(level: Node, data: Dictionary) -> void:
	var nodes: Dictionary = data.nodes
	for node in _persistent(level):
		var key := String(level.get_path_to(node))
		if nodes.has(key):
			node.call("load_state", str_to_var(nodes[key]))
		elif int(node.get_meta("since", 0)) <= int(data.get("version", VERSION)):
			node.free()


func apply_player(player: Player, data: Dictionary) -> void:
	player.load_state(str_to_var(data.player))


func _persistent(level: Node) -> Array[Node]:
	var found: Array[Node] = [level]
	for node in level.find_children("*", "", true, false):
		if node.has_method("save_state"):
			found.append(node)
	return found
