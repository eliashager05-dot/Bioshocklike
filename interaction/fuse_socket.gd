class_name FuseSocket
extends Area3D
## Accepts the one prop in group "fuse", then energizes a circuit.

@export var output: PowerCircuit
@export var seated: Node3D  ## Visual of the inserted fuse.
@export var interactable: Interactable


func _ready() -> void:
	seated.visible = output.energized
	interactable.enabled = not output.energized
	body_entered.connect(_on_body)
	interactable.interacted.connect(func(_actor: Node3D) -> void:
		Events.notice_requested.emit("Die Hauptsicherung fehlt. Hier passt ein Messingzylinder hinein."))


func _on_body(body: Node3D) -> void:
	if output.energized or not body.is_in_group("fuse"):
		return
	body.queue_free()
	seated.visible = true
	interactable.enabled = false
	interactable.prompt = "Sicherung eingesetzt"
	Sfx.play_at("lever", global_position, 2.0)
	output.energize()
