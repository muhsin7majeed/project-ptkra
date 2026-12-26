extends Node3D

# A low painted hump on each side road, just before it meets the main road.
const STRIPE := 0.55
const SLICES := 6
const YELLOW := Color("d9b03a")
const DARK := Color("3a3c3b")

var count := 0


func build(world: Node3D) -> void:
	var layout = world.layout
	var paint: StandardMaterial3D = world.paint(Color.WHITE)
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	var mesh: SurfaceTool = world.surface(paint)
	var roads: Array[Array] = [[layout.connector, layout.CONNECTOR_HALF_WIDTH]]
	var back: PackedVector3Array = layout.connector.duplicate()
	back.reverse()
	roads.append([back, layout.CONNECTOR_HALF_WIDTH])
	for road: Dictionary in layout.side_roads:
		roads.append([road.points, road.half_width])
	for lane: Dictionary in layout.lanes:
		for end in 2:
			if lane.joins[end] >= 0:
				var points: PackedVector3Array = lane.points.duplicate()
				if end == 1:
					points.reverse()
				roads.append([points, layout.LANE_HALF_WIDTH - 0.1])
	for road in roads:
		add_hump(world, mesh, road[0], road[1])
	world.finish(mesh, "SpeedHumps", 0.92)


func add_hump(world: Node3D, mesh: SurfaceTool, points: PackedVector3Array, half: float) -> void:
	var layout = world.layout
	for i in range(1, mini(points.size() - 4, 16)):
		var across: Vector3 = layout.lateral(points, i, false)
		if not [-1.0, 0.0, 1.0].all(func(side: float) -> bool: return outside(world, points[i] + across * side * half, 1.6)):
			continue
		if points[i].y > 0.3:
			return
		var along := across.cross(Vector3.UP)
		var pose := Transform3D(Basis(across, Vector3.UP, along), points[i])
		var stripes := maxi(2, roundi(half * 2.0 / STRIPE))
		for s in stripes:
			mesh.set_color(YELLOW if s % 2 == 0 else DARK)
			var x := -half + half * 2.0 * s / stripes
			var next := -half + half * 2.0 * (s + 1) / stripes
			for k in SLICES:
				var z: float = (float(k) / SLICES - 0.5) * layout.HUMP_LENGTH
				var far: float = (float(k + 1) / SLICES - 0.5) * layout.HUMP_LENGTH
				world.quad(mesh, pose * Vector3(x, layout.hump_shape(z) + 0.004, z), pose * Vector3(next, layout.hump_shape(z) + 0.004, z), pose * Vector3(next, layout.hump_shape(far) + 0.004, far), pose * Vector3(x, layout.hump_shape(far) + 0.004, far))
		layout.humps.get_or_add(Vector2i(floori(points[i].x / 12.0), floori(points[i].z / 12.0)), []).append(pose.affine_inverse())
		count += 1
		return


# Clear of the main road, its verge and any taxi bay beside it.
func outside(world: Node3D, point: Vector3, margin: float) -> bool:
	var layout = world.layout
	var i: int = layout.nearest_index(point)
	var from_middle: float = (point - layout.ring[i]).dot(layout.lateral(layout.ring, i, true))
	var room: float = layout.widths[i] + (world.fare_extension(i) if from_middle < 0.0 else 0.0)
	return absf(from_middle) > room + margin
