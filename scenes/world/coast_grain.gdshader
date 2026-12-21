shader_type spatial;
render_mode cull_disabled;

uniform vec4 surface_color : source_color;
uniform float grain_strength = 0.15;
varying vec2 map_position;

void vertex() {
	map_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float grain(vec2 cell) {
	vec3 h = fract(vec3(cell.xyx) * 0.1031);
	h += dot(h, h.yzx + 33.33);
	return fract((h.x + h.y) * h.z);
}

void fragment() {
	vec2 cell = floor(map_position * 26.0);
	vec2 f = fract(map_position * 26.0);
	f = f * f * (3.0 - 2.0 * f);
	float fine = mix(mix(grain(cell), grain(cell + vec2(1.0, 0.0)), f.x),
		mix(grain(cell + vec2(0.0, 1.0)), grain(cell + vec2(1.0, 1.0)), f.x), f.y) - 0.5;
	float fade = 1.0 - smoothstep(0.05, 0.27, length(fwidth(map_position)));
	float wear = sin(map_position.x * 2.6 + sin(map_position.y * 1.6)) * sin(map_position.y * 0.8);
	ALBEDO = surface_color.rgb * COLOR.rgb * (1.0 + grain_strength * (fine * fade + 0.23 * wear));
	ROUGHNESS = 0.94;
}
