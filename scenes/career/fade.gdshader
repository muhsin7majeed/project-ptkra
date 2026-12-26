shader_type canvas_item;

// A dark side that melts away. A little noise hides the steps between shades.
uniform vec4 tone : source_color;
uniform vec2 from = vec2(0.0);
uniform vec2 to = vec2(1.0, 0.0);
uniform float end = 0.6;

void fragment() {
	vec2 way = to - from;
	float along = dot(UV - from, way) / dot(way, way);
	float grain = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	COLOR = vec4(tone.rgb, tone.a * (1.0 - smoothstep(0.0, end, along)) * COLOR.a + (grain - 0.5) / 64.0);
}
