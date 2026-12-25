shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, world_vertex_coords;

uniform vec3 car_position;
uniform float intensity;
varying float opacity;

void vertex() {
	vec3 center = MODEL_MATRIX[3].xyz;
	vec3 delta = VERTEX - center;
	VERTEX = center + INV_VIEW_MATRIX[0].xyz * delta.x + vec3(0.11, 1.0, 0.0) * delta.y;
	float distance_to_car = length(center.xz - car_position.xz);
	opacity = smoothstep(2.25, 2.7, distance_to_car) * (1.0 - smoothstep(12.0, 19.0, distance_to_car));
	opacity *= smoothstep(1.0, 2.5, distance(center, CAMERA_POSITION_WORLD));
}

void fragment() {
	ALBEDO = vec3(0.73, 0.81, 0.9);
	ALPHA = intensity * opacity * 0.38 * (1.0 - abs(UV.y * 2.0 - 1.0));
}
