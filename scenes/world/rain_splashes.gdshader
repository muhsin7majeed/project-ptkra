shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, world_vertex_coords;

// Small rings where drops land. Each splash moves to a new spot when it fades.
uniform float clock;
uniform mat4 car;
uniform float intensity;
uniform float daylight;
uniform float lamps;
const float AREA = 20.0;
varying float age;
varying float strength;

float pick(vec2 p) {
	vec3 q = fract(p.xyx * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void vertex() {
	float id = float(INSTANCE_ID);
	float beat = clock * 2.6 + pick(vec2(id, 3.7));
	float turn = mod(floor(beat), 997.0);
	age = fract(beat);
	vec2 spot = vec2(pick(vec2(id, turn)), pick(vec2(turn + 17.0, id * 1.7))) * AREA;
	vec2 middle = car[3].xz;
	vec2 ground = middle + mod(spot - middle, AREA) - AREA * 0.5;
	// Lie on the slope the car is standing on.
	vec3 up = car[1].xyz;
	vec2 off = ground - middle;
	float height = car[3].y - (up.x * off.x + up.z * off.y) / max(up.y, 0.5) + 0.03;
	float size = mix(0.012, 0.05, sqrt(age));
	VERTEX = vec3(ground.x, height, ground.y) + (vec3(UV.x, 0.0, UV.y) - vec3(0.5, 0.0, 0.5)) * 2.0 * size;
	float away = length(off);
	strength = (1.0 - age) * step(pick(vec2(id, 9.1)), intensity) * (1.0 - smoothstep(AREA * 0.3, AREA * 0.5, away));
	strength *= mix(0.2, 0.7, daylight) + 0.3 * lamps * step(0.0, dot(vec3(off.x, 0.0, off.y), car[2].xyz));
}

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float ring = smoothstep(0.6, 0.8, r) * (1.0 - smoothstep(0.86, 1.0, r));
	ALBEDO = mix(vec3(0.4, 0.46, 0.56), vec3(0.85, 0.9, 0.96), daylight);
	ALPHA = strength * (ring + 0.35 * (1.0 - smoothstep(0.0, 0.3, r)) * (1.0 - age));
}
