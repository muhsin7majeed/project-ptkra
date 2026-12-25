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
	vec2 coast = abs(site - vec2(-44.0, 486.0));
	vec2 approach = abs(site - vec2(142.0, 653.0));
	weight = max(weight, (1.0 - smoothstep(115.0, 176.0, coast.x)) * (1.0 - smoothstep(165.0, 240.0, coast.y)));
	weight = max(weight, (1.0 - smoothstep(145.0, 186.0, approach.x)) * (1.0 - smoothstep(65.0, 145.0, approach.y)));
	vec2 village = abs(site - vec2(824.0, 350.0));
	float connector = (1.0 - smoothstep(124.0, 196.0, village.x)) * (1.0 - smoothstep(395.0, 455.0, village.y));
	weight = max(weight, connector);
	vec3 base = ground_color;
	if (weight > 0.0) {
		float patch = texture(grass, site / 91.0).g;
		vec3 turf = texture(grass, site / 5.5).rgb * vec3(0.79, 0.96, 0.67);
		vec3 dirt = texture(soil, site / 4.5).rgb * vec3(1.15, 0.91, 0.7);
		float inland = max(connector, smoothstep(308.0, 388.0, site.y));
		float exposure = smoothstep(0.30, 0.60, patch + 0.1 * sin(site.x * 0.31) * sin(site.y * 0.45));
		float soil_mix = mix(0.68 * smoothstep(0.24, 0.48, patch), 0.48 * exposure, inland);
		vec3 yard = mix(turf, dirt, soil_mix);
		base = mix(base, yard * (0.8 + patch - 0.24 * inland), weight);
	}
	ALBEDO = base;
	ROUGHNESS = 0.93;
}
