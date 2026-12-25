extends Node3D

# Mapped small roads. They sit a little below the main asphalt so joins stay clean.
const ASPHALT := preload("res://assets/environment/first_pickup/asphalt_02_diff_1k.jpg")
const GRAVEL := preload("res://assets/environment/first_pickup/gravel_road_diff_1k.jpg")
const SKIRT := 0.75


func build(world: Node3D) -> void:
	var layout = world.layout
	var paved: SurfaceTool = world.branch_surface(ASPHALT, Color("cdbfae"), 3.0)
	var dirt: SurfaceTool = world.branch_surface(GRAVEL, Color("d9bd98"), 2.4)
	var verge: SurfaceTool = world.branch_surface(GRAVEL, Color("c4a37c"), 2.0)
	var corners := {}
	for lane: Dictionary in layout.lanes:
		var points: PackedVector3Array = lane.points
		var top: SurfaceTool = dirt if lane.dirt else paved
		for i in range(points.size() - 1):
			var a := edges(layout, lane, i)
			var b := edges(layout, lane, i + 1)
			world.quad(top, a[1], a[2], b[2], b[1])
			world.quad(verge, a[0], a[1], b[1], b[0])
			world.quad(verge, a[2], a[3], b[3], b[2])
		for end in 2:
			if lane.joins[end] < 0:
				var tip := points[0] if end == 0 else points[-1]
				corners[Vector2i(roundi(tip.x), roundi(tip.z))] = [tip, top]
	# A disc rounds off every junction and lane end.
	for corner: Array in corners.values():
		var centre: Vector3 = corner[0] - Vector3.UP * 0.004
		for k in 14:
			var a := TAU * k / 14.0
			var b := TAU * (k + 1) / 14.0
			var top: SurfaceTool = corner[1]
			var radius: float = layout.LANE_HALF_WIDTH + 0.35
			top.add_vertex(centre)
			top.add_vertex(centre + Vector3(cos(a), 0, sin(a)) * radius)
			top.add_vertex(centre + Vector3(cos(b), 0, sin(b)) * radius)
	world.finish(paved, "LaneRoads", 0.92)
	world.finish(dirt, "DirtLanes", 0.68)
	world.finish(verge, "LaneVerges", 0.6)


# Outer skirt, two road edges and outer skirt. Lanes flare where they meet the loop.
func edges(layout: RefCounted, lane: Dictionary, i: int) -> PackedVector3Array:
	var points: PackedVector3Array = lane.points
	var across: Vector3 = layout.lateral(points, i, false)
	var half: float = layout.LANE_HALF_WIDTH + 0.16 * sin(points[i].x * 0.31 + points[i].z * 0.23)
	if lane.joins[0] >= 0:
		half += 1.6 * (1.0 - smoothstep(1.0, 5.0, i))
	if lane.joins[1] >= 0:
		half += 1.6 * (1.0 - smoothstep(1.0, 5.0, points.size() - 1 - i))
	var drop := Vector3.UP * 0.26
	return PackedVector3Array([points[i] - across * (half + SKIRT) - drop, points[i] - across * half, points[i] + across * half, points[i] + across * (half + SKIRT) - drop])
