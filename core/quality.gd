class_name Quality
extends RefCounted
## Three picture settings. "Hoch" is what the levels were built for; the others take away the expensive parts first.

const TITLES: PackedStringArray = ["Niedrig", "Mittel", "Hoch"]
const SCALE := [0.67, 0.85, 1.0]  ## Share of the window resolution that is really rendered; FSR 2 fills in the rest.
const FOG := [48, 72, 96]
const SHADOW_ATLAS := [2048, 4096, 4096]
const SUN_SHADOW := [2048, 4096, 4096]
const FEATURES := ["sdfgi_enabled", "ssil_enabled", "ssr_enabled", "ssao_enabled", "volumetric_fog_enabled"]
const FROM := [2, 2, 1, 1, 0]  ## Lowest level at which each feature stays on.


static func apply(level: Node, index: int) -> void:
	if DisplayServer.get_name() == "headless" or not level.is_inside_tree():
		return
	index = clampi(index, 0, 2)
	var view := level.get_viewport()
	view.use_taa = false  # Before the scaling changes: FSR 2 does not go together with it.
	view.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if index == 2 else Viewport.SCALING_3D_MODE_FSR2
	view.scaling_3d_scale = SCALE[index]
	view.use_taa = index == 2
	view.positional_shadow_atlas_size = SHADOW_ATLAS[index]
	RenderingServer.directional_shadow_atlas_set_size(SUN_SHADOW[index], true)
	RenderingServer.environment_set_volumetric_fog_volume_size(FOG[index], FOG[index])
	var soft: RenderingServer.ShadowQuality = [RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM][index]
	RenderingServer.positional_soft_shadow_filter_set_quality(soft)
	RenderingServer.directional_soft_shadow_filter_set_quality(soft)
	for world: WorldEnvironment in level.find_children("*", "WorldEnvironment", true, false):
		var e := world.environment
		for i in FEATURES.size():
			var key := "built_" + (FEATURES[i] as String)  # What the level itself wanted.
			if not e.has_meta(key):
				e.set_meta(key, e.get(FEATURES[i]))
			e.set(FEATURES[i], e.get_meta(key) and index >= FROM[i])
