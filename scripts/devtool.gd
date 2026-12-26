extends Node

# Developer shortcuts for testing. This script is an autoload (Devtool in project.godot), so it keeps
# running across scene changes. Nothing else in the game calls it; it drives State, the tile manager and
# the battle scene from the outside.
#
#   [5]  Reset the game to its initial state                       (overworld & combat)
#   [6]  Respawn every overworld enemy                             (overworld)
#   [7]  Teleport to home_1 (the house's first floor)              (overworld)
#   [8]  Teleport to the receptium (outside)                       (overworld)
#   [9]  Party lineup: Æ                                           (overworld)
#   [0]  Party lineup: Æ + Elizyka                                 (overworld)
#   [-]  Party lineup: Æ + Elizyka + Klêtzt                        (overworld)
#   [=]  Party lineup: Æ + Elizyka + Klêtzt + Wilseffn             (overworld)
#   [Backspace]  Test encounter where AE is standing               (overworld)
#   [T]  Fully restore the current party member's WN               (combat)
#   [Y]  Fully restore the current party member's MT               (combat)
#   [U]  Fully restore every party member's WN                     (overworld & combat)
#   [I]  Fully restore every party member's MT                     (overworld & combat)
#   [O]  Set the current party member's WN to 1                    (combat)
#   [P]  Reset the current encounter                               (combat)
#   [[]  Instant victory: every enemy is unalive                   (combat)
#   []]  Instant death: every party member is unalive              (combat)
#   [\]  Instant disengagement: every party member disengages      (combat)
#   [`]  Dev mode on/off. Turning it off brings all 4 party members back.
#   [R]  Show/hide the dev key list                                (anywhere)
#
# While dev mode is on, these keys can be listed on screen (see KEY_LIST), hidden when the game starts.
# [R] shows the list and hides it again; it stays hidden or shown when dev mode is switched off and on.
#
# The keys are read by their position on a US keyboard, so they stay in the same place on other layouts.
# Nothing happens while the game is paused (pause menu) or a blink transition is playing.

const BATTLE_SCENE := "res://scenes/test/battle/battle.tscn"
const HOME_1_SCENE := "res://scenes/test/act1/test_scene_player_house_first_floor.tscn"
const RECEPTIUM_SCENE := "res://scenes/test/act1/test_scene_player_house_outside.tscn"

const Articles := preload("res://scripts/stats/article_functions.gd")
# Resource holding the enemies the test encounter (Backspace) fights (up to 4). Editable in the Godot Inspector.
const TEST_ENCOUNTER_PATH := "uid://dk4awlk0phcp3"
const TEST_ENCOUNTER_ID := &"devtool_test_encounter"
# Winning a battle marks State.active_enemy_tile as defeated. No enemy is placed on this tile, so winning a
# test encounter can't remove a real enemy (and the entry is erased straight after anyway).
const TEST_ENCOUNTER_TILE := Vector2i(-100000, -100000)

const TOAST_SECONDS := 1.5

# Every dev key as [key, what it does, where it works], listed on screen while dev mode is on.
# Keep it in step with the list at the top of this file and with _input.
const KEY_LIST: Array = [
	["5", "Reset the game to its initial state", "overworld & combat"],
	["6", "Respawn every overworld enemy", "overworld"],
	["7", "Teleport to home_1 (the house's first floor)", "overworld"],
	["8", "Teleport to the receptium (outside)", "overworld"],
	["9", "Party lineup: Æ", "overworld"],
	["0", "Party lineup: Æ + Elizyka", "overworld"],
	["-", "Party lineup: Æ + Elizyka + Klêtzt", "overworld"],
	["=", "Party lineup: Æ + Elizyka + Klêtzt + Wilseffn", "overworld"],
	["Backspace", "Test encounter where AE is standing", "overworld"],
	["T", "Fully restore the current party member's WN", "combat"],
	["Y", "Fully restore the current party member's MT", "combat"],
	["U", "Fully restore every party member's WN", "overworld & combat"],
	["I", "Fully restore every party member's MT", "overworld & combat"],
	["O", "Set the current party member's WN to 1", "combat"],
	["P", "Reset the current encounter", "combat"],
	["[", "Instant victory: every enemy is unalive", "combat"],
	["]", "Instant death: every party member is unalive", "combat"],
	["\\", "Instant disengagement: every party member disengages", "combat"],
	["`", "Dev mode on/off (off brings all 4 party members back)", "anywhere"],
	["R", "Show/hide this list", "anywhere"],
]

