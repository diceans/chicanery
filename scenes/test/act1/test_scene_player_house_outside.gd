extends Node2D
@export var ally: Resource = null

const DISENGAGE_TILES := 1

const ELIZYKA_LINES: Array[String] = [
	"6 7, man. 6 7.",
	"Hapi hapi haapi.",
	"He really said, \"No one takes my period\". Tuff, right?",
	"I just saw a mute guy swear yesterday.",
	"My mom was a hamster and my dad was a dumpster."
]

# Initializes the overworld scene, clears defeated enemies by their home tile, and puts AE back on the
# tile the enemy was on after a win, or a tile away from it after disengaging.
func _ready() -> void:
	$AePlaceholder/Dialogue.hide()
	TileManager.interaction_triggered.connect(_on_interaction_triggered)
	# A missing spawnpoint only leaves Elizyka where she was placed; the enemy cleanup below must still run.
	var ally_spawnpoint: Variant = spawnpoint(ally)
	if ally_spawnpoint is Vector2:
		$Elizyka.position = ally_spawnpoint
	# Elizyka owns her tile, so AE can't walk into her and can talk to her while facing her.
	TileManager.register.call_deferred($Elizyka, TileManager.Kind.INTERACTABLE)
	var returning_from_battle: bool = State.return_player_to_enemy
	State.return_player_to_enemy = false
	var disengaged: bool = State.disengaged_from_enemy
	State.disengaged_from_enemy = false

	var player := get_node_or_null("AePlaceholder") as Node2D
	var found_active_enemy := false
	if (returning_from_battle or disengaged) and player == null:
		push_error("Outside scene is missing AePlaceholder")
		return
	if disengaged:
		_place_after_disengage(player)
	elif returning_from_battle:
		# AE takes the tile the defeated enemy was standing on when the battle started.
		TileManager.place_on_tile(player, State.encounter_tile)

	for enemy: Node2D in get_tree().get_nodes_in_group("world_enemies"):
		if State.defeated_enemy_tiles.has(enemy.home_tile):
			if returning_from_battle and enemy.home_tile == State.active_enemy_tile:
				found_active_enemy = true
			enemy.queue_free()

	State.active_enemy_id = &""
	State.active_enemy_tile = Vector2i.ZERO
	State.encounter_tile = Vector2i.ZERO
	State.active_encounter_enemies = []

	if returning_from_battle and not found_active_enemy:
		push_error("Could not find the enemy from the completed battle")

# Places AE after the party disengages: starting from the tile AE was on when the encounter started
# (next to the enemy), AE moves DISENGAGE_TILES tiles back the opposite way to the direction it was
# facing, which is away from the enemy. Facing right means x + 1, so going back is x - 1, and so on.
# If a wall is in the way, AE stays on the tile it was on, next to the enemy.
func _place_after_disengage(player: Node2D) -> void:
	var away := Vector2i(-State.player_direction) * DISENGAGE_TILES
	TileManager.place_on_tile(player, State.player_tile)
	if player is CharacterBody2D and player.test_move(player.global_transform, Vector2(away) * TileManager.TILE_SIZE):
		return
	TileManager.place_on_tile(player, State.player_tile + away)

# Chooses a random spawn point from the ally resource so Elizyka appears in a valid starting position.
func spawnpoint(ally_resource: Resource) -> Variant:
	if ally_resource == null:
		push_error("Cannot choose a spawnpoint: no ally resource is assigned")
		return null

	var spawnpoints: Variant = ally_resource.get("spawnpoints")
	if not spawnpoints is Array or spawnpoints.is_empty():
		push_error("Cannot choose a spawnpoint: ally resource has no spawnpoints")
		return null

	var spawn: Variant = spawnpoints.pick_random()
	if not spawn is Vector2:
		push_error("Cannot choose a spawnpoint: ally spawnpoints must contain Vector2 values")
		return null
	return spawn


# Shows the dialogue box with the provided text so narrative or interaction prompts appear in the world scene.
# AE can't walk while it's open.
func display_text(text):
	$AePlaceholder/Dialogue.show()
	$AePlaceholder/Dialogue/Message.text = text
	$AePlaceholder.can_move = false


# Closes the dialogue box and lets AE walk again.
func hide_text() -> void:
	$AePlaceholder/Dialogue.hide()
	$AePlaceholder.can_move = true


# The tile manager reports that AE pressed interact while facing an adjacent NPC or interactable.
func _on_interaction_triggered(target: Node2D, _player: Node2D) -> void:
	if target == $Elizyka:
		display_text(ELIZYKA_LINES.pick_random())
		return
	var lines: Variant = target.get("dialogue_lines")
	if lines is Array and not lines.is_empty():
		display_text(lines.pick_random())


# Dismisses dialogue boxes with the accept key, and talks to whoever AE is facing with Z.
# The pause menu opens from _unhandled_input, so marking C as handled here keeps it shut while
# a dialogue is open.
func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return

	if $AePlaceholder/Dialogue.visible:
		if event.is_action_pressed("ui_accept") or event.is_action_pressed("interact"):
			get_viewport().set_input_as_handled()
			hide_text()
		elif event.is_action_pressed("open_pause_menu"):
			get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("interact") and TileManager.interact($AePlaceholder, $AePlaceholder.ae_direction):
		get_viewport().set_input_as_handled()
