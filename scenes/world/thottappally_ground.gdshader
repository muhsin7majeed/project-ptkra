shader_type spatial;
render_mode cull_disabled;

uniform vec3 ground_color : source_color;
uniform sampler2D grass : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D soil : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 site;

void vertex() {
	site = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 edge = abs(site - vec2(-115.0, 174.0));
	float weight = (1.0 - smoothstep(125.0, 200.0, edge.x)) * (1.0 - smoothstep(158.0, 210.0, edge.y));
	vec3 base = ground_color;
	if (weight > 0.0) {
		float patch = texture(grass, site / 91.0).g;
		vec3 turf = texture(grass, site / 5.5).rgb * vec3(0.79, 0.96, 0.67);
		vec3 dirt = texture(soil, site / 4.5).rgb * vec3(1.15, 0.91, 0.7);
		vec3 yard = mix(turf, dirt, 0.68 * smoothstep(0.24, 0.48, patch));
		base = mix(base, yard * (0.8 + patch), weight);
	}
	ALBEDO = base;
	ROUGHNESS = 0.93;
}
