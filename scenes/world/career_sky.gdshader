shader_type sky;

uniform vec4 horizon : source_color;
uniform vec4 zenith : source_color;
uniform vec3 sun_direction;
uniform float overcast;
uniform float drift;
uniform float daylight;
uniform float flash;
uniform vec3 bolt; // Compass angle, shape and whether the bolt itself shows.

float hash(vec2 p) {
	vec3 q = fract(p.xyx * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise_at(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
		mix(hash(i + vec2(0, 1)), hash(i + vec2(1)), f.x), f.y);
}

void sky() {
	float height = max(EYEDIR.y, 0.0);
	vec3 sky_color = mix(horizon.rgb, zenith.rgb, pow(height, 0.42));
	float alignment = clamp(dot(EYEDIR, sun_direction), 0.0, 1.0);
	float sun = smoothstep(0.99987, 0.99994, alignment) + 0.55 * pow(alignment, 90.0);
	sky_color += vec3(1.0, 0.83, 0.55) * sun * smoothstep(-0.06, 0.01, sun_direction.y);
	vec2 p = EYEDIR.xz * 1.6 / (height + 0.07) + vec2(cos(drift), sin(drift)) * 10.0;
	float density = 0.53 * noise_at(p) + 0.28 * noise_at(p * 2.2) + 0.13 * noise_at(p * 5.1) + 0.06 * noise_at(p * 12.3);
	float cover = smoothstep(0.55, 0.74, density + 0.46 * overcast) * smoothstep(0.0, 0.1, height);
	vec3 clouds = mix(vec3(0.12, 0.16, 0.23), vec3(1.0, 0.97, 0.93), daylight);
	clouds *= (1.13 - density * 0.27) * (1.0 - 0.43 * overcast);
	COLOR = mix(sky_color, clouds, cover);
	if (flash > 0.0) {
		float turn = atan(EYEDIR.x, EYEDIR.z) - bolt.x;
		turn = atan(sin(turn), cos(turn));
		COLOR += vec3(0.42, 0.48, 0.62) * flash * (0.3 + 0.9 * exp(-turn * turn * 2.5)) * (0.6 + density);
		// A thin crooked line from the cloud base to the horizon.
		float wander = (noise_at(vec2(height * 16.0, bolt.y)) - 0.5) * 0.16 + (noise_at(vec2(height * 70.0, bolt.y + 5.0)) - 0.5) * 0.035;
		float line = 1.0 - smoothstep(0.0011, 0.0045, abs(turn - wander));
		line *= bolt.z * step(0.0, EYEDIR.y) * (1.0 - smoothstep(0.3, 0.42, height));
		COLOR += vec3(1.0, 1.05, 1.25) * line * min(flash * 2.5, 1.5);
	}
}
