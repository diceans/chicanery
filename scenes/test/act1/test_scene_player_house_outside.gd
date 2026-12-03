extends Node2D
@export var ally: Resource = null

var player_near_elizyka: bool = false
# Matches tile_size in AE's walk state, so AE stays on the movement grid after disengaging.
const TILE_SIZE := 120
const DISENGAGE_TILES := 1

const ELIZYKA_LINES: Array[String] = [
	"6 7, man. 6 7.",
	"Hapi hapi haapi.",
	"He really said, \"No one takes my period\". Tuff, right?",
	"I just saw a mute guy swear yesterday.",
	"My mom was a hamster and my dad was a dumpster."
]

# Initializes the overworld scene, clears defeated enemies by their world-space position, and restores the player to the exact enemy location after battle.
func _ready() -> void:
	$AePlaceholder/Dialogue.hide()
	# A missing spawnpoint only leaves Elizyka where she was placed; the enemy cleanup below must still run.
	var ally_spawnpoint: Variant = spawnpoint(ally)
	if ally_spawnpoint is Vector2:
		$Elizyka.position = ally_spawnpoint
	var returning_from_battle: bool = State.return_player_to_enemy
	State.return_player_to_enemy = false
	var disengaged: bool = State.disengaged_from_enemy
	State.disengaged_from_enemy = false

	var player := get_node_or_null("AePlaceholder") as Node2D
	var active_position: Vector2 = State.active_enemy_position
	var found_active_enemy := false
	if (returning_from_battle or disengaged) and player == null:
		push_error("Outside scene is missing AePlaceholder")
		return
	if disengaged:
		player.global_position = _disengage_position(player)

	for enemy: Node2D in get_tree().get_nodes_in_group("world_enemies"):
		var enemy_position: Vector2 = enemy.global_position
		if State.defeated_enemy_positions.has(enemy_position):
			if returning_from_battle and enemy_position == active_position:
				player.global_position = enemy.global_position
				found_active_enemy = true
			enemy.queue_free()

	State.active_enemy_id = &""
	State.active_enemy_position = Vector2.ZERO
	State.active_encounter_enemies = []

	if returning_from_battle and not found_active_enemy:
		push_error("Could not find the enemy from the completed battle")

# Works out where AE lands after the party disengages: starting from the tile AE stepped from when
# it touched the enemy, AE moves DISENGAGE_TILES tiles back the opposite way to its last movement,
# which is away from the enemy. Walking right adds to x, so going back takes from x, and so on.
# If a wall is in the way, AE stays on the tile it stepped from, which is still outside the enemy's reach.
func _disengage_position(player: Node2D) -> Vector2:
	var origin: Vector2 = State.player_tile_position
	var away: Vector2 = - State.player_direction * TILE_SIZE * DISENGAGE_TILES
	var origin_transform := Transform2D(player.global_rotation, origin)
	if player is CharacterBody2D and player.test_move(origin_transform, away):
		return origin
	return origin + away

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
func display_text(text):
	$AePlaceholder/Dialogue.show()
	$AePlaceholder/Dialogue/Message.text = text


# Tracks whether the player is close enough to Elizyka to interact with her.
func _on_elizyka_body_entered(body: Node2D) -> void:
	if body.name == "AePlaceholder":
		player_near_elizyka = true


# Clears the interaction state when the player moves away from Elizyka.
func _on_elizyka_body_exited(body: Node2D) -> void:
	if body.name == "AePlaceholder":
		player_near_elizyka = false
		$AePlaceholder/Dialogue.hide()


# Dismisses dialogue boxes with the accept key, and talks to Elizyka with Z when the player is near her.
# The pause menu opens from _unhandled_input, so marking C as handled here keeps it shut while
# Elizyka's dialogue is open.
func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return

	if $AePlaceholder/Dialogue.visible:
		if event.is_action_pressed("ui_accept") or event.is_action_pressed("interact"):
			get_viewport().set_input_as_handled()
			$AePlaceholder/Dialogue.hide()
		elif event.is_action_pressed("open_pause_menu"):
			get_viewport().set_input_as_handled()
		return

	if player_near_elizyka and event.is_action_pressed("interact"):
		display_text(ELIZYKA_LINES.pick_random())
		get_viewport().set_input_as_handled()
