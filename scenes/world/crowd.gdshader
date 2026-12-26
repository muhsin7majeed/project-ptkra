shader_type spatial;
render_mode cull_disabled, specular_disabled;

// Distant plants of every kind in one draw: crossed pictures cut from a sheet.
// Each instance says which picture it is, how near the real plant takes over and
// how far away the picture sinks into the ground.
uniform sampler2D sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform float cutoff = 0.4;
uniform float variety = 0.16;
uniform float softness = 0.8;
uniform float sway = 0.012;
uniform bool shadow_only = false;
global uniform float plant_reach; // Set by the graphics quality.
const float BLEND = 6.0;
const vec2 TILES = vec2(4.0, 2.0);
varying float shown;
varying float rise;
varying float pick;
varying flat vec2 tile;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	tile = vec2(mod(INSTANCE_CUSTOM.x, TILES.x), floor(INSTANCE_CUSTOM.x / TILES.x));
	pick = fract(sin(dot(root.xz, vec2(12.99, 78.23))) * 43758.5);
	rise = clamp(VERTEX.y, 0.0, 1.0);
	shown = 0.0;
	if (!shadow_only) {
		float away = distance(root.xz, CAMERA_POSITION_WORLD.xz);
		float reach = INSTANCE_CUSTOM.y * plant_reach;
		shown = 1.0 - smoothstep(reach - BLEND, reach + BLEND, away);
		// Far off, trees stand behind trees: fewer and slightly bigger ones look the same.
		float thin = smoothstep(110.0, 300.0, away) * 0.55;
		VERTEX *= (1.0 - smoothstep(-0.06, 0.0, thin - pick)) * (1.0 + 0.35 * thin);
		VERTEX *= shown >= 1.0 ? 0.0 : 1.0 - smoothstep(INSTANCE_CUSTOM.z * 0.8, INSTANCE_CUSTOM.z, away);
		float gust = sin(TIME * 1.1 + root.x * 0.07 + root.z * 0.05) + 0.5 * sin(TIME * 2.7 + pick * 6.28 + VERTEX.x * 5.0);
		VERTEX.xz += vec2(0.8, 0.45) * gust * sway * rise * rise;
	}
	NORMAL = normalize(mix(NORMAL, normalize(VERTEX - vec3(0.0, 0.30, 0.0)), softness));
}

void fragment() {
	if (shown > 0.0 && shown < 1.0) {
		float grain = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
		if (grain < shown) {
			discard;
		}
	}
	vec4 texel = texture(sheet, (tile + clamp(UV, 0.006, 0.994)) / TILES);
	vec3 tone = texel.rgb * (1.0 + variety * (pick - 0.5) * vec3(2.2, 1.0, 0.4));
	ALBEDO = tone * (0.72 + 0.28 * rise);
	ALPHA = texel.a;
	ALPHA_SCISSOR_THRESHOLD = cutoff;
	ROUGHNESS = 1.0;
	BACKLIGHT = tone * 0.45;
	NORMAL = normalize(FRONT_FACING ? NORMAL : -NORMAL);
}
