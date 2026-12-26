shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled, skip_vertex_transform;

// Lamps seen from afar: a soft halo facing the viewer, or a pool on the ground.
// INSTANCE_CUSTOM: 1 for a pool, size, strength, and a number of its own.
uniform float lit = 0.0;
varying float strength;
varying float pool;

void vertex() {
	vec3 middle = MODEL_MATRIX[3].xyz;
	pool = INSTANCE_CUSTOM.x;
	float away = distance(middle, CAMERA_POSITION_WORLD);
	strength = lit * INSTANCE_CUSTOM.z * (1.0 - smoothstep(mix(320.0, 120.0, pool), mix(520.0, 170.0, pool), away));
	vec3 at;
	if (pool > 0.5) {
		at = (VIEW_MATRIX * vec4(middle + (MODEL_MATRIX * vec4(VERTEX.x, 0.0, VERTEX.y, 0.0)).xyz * INSTANCE_CUSTOM.y, 1.0)).xyz;
	} else {
		// Far lamps shrink less, as bright points do to the eye.
		float grown = INSTANCE_CUSTOM.y * (1.0 + away * 0.006);
		at = (VIEW_MATRIX * vec4(middle, 1.0)).xyz + vec3(VERTEX.xy * grown, min(0.6, away * 0.1));
	}
	VERTEX = strength > 0.001 ? at : vec3(0.0, 0.0, 10.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float reach = clamp(1.0 - length(UV - 0.5) * 2.0, 0.0, 1.0);
	float soft = reach * reach;
	float core = smoothstep(0.86, 0.95, reach) * (1.0 - pool);
	ALBEDO = COLOR.rgb * (soft * mix(0.42, 0.3, pool) + core * 1.3) * strength;
}
