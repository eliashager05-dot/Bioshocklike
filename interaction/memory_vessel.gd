class_name MemoryVessel
extends Node3D
## The memory of one resident. Used up, it becomes shards. Given back, that person remembers, and will be
## waiting further on. Progress keeps the answer; the levels ask it.

const SHARDS := 6

@export var person := ""
@export var title := ""
@export_multiline var text := ""
@export var interactable: Interactable
@export var look: Node3D

var decided := false


func _ready() -> void:
	interactable.interacted.connect(_on_opened)
	_show()


func _show() -> void:
	look.visible = not decided
	if decided:
		interactable.enabled = false
		interactable.prompt = ""


func _on_opened(actor: Node3D) -> void:
	Events.choice_requested.emit(title, text, PackedStringArray(["Zurückgeben. Es gehört nicht dir.", "Einschmelzen. %d Splitter für dich." % SHARDS]),
			_decide.bind(actor as Player))


func _decide(answer: int, player: Player) -> void:
	decided = true
	_show()
	Fx.vapour(global_position + Vector3.UP * 0.4, Vector3.UP, 60)
	if answer == 0:
		player.progress.returned.append(person)
		Sfx.play_ui("chime", -4.0)
		Events.notice_requested.emit("Irgendwo in der Stadt bleibt jemand stehen und erinnert sich.")
	else:
		player.progress.kept.append(person)
		Sfx.play_ui("vessel_open", -2.0)
		Events.notice_requested.emit("%d Splitter. Es wird sehr still." % player.progress.gain(SHARDS))
	SaveGame.request()


func save_state() -> Variant:
	return decided


func load_state(state: Variant) -> void:
	decided = state