# On in editor runs, off in exported builds; [`] switches it either way.
var dev_mode: bool = OS.has_feature("editor")

# All 4 allies in index order. Held here so an ally left out of the lineup keeps its resource (and WN) loaded.
var all_allies: Array[Resource] = []

# Each party member's stats when the current battle started, for [P]. Resource -> {stat: value}.
var _battle_start_stats: Dictionary = {}
# Set while a test encounter is being fought: {"scene", "tile", "direction"} of where AE was standing.
var _test_encounter: Dictionary = {}
# Where to put AE once the next overworld scene is ready: {"scene", "tile", "direction", "avoid_others"}.
var _place_player: Dictionary = {}
# Runs as soon as the next scene enters the tree, before its _ready. Used for changes that must wait until
# the old scene is gone, so an unfinished battle can't overwrite them while the blink plays.
var _on_next_scene: Callable = Callable()

var _toast_layer: CanvasLayer
var _mode_label: Label
var _toast_label: Label
var _toast_tween: Tween
var _key_list_label: Label
# Whether the key list is wanted on screen ([R] switches it). Starts hidden; only shows while dev mode is on.
var _key_list_shown: bool = false


func _ready() -> void:
	for ally_resource in State.party:
		all_allies.append(ally_resource)
	all_allies.sort_custom(func(a: Resource, b: Resource) -> bool: return a.index < b.index)
	get_tree().node_added.connect(_on_node_added)
	_build_overlay()


# --- Input ------------------------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var key_event := event as InputEventKey
	if key_event.ctrl_pressed or key_event.alt_pressed or key_event.meta_pressed:
		return
	var key := key_event.physical_keycode
	if key == KEY_QUOTELEFT:
		get_viewport().set_input_as_handled()
		_toggle_dev_mode()
		return
	if not dev_mode:
		return
	# [R] works even during a transition, since it only changes the overlay.
	if key == KEY_R:
		get_viewport().set_input_as_handled()
		_toggle_key_list()
		return
	if not _handles(key):
		return
	get_viewport().set_input_as_handled()
	if TransitionAnimation.is_transitioning:
		_toast("Busy: a transition is playing")
		return
	var battle := _battle()
	if battle != null and battle.has_meta(&"devtool_ending"):
		_toast("Busy: the encounter is ending")
		return
	match key:
		KEY_5: _reset_game()
		KEY_6: _respawn_enemies()
		KEY_7: _teleport(HOME_1_SCENE, "home_1")
		KEY_8: _teleport(RECEPTIUM_SCENE, "the receptium")
		KEY_9: _set_lineup(1)
		KEY_0: _set_lineup(2)
		KEY_MINUS: _set_lineup(3)
		KEY_EQUAL: _set_lineup(4)
		KEY_BACKSPACE: _start_test_encounter()
		KEY_T: _restore_current(true)
		KEY_Y: _restore_current(false)
		KEY_U: _restore_party(true)
		KEY_I: _restore_party(false)
		KEY_O: _set_current_wn_to_one()
		KEY_P: _reset_encounter()
		KEY_BRACKETLEFT: _instant_victory()
		KEY_BRACKETRIGHT: _instant_death()
		KEY_BACKSLASH: _instant_disengagement()

