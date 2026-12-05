class_name AE
extends CharacterBody2D

# Stores the last non-zero walking direction so the animation states know which sprite to display,
# and which adjacent tile AE is facing when interact is pressed.
var ae_direction: Vector2
# Where AE stands while still, or where it is stepping from mid-step. A cancelled step puts AE back here.
var tile_position: Vector2
# False while a dialogue box is open, so AE stays put until it is dismissed.
var can_move: bool = true

func _ready() -> void:
	# Deferred so the scene can move AE first (back from a battle, or after disengaging).
	_claim_tile.call_deferred()

# Takes AE's tile in the tile manager, centred on it, so every step lands on the next tile's centre.
func _claim_tile() -> void:
	TileManager.register(self, TileManager.Kind.PLAYER, true)
	tile_position = global_position
