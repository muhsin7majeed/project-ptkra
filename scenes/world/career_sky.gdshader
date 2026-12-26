shader_type sky;

// Colours by the sun, opposite it and overhead, and both sides of the clouds.
uniform vec3 glow : source_color;
uniform vec3 far : source_color;
uniform vec3 zenith : source_color;
uniform vec3 lit : source_color;
uniform vec3 shade : source_color;
uniform vec3 sun : source_color;
uniform float twilight;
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
	vec2 way = normalize(EYEDIR.xz + vec2(0.0001));
	vec2 sun_way = normalize(sun_direction.xz + vec2(0.0001));
	float side = 0.5 + 0.5 * dot(way, sun_way);
	vec3 low = mix(far, glow, side * side);
	// The glow hugs the horizon and reaches higher by the sun.
	vec3 sky_color = mix(low, zenith, pow(height, mix(0.42, 0.55, twilight * side)));
	// Opposite the sun, the earth's shadow rises under a band of pink.
	float opposite = twilight * smoothstep(0.55, 0.0, side) * (1.0 - smoothstep(0.02, 0.2, abs(sun_direction.y + 0.05)));
	float edge = 0.05 - sun_direction.y * 0.7;
	sky_color = mix(sky_color, vec3(0.13, 0.17, 0.33), opposite * 0.4 * (1.0 - smoothstep(edge - 0.05, edge + 0.05, height)));
	sky_color += vec3(0.16, 0.04, 0.07) * opposite * exp(-pow((height - edge - 0.09) * 11.0, 2.0));
	float alignment = clamp(dot(EYEDIR, sun_direction), 0.0, 1.0);
	// A low sun looks larger, and its light spreads through the haze.
	float low_sun = 1.0 - smoothstep(0.05, 0.45, sun_direction.y);
	float rim = mix(0.99987, 0.9994, low_sun);
	float disc = smoothstep(rim, rim + 0.00012, alignment) * (1.2 + 0.8 * low_sun);
	float halo = 0.5 * pow(alignment, 90.0) + 0.32 * low_sun * pow(alignment, 9.0);
	sky_color += (mix(sun, vec3(1.0, 0.9, 0.7), 0.35) * disc + sun * halo) * smoothstep(-0.09, 0.01, sun_direction.y) * (1.0 - overcast);
	float dark = 1.0 - smoothstep(0.0, 0.14, daylight);
	if (dark > 0.0) {
		// Stars, and a moon that rises as the sun goes down.
		vec2 grid = EYEDIR.xz / (0.35 + height) * 46.0;
		float star = hash(floor(grid));
		float size = length(fract(grid) - 0.5);
		float shine = step(0.965, star) * smoothstep(0.16 + 0.1 * fract(star * 57.0), 0.02, size);
		sky_color += vec3(0.8, 0.88, 1.0) * shine * fract(star * 313.0) * dark * smoothstep(0.05, 0.35, height);
		vec3 moon_way = normalize(vec3(-sun_direction.x, max(-sun_direction.y, 0.0) * 0.8 + 0.12, -sun_direction.z + 0.45));
		float moon = dot(EYEDIR, moon_way);
		sky_color += (vec3(1.0, 0.95, 0.82) * smoothstep(0.99984, 0.9999, moon) + vec3(0.12, 0.16, 0.26) * pow(max(moon, 0.0), 160.0)) * dark * (1.0 - overcast);
	}
	vec2 p = EYEDIR.xz * 1.6 / (height + 0.07) + vec2(cos(drift), sin(drift)) * 10.0;
	float density = 0.53 * noise_at(p) + 0.28 * noise_at(p * 2.2) + 0.13 * noise_at(p * 5.1) + 0.06 * noise_at(p * 12.3);
	float cover = smoothstep(0.55, 0.74, density + 0.46 * overcast) * smoothstep(0.0, 0.1, height);
	// Thinner towards the sun means the sun reaches that side of the cloud.
	float behind = 0.6 * noise_at(p + sun_way * 0.35) + 0.4 * noise_at((p + sun_way * 0.35) * 2.2);
	float light = clamp(0.62 + (density - behind) * 1.9 - (density - 0.55) * 0.5, 0.0, 1.0);
	light = mix(light, 1.0, 0.35 * daylight * (1.0 - twilight));
	// Around sunset the clouds near the sun burn, the others only blush.
	vec3 bright = mix(lit, mix(shade, lit, 0.35 + 0.65 * side), twilight);
	vec3 clouds = mix(shade, bright, light) * (1.0 - 0.3 * overcast);
	clouds += sun * 0.35 * low_sun * pow(alignment, 14.0) * (1.0 - overcast) * daylight;
	COLOR = mix(sky_color, clouds, cover * 0.94);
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
