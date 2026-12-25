shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;

void fragment() {
	vec2 p = abs(UV * 2.0 - 1.0);
	// Rounded box that fades out towards its edge.
	float edge = (1.0 - smoothstep(0.55, 1.0, p.x)) * (1.0 - smoothstep(0.72, 1.0, p.y));
	ALBEDO = vec3(0.02, 0.025, 0.04);
	ALPHA = 0.72 * edge;
}
