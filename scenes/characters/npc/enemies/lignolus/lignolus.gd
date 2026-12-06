extends CharacterBody2D

@export var enemy_id: StringName = &""
@export var encounter_enemies: Array[Resource] = []

# The tile this enemy is placed on in the scene. It stays the same even if the enemy walks, so it is
# how the overworld recognises this enemy after a battle.
var home_tile: Vector2i

# Adds the lignolus to the world-enemy group so outside-scene cleanup can target all active foes,
# and listens for the tile manager starting an encounter with it.
func _ready() -> void:
	add_to_group("world_enemies")
	home_tile = TileManager.tile_of(self)
	TileManager.encounter_triggered.connect(_on_encounter_triggered)
	# Deferred so defeated enemies are removed by the scene before they could claim a tile. The call is
	# made on this enemy, so it is dropped if the enemy was deleted first.
	_claim_tile.call_deferred()

# Takes this enemy's tile in the tile manager.
func _claim_tile() -> void:
	TileManager.register(self, TileManager.Kind.ENEMY)

# Starts a battle when the tile manager reports that the player and this lignolus tried to step into each
# other's tile, and stores its shared type ID for the battle, its home tile so it can be removed if
# defeated, and the tiles AE and it were on so AE can be put back afterwards.
func _on_encounter_triggered(enemy: Node2D, player: Node2D) -> void:
	if enemy != self:
		return
	if enemy_id.is_empty():
		push_error("Enemy %s is missing its unique enemy_id" % name)
		TileManager.encounter_started = false
		return

	State.active_enemy_id = enemy_id
	State.active_enemy_tile = home_tile
	State.encounter_tile = TileManager.standing_tile(self)
	State.active_encounter_enemies = encounter_enemies.duplicate()
	# Remember the tile AE is on and which way it was facing, in case the party disengages.
	State.player_tile = TileManager.standing_tile(player)
	if player is AE:
		State.player_direction = player.ae_direction
	# The blink plays, then the battle loads behind it.
	var scene_change_error = TransitionAnimation.change_scene("res://scenes/test/battle/battle.tscn")
	if scene_change_error != OK:
		State.active_enemy_id = &""
		State.active_enemy_tile = Vector2i.ZERO
		State.encounter_tile = Vector2i.ZERO
		TileManager.encounter_started = false
		push_error("Failed to load the battle scene: %s" % scene_change_error)
