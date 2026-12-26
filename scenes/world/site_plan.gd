extends RefCounted

# Plots beside the loop, kept clear of homes, plants and shops. Ring sample,
# side (+1 is left of increasing samples), width along the road and depth.
# Positions follow the real places as closely as free ground allows.
const LIST: Array[Dictionary] = [
	{"id": "dealer", "ring": 1569, "side": 1, "width": 50.0, "depth": 116.0},
	{"id": "petrol_nh66_north", "ring": 1944, "side": 1, "width": 30.0, "depth": 20.0},
	{"id": "petrol_nh66_south", "ring": 1722, "side": -1, "width": 30.0, "depth": 20.0},
	{"id": "petrol_pallana", "ring": 677, "side": 1, "width": 28.0, "depth": 19.0},
	{"id": "restaurant", "ring": 1976, "side": -1, "width": 30.0, "depth": 22.0},
	{"id": "memorial", "ring": 466, "side": -1, "width": 24.0, "depth": 22.0},
	{"id": "church", "ring": 1066, "side": -1, "width": 22.0, "depth": 22.0},
	{"id": "mosque", "ring": 1532, "side": -1, "width": 24.0, "depth": 24.0},
	{"id": "temple", "ring": 1260, "side": -1, "width": 27.0, "depth": 27.0},
	{"id": "fish_market", "ring": 1522, "side": 1, "width": 20.0, "depth": 13.0},
]


# Each frame has +Z toward the road, X along it, and its origin where the
# shoulder ends, at ground level.
static func plots(layout: RefCounted) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry in LIST:
		var i: int = entry.ring
		var away: Vector3 = layout.lateral(layout.ring, i, true) * entry.side
		var foot: Vector3 = layout.ring[i] + away * (layout.widths[i] + 0.9)
		foot.y = -0.18
		var frame := Transform3D(Basis(Vector3.UP.cross(-away), Vector3.UP, -away), foot)
		var site := entry.duplicate()
		site.frame = frame
		site.inverse = frame.affine_inverse()
		result.append(site)
	return result
