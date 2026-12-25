shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, world_vertex_coords;

// Drops hang in a box that repeats around the camera but stays still in the
// world, so driving into rain makes it rush at the windscreen.
uniform vec3 box = vec3(34.0, 15.0, 34.0);
uniform vec3 fallen; // How far every drop has moved, wrapped to the box.
uniform vec3 streak; // Movement during one exposure, relative to the car.
uniform mat4 to_car;
uniform vec3 car_size;
uniform float intensity;
uniform float daylight;
uniform float lamps;
uniform float flash;
varying float strength;
varying vec3 tone;

void vertex() {
	vec3 from = MODEL_MATRIX[3].xyz;
	float pick = fract(from.x * 7.31 + from.z * 3.17);
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 center = eye + mod(from + fallen - eye, box) - box * 0.5;
	vec3 toward = eye - center;
	float away = length(toward);
	vec3 along = streak * (0.75 + 0.5 * pick);
	vec3 side = normalize(cross(along, toward) + vec3(1e-5));
	// Never thinner than about a pixel, so distant drops don't sparkle.
	float width = max(0.007, away * 0.0017);
	VERTEX = center + side * (UV.x - 0.5) * width + along * (UV.y - 0.5);
	vec3 place = (to_car * vec4(center, 1.0)).xyz;
	vec3 tip = (to_car * vec4(center + along * 0.5, 1.0)).xyz;
	vec3 tail = (to_car * vec4(center - along * 0.5, 1.0)).xyz;
	bool under_roof = false;
	for (int i = 0; i < 3; i++) {
		vec3 p = i == 0 ? place : (i == 1 ? tip : tail);
		under_roof = under_roof || (abs(p.x) < car_size.x && abs(p.z) < car_size.z && p.y < car_size.y);
	}
	strength = under_roof || pick > intensity ? 0.0 : 1.0;
	strength *= smoothstep(0.7, 2.4, away) * (1.0 - smoothstep(box.x * 0.32, box.x * 0.5, away));
	if (strength <= 0.0) {
		VERTEX = center;
	}
	// Headlights pick out the drops ahead.
	float ahead = smoothstep(1.8, 4.0, place.z) * (1.0 - smoothstep(9.0, 17.0, place.z));
	float beam = lamps * ahead * (1.0 - smoothstep(0.35, 0.75, abs(place.x) / max(place.z, 0.1)));
	tone = mix(vec3(0.24, 0.29, 0.4), vec3(0.86, 0.91, 0.97), daylight) + vec3(0.75, 0.68, 0.52) * beam + vec3(0.5, 0.55, 0.7) * flash;
	strength *= mix(0.34, 0.62, daylight) + 0.4 * beam + 0.15 * flash;
}

void fragment() {
	float ends = 1.0 - abs(UV.y * 2.0 - 1.0);
	ALBEDO = tone;
	ALPHA = strength * ends * (1.0 - abs(UV.x * 2.0 - 1.0) * 0.6);
}
