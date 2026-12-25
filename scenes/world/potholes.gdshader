shader_type spatial;
render_mode depth_draw_never, specular_disabled;

// Broken patches in the asphalt: a ragged edge, a dark bowl and pale dust.
varying float pick;

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 h = fract(sin(vec4(dot(i, vec2(12.9, 78.2)), dot(i + vec2(1, 0), vec2(12.9, 78.2)), dot(i + vec2(0, 1), vec2(12.9, 78.2)), dot(i + vec2(1, 1), vec2(12.9, 78.2)))) * 43758.5);
	return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y);
}

void vertex() {
	pick = MODEL_MATRIX[3].x * 0.7 + MODEL_MATRIX[3].z * 1.3;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float edge = length(p) + (noise(p * 3.1 + pick) - 0.5) * 0.55 + (noise(p * 9.0 + pick) - 0.5) * 0.16;
	float bowl = 1.0 - smoothstep(0.1, 0.75, edge);
	vec3 dust = vec3(0.36, 0.27, 0.2) * (0.75 + 0.5 * noise(p * 14.0 + pick));
	ALBEDO = mix(dust, vec3(0.085, 0.07, 0.06), bowl);
	ALPHA = 1.0 - smoothstep(0.66, 0.84, edge);
	ROUGHNESS = 1.0;
}
