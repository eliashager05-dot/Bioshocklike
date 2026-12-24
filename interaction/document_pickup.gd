class_name DocumentPickup
extends Node3D
## A readable paper in the world.

@export var interactable: Interactable
@export var document: DocumentData


func _ready() -> void:
	interactable.prompt = "Lesen: " + document.title
	interactable.interacted.connect(func(_actor: Node3D) -> void:
		Sfx.play_ui("paper", -6.0)
		Events.document_opened.emit(document))
