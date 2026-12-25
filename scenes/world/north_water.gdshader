shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec4 water_color : source_color = vec4(0.19, 0.40, 0.42, 1.0);
uniform float daylight = 1.0;
uniform vec3 sun_direction = vec3(-0.9, 0.0, 0.43);
varying vec3 world_point;

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_point.xz;
	float wave = sin(p.x * 1.28 + sin(p.y * 0.19) * 0.54 + TIME * 1.1);
	float cross_wave = sin(p.y * 0.62 + p.x * 0.29 - TIME * 0.82);
	vec3 view = normalize(world_point - CAMERA_POSITION_WORLD);
	float towards_sun = pow(max(0.0, dot(view, normalize(sun_direction))), 24.0);
	float streaks = smoothstep(0.25, 0.95, wave * cross_wave);
	ALBEDO = water_color.rgb + vec3(0.009) * (wave + cross_wave)
		+ vec3(0.45, 0.22, 0.084) * towards_sun * (0.26 + 0.74 * streaks);
	ALBEDO *= mix(0.15, 1.0, daylight);
}
