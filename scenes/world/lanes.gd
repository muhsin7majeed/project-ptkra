extends Node3D

# Mapped small roads. Each stops at the edge of the road it joins.
const ASPHALT := preload("res://assets/environment/first_pickup/asphalt_02_diff_1k.jpg")
const GRAVEL := preload("res://assets/environment/first_pickup/gravel_road_diff_1k.jpg")
const SKIRT := 0.75


func build(world: Node3D) -> void:
	var layout = world.layout
	var paved: SurfaceTool = world.branch_surface(ASPHALT, Color("cdbfae"), 3.0)
	var dirt: SurfaceTool = world.branch_surface(GRAVEL, Color("d9bd98"), 2.4)
	var verge: SurfaceTool = world.branch_surface(GRAVEL, Color("c4a37c"), 2.0)
	var corners := {}
	var cutter: RefCounted = world.cutter
	# Asphalt first, so earth lanes stop at its edge.
	var order: Array = layout.lanes.filter(func(lane: Dictionary) -> bool: return not lane.dirt) + layout.lanes.filter(func(lane: Dictionary) -> bool: return lane.dirt)
	for number in order.size():
		var lane: Dictionary = order[number]
		var road := 100 + number
		var points: PackedVector3Array = lane.points
		var top: SurfaceTool = dirt if lane.dirt else paved
		var strips: Array[Array] = []
		for i in range(points.size() - 1):
			var a := edges(layout, lane, i)
			var b := edges(layout, lane, i + 1)
			var strip: Array[Vector3] = [a[1], a[2], b[2], b[1]]
			cutter.lay(top, road, strip)
			strips.append(strip)
			world.skirts.append([verge, road, [a[0], a[1], b[1], b[0]] as Array[Vector3]])
			world.skirts.append([verge, road, [a[2], a[3], b[3], b[2]] as Array[Vector3]])
		for strip: Array[Vector3] in strips:
			cutter.claim(road, strip)
		for end in 2:
			if lane.joins[end] < 0:
				var tip := points[0] if end == 0 else points[-1]
				corners[Vector2i(roundi(tip.x), roundi(tip.z))] = [tip, top]
	# A disc rounds off every junction and lane end.
	for corner: Array in corners.values():
		var centre: Vector3 = corner[0]
		for k in 14:
			var a := TAU * k / 14.0
			var b := TAU * (k + 1) / 14.0
			var top: SurfaceTool = corner[1]
			var radius: float = layout.LANE_HALF_WIDTH + 0.35
			var from := centre + Vector3(cos(a), 0, sin(a)) * radius
			var to := centre + Vector3(cos(b), 0, sin(b)) * radius
			cutter.lay(top, -1, [centre, from, to, to] as Array[Vector3])
	world.finish(paved, "LaneRoads", 0.92)
	world.finish(dirt, "DirtLanes", 0.68)
	world.lay_skirts(verge)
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
