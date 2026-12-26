extends RefCounted

# Gives every patch of ground to one road only. The first road laid keeps it, and
# later ones are cut off at its edge, so no two surfaces share a place and flicker.
const CELL := 12.0
const LEVEL := 0.45 # Roads further apart than this pass over each other.

var cells := {}


# The ground under these four corners now belongs to this road. A piece folded
# over at a sharp bend holds only what its two triangles cover.
func claim(road: int, corners: Array[Vector3]) -> void:
	var flat := PackedVector2Array()
	var height := 0.0
	for corner in corners:
		flat.append(Vector2(corner.x, corner.z))
		height += corner.y * 0.25
	var bends := Vector2(INF, -INF)
	for k in 4:
		var bend := (flat[(k + 1) % 4] - flat[k]).cross(flat[(k + 2) % 4] - flat[(k + 1) % 4])
		bends = Vector2(minf(bends.x, bend), maxf(bends.y, bend))
	var shapes := [flat] if bends.x >= -0.00001 or bends.y <= 0.00001 else [PackedVector2Array([flat[0], flat[1], flat[2]]), PackedVector2Array([flat[0], flat[2], flat[3]])]
	for shape: PackedVector2Array in shapes:
		var hull := Geometry2D.convex_hull(shape)
		if hull.size() < 4:
			continue
		hull.remove_at(hull.size() - 1)
		var bounds := bounds_of(hull)
		var entry := [road, hull, bounds, height]
		for cell in cells_of(bounds):
			cells.get_or_add(cell, []).append(entry)


# Adds four corners to the mesh, minus what other roads hold. Triangles always
# face up: roads fold over themselves at sharp corners.
func lay(mesh: SurfaceTool, road: int, corners: Array[Vector3], tints: Array[Color] = [], uvs: Array[Vector2] = []) -> void:
	var bounds := Rect2(Vector2(corners[0].x, corners[0].z), Vector2.ZERO)
	for corner in corners:
		bounds = bounds.expand(Vector2(corner.x, corner.z))
	var height := (corners[0].y + corners[1].y + corners[2].y + corners[3].y) * 0.25
	var others: Array = []
	for cell in cells_of(bounds):
		for entry: Array in cells.get(cell, []):
			if entry[0] != road and absf(entry[3] - height) < LEVEL and bounds.intersects(entry[2]) and not entry in others:
				others.append(entry)
	for three: Array in [[0, 1, 2], [0, 2, 3]]:
		var triangle := PackedVector2Array()
		for k: int in three:
			triangle.append(Vector2(corners[k].x, corners[k].z))
		if others.is_empty():
			put(mesh, triangle, triangle, three, corners, tints, uvs)
			continue
		var pieces: Array[PackedVector2Array] = [triangle]
		for entry: Array in others:
			var kept: Array[PackedVector2Array] = []
			for piece in pieces:
				kept.append_array(Geometry2D.clip_polygons(piece, entry[1]))
			pieces = kept
		for piece in pieces:
			var indices := Geometry2D.triangulate_polygon(piece)
			if indices.is_empty() and piece.size() > 2:
				# Points almost on top of each other defeat it; go round without them.
				piece = tidy(piece)
				indices = Geometry2D.triangulate_polygon(piece)
			for i in range(0, indices.size(), 3):
				put(mesh, PackedVector2Array([piece[indices[i]], piece[indices[i + 1]], piece[indices[i + 2]]]), triangle, three, corners, tints, uvs)


# One triangle, with height, colour and texture place read off the whole one.
func put(mesh: SurfaceTool, points: PackedVector2Array, whole: PackedVector2Array, three: Array, corners: Array[Vector3], tints: Array[Color], uvs: Array[Vector2]) -> void:
	var turn := (points[1] - points[0]).cross(points[2] - points[0])
	if absf(turn) < 0.0004:
		return
	var span := (whole[1] - whole[0]).cross(whole[2] - whole[0])
	for k: int in ([0, 1, 2] if turn > 0.0 else [0, 2, 1]):
		var point := points[k]
		var b := (point - whole[0]).cross(whole[2] - whole[0]) / span
		var c := (whole[1] - whole[0]).cross(point - whole[0]) / span
		var a := 1.0 - b - c
		if not tints.is_empty():
			mesh.set_color(tints[three[0]] * a + tints[three[1]] * b + tints[three[2]] * c)
		if not uvs.is_empty():
			mesh.set_uv(uvs[three[0]] * a + uvs[three[1]] * b + uvs[three[2]] * c)
		mesh.add_vertex(Vector3(point.x, corners[three[0]].y * a + corners[three[1]].y * b + corners[three[2]].y * c, point.y))


func tidy(shape: PackedVector2Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for point in shape:
		if result.is_empty() or point.distance_to(result[-1]) > 0.004 and point.distance_to(result[0]) > 0.004:
			result.append(point)
	return result


func bounds_of(shape: PackedVector2Array) -> Rect2:
	var bounds := Rect2(shape[0], Vector2.ZERO)
	for point in shape:
		bounds = bounds.expand(point)
	return bounds


func cells_of(bounds: Rect2) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for x in range(floori(bounds.position.x / CELL), floori(bounds.end.x / CELL) + 1):
		for z in range(floori(bounds.position.y / CELL), floori(bounds.end.y / CELL) + 1):
			result.append(Vector2i(x, z))
	return result
