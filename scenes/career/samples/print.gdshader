shader_type canvas_item;

// Old print: fine dots, uneven ink and slightly yellowed edges.
uniform sampler2D under : hint_screen_texture, filter_linear;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec3 tone = texture(under, SCREEN_UV).rgb;
	vec2 spot = FRAGCOORD.xy * mat2(vec2(0.866, 0.5), vec2(-0.5, 0.866)) / 5.0;
	float dots = 0.5 + 0.5 * cos(spot.x * 6.283) * cos(spot.y * 6.283);
	float light = dot(tone, vec3(0.3, 0.59, 0.11));
	tone *= 1.0 - (1.0 - light) * 0.16 * dots;
	tone += (hash(floor(FRAGCOORD.xy / 2.0)) - 0.5) * 0.035;
	vec2 edge = abs(SCREEN_UV - 0.5) * 2.0;
	tone *= mix(vec3(1.0), vec3(0.93, 0.86, 0.74), smoothstep(0.75, 1.15, length(edge)));
	COLOR = vec4(mix(tone, vec3(0.98, 0.93, 0.84), 0.05), 1.0);
}
