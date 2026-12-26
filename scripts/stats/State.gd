extends Node

# The allies in the party, in index order. Holding the resource files here keeps each ally's current WN
# between battles, since a resource nothing references is unloaded and would reload at full WN.
var party: Array[Resource] = [
	preload("uid://8lowfpg14anh"), # Æ
	preload("uid://oi1t5i1w1js0"), # Elizyka
	preload("uid://dsvv055wb0vsq"), # Klêtzt
	preload("uid://dkvv0kbdmpvjs"), # Wilseffn
]
var return_player_to_enemy = false
var active_enemy_id: StringName = &""
# The tile the fought enemy was placed on in the scene (its home tile). It never changes, even if the
# enemy walks, so it identifies that enemy when the overworld reloads.
var active_enemy_tile: Vector2i = Vector2i.ZERO
# The tile the fought enemy was standing on when the encounter started; AE goes here after a win.
var encounter_tile: Vector2i = Vector2i.ZERO
# The enemies (.tres resources) in the encounter being fought, from the touched enemy's encounter_enemies.
var active_encounter_enemies: Array[Resource] = []
# Home tiles of defeated enemies, so they stay gone when the overworld reloads.
var defeated_enemy_tiles: Dictionary = {}
# Set when the party leaves a battle by disengaging, so the outside scene puts AE back near that enemy.
var disengaged_from_enemy = false
# The tile AE was on and the direction AE was facing when the encounter started.
var player_tile: Vector2i = Vector2i.ZERO
var player_direction: Vector2 = Vector2.ZERO
# The spawn point (a Marker2D's name) AE arrives at in the next scene, set by the door AE went through.
# Empty means AE's default position in that scene.
var next_spawn: StringName = &""
# The DEBRIS article. Its quantity is how much DEBRIS the party has: the "DEBRIS" droppings won in battle, listed in
# the pause menu's articles and spent at the recycling room's machine. Held here so the count isn't unloaded.
var debris_article: Resource = preload("uid://caens2p3fnyu4")
# How many Kovres (money) the party has, shown in the pause menu's overview.
var kovres: int = 0
# The other named droppings Æ owns ({name: how many}), added to from each won battle's enemies' droppings.
var droppings: Dictionary = {}
# Articles picked up off the map ("scene path:node path" keys), so they stay gone when the scene reloads.
var collected_articles: Dictionary = {}