func _handles(key: Key) -> bool:
	return key in [KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0, KEY_MINUS, KEY_EQUAL, KEY_BACKSPACE,
		KEY_T, KEY_Y, KEY_U, KEY_I, KEY_O, KEY_P, KEY_BRACKETLEFT, KEY_BRACKETRIGHT, KEY_BACKSLASH]


# --- Where the game is --------------------------------------------------------------------------------

# The battle scene, if that's the current scene.
func _battle() -> Node:
	var scene := get_tree().current_scene
	if scene != null and scene.scene_file_path == BATTLE_SCENE:
		return scene
	return null

# AE in the current scene, if it is an overworld scene.
func _overworld_player() -> AE:
	var scene := get_tree().current_scene
	if scene == null or scene.scene_file_path == BATTLE_SCENE:
		return null
	return _find_player(scene)

func _find_player(scene: Node) -> AE:
	for node in scene.find_children("*", "CharacterBody2D", true, false):
		if node is AE:
			return node
	return null

func _require_overworld() -> AE:
	var player := _overworld_player()
	if player == null:
		_toast("Overworld only")
	return player

func _require_battle() -> Node:
	var battle := _battle()
	if battle == null:
		_toast("Combat only")
	return battle


# --- [5] Reset game -----------------------------------------------------------------------------------

# Goes back to the main scene with everything as it is when the game starts: State's variables (so every
# enemy is back and the lineup is all 4), and each ally's stats as saved in its .tres file.
func _reset_game() -> void:
	var main_scene := _main_scene_path()
	if _change_scene(main_scene) != OK:
		return
	_test_encounter = {}
	_place_player = {}
	_battle_start_stats = {}
	_on_next_scene = func() -> void:
		_reset_state()
		for ally_resource in all_allies:
			_reset_ally(ally_resource)
		TileManager.encounter_started = false
	_toast("Game reset")

func _main_scene_path() -> String:
	var main_scene: String = ProjectSettings.get_setting("application/run/main_scene", HOME_1_SCENE)
	if main_scene.begins_with("uid://"):
		var uid := ResourceUID.text_to_id(main_scene)
		if ResourceUID.has_id(uid):
			return ResourceUID.get_id_path(uid)
		return HOME_1_SCENE
	return main_scene

# Copies the starting value of every variable in State.gd back into State, from a fresh copy of the script. The
# DEBRIS is kept in its article instead, so that goes back to its starting quantity.
func _reset_state() -> void:
	var fresh: Node = State.get_script().new()
	for property in fresh.get_property_list():
		if property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			State.set(property["name"], fresh.get(property["name"]))
	fresh.free()
	Articles.reset_quantity(State.debris_article)

# Puts an ally's stats back to the values in its .tres file, read from disk rather than from the loaded copy.
func _reset_ally(ally_resource: Resource) -> void:
	var original := ResourceLoader.load(ally_resource.resource_path, "", ResourceLoader.CACHE_MODE_IGNORE)
	if original == null:
		push_error("Devtool: could not reload %s" % ally_resource.resource_path)
		return
	for property in original.get_property_list():
		if property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			ally_resource.set(property["name"], original.get(property["name"]))


# --- [6] Respawn enemies ------------------------------------------------------------------------------

# Forgets every defeated enemy. In the receptium the scene reloads so they reappear, with AE kept where
# it was (moved a tile if an enemy comes back on AE's tile).
func _respawn_enemies() -> void:
	var player := _require_overworld()
	if player == null:
		return
	State.defeated_enemy_tiles.clear()
	var scene_path := get_tree().current_scene.scene_file_path
	if scene_path != RECEPTIUM_SCENE:
		_toast("Enemies respawned")
		return
	var spot := _player_spot(player)
	if _change_scene(scene_path) != OK:
		return
	spot["avoid_others"] = true
	_place_player = spot
	_toast("Enemies respawned")


# --- [7] [8] Teleport ---------------------------------------------------------------------------------

func _teleport(scene_path: String, place_name: String) -> void:
	if _require_overworld() == null:
		return
	if _change_scene(scene_path) == OK:
		_toast("Teleported to %s" % place_name)


