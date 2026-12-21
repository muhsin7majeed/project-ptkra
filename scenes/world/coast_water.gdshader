shader_type spatial;
render_mode unshaded, cull_disabled;

varying vec3 world_point;

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_point.xz;
	float shore = -27.0 + 3.0 * sin(p.y * .037) + 1.7 * sin(p.y * .071);
	float distance_to_land = shore - p.x;
	float ripple = sin(p.x * 1.32 + .44 * sin(p.y * .2) + TIME * 1.1);
	float cross_wave = sin(p.x * .28 + p.y * .42 - TIME * .72);
	vec3 deep = vec3(.09, .24, .27);
	vec3 shallow = vec3(.19, .40, .37);
	vec3 tide = mix(shallow, deep, smoothstep(2.0, 50.0, distance_to_land));
	tide += (.011 * ripple + .012 * cross_wave) * (1.0 - smoothstep(90.0, 350.0, distance_to_land));
	vec3 toward_sun = normalize(vec3(-.74, .0, .67));
	vec3 direction = normalize(world_point - CAMERA_POSITION_WORLD);
	float glow = pow(max(0.0, dot(direction, toward_sun)), 21.0);
	tide += vec3(.49, .24, .08) * glow * (.27 + .73 * smoothstep(-.32, .96, ripple * cross_wave));
	float foam = smoothstep(.79, .99, ripple) * (1.0 - smoothstep(2.0, 8.0, distance_to_land));
	tide = mix(tide, vec3(.76, .79, .64), foam * .54);
	ALBEDO = tide;
}
