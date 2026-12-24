class_name Scatter
extends MultiMeshInstance3D
## MultiMesh whose placements are stored in the scene file. (Baking without a window loses the buffer of a plain MultiMesh.)

@export var placements := PackedFloat32Array()  ## Twelve numbers per instance: the rows of its transform.


func _ready() -> void:
	multimesh.instance_count = placements.size() / 12
	multimesh.buffer = placements


static func pack(spots: Array[Transform3D]) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for t in spots:
		out.append_array([t.basis.x.x, t.basis.y.x, t.basis.z.x, t.origin.x, t.basis.x.y, t.basis.y.y, t.basis.z.y, t.origin.y,
				t.basis.x.z, t.basis.y.z, t.basis.z.z, t.origin.z])
	return out