# --- [9] [0] [-] [=] Party lineup ---------------------------------------------------------------------

# The battle builds its party from State.party, so the lineup is the first `size` allies in index order.
func _set_lineup(size: int) -> void:
	if _require_overworld() == null:
		return
	State.party.assign(all_allies.slice(0, size))
	_toast("Lineup: %s" % _lineup_names())

func _lineup_names() -> String:
	var names: Array[String] = []
	for ally_resource in State.party:
		names.append(ally_resource.name)
	return " + ".join(names)


# --- [Backspace] Test encounter -----------------------------------------------------------------------

# Starts a battle against the enemies in TEST_ENCOUNTER_PATH. After a win or a disengagement, AE goes back to
# the scene, tile and facing it had when the encounter started; a loss sends the party home as usual.
func _start_test_encounter() -> void:
	var player := _require_overworld()
	if player == null:
		return
	var test_encounter := ResourceLoader.load(TEST_ENCOUNTER_PATH, "", ResourceLoader.CACHE_MODE_IGNORE) as TestEncounter
	if test_encounter == null:
		_toast("Could not load %s" % TEST_ENCOUNTER_PATH.get_file())
		return
	var lineup: Array[Resource] = []
	for enemy_resource in test_encounter.enemies:
		if enemy_resource != null:
			lineup.append(enemy_resource)
	if lineup.is_empty():
		_toast("No test encounter enemies set in %s" % TEST_ENCOUNTER_PATH.get_file())
		return
	var spot := _player_spot(player)
	if _change_scene(BATTLE_SCENE) != OK:
		return
	TileManager.encounter_started = true
	State.active_enemy_id = TEST_ENCOUNTER_ID
	State.active_enemy_tile = TEST_ENCOUNTER_TILE
	State.encounter_tile = spot["tile"]
	State.active_encounter_enemies = lineup
	State.player_tile = spot["tile"]
	State.player_direction = spot["direction"]
	_test_encounter = spot
	_toast("Test encounter")

# The scene, tile and facing of AE, so AE can be put back there later.
func _player_spot(player: AE) -> Dictionary:
	var tile: Vector2i = TileManager.standing_tile(player) if TileManager.is_registered(player) else TileManager.tile_of(player)
	return {
		"scene": get_tree().current_scene.scene_file_path,
		"tile": tile,
		"direction": player.ae_direction,
	}


# --- [T] [Y] [U] [I] [O] WN and MT --------------------------------------------------------------------

# Restores the current party member's WN (wn = true) or MT to full.
func _restore_current(wn: bool) -> void:
	var battle := _require_battle()
	if battle == null:
		return
	var member := _current_member(battle)
	if member.is_empty():
		_toast("No current party member")
		return
	if wn:
		_set_member_wn(battle, member, member["resource"].max_WN)
	else:
		member["resource"].current_MT = member["resource"].max_MT
		battle._update_ally_stats(member)
	_toast("%s: %s restored" % [member["resource"].name, "WN" if wn else "MT"])

# Restores every party member's WN (wn = true) or MT to full. In combat, unalive members come back into
# the fight; disengaged ones stay out.
func _restore_party(wn: bool) -> void:
	var battle := _battle()
	if battle == null and _overworld_player() == null:
		_toast("Overworld or combat only")
		return
	if battle == null:
		for ally_resource in State.party:
			if wn:
				ally_resource.current_WN = ally_resource.max_WN
			else:
				ally_resource.current_MT = ally_resource.max_MT
	else:
		for member in battle.party:
			if wn:
				_set_member_wn(battle, member, member["resource"].max_WN)
			else:
				member["resource"].current_MT = member["resource"].max_MT
				battle._update_ally_stats(member)
	_toast("Party %s restored" % ("WN" if wn else "MT"))

