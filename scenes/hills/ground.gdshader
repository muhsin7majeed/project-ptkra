shader_type spatial;
render_mode specular_disabled;

// Grass on gentle ground, red earth where the slope is steep or freshly cut.
uniform sampler2D grass : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool distant = false;
varying vec3 spot;
varying vec3 up;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = NORMAL;
}

void fragment() {
	float broad = texture(grass, spot.xz / 90.0).g;
	vec3 green = distant ? vec3(0.17, 0.27, 0.13) : texture(grass, spot.xz / 3.5).rgb * vec3(0.66, 0.92, 0.5);
	green *= 0.75 + 0.6 * broad;
	vec3 side = abs(up);
	vec2 wall = side.x > side.z ? spot.zy : spot.xy;
	vec3 red = texture(earth, wall / 3.0).rgb * vec3(0.78, 0.52, 0.38);
	float steep = 1.0 - smoothstep(0.62, 0.8, up.y + (broad - 0.5) * 0.25);
	ALBEDO = distant ? green : mix(green, red, max(steep, COLOR.r));
	ROUGHNESS = 1.0;
}
