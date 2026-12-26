extends Resource

# Saved positions for every plant and home. Rows hold MultiMesh transforms.
@export var stamp := ""
@export var near := {}
# Rows for the shared pictures: a transform and four facts about the plant.
@export var far := {}
@export var low := {}
@export var shade := {}
@export var homes: Array[Transform3D] = []
@export var home_kinds: PackedInt32Array = []
