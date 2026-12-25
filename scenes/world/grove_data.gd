extends Resource

# Saved positions for every plant and home. Rows hold MultiMesh transforms.
@export var stamp := ""
@export var near := {}
@export var far := {}
@export var homes: Array[Transform3D] = []
@export var home_kinds: PackedInt32Array = []
