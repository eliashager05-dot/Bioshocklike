class_name Interactable
extends Node
## Makes a physics body usable. Add as a child of any body; the owner object listens to
## `interacted`. The player only ever talks to this component, never to concrete objects.

signal interacted(actor: Node3D)

@export var prompt := "Benutzen"
@export var hold_time := 0.0  ## Seconds to hold the key; 0 = single press.
@export var enabled := true  ## Disabled interactables still show their prompt, greyed out.


static func of(body: Object) -> Interactable:
	if body is Node:
		for child in (body as Node).get_children():
			if child is Interactable:
				return child
	return null


func interact(actor: Node3D) -> void:
	if enabled:
		interacted.emit(actor)