func _set_current_wn_to_one() -> void:
	var battle := _require_battle()
	if battle == null:
		return
	var member := _current_member(battle)
	if member.is_empty():
		_toast("No current party member")
		return
	_set_member_wn(battle, member, 1)
	_toast("%s: WN set to 1" % member["resource"].name)

# The party member whose turn it is, or during an enemy's turn the one the battle last worked on.
func _current_member(battle: Node) -> Dictionary:
	if not battle.acting_ally.is_empty():
		return battle.acting_ally
	return battle.active_ally

# Sets a party member's WN and updates its HUD. A disengaged member is left alone. An unalive member
# brought above 0 WN loses UNALIVE, so it is back in the fight and takes turns again.
func _set_member_wn(battle: Node, member: Dictionary, wn: float) -> void:
	if member["disengaged"]:
		return
	var ally_resource: Resource = member["resource"]
	var was_unalive: bool = ally_resource.current_WN <= 0
	ally_resource.current_WN = wn
	battle._update_ally_stats(member)
	if was_unalive and wn > 0:
		var previous: Dictionary = battle.active_ally
		battle._select_ally(member)
		battle._clear_ally_slot(false)
		battle._clear_ally_slot(true)
		battle.check_condition()
		if not previous.is_empty():
			battle._select_ally(previous)


# --- [P] Reset encounter ------------------------------------------------------------------------------

# Starts the current battle again with the same enemies, and the party's WN, MT and conditions as they
# were when it started.
func _reset_encounter() -> void:
	var battle := _require_battle()
	if battle == null:
		return
	if _change_scene(BATTLE_SCENE) != OK:
		return
	battle.set_process_input(false)
	var saved_stats := _battle_start_stats
	_on_next_scene = func() -> void:
		for ally_resource: Resource in saved_stats:
			for stat in saved_stats[ally_resource]:
				ally_resource.set(stat, saved_stats[ally_resource][stat])
	_toast("Encounter reset")

func _save_battle_start_stats() -> void:
	_battle_start_stats = {}
	for ally_resource in State.party:
		_battle_start_stats[ally_resource] = {
			"current_WN": ally_resource.current_WN,
			"current_MT": ally_resource.current_MT,
			"current_condition": ally_resource.current_condition.duplicate(),
			"turns": ally_resource.turns,
		}


# --- [[] []] [\] Instant outcomes ---------------------------------------------------------------------

# Every enemy still standing becomes unalive, and the battle is won.
func _instant_victory() -> void:
	var battle := _require_battle()
	if battle == null:
		return
	if battle._living_enemies().is_empty():
		_toast("Every enemy is already defeated")
		return
	_end_battle_controls(battle)
	battle.set_process_input(false)
	for entry: Dictionary in battle._living_enemies():
		battle._select_enemy(entry)
		entry["defeated"] = true
		battle.current_enemy_WN = 0
		battle.set_WN(entry["bar"], 0, entry["resource"].WN)
		battle._clear_enemy_conditions()
		var sprite: CanvasItem = entry["sprite"]
		battle.create_tween().tween_property(sprite, "modulate:a", 0.0, 0.25)
	battle._store_active_enemy()
	battle._end_conditions_on_unalive_targets()
	_toast("Instant victory")
	battle._win_battle()

# Every party member still in the fight becomes unalive, and the battle is lost.
func _instant_death() -> void:
	var battle := _require_battle()
	if battle == null:
		return
	_end_battle_controls(battle)
	for member: Dictionary in battle._living_allies():
		battle._select_ally(member)
		member["resource"].current_WN = 0
		battle._update_ally_stats(member)
		battle._apply_unalive()
	_toast("Instant death")
	battle.player_defeated()

# Every party member still in the fight disengages, and the party leaves the battle. Unalive members
# can't disengage; the battle brings them back with 1 WN as usual.
func _instant_disengagement() -> void:
	var battle := _require_battle()
	if battle == null:
		return
	_end_battle_controls(battle)
	for member: Dictionary in battle._living_allies():
		battle._select_ally(member)
		battle._apply_disengaged()
	_toast("Instant disengagement")
	battle.party_disengaged()

