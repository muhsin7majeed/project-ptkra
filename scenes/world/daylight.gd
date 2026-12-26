extends RefCounted

# The colours of the day, by how high the sun stands. Around sunset the sky by the
# sun and the sky opposite it differ: warm on one side, pink above the earth's own
# blue shadow on the other. After that comes the blue hour, then night.
const NAMES := ["glow", "far", "zenith", "lit", "shade", "sun", "ambient"]
const HEIGHTS := [-0.34, -0.17, -0.07, 0.03, 0.15, 0.36, 0.7]
const TABLE := {
	# Sky at the horizon by the sun.
	"glow": [Color("22345e"), Color("c0685c"), Color("ff7840"), Color("ff9a48"), Color("ffcb80"), Color("f3e2c6"), Color("d2e5eb")],
	# Sky at the horizon opposite the sun.
	"far": [Color("1b2a4e"), Color("3c4f86"), Color("8472a6"), Color("dc9fb0"), Color("d3c3d2"), Color("cfdfe9"), Color("d2e5eb")],
	"zenith": [Color("0a1430"), Color("1c2f68"), Color("3a5596"), Color("4f78b4"), Color("5490ca"), Color("4a88c8"), Color("427cbc")],
	# Clouds on their sunny and their shaded side.
	"lit": [Color("34436a"), Color("a3657c"), Color("ff8660"), Color("ffab70"), Color("ffe0b4"), Color("fff5e8"), Color("fffaf2")],
	"shade": [Color("151f3b"), Color("303a66"), Color("6a5a8c"), Color("957ca6"), Color("b3a2ba"), Color("b6bfd0"), Color("b2bfcd")],
	"sun": [Color("ff6a30"), Color("ff6a30"), Color("ff6a30"), Color("ff7e38"), Color("ffab58"), Color("ffdcaa"), Color("fff3dc")],
	"ambient": [Color("62719e"), Color("7583b8"), Color("9f90c4"), Color("bba0c4"), Color("b9b6da"), Color("a9c4ec"), Color("a9c6ee")],
}
const STRENGTH := [0.62, 0.72, 0.78, 0.74, 0.62, 0.58, 0.58]
# Mornings are softer and pinker than evenings.
const ROSE := Color("ffc0ac")


static func at(height: float, morning: bool) -> Dictionary:
	var step := 0
	while step < HEIGHTS.size() - 2 and height > HEIGHTS[step + 1]:
		step += 1
	var share := clampf(inverse_lerp(HEIGHTS[step], HEIGHTS[step + 1], height), 0.0, 1.0)
	var look := {"strength": lerpf(STRENGTH[step], STRENGTH[step + 1], share)}
	for name: String in NAMES:
		look[name] = (TABLE[name][step] as Color).lerp(TABLE[name][step + 1], share)
	if morning:
		var rose := 0.45 * (1.0 - smoothstep(0.0, 0.32, absf(height - 0.02)))
		look.glow = look.glow.lerp(ROSE, rose)
		look.lit = look.lit.lerp(ROSE, rose)
	return look
