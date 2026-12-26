shader_type sky;

// The logo's sky: bands of coral and peach with a big low sun.
void sky() {
	float up = EYEDIR.y;
	vec3 low = vec3(1.0, 0.86, 0.66);
	vec3 middle = vec3(0.96, 0.63, 0.50);
	vec3 high = vec3(0.55, 0.50, 0.60);
	vec3 tone = mix(low, middle, smoothstep(-0.02, 0.16, up));
	tone = mix(tone, high, smoothstep(0.14, 0.42, up));
	float away = distance(normalize(EYEDIR), normalize(vec3(-0.12, 0.055, -1.0)));
	tone = mix(tone, vec3(1.0, 0.93, 0.72), smoothstep(0.135, 0.131, away));
	tone += vec3(0.10, 0.06, 0.02) * exp(-away * 6.0);
	COLOR = pow(tone, vec3(2.2)); // The picture is worked out in linear light.
}