# Closes the battle's menus and stops further dev keys in this battle while it ends.
func _end_battle_controls(battle: Node) -> void:
	battle.set_meta(&"devtool_ending", true)
	if battle.selecting_target:
		battle._end_target_selection()
	for panel_name in ["ControlPanel", "NamePanel", "ExertPanel", "ArticlePanel", "DescriptionPanel"]:
		var panel := battle.get_node_or_null(panel_name) as CanvasItem
		if panel != null:
			panel.hide()


# --- [`] Dev mode ---------------------------------------------------------------------------------------

func _toggle_dev_mode() -> void:
	dev_mode = not dev_mode
	_mode_label.visible = dev_mode
	_key_list_label.visible = dev_mode and _key_list_shown
	if dev_mode:
		_toast("Dev mode on")
		return
	State.party.assign(all_allies)
	_toast("Dev mode off: all 4 party members are back")


# --- Scene changes ------------------------------------------------------------------------------------

# Changes scene with the usual blink. Returns OK, or shows why it couldn't.
func _change_scene(scene_path: String) -> Error:
	var error := TransitionAnimation.change_scene(scene_path)
	if error == ERR_BUSY:
		_toast("Busy: a transition is playing")
	elif error != OK:
		_toast("Could not load %s" % scene_path.get_file())
	return error

# A new scene has just entered the tree (its _ready hasn't run yet).
func _on_node_added(node: Node) -> void:
	if node.get_parent() != get_tree().root or node.scene_file_path.is_empty() or node == TransitionAnimation:
		return
	if _on_next_scene.is_valid():
		var pending := _on_next_scene
		_on_next_scene = Callable()
		pending.call()

	if node.scene_file_path == BATTLE_SCENE:
		_hide_absent_allies(node)
		_save_battle_start_stats()
		return

	if not _test_encounter.is_empty():
		_leave_test_encounter(node)
	if not _place_player.is_empty():
		node.ready.connect(_place_player_in.bind(node), CONNECT_ONE_SHOT)

# Hides the HUD of each ally who isn't in the lineup. Done before the battle's _ready, which keeps
# whatever visibility the HUD has when it starts.
func _hide_absent_allies(battle: Node) -> void:
	var containers: Dictionary = battle.get_script().get_script_constant_map().get("ALLY_CONTAINERS", {})
	var in_lineup: Array[int] = []
	for ally_resource in State.party:
		in_lineup.append(ally_resource.index)
	for index in containers:
		var container := battle.get_node_or_null(containers[index]) as CanvasItem
		if container != null and index not in in_lineup:
			container.hide()

# A test encounter just ended. The battle set State up to return AE to a real enemy, so that is undone
# here, before the new scene reads it. A win or disengagement then takes AE back to where it was standing.
func _leave_test_encounter(scene: Node) -> void:
	var won: bool = State.return_player_to_enemy
	var disengaged: bool = State.disengaged_from_enemy
	State.return_player_to_enemy = false
	State.disengaged_from_enemy = false
	State.defeated_enemy_tiles.erase(TEST_ENCOUNTER_TILE)
	State.active_enemy_id = &""
	State.active_enemy_tile = Vector2i.ZERO
	State.encounter_tile = Vector2i.ZERO
	State.active_encounter_enemies = []
	var spot := _test_encounter
	_test_encounter = {}
	if not won and not disengaged:
		return
	_place_player = spot
	if scene.scene_file_path != spot["scene"]:
		# The battle sent the party to another scene, so go on to the one AE was in. The blink is still
		# closed, so this happens behind it.
		get_tree().change_scene_to_file.call_deferred(spot["scene"])

