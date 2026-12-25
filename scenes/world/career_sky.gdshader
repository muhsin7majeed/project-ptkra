shader_type sky;

uniform vec4 horizon : source_color;
uniform vec4 zenith : source_color;
uniform vec3 sun_direction;

void sky() {
	float height = max(EYEDIR.y, 0.0);
	vec3 sky_color = mix(horizon.rgb, zenith.rgb, pow(height, 0.42));
	float alignment = clamp(dot(EYEDIR, sun_direction), 0.0, 1.0);
	float sun = smoothstep(0.99987, 0.99994, alignment) + 0.55 * pow(alignment, 90.0);
	COLOR = sky_color + vec3(1.0, 0.83, 0.55) * sun * smoothstep(-0.06, 0.01, sun_direction.y);
}
