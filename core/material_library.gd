class_name MaterialLibrary
extends RefCounted
## Swaps the flat materials of Blender models for the project's textured ones, matched by name.

const DIR := "res://assets/materials/model/"
const VIEWMODEL_FOV := 52.0

static var _viewmodel: Dictionary[String, BaseMaterial3D] = {}


static func dress(root: Node, viewmodel := false) -> void:
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var instance := node as MeshInstance3D
		if viewmodel:
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for surface in instance.mesh.get_surface_count():
			var source := instance.mesh.surface_get_material(surface)
			var key := source.resource_name if source else ""
			if ResourceLoader.exists(DIR + key + ".tres"):
				var material: BaseMaterial3D = load(DIR + key + ".tres")
				instance.set_surface_override_material(surface, _for_view(key, material) if viewmodel else material)


## Hands and weapons use their own field of view and a compressed depth so they never clip into walls.
static func _for_view(key: String, material: BaseMaterial3D) -> BaseMaterial3D:
	if not _viewmodel.has(key):
		var copy := material.duplicate() as BaseMaterial3D
		copy.use_fov_override = true
		copy.fov_override = VIEWMODEL_FOV
		copy.use_z_clip_scale = true
		copy.z_clip_scale = 0.2
		_viewmodel[key] = copy
	return _viewmodel[key]
