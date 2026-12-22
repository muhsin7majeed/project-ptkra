shader_type spatial;
render_mode cull_disabled;

uniform vec4 surface_color : source_color;
uniform float grain_strength = 0.15;
uniform bool pickup_detail = false;
uniform bool gravel = false;
uniform sampler2D aggregate : filter_linear_mipmap_anisotropic, repeat_enable;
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
	vec3 original = surface_color.rgb * COLOR.rgb * (1.0 + grain_strength * (fine * fade + 0.23 * wear));
	ALBEDO = original;
	ROUGHNESS = 0.94;
	if (pickup_detail && COLOR.a > 0.0) {
		float stone = texture(aggregate, map_position / 1.5).r;
		float repairs = texture(aggregate, gravel ? map_position / 5.5 : vec2(UV.x / 6.0, map_position.y / 15.0)).r;
		vec3 material;
		if (gravel) {
			float spread = smoothstep(0.2, 0.7, repairs);
			material = mix(vec3(0.115, 0.079, 0.042), vec3(0.265, 0.202, 0.126), spread);
			material *= 0.74 + stone * 0.65;
		} else {
			float lane_wear = exp(-pow((abs(abs(UV.x) - 1.52) - 0.62) * 3.25, 2.0));
			float patch = smoothstep(0.60, 0.74, repairs);
			float edge = 1.0 - smoothstep(0.0, 0.36, min(UV.y, 3.15 - UV.x));
			material = COLOR.rgb * vec3(0.114, 0.126, 0.130) * (0.74 + 0.72 * stone + 0.29 * repairs - 0.11 * lane_wear - 0.24 * patch + 0.26 * fine * fade);
			material = mix(material, vec3(0.19, 0.155, 0.108) * (0.65 + stone * 0.72), edge * (0.5 + 0.48 * repairs));
		}
		ALBEDO = mix(original, material, COLOR.a);
	}
}
