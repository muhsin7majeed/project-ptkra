shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform float intensity;
varying vec2 pane;

void vertex() {
	pane = VERTEX.zy * vec2(13.0, 8.0);
}

void fragment() {
	vec2 cell = floor(pane);
	float seed = fract(sin(dot(cell, vec2(32.31, 73.7))) * 742.4);
	float age = fract(TIME * (0.35 + seed * 0.3) + seed * 17.0);
	vec2 drop = fract(pane) - vec2(0.2 + 0.6 * seed, 0.75 - age * age * 0.5);
	drop.y *= 0.72;
	float radius = 0.04 + 0.09 * seed;
	float bead = 1.0 - smoothstep(radius * 0.7, radius, length(drop));
	ALBEDO = mix(vec3(0.05, 0.1, 0.16), vec3(0.95), smoothstep(-radius, radius, drop.y));
	ALPHA = intensity * bead * 0.5 * smoothstep(0.0, 0.1, age) * (1.0 - smoothstep(0.65, 1.0, age));
}