# Puts AE back on a saved tile, facing the saved way, once its scene is ready. AE claims its tile in the
# tile manager straight after, so this runs first.
func _place_player_in(scene: Node) -> void:
	if scene.scene_file_path != _place_player.get("scene", ""):
		return
	var spot := _place_player
	_place_player = {}
	var player := _find_player(scene)
	if player == null:
		return
	var tile: Vector2i = spot["tile"]
	if spot.get("avoid_others", false):
		tile = _free_tile_near(player, scene, tile, spot["direction"])
	TileManager.place_on_tile(player, tile)
	player.ae_direction = spot["direction"]

# The tile itself if nobody else is on it, otherwise the first free neighbour (behind AE first) that AE
# could walk to from it. Stays on the tile if every neighbour is taken.
func _free_tile_near(player: AE, scene: Node, tile: Vector2i, facing: Vector2) -> Vector2i:
	var taken: Dictionary = {}
	for node in scene.find_children("*", "CollisionObject2D", true, false):
		if node == player or player.is_ancestor_of(node) or node is StaticBody2D or not node is Node2D:
			continue
		taken[TileManager.tile_of(node)] = true
	for enemy in get_tree().get_nodes_in_group("world_enemies"):
		taken[enemy.home_tile] = true
	if not taken.has(tile):
		return tile
	TileManager.place_on_tile(player, tile)
	var behind := Vector2i(-facing) if facing != Vector2.ZERO else Vector2i.DOWN
	var directions: Array[Vector2i] = [behind, Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]
	for direction in directions:
		var next_tile := tile + direction
		if taken.has(next_tile):
			continue
		if player.test_move(player.global_transform, Vector2(direction) * TileManager.TILE_SIZE):
			continue
		return next_tile
	return tile


# --- On-screen messages -------------------------------------------------------------------------------

func _build_overlay() -> void:
	_toast_layer = CanvasLayer.new()
	_toast_layer.layer = 128
	_toast_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_toast_layer)

	_mode_label = _make_label(Color(1, 0.85, 0.3))
	_mode_label.text = "DEV MODE"
	_mode_label.position = Vector2(12, 8)
	_mode_label.visible = dev_mode
	_toast_layer.add_child(_mode_label)

	_toast_label = _make_label(Color.WHITE)
	_toast_label.position = Vector2(12, 36)
	_toast_label.modulate.a = 0.0
	_toast_layer.add_child(_toast_label)

	# The key list, under the toast, on a dark background so it reads over any scene. Hidden at startup;
	# press [R] while dev mode is on to show or hide it.
	_key_list_label = _make_label(Color.WHITE)
	_key_list_label.add_theme_font_size_override("font_size", 16)
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0, 0, 0, 0.65)
	background.set_content_margin_all(8)
	background.set_corner_radius_all(4)
	_key_list_label.add_theme_stylebox_override("normal", background)
	_key_list_label.text = _key_list_text()
	_key_list_label.position = Vector2(12, 66)
	_key_list_label.visible = dev_mode and _key_list_shown
	_toast_layer.add_child(_key_list_label)

# [R]: hides the key list if it's showing, or shows it again.
func _toggle_key_list() -> void:
	_key_list_shown = not _key_list_shown
	_key_list_label.visible = dev_mode and _key_list_shown

# The key list as text, one key per line: "[5]  Reset the game to its initial state  (overworld & combat)".
func _key_list_text() -> String:
	var lines: Array[String] = ["Dev keys:"]
	for entry: Array in KEY_LIST:
		lines.append("[%s]  %s  (%s)" % entry)
	return "\n".join(lines)

func _make_label(color: Color) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	return label

# Shows a short message in the top-left corner, fading out after TOAST_SECONDS.
func _toast(text: String) -> void:
	_toast_label.text = text
	_toast_label.modulate.a = 1.0
	if _toast_tween != null:
		_toast_tween.kill()
	# Made by the overlay layer, which runs while the game is paused, so the message still fades during a blink.
	_toast_tween = _toast_layer.create_tween()
	_toast_tween.tween_interval(TOAST_SECONDS)
	_toast_tween.tween_property(_toast_label, "modulate:a", 0.0, 0.3)
