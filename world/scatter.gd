class_name Scatter
extends MultiMeshInstance3D
## MultiMesh whose placements are stored in the scene file. (Baking without a window loses the buffer of a plain MultiMesh.)

@export var placements := PackedFloat32Array()  ## Twelve numbers per instance: the rows of its transform.
@export var customs := PackedColorArray()  ## Optional: one value per instance for INSTANCE_CUSTOM.


func _ready() -> void:
	var count := placements.size() / 12
	multimesh.use_custom_data = not customs.is_empty()
	multimesh.instance_count = count
	if customs.is_empty():
		multimesh.buffer = placements
		return
	var both := PackedFloat32Array()
	for i in count:
		both.append_array(placements.slice(i * 12, i * 12 + 12))
		both.append_array([customs[i].r, customs[i].g, customs[i].b, customs[i].a])
	multimesh.buffer = both


static func pack(spots: Array[Transform3D]) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for t in spots:
		out.append_array([t.basis.x.x, t.basis.y.x, t.basis.z.x, t.origin.x, t.basis.x.y, t.basis.y.y, t.basis.z.y, t.origin.y,
				t.basis.x.z, t.basis.y.z, t.basis.z.z, t.origin.z])
	return out
