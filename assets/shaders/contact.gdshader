shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

// Soft dark patch on the board under each piece of goods.

void fragment() {
	float d = length(UV * 2.0 - 1.0);
	ALBEDO = vec3(0.015, 0.008, 0.004);
	ALPHA = pow(clamp(1.0 - d, 0.0, 1.0), 0.7) * 1.0;
}
