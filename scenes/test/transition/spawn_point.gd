extends Marker2D

# Where AE arrives when coming into this scene through a door whose target_spawn is this node's name.
# AE is put on the tile this marker is on, facing `facing`. Keep it at least a tile away from any door's
# trigger area, or AE would go straight back through it.

@export var facing: Vector2 = Vector2.DOWN
