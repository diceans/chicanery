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
	_go_to_spawn()
	TileManager.register(self, TileManager.Kind.PLAYER, true)
	tile_position = global_position

# After coming through a door, moves AE to the spawn point the door named (State.next_spawn), facing the
# way the spawn point says. Without one, AE stays where the scene put it.
func _go_to_spawn() -> void:
	var spawn_name: StringName = State.next_spawn
	State.next_spawn = &""
	if spawn_name == &"" or owner == null:
		return
	var spawn := owner.find_child(String(spawn_name), true, false) as Node2D
	if spawn == null:
		push_warning("No spawn point named %s in %s" % [spawn_name, owner.scene_file_path])
		return
	var spawn_tile := Vector2i((spawn.global_position / TileManager.TILE_SIZE).floor())
	TileManager.place_on_tile(self, spawn_tile)
	var facing: Variant = spawn.get("facing")
	if facing is Vector2 and facing != Vector2.ZERO:
		ae_direction = facing
