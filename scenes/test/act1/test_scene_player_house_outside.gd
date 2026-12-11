extends Node2D
@export var ally: Resource = null

const DISENGAGE_TILES := 1

# The conversation Elizyka has at the spot she spawned at, from the ally's spawnpoints_dialogues:
# {speaker info: message} in the order the lines are said, where the speaker info is {name: portrait}.
var elizyka_dialogue: Dictionary = {}
# The conversation on screen, as [portrait, message] pairs, and which of them is showing.
var conversation: Array = []
var conversation_index: int = 0

# Initializes the overworld scene, clears defeated enemies by their home tile, and puts AE back on the
# tile the enemy was on after a win, or a tile away from it after disengaging.
func _ready() -> void:
	$AePlaceholder/Dialogue.hide()
	# The textbox (for plain messages like pickups) sits where the dialogue box does, with the same size.
	# (Copying offsets rather than size, since the anchors would override a size set here.)
	for side in ["offset_left", "offset_top", "offset_right", "offset_bottom"]:
		$AePlaceholder/Textbox.set(side, $AePlaceholder/Dialogue.get(side))
	$AePlaceholder/Textbox.hide()
	TileManager.interaction_triggered.connect(_on_interaction_triggered)
	# A missing spawnpoint only leaves Elizyka where she was placed; the enemy cleanup below must still run.
	var ally_spawnpoint: Variant = spawnpoint(ally)
	if ally_spawnpoint is Vector2:
		$Elizyka.position = ally_spawnpoint
		# The spot she's at decides what she talks about.
		elizyka_dialogue = ally.spawnpoints_dialogues[ally_spawnpoint]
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

# Chooses a random spawn point for Elizyka: a random coordinate key of the ally's spawnpoints_dialogues.
# Its value is the conversation she has at that spot.
func spawnpoint(ally_resource: Resource) -> Variant:
	if ally_resource == null:
		push_error("Cannot choose a spawnpoint: no ally resource is assigned")
		return null

	var spawnpoints: Variant = ally_resource.get("spawnpoints_dialogues")
	if not spawnpoints is Dictionary or spawnpoints.is_empty():
		push_error("Cannot choose a spawnpoint: ally resource has no spawnpoints_dialogues")
		return null

	var spawn: Variant = spawnpoints.keys().pick_random()
	if not spawn is Vector2:
		push_error("Cannot choose a spawnpoint: spawnpoints_dialogues keys must be Vector2 coordinates")
		return null
	if not spawnpoints[spawn] is Dictionary:
		push_error("Cannot choose a spawnpoint: the dialogue at %s must be a dictionary" % spawn)
		return null
	return spawn

# Starts a conversation from a dialogue dictionary: {speaker info: message}, where the speaker info is
# {name: portrait}. Each line shows the speaker's portrait and the message; interact or accept goes to
# the next line, and the box closes after the last one.
func start_conversation(dialogue: Dictionary) -> void:
	conversation = []
	for speaker_info in dialogue:
		var portrait: Texture2D = null
		if speaker_info is Dictionary and not speaker_info.is_empty():
			portrait = speaker_info.values()[0] as Texture2D
		else:
			push_error("Dialogue line \"%s\" has no {name: portrait} speaker info" % dialogue[speaker_info])
		conversation.append([portrait, str(dialogue[speaker_info])])
	conversation_index = 0
	if conversation.is_empty():
		return
	_show_conversation_line()

# Shows the current line of the conversation: its speaker's portrait and its message.
func _show_conversation_line() -> void:
	var line: Array = conversation[conversation_index]
	display_text(line[1], line[0])

# Moves the conversation to its next line, or closes the box after the last one.
func _advance_conversation() -> void:
	conversation_index += 1
	if conversation_index < conversation.size():
		_show_conversation_line()
		return
	conversation = []
	hide_text()


# Shows the dialogue box with the provided text so narrative or interaction prompts appear in the world scene.
# The portrait goes in the box's Portrait slot, which keeps its size in the scene; without one the slot is
# hidden. AE can't walk while it's open.
func display_text(text, portrait: Texture2D = null):
	$AePlaceholder/Dialogue.show()
	$AePlaceholder/Dialogue/Message.text = text
	$AePlaceholder/Dialogue/Portrait.texture = portrait
	$AePlaceholder/Dialogue/Portrait.visible = portrait != null
	$AePlaceholder.can_move = false


# Shows the textbox with a plain message (no speaker), such as an article being picked up. AE can't walk
# while it's open; accept or interact closes it.
func display_textbox(text: String) -> void:
	$AePlaceholder/Textbox/Message.text = text
	$AePlaceholder/Textbox.show()
	$AePlaceholder.can_move = false


# Closes the dialogue box and the textbox and lets AE walk again.
func hide_text() -> void:
	$AePlaceholder/Dialogue.hide()
	$AePlaceholder/Textbox.hide()
	$AePlaceholder.can_move = true


# The tile manager reports that AE pressed interact while facing an adjacent NPC or interactable.
func _on_interaction_triggered(target: Node2D, _player: Node2D) -> void:
	if target == $Elizyka:
		start_conversation(elizyka_dialogue)
		return
	var lines: Variant = target.get("dialogue_lines")
	if lines is Array and not lines.is_empty():
		display_text(lines.pick_random())


# Moves a conversation on (or dismisses a dialogue box) with the accept key, and talks to whoever AE is facing with Z.
# The pause menu opens from _unhandled_input, so marking C as handled here keeps it shut while
# a dialogue is open.
func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return

	if $AePlaceholder/Dialogue.visible or $AePlaceholder/Textbox.visible:
		if event.is_action_pressed("ui_accept") or event.is_action_pressed("interact"):
			get_viewport().set_input_as_handled()
			if conversation.is_empty():
				hide_text()
			else:
				_advance_conversation()
		elif event.is_action_pressed("open_pause_menu"):
			get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("interact") and TileManager.interact($AePlaceholder, $AePlaceholder.ae_direction):
		get_viewport().set_input_as_handled()
