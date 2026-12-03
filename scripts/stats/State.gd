extends Node

# The allies in the party, in id order. Holding the resource files here keeps each ally's current WN
# between battles, since a resource nothing references is unloaded and would reload at full WN.
var party: Array[Resource] = [
	preload("res://scripts/res/allies/ae.tres"),
	preload("res://scripts/res/allies/elizyka.tres"),
	preload("res://scripts/res/allies/kletzt.tres"),
	preload("res://scripts/res/allies/wilseffn.tres"),
]
var return_player_to_enemy = false
var active_enemy_id: StringName = &""
var active_enemy_position: Vector2 = Vector2.ZERO
# The enemies (.tres resources) in the encounter being fought, from the touched enemy's encounter_enemies.
var active_encounter_enemies: Array[Resource] = []
var defeated_enemy_positions: Dictionary = {}
# Set when the party leaves a battle by disengaging, so the outside scene puts AE back near that enemy.
var disengaged_from_enemy = false
# The tile AE was stepping from and the direction AE was moving when it touched the enemy.
var player_tile_position: Vector2 = Vector2.ZERO
var player_direction: Vector2 = Vector2.ZERO
