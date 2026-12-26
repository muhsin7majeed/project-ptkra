shader_type spatial;
render_mode cull_disabled, specular_disabled;

// Soft, flat-coloured plants: normals point out from the crown, light shines
// through leaves, and each plant takes a slightly different green.
uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 low_color : source_color = vec3(0.13, 0.27, 0.10);
uniform vec3 high_color : source_color = vec3(0.46, 0.62, 0.20);
uniform vec3 bark_color : source_color = vec3(0.42, 0.33, 0.24);
uniform bool painted = false; // Leaf colour comes from here, not the picture.
uniform vec3 tint = vec3(1.0);
uniform float cutoff = 0.45;
uniform float sway = 0.03;
uniform float softness = 0.8;
uniform float variety = 0.16;
// Each plant changes to its picture over BLEND metres, pixel by pixel:
// 0 always shown, 1 near only, 2 far only.
uniform int reach_mode = 0;
uniform float reach = 62.0;
// Pictures shrink into the ground before this distance, so nothing pops in.
uniform float vanish = 100000.0;
global uniform float plant_reach; // Set by the graphics quality.
const float BLEND = 6.0;
varying float shown;
varying float rise;
varying float pick;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float away = distance(root.xz, CAMERA_POSITION_WORLD.xz);
	// The share of pixels that show the real plant.
	shown = 1.0 - smoothstep(reach * plant_reach - BLEND, reach * plant_reach + BLEND, away);
	if ((reach_mode == 1 && shown <= 0.0) || (reach_mode == 2 && shown >= 1.0)) {
		VERTEX = vec3(0.0);
	}
	if (reach_mode == 2) {
		VERTEX *= 1.0 - smoothstep(vanish * 0.8, vanish, away);
	}
	pick = fract(sin(dot(root.xz, vec2(12.99, 78.23))) * 43758.5);
	rise = clamp(VERTEX.y, 0.0, 1.0);
	float gust = sin(TIME * 1.1 + root.x * 0.07 + root.z * 0.05) + 0.5 * sin(TIME * 2.7 + pick * 6.28 + VERTEX.x * 5.0);
	VERTEX.xz += vec2(0.8, 0.45) * gust * sway * rise * rise;
	NORMAL = normalize(mix(NORMAL, normalize(VERTEX - vec3(0.0, 0.42, 0.0) + vec3(0.0, 0.12, 0.0)), softness));
}

void fragment() {
	if (reach_mode > 0 && shown > 0.0 && shown < 1.0) {
		float grain = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
		if ((grain < shown) != (reach_mode == 1)) {
			discard;
		}
	}
	vec4 texel = texture(picture, UV);
	vec3 tone = texel.rgb * tint;
	if (painted) {
		bool leaf = UV.x > 0.5 || UV.y > 0.5;
		tone = leaf ? mix(low_color, high_color, smoothstep(0.25, 1.0, rise)) : bark_color * (0.7 + 0.5 * rise);
	}
	tone *= 1.0 + variety * (pick - 0.5) * vec3(2.2, 1.0, 0.4);
	ALBEDO = tone * (0.72 + 0.28 * rise);
	ALPHA = texel.a;
	ALPHA_SCISSOR_THRESHOLD = cutoff;
	ROUGHNESS = 1.0;
	BACKLIGHT = tone * 0.45;
	// Both sides of a leaf are lit from the crown's normal.
	NORMAL = normalize(FRONT_FACING ? NORMAL : -NORMAL);
}
