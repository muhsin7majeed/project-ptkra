shader_type spatial;
render_mode cull_disabled;

uniform sampler2D grass : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D soil : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 site;

void vertex() {
	site = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	// Sandy near the sea and around the Thottappally start, greener inland.
	float sand = (1.0 - smoothstep(-170.0, 40.0, site.x - site.y * 0.32)) * (1.0 - smoothstep(300.0, 620.0, site.y));
	float patch = texture(grass, site / 91.0).g;
	float broad = texture(grass, site / 310.0).g;
	vec3 turf = texture(grass, site / 5.5).rgb * vec3(0.62, 0.92, 0.52);
	vec3 dirt = texture(soil, site / 4.5).rgb * vec3(1.15, 0.91, 0.7);
	float exposure = smoothstep(0.30, 0.60, patch + 0.1 * sin(site.x * 0.31) * sin(site.y * 0.45));
	float soil_mix = mix(0.30 * exposure, 0.52 * smoothstep(0.24, 0.48, patch), sand);
	vec3 base = mix(turf, dirt, soil_mix) * (0.62 + 0.7 * patch + 0.35 * broad);
	ALBEDO = base;
	ROUGHNESS = 0.93;
}
