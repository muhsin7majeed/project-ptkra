shader_type spatial;
render_mode depth_draw_never;

// Photographed holes in asphalt, four to a picture. The shape picture holds the
// depth in red and the surface direction in green and blue.
uniform sampler2D holes : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D shape : filter_linear_mipmap, repeat_disable;
uniform vec2 tile = vec2(0.0);
uniform float wetness = 0.0;

void fragment() {
	// Look down into the hole: deeper parts shift against the view.
	vec3 eye = normalize(VIEW);
	vec2 slant = vec2(dot(eye, TANGENT), dot(eye, BINORMAL)) / max(dot(eye, NORMAL), 0.35);
	vec2 at = clamp(UV, 0.02, 0.98);
	float deep = texture(shape, (at + tile) * 0.5).r;
	vec2 inside = clamp(at + slant * deep * 0.045, 0.015, 0.985);
	vec4 picture = texture(holes, (inside + tile) * 0.5);
	vec3 form = texture(shape, (inside + tile) * 0.5).rgb;
	float edge = texture(holes, (at + tile) * 0.5).a;
	// The walls are in shade; the floor is lighter gravel.
	float wall = smoothstep(0.02, 0.3, form.r) * (1.0 - smoothstep(0.35, 0.95, form.r));
	// Mostly grey stone and dust, close to the road's own colour.
	float bright = min(dot(picture.rgb, vec3(0.3, 0.59, 0.11)), 0.42);
	vec3 stone = mix(vec3(bright), min(picture.rgb, vec3(0.42)), 0.3);
	vec3 gravel = stone * vec3(0.84, 0.8, 0.75) * (1.0 - 0.5 * wall) * mix(1.0, 0.78, form.r);
	// Rain stands in the deepest part.
	float pool = smoothstep(0.35, 0.7, form.r) * smoothstep(0.15, 0.7, wetness);
	ALBEDO = mix(gravel * (1.0 - 0.35 * wetness), vec3(0.09, 0.085, 0.075), pool);
	ROUGHNESS = mix(1.0, 0.06, pool);
	SPECULAR = mix(0.1, 0.6, pool);
	NORMAL_MAP = mix(vec3(form.gb, 1.0), vec3(0.5, 0.5, 1.0), pool);
	NORMAL_MAP_DEPTH = 1.3;
	ALPHA = smoothstep(0.25, 0.75, edge);
}
