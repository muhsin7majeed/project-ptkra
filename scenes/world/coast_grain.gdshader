shader_type spatial;
render_mode cull_disabled;

uniform vec4 surface_color : source_color;
uniform float grain_strength = 0.15;
uniform float wetness = 0.0;
uniform bool pickup_detail = false;
uniform bool gravel = false;
uniform float detail_tile_metres = 3.0;
uniform sampler2D detail_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_patch : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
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
		vec2 tile = map_position / detail_tile_metres;
		vec3 material = texture(detail_albedo, tile).rgb;
		float variation = sin(map_position.x * 0.23 + sin(map_position.y * 0.19)) * sin(map_position.y * 0.29);
		if (!gravel) {
			float wear_patch = smoothstep(0.13, 0.67, variation);
			material = mix(material, texture(detail_patch, tile).rgb, wear_patch * 0.92);
			float edge = 1.0 - smoothstep(0.0, 0.42, min(UV.x, UV.y));
			material = mix(material * vec3(0.78, 0.80, 0.82), material * vec3(1.36, 1.13, 0.88), edge * 0.56);
			vec2 relief = texture(detail_normal, tile).rg * 2.0 - 1.0;
			vec3 bump = mat3(VIEW_MATRIX) * vec3(relief.x, 0.0, -relief.y);
			NORMAL = normalize(NORMAL + (0.03 + 0.12 * wear_patch) * COLOR.a * bump);
		}
		ALBEDO = mix(original, material * (1.0 + 0.12 * variation), COLOR.a);
	}
	// Water gathers in shallow, still pools that mirror the sky.
	float pool = 0.0;
	if (wetness > 0.0) {
		vec2 p = map_position * 0.42;
		vec2 c = floor(p);
		vec2 g = fract(p);
		g = g * g * (3.0 - 2.0 * g);
		float low = mix(mix(grain(c), grain(c + vec2(1.0, 0.0)), g.x), mix(grain(c + vec2(0.0, 1.0)), grain(c + vec2(1.0, 1.0)), g.x), g.y);
		pool = smoothstep(0.6, 0.74, low + fine * 0.05 * fade) * smoothstep(0.4, 1.0, wetness);
	}
	ALBEDO *= 1.0 - wetness * 0.30 - pool * 0.22;
	ROUGHNESS = mix(mix(0.94, 0.32 + wear * 0.09, wetness), 0.06, pool);
	NORMAL = normalize(mix(NORMAL, mat3(VIEW_MATRIX) * vec3(0.0, 1.0, 0.0), pool * 0.8));
}
