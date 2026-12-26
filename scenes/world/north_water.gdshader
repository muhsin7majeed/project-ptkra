shader_type spatial;
render_mode unshaded, cull_disabled;

uniform vec4 water_color : source_color = vec4(0.19, 0.40, 0.42, 1.0);
uniform float daylight = 1.0;
uniform vec3 sun_direction = vec3(-0.9, 0.0, 0.43);
// The sky it mirrors, set by the clock.
uniform vec3 glow : source_color = vec3(0.95, 0.89, 0.78);
uniform vec3 far : source_color = vec3(0.82, 0.9, 0.92);
uniform vec3 zenith : source_color = vec3(0.3, 0.55, 0.78);
uniform vec3 sparkle : source_color = vec3(1.0, 0.7, 0.4);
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
	vec3 body = (water_color.rgb + vec3(0.009) * (wave + cross_wave)) * mix(0.15, 1.0, daylight);
	float side = 0.5 + 0.5 * dot(normalize(view.xz + vec2(0.0001)), normalize(sun_direction.xz + vec2(0.0001)));
	// Seen flat, water shows the sky; seen from above, itself.
	float flat_view = pow(1.0 - clamp(abs(view.y), 0.0, 1.0), 5.0);
	vec3 mirror = mix(mix(far, glow, side * side), zenith, 0.25 + 0.12 * wave * cross_wave);
	ALBEDO = mix(body, mirror, 0.12 + 0.6 * flat_view) + sparkle * towards_sun * (0.2 + 0.6 * streaks);
}
