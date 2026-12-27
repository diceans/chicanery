extends Control
signal textbox_closed
# The exertion functions shared with the pause menu.
const Exertions := preload("res://scripts/stats/exertion_functions.gd")
# Builds the party's shared inventory and sorts it into the Edible and Tools panels.
const Articles := preload("res://scripts/stats/article_functions.gd")
# The party's articles, shared by every party member (see Articles.party_inventory): name -> resource file.
var inventory: Dictionary = {}
@export var enemy: Resource = null;

# Tracks battle values, menu selection, and the active status effect.
var current_enemy_WN = 0
var current_enemy_ERL = 0
var d30_player = 0
var d30_enemy = 0
var player_damage = 0
var enemy_DO = 0
var enemy_DI = 0
# Whether the ally being attacked was bracing or countering before the enemy's exertion resolved,
# since some exertions replace the target's condition.
var target_was_bracing: bool = false
var target_was_countering: bool = false
var action_index = 0
var exertion_index = 0
var action_buttons: Array[Button] = []
var exertion_buttons: Array[Button] = []
# The buttons of the three columns in ExertPanel, left to right: standard, mechanics, imageries.
var exertion_columns: Array = [[], [], []]
var exertion_column: int = 0
# The first visible row of each column, for the columns that scroll.
var exertion_scroll: Array = [0, 0, 0]
# The first row of the Mechanics and Imageries panels (and the Edible and Tools panels), copied once per
# exertion in the ally's exertions_list (or article in the party's inventory).
var exertion_row_templates: Dictionary = {}
# The article panel works like the exertion panel: the buttons of its two columns, left to right (edible,
# tools), which column and row are selected, and the first visible row of each column. Both columns scroll.
var article_index = 0
var article_buttons: Array[Button] = []
var article_columns: Array = [[], []]
var article_column: int = 0
var article_scroll: Array = [0, 0]
# Every ally container in the scene, so the others can be hidden while the exertion panel is open.
const ALL_ALLY_CONTAINERS := ["AeContainer", "Elizyka", "Kletzt", "Wilseffn"]
# Each ally container's starting position and visibility, restored when the exertion panel closes.
var ally_container_layouts: Dictionary = {}
# The visible-pixel area of each animated condition icon, as [SpriteFrames, animation name]: Rect2 (see _animated_icon_used_rect).
var _animated_icon_rects: Dictionary = {}
# Each menu button's original normal style and its highlighted copy.
var menu_button_styles: Dictionary = {}
const HIGHLIGHT_COLOR := Color(1, 1, 1, 0.25)
var condition: StatusEffect = null
var secondary_condition: StatusEffect = null
var condition_turns_remaining: int = 0
var secondary_condition_turns_remaining: int = 0
# Whether the condition in each slot was put on the ally during that ally's own turn. Such a condition
# doesn't count down at the end of that same turn, so a 1-turn condition lasts until the ally's next turn.
var condition_fresh: bool = false
var secondary_condition_fresh: bool = false
# What each slot's condition needs to know to tell when it ends, depending on its duration_type:
#   "target": the fighter (resource) whose being Unalive ends it (UNTIL_TARGET_UNALIVE)
#   "source": the condition that put it on, which it ends with (LINKED)
#   "acted":  the fighters (resources) who have completed a turn since it was applied (ROUND)
var condition_tracking: Dictionary = {}
var secondary_condition_tracking: Dictionary = {}
# The party entry of the ally whose turn it is, from the start of its turn to the end; empty during enemy turns.
var acting_ally: Dictionary = {}
# How many moves the acting ally has made this turn. Conditions with extra_turns (FLEET) give it more than one.
var moves_made: int = 0
# The VHM debuff each fighter (ally or enemy resource) has right now, as its extra_vhm_factor (ERODING: 0.2).
# A fighter has at most one, applied once when the condition starts and removed when it ends.
var vhm_debuffs: Dictionary = {}
const TEXTBOX_AUTO_CLOSE_SECONDS := 2.0
var textbox_id: int = 0
const ENEMY_DAMAGE_OFFSET := Vector2(0, 0)
# Where a WN gain floats over an enemy, from the centre of its sprite: below and right of the damage numbers,
# the way AE's Addition label sits below and right of its Damage label.
const ENEMY_ADDITION_OFFSET := Vector2(23, 40)
const UNALIVE_CONDITION_PATH := "uid://ci548khg3eyeo"
const DISENGAGED_CONDITION_PATH := "uid://e1lgkj6dvbxs"
const BRACING_CONDITION_PATH := "uid://d0pycvvgsfwk1"
const DISENGAGED_ANNOUNCEMENTS: Array[String] = [
	"%s flees.",
	"%s is now Disengaged.",
	"%s slipped away from the fight.",
]
# The HUD container for each ally, keyed by the index in the ally's resource file.
const ALLY_CONTAINERS := {0: "AeContainer", 1: "Elizyka", 2: "Kletzt", 3: "Wilseffn"}
# Condition values that belong to one ally. They are copied into the variables above while that ally is active.
const ALLY_CONDITION_KEYS := ["condition", "secondary_condition", "condition_turns_remaining", "secondary_condition_turns_remaining", "condition_fresh", "secondary_condition_fresh", "condition_tracking", "secondary_condition_tracking"]
# One entry per ally in battle, holding its resource file, its HUD nodes and its own condition values.
var party: Array[Dictionary] = []
# The party entry and resource file of the ally the battle is currently resolving.
var active_ally: Dictionary = {}
var ally: Resource = null
# The enemy slots in EnemiesController. Each is filled with its own copy of the contacted enemy's resource.
# An encounter can have as many enemies as there are slots. Odd slots are at the back and even ones up front: every slot
# has the same layout, and the back ones are scaled down (their panel's scale in the editor).
const ENEMY_SLOTS := ["EnemiesController/1", "EnemiesController/2", "EnemiesController/3", "EnemiesController/4", "EnemiesController/5", "EnemiesController/6"]
# Encounters with up to SMALL_LINEUP_SIZE enemies only use the first SMALL_LINEUP_SLOTS slots, leaving the last one empty.
const SMALL_LINEUP_SIZE := 2
const SMALL_LINEUP_SLOTS := 5
# Values that belong to one enemy. They are copied into the variables below while that enemy is active,
# the same way ALLY_CONDITION_KEYS works for allies.
const ENEMY_STATE_KEYS := ["current_enemy_WN", "enemy_condition", "enemy_condition_turns_remaining", "enemy_secondary_condition", "enemy_secondary_condition_turns_remaining", "enemy_condition_tracking", "enemy_secondary_condition_tracking"]
# How long a repositioning enemy takes to slide into an empty slot.
const ENEMY_REPOSITION_SECONDS := 0.3
# One entry per enemy slot, holding its resource copy, its nodes, its own values, which slot it is in
# ("slot", 0 to 5, left to right) and whether it is defeated.
var enemies: Array[Dictionary] = []
# Where each slot is and how big (its panel's starting position and scale), and which panel is in it now. Panels move
# between slots when enemies reposition, growing or shrinking to the size of the slot they move into.
var slot_positions: Array[Vector2] = []
var slot_scales: Array[Vector2] = []
var slot_panels: Array[Control] = []
# How many slots this battle uses, from the left (see SMALL_LINEUP_SLOTS). Enemies only reposition within them.
var used_slot_count: int = 0
# The entry of the enemy the battle is currently resolving: the one attacking, or the one being hit.
# `enemy` above is its resource.
var active_enemy: Dictionary = {}
# The active enemy's conditions, in two slots like an ally's (a main one and a second one), counted down at the
# end of its own turn.
var enemy_condition: StatusEffect = null
var enemy_condition_turns_remaining: int = 0
var enemy_secondary_condition: StatusEffect = null
var enemy_secondary_condition_turns_remaining: int = 0
var enemy_condition_tracking: Dictionary = {}
var enemy_secondary_condition_tracking: Dictionary = {}
# Whether an enemy is making its moves right now (see _put_enemy_condition).
var enemy_is_acting := false
# The active enemy's ConditionIcon (main condition) and ConditionIcon2 (second condition). The icons keep the
# spot and size they have in the editor.
var enemy_condition_icons: Array[TextureRect] = []
# How often an ally's condition label switches to the next of its conditions (see _cycle_condition_names).
const CONDITION_NAME_SECONDS := 1.5
# Target selection after ASSAULT or an exertion that hits an enemy: the arrow over the chosen enemy is
# shown and its name is in EnemyNamePanel. Left and right move between enemies still standing.
var selecting_target: bool = false
var target_index: int = 0
# What to do once a target is confirmed, such as resolving ASSAULT on it.
var target_action: Callable
# Target selection across enemies and allies (used by articles and exertions): the arrow shows over the
# chosen enemy, or in the top right corner of the chosen ally's panel, and the target's name is in
# EnemyNamePanel. Its targets are the enemies (if targets_enemy) by index, then the allies (targets_self,
# targets_ally) by index; left and right move through them all, wrapping around.
var selecting_article_target: bool = false
# Set while the targets are a whole group (targets_all_in_group): every arrow shows, the name panel lists every
# name, and accept picks them all.
var selecting_target_group: bool = false
var article_targets: Array[Dictionary] = []
var article_target_index: int = 0
var article_target_confirm: Callable
var article_target_cancel: Callable
# The name panel's size and font for one target's name (as set in the editor), and the wider one for a list of names.
const TARGET_NAMES_RECT := Rect2(34, 13, 1852, 152)
const TARGET_NAMES_FONT_SIZE := 60
var target_name_rect: Rect2
var target_name_font_size: int
# COUNTERING lasts until the start of the ally's next turn. If an enemy hits
# that ally, the ally takes no damage and hits back for COUNTER_FACTOR of the enemy's damage output.
const COUNTERING_CONDITION_PATH := "uid://dju8x5nf8rom3"
const COUNTER_FACTOR := 0.5
# The combat dialogue holds longer lines than the textbox, so it stays up longer before closing itself.
const DIALOGUE_AUTO_CLOSE_SECONDS := 4.0

# Initializes the battle scene, loads the enemy and ally resources, and decides who acts first based on ERL.
func _ready():
	var lineup: Array[Resource] = []
	for res in State.active_encounter_enemies:
		if res != null and lineup.size() < ENEMY_SLOTS.size():
			lineup.append(res)
	if lineup.is_empty():
		push_error("%s has no encounter_enemies, so there is nobody to fight" % State.active_enemy_id)
		return

	$ExertPanel.position = Vector2(381, 687)
	# The article panel sits in the same spot as the exertion panel.
	$ArticlePanel.position = Vector2(381, 687)
	$ControlPanel/Article.pressed.connect(_on_article_pressed)
	$CombatDialogue.position = Vector2(381, 701)
	$Textbox.position = Vector2(18, 9)
	# The reward box shows in the text box's spot after a win; its rows are built when it opens.
	$RewardBox.position = $Textbox.position
	$RewardBox.hide()

	_build_party()
	inventory = Articles.party_inventory(State.party)
	# Switches each ally's condition label between its conditions every CONDITION_NAME_SECONDS.
	var condition_name_timer := Timer.new()
	condition_name_timer.name = "ConditionNameTimer"
	condition_name_timer.wait_time = CONDITION_NAME_SECONDS
	condition_name_timer.autostart = true
	condition_name_timer.timeout.connect(_cycle_condition_names)
	add_child(condition_name_timer)
	for container_name in ALL_ALLY_CONTAINERS:
		var container: Control = get_node_or_null(container_name)
		if container != null:
			ally_container_layouts[container] = {"position": container.position, "visible": container.visible}
	_build_enemies(lineup)
	_select_enemy(enemies[0])
	# Use the highest ERL among the spawned enemies for the turn-order race below.
	current_enemy_ERL = enemies[0]["resource"].ERL
	for entry in enemies:
		current_enemy_ERL = max(current_enemy_ERL, entry["resource"].ERL)
	# The enemy name panel is only shown while picking a target.
	target_name_rect = $EnemyNamePanel.get_rect()
	target_name_font_size = $EnemyNamePanel/EnemyName.get_theme_font_size("font_size")
	$EnemyNamePanel.hide()

	# The textbox, name panel and action menu are set up by display_text below; the action menu is shown
	# when the first ally's turn starts (_start_party_turn).
	$CombatDialogue.hide()
	$ExertPanel.hide()
	$ArticlePanel.hide()
	$DescriptionPanel.hide()
	# Clear every ally's condition HUD before the battle starts.
	# Clear every ally's condition HUD, except an ally who starts the battle with no WN, who is unalive.
	for member in party:
		_select_ally(member)
		if ally.current_WN <= 0:
			_apply_unalive()
		else:
			check_condition()
	var first_ally := _next_ally()
	if not first_ally.is_empty():
		_select_ally(first_ally)
		$NamePanel/PlayerName.text = ally.name
		_load_ally_menus()
	_refresh_menu_selection()

	# The battle opens on "X appears", shown now so the eye opens onto the message rather than the action menu.
	var appears_text: String = _format_appears_text()
	display_text(appears_text)
	if TransitionAnimation.is_transitioning:
		await TransitionAnimation.finished
		# Show it again so its auto-close timer counts from when the eye is open, not from behind the blink.
		display_text(appears_text)
	await textbox_closed
	if _living_allies().is_empty():
		await _party_out_of_battle()
		return

	# Start the unified ERL turn queue across both allies and enemies.
	_next_turn()

# Pairs each ally resource in State.party with its HUD container and fills the HUD with that ally's stats.
func _build_party() -> void:
	# Every container's Condition label, Addition label and target arrow start hidden, including those of
	# allies not in the party.
	for container_path: String in ALLY_CONTAINERS.values():
		for node_name in ["Condition", "Addition", "Arrow"]:
			get_node(container_path).get_node(node_name).visible = false
	for ally_resource in State.party:
		if not ALLY_CONTAINERS.has(ally_resource.index):
			continue
		var container: Control = get_node(ALLY_CONTAINERS[ally_resource.index])
		var data: Node = container.get_node("PlayerPanel/PlayerData")
		# AE's and Elizyka's containers name a few nodes differently, so check both names.
		var member := {
			"resource": ally_resource,
			"container": container,
			"portrait": _first_existing_node(container, ["Portrait", "TextureRect"]),
			"damage_label": _first_existing_node(container, ["Damage", "Damage2"]),
			# Floats up the WN the ally gains from articles and exertions, like damage_label does for WN lost.
			"addition_label": container.get_node("Addition"),
			# Shown in the top right corner while the ally is picked as an article's target.
			"arrow": container.get_node("Arrow"),
			# The Condition label over the portrait, which the name of each condition put on floats up from.
			# (Not the HUD's condition name, which is condition_label.)
			"condition_float_label": container.get_node("Condition"),
			# Conditions whose icon_pos is "side" fill these in order; "center" ones use CenterCondition, and
			# "top" ones (such as TARGETED) TopCondition, above the portrait.
			"side_condition_icons": [container.get_node("SideCondition"), container.get_node("SideCondition2")],
			"center_condition_icon": container.get_node("CenterCondition"),
			"top_condition_icon": container.get_node("TopCondition"),
			"wn_label": data.get_node("Wholeness/Stat"),
			"mt_label": data.get_node("Mentality/Stat"),
			"condition_label": _first_existing_node(data, ["ConditionPanel/Condition", "Condition", "Panel/Condition"]),
			# The ally's condition names in alphabetical order, and which one its condition label is showing.
			"condition_names": [],
			"condition_name_index": 0,
			"condition": null,
			"secondary_condition": null,
			"condition_turns_remaining": 0,
			"secondary_condition_turns_remaining": 0,
			"condition_fresh": false,
			"secondary_condition_fresh": false,
			"condition_tracking": {},
			"secondary_condition_tracking": {},
			# The ally's exertions by category, each as [name, MT price], for the exertion panel.
			"exertions": Exertions.sort_exertions(ally_resource.exertions_list),
			# Turns left until each exertion on cooldown is available, and how often each has been used this battle.
			"cooldowns": {},
			"uses": {},
			# Set while DISENGAGED lasts. A disengaged ally keeps its WN but is out of the fight until it ends.
			"disengaged": false,
		}
		ally_resource.turns = 0
		# A battle starts with no conditions, so every ally starts with its own portrait.
		ally_resource.alt_texture = null
		if ally_resource.texture != null:
			member["portrait"].texture = ally_resource.texture
		member["damage_label"].visible = false
		member["damage_label"].modulate.a = 1.0
		# The icon slots keep the size and spot they have in the editor, and each icon is fitted inside its slot.
		for icon_slot: TextureRect in member["side_condition_icons"] + [member["center_condition_icon"], member["top_condition_icon"]]:
			icon_slot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon_slot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			icon_slot.hide()
		_update_ally_stats(member)
		# A battle starts with no conditions, so the condition label starts empty.
		_show_condition_name(member)
		party.append(member)

# Places each enemy in the encounter lineup into a random available slot, hiding unused slots.
# Each enemy gets its own duplicated resource so damage, conditions and cooldowns stay independent.
func _build_enemies(lineup: Array[Resource]) -> void:
	var slot_count: int = SMALL_LINEUP_SLOTS if lineup.size() <= SMALL_LINEUP_SIZE else ENEMY_SLOTS.size()
	used_slot_count = slot_count
	var slot_indices: Array = range(slot_count)
	slot_indices.shuffle()

	var assigned: Dictionary = {}
	for i in range(lineup.size()):
		assigned[slot_indices[i]] = lineup[i]

	# Iterate in left-to-right slot order so target selection moves cleanly across the screen.
	for slot_index in range(ENEMY_SLOTS.size()):
		var panel: Control = get_node(ENEMY_SLOTS[slot_index])
		# The Condition label stays hidden; a copy of it floats up when the enemy is given a condition.
		panel.get_node("Condition").visible = false
		# Both condition icons start hidden, in empty slots too.
		panel.get_node("ConditionIcon").visible = false
		panel.get_node("ConditionIcon2").visible = false
		slot_positions.append(panel.position)
		slot_scales.append(panel.scale)
		slot_panels.append(panel)
		if not assigned.has(slot_index):
			panel.hide()
			continue
		panel.show()
		var enemy_resource: Resource = assigned[slot_index].duplicate()
		var entry := {
			"resource": enemy_resource,
			"panel": panel,
			"slot": slot_index,
			"sprite": panel.get_node("Enemy"),
			"bar": panel.get_node("ProgressBar"),
			"damage_label": panel.get_node("Damage"),
			"addition_label": panel.get_node("Addition"),
			"condition_float_label": panel.get_node("Condition"),
			# The main condition's icon, then the second condition's.
			"condition_icons": [panel.get_node("ConditionIcon"), panel.get_node("ConditionIcon2")],
			"arrow": panel.get_node("Arrow"),
			"current_enemy_WN": enemy_resource.WN,
			"enemy_condition": null,
			"enemy_condition_turns_remaining": 0,
			"enemy_secondary_condition": null,
			"enemy_secondary_condition_turns_remaining": 0,
			"enemy_condition_tracking": {},
			"enemy_secondary_condition_tracking": {},
			"exertions": Exertions.sort_exertions(enemy_resource.exertions_list, Exertions.ENEMY_CATEGORIES),
			"cooldowns": {},
			"uses": {},
			"defeated": false,
			"turns": 0,
		}
		entry["sprite"].texture = _trimmed_texture(enemy_resource.texture)
		set_WN(entry["bar"], enemy_resource.WN, enemy_resource.WN)
		# The Damage label stays in place, invisible; a copy of it floats up when the enemy is hit.
		entry["damage_label"].modulate.a = 0.0
		# The same for the Addition label, when the enemy gains WN (such as from a DRAKE).
		entry["addition_label"].modulate.a = 0.0
		entry["arrow"].hide()
		for icon_slot: TextureRect in entry["condition_icons"]:
			icon_slot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon_slot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			icon_slot.hide()
		enemies.append(entry)

# A texture cut down to its visible pixels, so an enemy fills its slot whatever empty space its image has around it.
func _trimmed_texture(texture: Texture2D) -> Texture2D:
	var image := texture.get_image() if texture != null else null
	if image == null or image.is_empty():
		return texture
	var trimmed := AtlasTexture.new()
	trimmed.atlas = texture
	trimmed.region = Rect2(image.get_used_rect())
	return trimmed if trimmed.region.has_area() else texture

# Formats the battle-start announcement for single, uniform, or mixed enemy lineups.
func _format_appears_text() -> String:
	if enemies.size() == 1:
		return "%s appears" % enemies[0]["resource"].name.to_upper()
	var counts: Dictionary = {}
	var order: Array[String] = []
	for entry in enemies:
		var enemy_name: String = entry["resource"].name.to_upper()
		if not counts.has(enemy_name):
			counts[enemy_name] = 0
			order.append(enemy_name)
		counts[enemy_name] += 1
	var parts: Array[String] = []
	for enemy_name in order:
		parts.append("%d %s" % [counts[enemy_name], enemy_name])
	return "%s appear" % ", ".join(parts)

# Swaps which enemy the battle is working on, like _select_ally: the current enemy's values are saved
# to its entry, then the given enemy's resource, nodes and values are loaded into the shared variables.
func _select_enemy(entry: Dictionary) -> void:
	_store_active_enemy()
	active_enemy = entry
	enemy = entry["resource"]
	enemy_condition_icons.assign(entry["condition_icons"])
	for key in ENEMY_STATE_KEYS:
		set(key, entry[key])

# Saves the shared enemy variables back into the active enemy's entry.
func _store_active_enemy() -> void:
	if active_enemy.is_empty():
		return
	for key in ENEMY_STATE_KEYS:
		active_enemy[key] = get(key)

# Returns the enemies that haven't been defeated, in slot order.
func _living_enemies() -> Array[Dictionary]:
	var living: Array[Dictionary] = []
	for entry in enemies:
		if not entry["defeated"]:
			living.append(entry)
	return living

# Plays one of the AnimationPlayer's enemy animations (enemy_damaged, enemy_dead) on the active enemy.
# The animation tracks point at "Enemy:modulate" relative to the player's root node, so moving the
# root node to the active enemy's slot makes the same animation work for every enemy.
func _play_enemy_animation(animation_name: StringName) -> void:
	var animation_player: AnimationPlayer = $AnimationPlayer
	animation_player.root_node = animation_player.get_path_to(active_enemy["panel"])
	animation_player.play(animation_name)
	await animation_player.animation_finished

# Starts picking which enemy to hit. The arrow shows over the selected enemy and its name in
# EnemyNamePanel; left and right move between enemies still standing, accept calls on_confirm on the
# chosen enemy, and back returns to the menu it came from. The active ally's name panel is hidden meanwhile.
func _begin_target_selection(on_confirm: Callable) -> void:
	var living := _living_enemies()
	if living.is_empty():
		return
	target_action = on_confirm
	selecting_target = true
	target_index = clampi(target_index, 0, living.size() - 1)
	$NamePanel.hide()
	$EnemyNamePanel.show()
	_refresh_target_selection()

# Shows the arrow over the selected enemy only, and puts its name in the enemy name panel.
func _refresh_target_selection() -> void:
	var living := _living_enemies()
	if living.is_empty():
		return
	target_index = posmod(target_index, living.size())
	var selected: Dictionary = living[target_index]
	for entry in enemies:
		entry["arrow"].visible = is_same(entry, selected)
	_show_target_names(selected["resource"].name, false)

# Puts who is being targeted in the name panel. A list of names (is_list) gets a wider panel with smaller text, which
# wraps onto more lines and shrinks further if it still doesn't fit.
func _show_target_names(names: String, is_list: bool) -> void:
	var panel: Panel = $EnemyNamePanel
	var label: Label = $EnemyNamePanel/EnemyName
	var rect := TARGET_NAMES_RECT if is_list else target_name_rect
	var font_size := TARGET_NAMES_FONT_SIZE if is_list else target_name_font_size
	label.text = names
	panel.position = rect.position
	panel.size = rect.size
	# The room for the text: the panel, less the margins the label has in the editor.
	var room := rect.size + Vector2(label.offset_right - label.offset_left, label.offset_bottom - label.offset_top)
	var font := label.get_theme_font("font")
	var spacing := label.get_theme_constant("line_spacing")
	while is_list and font_size > 20:
		var text_size := font.get_multiline_string_size(names, HORIZONTAL_ALIGNMENT_CENTER, room.x, font_size)
		var line_count := roundi(text_size.y / font.get_height(font_size))
		if text_size.y + spacing * (line_count - 1) <= room.y:
			break
		font_size -= 2
	label.add_theme_font_size_override("font_size", font_size)

# Hides the arrows and the enemy name panel once a target is chosen or the selection is cancelled, and brings back
# the active ally's name panel (the "commits an assault!" message hides it again straight away).
func _end_target_selection() -> void:
	selecting_target = false
	$NamePanel.show()
	for entry in enemies:
		entry["arrow"].hide()
	$EnemyNamePanel.hide()

# Handles the keys while picking a target: left decreases the index, right increases it (wrapping
# around), accept confirms, and X/Esc goes back to the menu that was open.
func _target_selection_input(event: InputEvent) -> void:
	var living := _living_enemies()
	if event.is_action_pressed("ui_left"):
		target_index = posmod(target_index - 1, living.size())
		_refresh_target_selection()
	elif event.is_action_pressed("ui_right"):
		target_index = posmod(target_index + 1, living.size())
		_refresh_target_selection()
	elif _is_accept(event):
		var target: Dictionary = living[target_index]
		_end_target_selection()
		_select_enemy(target)
		target_action.call()
	elif _is_back(event):
		_end_target_selection()
		_refresh_menu_selection()
	else:
		return
	get_viewport().set_input_as_handled()

# Returns the first of the given child paths that exists under the parent.
func _first_existing_node(parent: Node, paths: Array) -> Node:
	for path in paths:
		var node := parent.get_node_or_null(path)
		if node != null:
			return node
	push_error("%s has none of the nodes %s" % [parent.name, paths])
	return null

# Shows an ally's WN and MT from its resource file in its HUD.
func _update_ally_stats(member: Dictionary) -> void:
	var ally_resource: Resource = member["resource"]
	set_player_WN(member["wn_label"], int(ally_resource.current_WN), int(ally_resource.max_WN))
	set_player_WN(member["mt_label"], ally_resource.current_MT, ally_resource.max_MT)

# Swaps which ally the battle is working on: the current ally's condition values are saved to its
# party entry, then the given ally's values and HUD nodes are loaded into the shared battle variables.
func _select_ally(member: Dictionary) -> void:
	_store_active_ally()
	active_ally = member
	ally = member["resource"]
	for key in ALLY_CONDITION_KEYS:
		set(key, member[key])

# Saves the shared condition variables back into the active ally's party entry.
func _store_active_ally() -> void:
	if active_ally.is_empty():
		return
	for key in ALLY_CONDITION_KEYS:
		active_ally[key] = get(key)

# Returns the allies still in the fight: those with WN left who haven't disengaged.
func _living_allies() -> Array[Dictionary]:
	var living: Array[Dictionary] = []
	for member in party:
		if member["resource"].current_WN > 0 and not member["disengaged"]:
			living.append(member)
	return living

# Returns the allies that still take turns: everyone with WN left, disengaged ones included. A disengaged
# ally's turns are skipped, but DISENGAGED counts down on them (see _start_ally_turn).
func _allies_taking_turns() -> Array[Dictionary]:
	var taking: Array[Dictionary] = []
	for member in party:
		if member["resource"].current_WN > 0:
			taking.append(member)
	return taking

# Ends the battle once no ally is left in the fight. If anyone disengaged, the party got away;
# if every ally is unalive, the party is defeated.
func _party_out_of_battle() -> void:
	if party.any(func(member): return member["disengaged"]):
		await party_disengaged()
	else:
		await player_defeated()

# Returns the first standing ally whose turn count is 0, or an empty entry if nobody is standing.
func _next_ally() -> Dictionary:
	var living := _living_allies()
	living.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a["resource"].ERL != b["resource"].ERL:
			return a["resource"].ERL > b["resource"].ERL
		return a["resource"].index < b["resource"].index
	)
	for member in living:
		if member["resource"].turns == 0:
			return member
	if living.is_empty():
		return {}
	# Everyone standing has acted, so start a new round.
	for member in party:
		member["resource"].turns = 0
	return living[0]

# Picks the next living combatant across both allies and enemies by highest ERL (random tiebreaker).
# Once every living combatant has acted this round, resets everyone's turn counter for a new round.
func _next_turn() -> void:
	if _living_allies().is_empty():
		await _party_out_of_battle()
		return
	if _living_enemies().is_empty():
		return

	var candidates: Array[Dictionary] = []
	for member in _allies_taking_turns():
		if member["resource"].turns == 0:
			candidates.append({"side": "ally", "entry": member, "erl": float(member["resource"].ERL)})
	for enemy_entry in _living_enemies():
		if enemy_entry["turns"] == 0:
			candidates.append({"side": "enemy", "entry": enemy_entry, "erl": float(enemy_entry["resource"].ERL)})

	if candidates.is_empty():
		for member in party:
			member["resource"].turns = 0
		for enemy_entry in enemies:
			enemy_entry["turns"] = 0
		for member in _allies_taking_turns():
			candidates.append({"side": "ally", "entry": member, "erl": float(member["resource"].ERL)})
		for enemy_entry in _living_enemies():
			candidates.append({"side": "enemy", "entry": enemy_entry, "erl": float(enemy_entry["resource"].ERL)})

	var best_erl: float = candidates[0]["erl"]
	for candidate in candidates:
		if candidate["erl"] > best_erl:
			best_erl = candidate["erl"]
	var tied: Array[Dictionary] = []
	for candidate in candidates:
		if candidate["erl"] == best_erl:
			tied.append(candidate)

	var chosen: Dictionary = tied.pick_random()
	if chosen["side"] == "ally":
		_start_ally_turn(chosen["entry"])
	else:
		enemy_turn(chosen["entry"])

# Hands the turn to the chosen ally. Before it moves, its TURN_START conditions count down (BRACING and
# COUNTERING end here if nothing used them up). A constricted ally then loses the turn.
func _start_ally_turn(next_ally: Dictionary) -> void:
	_select_ally(next_ally)
	acting_ally = next_ally
	moves_made = 0
	# Conditions put on this ally during its previous turn count down normally from now on.
	condition_fresh = false
	secondary_condition_fresh = false
	await _tick_ally_conditions_with_return("TURN_START")
	if ally.current_WN <= 0:
		if _living_allies().is_empty():
			await _party_out_of_battle()
		else:
			_end_ally_turn()
		return
	$NamePanel/PlayerName.text = ally.name
	if _has_condition("is_constricted"):
		display_text("%s misses the beat." % ally.name)
		await textbox_closed
		_end_ally_turn()
		return
	# An abducted ally's turn is skipped, but ABDUCTED still counts down at its end.
	if _abduction() != null:
		display_text("%s is abducted." % ally.name)
		await textbox_closed
		_end_ally_turn()
		return
	# So is a disengaged ally's, and DISENGAGED counts down at its end too.
	if active_ally["disengaged"]:
		display_text("%s is disengaged." % ally.name)
		await textbox_closed
		_end_ally_turn()
		return
	_begin_ally_move()

# Shows the acting ally's menus so it can make a move.
func _begin_ally_move() -> void:
	_load_ally_menus()
	action_index = 0
	$NamePanel.show()
	$ControlPanel.show()
	$ExertPanel.hide()
	$ArticlePanel.hide()
	$DescriptionPanel.hide()
	_refresh_menu_selection()

# Returns how many extra moves the active ally gets each turn: the extra_turns in its conditions'
# custom_properties added up (FLEET: 1, so two moves a turn).
func _extra_turns() -> int:
	var extra := 0
	for status_effect in _active_conditions():
		extra += int(status_effect.custom_properties.get("extra_turns", 0))
	return extra

# Called when the acting ally finishes a move (ASSAULT, BRACE, an article or an exertion). While it has extra
# turns left, it moves again straight away; its conditions don't count down or deal damage between these
# moves, only once after the last one (_end_ally_turn), so a pair of FLEET moves counts as one turn.
# Extra turns are read after each move, so one gained during the turn counts at once and one lost ends it.
# An ally that is unalive, constricted, abducted or disengaged by then gets no more moves.
func _end_ally_move() -> void:
	if not acting_ally.is_empty():
		_select_ally(acting_ally)
	moves_made += 1
	var can_move: bool = ally.current_WN > 0 and not active_ally["disengaged"] and not _has_condition("is_constricted") \
		and _abduction() == null and not _living_enemies().is_empty()
	if can_move and moves_made <= _extra_turns():
		display_text("%s moves again." % ally.name)
		await textbox_closed
		_begin_ally_move()
		return
	_end_ally_turn()

# Ends the acting ally's turn: its TURN_END conditions count down (damaging ones such as CONFLAGRANT deal damage as they do), it is
# marked as having acted, and control passes to the next combatant by ERL.
func _end_ally_turn() -> void:
	if not acting_ally.is_empty():
		_select_ally(acting_ally)
	if ally.current_WN > 0:
		await _tick_ally_conditions_with_return("TURN_END")
	_note_turn_completed(ally)
	acting_ally = {}
	ally.turns += 1
	_advance_cooldowns(active_ally)
	_next_turn()

# Builds the action menu from the active ally's resource file, the exertion panel from its exertions_list,
# and the article panel from the party's shared inventory (the same for every ally).
func _load_ally_menus() -> void:
	action_buttons = _get_menu_buttons($ControlPanel, ally.actions)
	var exertions: Array = active_ally["exertions"]
	exertion_columns[0] = _get_standard_buttons(exertions[0])
	exertion_columns[1] = _build_exertion_rows($ExertPanel/Mechanics, exertions[1])
	exertion_columns[2] = _build_exertion_rows($ExertPanel/Imageries, exertions[2])
	exertion_buttons = exertion_columns[exertion_column]
	# Sorted by type (Edible, Tools) again each turn, so the rows show the quantities left after articles used
	# earlier in the battle.
	var articles: Array = Articles.sort_articles(inventory)
	article_columns[0] = _build_article_rows($ArticlePanel/Edible, articles[0])
	article_columns[1] = _build_article_rows($ArticlePanel/Tools, articles[1])
	article_buttons = article_columns[article_column]

# Returns the Standard panel's buttons for the given [name, MT price] pairs. The buttons are fixed in the
# scene, so each is tied to the exertion in its text the first time it is used.
func _get_standard_buttons(exertions: Array) -> Array[Button]:
	var buttons := _get_menu_buttons($ExertPanel/Standard, exertions.map(func(pair): return pair[0]))
	for button in buttons:
		if not button.has_meta("exertion_name"):
			var exertion_name: String = button.text.strip_edges().to_upper()
			button.set_meta("exertion_name", exertion_name)
			button.pressed.connect(_on_exertion_pressed.bind(exertion_name))
	return buttons

# Fills a Mechanics or Imageries panel with one row per [name, MT price] pair. Pressing a row uses that exertion.
func _build_exertion_rows(panel: Control, exertions: Array) -> Array[Button]:
	if not exertion_row_templates.has(panel):
		var template: Button = panel.get_child(0)
		panel.remove_child(template)
		exertion_row_templates[panel] = template
	for row in panel.get_children():
		menu_button_styles.erase(row)
		row.free()
	var rows: Array[Button] = []
	for pair in exertions:
		var row: Button = exertion_row_templates[panel].duplicate()
		row.get_node("Name").text = pair[0]
		row.get_node("Price").text = str(pair[1])
		row.set_meta("exertion_name", pair[0])
		row.pressed.connect(_on_exertion_pressed.bind(pair[0]))
		panel.add_child(row)
		_register_menu_button(row)
		rows.append(row)
	return rows

# Fills the Edible or Tools panel with one row per [name, quantity] pair, the same way as _build_exertion_rows:
# the row's Name label shows the article's name and its Quantity label how many the party has. Pressing a row
# uses that article.
func _build_article_rows(panel: Control, articles: Array) -> Array[Button]:
	if not exertion_row_templates.has(panel):
		var template: Button = panel.get_child(0)
		panel.remove_child(template)
		exertion_row_templates[panel] = template
	for row in panel.get_children():
		menu_button_styles.erase(row)
		row.free()
	var rows: Array[Button] = []
	for pair in articles:
		var row: Button = exertion_row_templates[panel].duplicate()
		row.get_node("Name").text = pair[0]
		row.get_node("Quantity").text = str(pair[1])
		row.set_meta("article_name", pair[0])
		# A disabled article (none left, see _check_article_disabled) is dimmed.
		var article: Resource = inventory.get(pair[0])
		row.modulate.a = 0.5 if article != null and not _article_unavailable_reason(article).is_empty() else 1.0
		row.pressed.connect(_on_article_used.bind(pair[0]))
		panel.add_child(row)
		_register_menu_button(row)
		rows.append(row)
	return rows

# The row templates are kept out of the scene tree, so free them with the battle.
# Any VHM debuff still on is removed too: an ally's VHM is kept in its resource file between battles.
func _exit_tree() -> void:
	for template in exertion_row_templates.values():
		template.free()
	for fighter in vhm_debuffs.keys():
		_remove_vhm_debuff(fighter)

# Shows only the rows of each scrolling column that fit in its panel, keeping the selected row in view.
func _scroll_exertion_rows() -> void:
	var panels := [$ExertPanel/Standard, $ExertPanel/Mechanics, $ExertPanel/Imageries]
	for column in [1, 2]:
		var selected: int = exertion_index if column == exertion_column else -1
		exertion_scroll[column] = _scroll_rows(exertion_columns[column], panels[column], exertion_scroll[column], selected)

# The same for the article panel, where both columns scroll.
func _scroll_article_rows() -> void:
	var panels := [$ArticlePanel/Edible, $ArticlePanel/Tools]
	for column in [0, 1]:
		var selected: int = article_index if column == article_column else -1
		article_scroll[column] = _scroll_rows(article_columns[column], panels[column], article_scroll[column], selected)

# Shows only the rows of one column that fit in its panel, from first_row down. If the column is selected,
# first_row moves just enough to keep the selected row in view (selected is -1 for a column that isn't).
# Returns the first visible row.
func _scroll_rows(rows: Array, panel: Control, first_row: int, selected: int) -> int:
	if rows.is_empty():
		return first_row
	var row_height: float = rows[0].size.y
	var visible_rows: int = max(1, int(panel.size.y / row_height))
	if selected != -1:
		if selected < first_row:
			first_row = selected
		elif selected >= first_row + visible_rows:
			first_row = selected - visible_rows + 1
	for i in rows.size():
		var shown: bool = i >= first_row and i < first_row + visible_rows
		rows[i].visible = shown
		if shown:
			rows[i].position.y = (i - first_row) * row_height
	return first_row

# Moves the selection to the next column to the left or right that has exertions in it.
func _switch_exertion_column(step: int) -> void:
	for offset in range(1, exertion_columns.size()):
		var candidate: int = posmod(exertion_column + step * offset, exertion_columns.size())
		var candidate_rows: Array = exertion_columns[candidate]
		if candidate_rows.is_empty():
			continue
		# Stay on the same visible row when moving across, as far as the new column allows.
		var visible_row: int = exertion_index - exertion_scroll[exertion_column]
		exertion_index = clamp(exertion_scroll[candidate] + visible_row, 0, candidate_rows.size() - 1)
		exertion_column = candidate
		exertion_buttons = candidate_rows
		break
	_refresh_menu_selection()

# Moves the selection to the other article column if it has articles in it, like _switch_exertion_column.
func _switch_article_column(step: int) -> void:
	for offset in range(1, article_columns.size()):
		var candidate: int = posmod(article_column + step * offset, article_columns.size())
		var candidate_rows: Array = article_columns[candidate]
		if candidate_rows.is_empty():
			continue
		# Stay on the same visible row when moving across, as far as the new column allows.
		var visible_row: int = article_index - article_scroll[article_column]
		article_index = clamp(article_scroll[candidate] + visible_row, 0, candidate_rows.size() - 1)
		article_column = candidate
		article_buttons = candidate_rows
		break
	_refresh_menu_selection()

# Makes a menu button keyboard-only and stores its original style and a highlighted copy.
func _register_menu_button(button: Button) -> void:
	button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.focus_mode = Control.FOCUS_NONE
	if menu_button_styles.has(button):
		return
	var normal_style: StyleBox = button.get_theme_stylebox("normal")
	# Copy the normal style so the highlight keeps the same content margins and the text doesn't shift.
	var highlight_style: StyleBox = normal_style.duplicate() if normal_style is StyleBoxFlat else StyleBoxFlat.new()
	highlight_style.bg_color = HIGHLIGHT_COLOR
	menu_button_styles[button] = {"normal": normal_style, "highlight": highlight_style}

# Collects the menu buttons whose text is in the given list and stores their original styles so the current selection can be highlighted cleanly.
func _get_menu_buttons(container: Node, names: Array) -> Array[Button]:
	var buttons: Array[Button] = []
	for child in container.get_children():
		if not child is Button:
			continue
		_register_menu_button(child)
		if names.has(child.text.strip_edges().to_upper()):
			buttons.append(child)
	if buttons.size() != names.size():
		push_error("Menu buttons do not match %s's list: %s" % [ally.name, names])
	return buttons

# Returns the set of buttons currently visible for the active menu panel.
func _get_active_menu_buttons() -> Array[Button]:
	if $ExertPanel.visible:
		return exertion_buttons
	if $ArticlePanel.visible:
		return article_buttons
	if $ControlPanel.visible:
		return action_buttons
	return []

# Clears every menu highlight, then gives the selected button of the open menu a 25% white background, like the pause menu.
func _refresh_menu_selection() -> void:
	for button in menu_button_styles:
		button.add_theme_stylebox_override("normal", menu_button_styles[button]["normal"])

	if _is_message_open():
		return

	var buttons := _get_active_menu_buttons()
	if buttons.is_empty():
		return

	var selected_index = exertion_index if $ExertPanel.visible else article_index if $ArticlePanel.visible else action_index
	selected_index = posmod(selected_index, buttons.size())
	if $ExertPanel.visible:
		exertion_index = selected_index
	elif $ArticlePanel.visible:
		article_index = selected_index
	else:
		action_index = selected_index

	var selected_button = buttons[selected_index]
	selected_button.add_theme_stylebox_override("normal", menu_button_styles[selected_button]["highlight"])
	if $ExertPanel.visible:
		_scroll_exertion_rows()
		_update_exertion_description(selected_index)
	elif $ArticlePanel.visible:
		_scroll_article_rows()
		_update_article_description(selected_index)

# Shows the description of the highlighted exertion in the description panel.
func _update_exertion_description(selected_index: int) -> void:
	var exertion_name: String = exertion_buttons[selected_index].get_meta("exertion_name", "")
	Exertions.show_description($DescriptionPanel, ally.exertions_list.get(exertion_name))

# Shows what the highlighted article does (its effect) in the description panel.
func _update_article_description(selected_index: int) -> void:
	var article_name: String = article_buttons[selected_index].get_meta("article_name", "")
	Articles.show_description($DescriptionPanel, inventory.get(article_name))

# Updates an enemy progress bar and its numeric label, hiding the label once the enemy is defeated.
# The bar only shows while the enemy is below its max WN, so an untouched enemy's WN stays hidden at the
# start of an encounter, and the bar hides again if it is healed back to full.
func set_WN(progress_bar, WN, max_WN):
	progress_bar.value = WN
	progress_bar.max_value = max_WN
	progress_bar.visible = WN < max_WN
	var wn_label: Label = progress_bar.get_node("Label")
	if WN <= 0:
		wn_label.hide()
	else:
		wn_label.text = "%d/%d" % [WN, max_WN]
		wn_label.show()

# Refreshes an ally's WN HUD to show the current health and maximum health values.
func set_player_WN(condition_label: Label, WN: int, max_WN: int) -> void:
	condition_label.text = "%d/%d" % [WN, max_WN]

# Applies the damage taken by the active ally and briefly shows a floating label showing the amount lost.
# If another condition is active, a temporary duplicate float is also spawned so the number
# remains visible while the original fades, which keeps the raw hit readable alongside burn ticks.
func _apply_player_damage(amount: int) -> void:
	if amount <= 0:
		return
	ally.current_WN = max(0, ally.current_WN - amount)
	_update_ally_stats(active_ally)
	if ally.current_WN <= 0:
		_apply_unalive()
	else:
		_end_ally_conditions_on_damage()
	var damage_label: Label = active_ally["damage_label"]
	var has_active_status := (condition != null and condition_turns_remaining > 0) or (secondary_condition != null and secondary_condition_turns_remaining > 0)
	if has_active_status and damage_label.visible and damage_label.modulate.a > 0.1:
		var duplicate_label := damage_label.duplicate()
		duplicate_label.name = "DamageDuplicate"
		var portrait_rect: TextureRect = active_ally["portrait"]
		duplicate_label.position = portrait_rect.position + Vector2(
			portrait_rect.size.x * 0.5 - duplicate_label.size.x * 0.5 - 132,
			portrait_rect.size.y * 0.5 - duplicate_label.size.y * 0.5 - 160
		)
		duplicate_label.visible = true
		duplicate_label.modulate.a = 1.0
		duplicate_label.text = "-%d" % amount
		active_ally["container"].add_child(duplicate_label)
		var duplicate_tween := create_tween()
		duplicate_tween.tween_property(duplicate_label, "position", duplicate_label.position + Vector2(0, -24), 1.0)
		duplicate_tween.parallel().tween_property(duplicate_label, "modulate:a", 0.0, 1.0)
		duplicate_tween.finished.connect(func() -> void:
			duplicate_label.queue_free()
		)
		return
	damage_label.text = "-%d" % amount
	damage_label.visible = true
	damage_label.modulate.a = 1.0
	var start_position := damage_label.position
	var tween := create_tween()
	tween.tween_property(damage_label, "position", start_position + Vector2(0, -24), 1.0)
	tween.parallel().tween_property(damage_label, "modulate:a", 0.0, 1.0)
	tween.finished.connect(func() -> void:
		damage_label.visible = false
		damage_label.position = start_position
		damage_label.modulate.a = 1.0
	)

# Shows a floating label over the active enemy with the damage it just took.
# The enemy's Damage label stays transparent in its slot, and a copy is floated up from the battle root.
func _show_enemy_damage(amount: int) -> void:
	if amount <= 0:
		return
	var damage_label: Label = active_enemy["damage_label"]
	var floating_label := damage_label.duplicate() as Label
	floating_label.name = "EnemyDamageFloat"
	floating_label.text = "-%d" % amount
	floating_label.modulate.a = 1.0
	add_child(floating_label)
	floating_label.size = damage_label.size
	# Start the number centred over the enemy sprite rather than at the label's slot below it.
	var enemy_rect: Rect2 = active_enemy["sprite"].get_global_rect()
	floating_label.global_position = enemy_rect.get_center() - floating_label.size * 0.5 + ENEMY_DAMAGE_OFFSET
	var tween := create_tween()
	tween.tween_property(floating_label, "position", floating_label.position + Vector2(0, -24), 1.0)
	tween.parallel().tween_property(floating_label, "modulate:a", 0.0, 1.0)
	tween.finished.connect(func() -> void:
		floating_label.queue_free()
	)

# Floats the WN an ally just gained ("+40") up from its Addition label and fades it out over a second, the
# same way the damage label floats in _apply_player_damage. The Addition label stays hidden as the template
# and a copy is floated each time, so it can show while a damage number is still floating.
func _show_ally_addition(member: Dictionary, amount: int) -> void:
	if amount <= 0:
		return
	var addition_label: Label = member["addition_label"]
	var floating_label := addition_label.duplicate() as Label
	floating_label.name = "AdditionFloat"
	floating_label.text = "+%d" % amount
	floating_label.visible = true
	floating_label.modulate.a = 1.0
	member["container"].add_child(floating_label)
	floating_label.position = addition_label.position
	var tween := create_tween()
	tween.tween_property(floating_label, "position", floating_label.position + Vector2(0, -24), 1.0)
	tween.parallel().tween_property(floating_label, "modulate:a", 0.0, 1.0)
	tween.finished.connect(func() -> void:
		floating_label.queue_free()
	)

# Floats the WN an enemy just gained over it, the same way _show_enemy_damage floats the damage it takes:
# a copy of its Addition label floats up from the battle root, a little below and right of where damage shows.
func _show_enemy_addition(entry: Dictionary, amount: int) -> void:
	if amount <= 0:
		return
	var addition_label: Label = entry["addition_label"]
	var floating_label := addition_label.duplicate() as Label
	floating_label.name = "EnemyAdditionFloat"
	floating_label.text = "+%d" % amount
	floating_label.modulate.a = 1.0
	add_child(floating_label)
	floating_label.size = addition_label.size
	var enemy_rect: Rect2 = entry["sprite"].get_global_rect()
	floating_label.global_position = enemy_rect.get_center() - floating_label.size * 0.5 + ENEMY_ADDITION_OFFSET
	var tween := create_tween()
	tween.tween_property(floating_label, "position", floating_label.position + Vector2(0, -24), 1.0)
	tween.parallel().tween_property(floating_label, "modulate:a", 0.0, 1.0)
	tween.finished.connect(func() -> void:
		floating_label.queue_free()
	)

# Gives an ally WN, up to its max WN, and floats the WN it actually gained. Returns that amount.
func _restore_ally_wn(member: Dictionary, amount: float) -> int:
	var ally_resource: Resource = member["resource"]
	var before: float = ally_resource.current_WN
	ally_resource.current_WN = minf(ally_resource.max_WN, before + amount)
	var gained := int(ally_resource.current_WN - before)
	_update_ally_stats(member)
	_show_ally_addition(member, gained)
	return gained

# Gives the active enemy WN, up to its max WN, and floats the WN it actually gained. Returns that amount.
func _restore_enemy_wn(amount: float) -> int:
	var before: int = int(current_enemy_WN)
	current_enemy_WN = mini(int(enemy.WN), before + roundi(amount))
	var gained: int = int(current_enemy_WN) - before
	set_WN(active_enemy["bar"], current_enemy_WN, enemy.WN)
	_show_enemy_addition(active_enemy, gained)
	return gained

# Takes WN off the active enemy, updates its bar and floats the damage number over it.
func _apply_enemy_damage(amount: int) -> void:
	if amount <= 0:
		return
	current_enemy_WN = max(0, current_enemy_WN - amount)
	set_WN(active_enemy["bar"], current_enemy_WN, enemy.WN)
	_show_enemy_damage(amount)
	# Any UNTIL_DAMAGED (>a#) or remove_on_damage condition ends once the enemy is dealt damage, in either slot.
	var expired: Array[StatusEffect] = []
	if _ends_on_damage(enemy_secondary_condition):
		expired.append(enemy_secondary_condition)
		_clear_enemy_slot(false)
	if _ends_on_damage(enemy_condition):
		expired.append(enemy_condition)
		_clear_enemy_slot(true)
	if not expired.is_empty():
		_check_enemy_condition()
		_apply_expired_enemy_conditions(expired)

# Puts a status effect on the active enemy for its full duration, the same way an ally's go on (see
# _apply_condition): it takes the main slot, and a different condition already there moves to the second slot
# if that is free, so two conditions (such as CONFLAGRANT and EMPOISONED) can be on the enemy together. With
# both slots full, the main one is replaced. The same condition put on again starts over in the slot it is in.
# load() hands every caller the same condition resource, so it is only ever read, never changed.
func _apply_enemy_condition(condition_path: String, applier: Resource = null) -> void:
	var status_effect := load(condition_path) as StatusEffect
	if status_effect == null:
		push_error("Failed to load status effect: %s" % condition_path)
		return
	if _is_condition_prevented_for_enemy(status_effect):
		return
	var floating: Array[StatusEffect] = [status_effect]
	# Remove any conditions listed in removes_on_apply (e.g. BRACING removing DEBILE).
	for to_remove in status_effect.removes_on_apply:
		if to_remove == null:
			continue
		if _is_same_condition(enemy_secondary_condition, to_remove):
			_clear_enemy_slot(false)
		if _is_same_condition(enemy_condition, to_remove):
			_clear_enemy_slot(true)
	var tracking := _tracking_for(status_effect, null, applier)
	if status_effect.duration_type == "ROUND" and applier == enemy:
		tracking["fresh"] = true
	if _is_same_condition(enemy_secondary_condition, status_effect) and not _is_same_condition(enemy_condition, status_effect):
		_put_enemy_condition(status_effect, false, tracking)
	else:
		if enemy_condition != null and not _is_same_condition(enemy_condition, status_effect) and enemy_secondary_condition == null and status_effect.afflicts.is_empty():
			enemy_secondary_condition = enemy_condition
			enemy_secondary_condition_turns_remaining = enemy_condition_turns_remaining
			enemy_secondary_condition_tracking = enemy_condition_tracking
		_put_enemy_condition(status_effect, true, tracking)
		# Conditions it afflicts (>e) take the second slot and last until it ends.
		for linked in status_effect.afflicts:
			if enemy_secondary_condition != null:
				push_warning("%s has no free condition slot for %s, which %s afflicts" % [enemy.name, linked.effect_name, status_effect.effect_name])
				break
			_put_enemy_condition(linked, false)
			floating.append(linked)
	_check_enemy_condition()
	for floated in floating:
		_float_condition_label(active_enemy["condition_float_label"], floated)
	for extra in status_effect.applies_on_apply:
		if extra == null or extra.resource_path.is_empty() or _is_same_condition(extra, status_effect):
			continue
		_apply_enemy_condition(extra.resource_path, applier)

# Puts a condition in the active enemy's main slot (main = true) or second slot.
# One it gets during its own turn (the Flying Saucer's ABDUCT puts CONSTRICTED on itself) is marked "fresh", so it
# doesn't count down at the end of that turn (see _advance_enemy_condition_turn), the same as for an ally.
func _put_enemy_condition(status_effect: StatusEffect, main: bool, tracking: Dictionary = {}) -> void:
	if enemy_is_acting:
		tracking["fresh"] = true
	if main:
		enemy_condition = status_effect
		enemy_condition_turns_remaining = _starting_turns(status_effect)
		enemy_condition_tracking = tracking
	else:
		enemy_secondary_condition = status_effect
		enemy_secondary_condition_turns_remaining = _starting_turns(status_effect)
		enemy_secondary_condition_tracking = tracking

# Empties the active enemy's main slot (main = true) or second slot. Call _check_enemy_condition afterwards.
func _clear_enemy_slot(main: bool) -> void:
	if main:
		enemy_condition = null
		enemy_condition_turns_remaining = 0
		enemy_condition_tracking = {}
	else:
		enemy_secondary_condition = null
		enemy_secondary_condition_turns_remaining = 0
		enemy_secondary_condition_tracking = {}

# Empties both of the active enemy's condition slots and hides its icons (when it is defeated).
func _clear_enemy_conditions() -> void:
	_clear_enemy_slot(true)
	_clear_enemy_slot(false)
	_check_enemy_condition()

# The conditions currently on the active enemy: its main condition, then its second one.
func _active_enemy_conditions() -> Array[StatusEffect]:
	var active: Array[StatusEffect] = []
	if enemy_condition != null and enemy_condition_turns_remaining > 0:
		active.append(enemy_condition)
		if enemy_secondary_condition != null and enemy_secondary_condition_turns_remaining > 0:
			active.append(enemy_secondary_condition)
	return active

# Floats a condition's name up from a fighter's Condition label and fades it out over a second, the same way the
# damage numbers float (see _apply_player_damage). The Condition label itself stays hidden as the template and a
# copy of it is floated each time, so conditions put on together (such as one and the condition it afflicts) each
# get their own, each starting one line below the ones still floating.
func _float_condition_label(condition_label: Label, status_effect: StatusEffect) -> void:
	if condition_label == null or status_effect == null:
		return
	var holder := condition_label.get_parent()
	var still_floating := 0
	for child in holder.get_children():
		if child.has_meta("condition_float"):
			still_floating += 1
	var floating_label := condition_label.duplicate() as Label
	floating_label.name = "ConditionFloat"
	floating_label.set_meta("condition_float", true)
	floating_label.text = status_effect.effect_name.strip_edges()
	floating_label.visible = true
	floating_label.modulate.a = 1.0
	holder.add_child(floating_label)
	floating_label.position = condition_label.position + Vector2(0, condition_label.size.y * still_floating)
	var tween := create_tween()
	tween.tween_property(floating_label, "position", floating_label.position + Vector2(0, -24), 2.5)
	tween.parallel().tween_property(floating_label, "modulate:a", 0.0, 3)
	tween.finished.connect(func() -> void:
		floating_label.queue_free()
	)

# Tidies the active enemy's condition slots the way check_condition does an ally's, then shows its main
# condition's icon in ConditionIcon and its second one's in ConditionIcon2. A LINKED condition (>e) ends with
# the condition that put it on, and the second condition moves up to the main slot when the main one ends.
func _check_enemy_condition() -> void:
	var main_active := enemy_condition != null and enemy_condition_turns_remaining > 0
	if enemy_secondary_condition != null and enemy_secondary_condition.duration_type == "LINKED":
		if not main_active or not enemy_condition.afflicts.has(enemy_secondary_condition):
			_clear_enemy_slot(false)
	if enemy_secondary_condition != null and enemy_secondary_condition_turns_remaining <= 0:
		_clear_enemy_slot(false)
	if not main_active:
		_clear_enemy_slot(true)
		if enemy_secondary_condition != null:
			enemy_condition = enemy_secondary_condition
			enemy_condition_turns_remaining = enemy_secondary_condition_turns_remaining
			enemy_condition_tracking = enemy_secondary_condition_tracking
			_clear_enemy_slot(false)
	_show_enemy_condition_icons()
	_sync_vhm_debuff(enemy, _active_enemy_conditions())

# Shows each of the active enemy's conditions in its icon slot (main, then second), hiding the empty ones.
func _show_enemy_condition_icons() -> void:
	var active := _active_enemy_conditions()
	for i in enemy_condition_icons.size():
		var icon_slot: TextureRect = enemy_condition_icons[i]
		if i < active.size():
			_condition_icon_for_status(icon_slot, active[i])
		else:
			_stop_animated_condition_icon(icon_slot)
			icon_slot.hide()

# Whether any of the active enemy's conditions has the given custom property (e.g. "is_constricted").
func _enemy_has_condition(property_name: String) -> bool:
	return _active_enemy_conditions().any(func(status_effect: StatusEffect) -> bool: return status_effect.custom_properties.has(property_name))

# Whether any of the active enemy's conditions deals damage over time.
func _enemy_has_condition_damage() -> bool:
	return _active_enemy_conditions().any(func(status_effect: StatusEffect) -> bool: return _deals_condition_damage(status_effect))

# Whether the active enemy is constricted, so it can't make a move (see enemy_turn).
func _is_enemy_constricted() -> bool:
	return _active_enemy_conditions().any(func(status_effect: StatusEffect) -> bool: return status_effect.custom_properties.has("is_constricted"))

# Deals the active enemy's condition damage (CONFLAGRANT, EMPOISONED, ERODING), worked out the same way as
# the allies' (see _condition_damage). Each of its conditions that deals damage does, one after the other.
func _apply_enemy_condition_damage() -> void:
	for status_effect in _active_enemy_conditions():
		if not _deals_condition_damage(status_effect) or current_enemy_WN <= 0:
			continue
		_apply_enemy_damage(_condition_damage(status_effect, enemy.WN, current_enemy_WN))

# Counts the enemy's conditions down by one turn at the end of the enemy's turn. Only TURNS conditions count down.
# One put on during this turn (marked "fresh") starts counting down on the enemy's next turn instead.
func _advance_enemy_condition_turn() -> void:
	var expired: Array[StatusEffect] = []
	var main_fresh: bool = enemy_condition_tracking.get("fresh", false)
	var secondary_fresh: bool = enemy_secondary_condition_tracking.get("fresh", false)
	enemy_condition_tracking.erase("fresh")
	enemy_secondary_condition_tracking.erase("fresh")
	if enemy_condition != null and enemy_condition.duration_type == "TURNS" and not main_fresh:
		enemy_condition_turns_remaining = max(0, enemy_condition_turns_remaining - 1)
		if enemy_condition_turns_remaining <= 0:
			expired.append(enemy_condition)
	if enemy_secondary_condition != null and enemy_secondary_condition.duration_type == "TURNS" and not secondary_fresh:
		enemy_secondary_condition_turns_remaining = max(0, enemy_secondary_condition_turns_remaining - 1)
		if enemy_secondary_condition_turns_remaining <= 0:
			expired.append(enemy_secondary_condition)
	_check_enemy_condition()
	if not expired.is_empty():
		_apply_expired_enemy_conditions(expired)

# The names of an ally's conditions, taken from its current_condition ({condition name: resource path}) and
# sorted alphabetically: {"EMPOISONED": ..., "CONFLAGRANT": ...} gives ["CONFLAGRANT", "EMPOISONED"].
func _sorted_condition_names(ally_resource: Resource) -> Array[String]:
	var names: Array[String] = []
	for condition_name in ally_resource.current_condition:
		names.append(str(condition_name).strip_edges())
	names.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
	return names

# Refreshes an ally's condition label once its conditions change: its sorted condition names are kept in its
# party entry ("condition_names"), and the label starts again from the first. _cycle_condition_names then
# switches it to the next name every CONDITION_NAME_SECONDS. If the names haven't changed, the label carries
# on from where it is.
func _refresh_condition_names(member: Dictionary) -> void:
	var names := _sorted_condition_names(member["resource"])
	if str(names) == str(member["condition_names"]):
		return
	member["condition_names"] = names
	member["condition_name_index"] = 0
	_show_condition_name(member)

# Shows the ally's current condition name (from "condition_names" at "condition_name_index") in its
# condition label, or nothing if it has no conditions.
func _show_condition_name(member: Dictionary) -> void:
	var condition_label: Label = member["condition_label"]
	if condition_label == null:
		return
	var names: Array = member["condition_names"]
	condition_label.text = names[member["condition_name_index"]] if not names.is_empty() else ""

# Every CONDITION_NAME_SECONDS, moves each ally with more than one condition on to its next condition name,
# going back to the first after the last.
func _cycle_condition_names() -> void:
	for member in party:
		var names: Array = member["condition_names"]
		if names.size() < 2:
			continue
		member["condition_name_index"] = (member["condition_name_index"] + 1) % names.size()
		_show_condition_name(member)

# Applies a status effect on the ally whose resource file is ally_applied (such as
# "res://scripts/res/allies/ae.tres"), while preserving its main condition. Bracing is kept as a
# supplemental effect instead of replacing the active status, so states like CONFLAGRANT can coexist
# with the defensive bracing modifier. exertion_target is the target of the exertion causing it, which an
# UNTIL_TARGET_UNALIVE condition (>t*) lasts as long as. The result is recorded in that ally's current_condition.
func _apply_condition(condition_path: String, ally_applied: String, exertion_target: Resource = null, applier: Resource = null) -> void:
	var member := _party_member_for(ally_applied)
	if member.is_empty():
		return
	_select_ally(member)

	var loaded_effect := load(condition_path) as StatusEffect if not condition_path.is_empty() else null
	if loaded_effect != null and loaded_effect.custom_properties.has("is_bracing"):
		var bracing_effect := loaded_effect
		if _is_condition_prevented_for_ally(bracing_effect):
			return
		for to_remove in bracing_effect.removes_on_apply:
			if to_remove == null:
				continue
			if _is_same_condition(secondary_condition, to_remove):
				_clear_ally_slot(false)
			if _is_same_condition(condition, to_remove):
				_clear_ally_slot(true)
		var placed := false
		if condition != null and not condition.custom_properties.get("is_restricted", false):
			_put_ally_condition(bracing_effect, false, _tracking_for(bracing_effect, exertion_target, applier))
			placed = true
		elif condition == null:
			_put_ally_condition(bracing_effect, true, _tracking_for(bracing_effect, exertion_target, applier))
			placed = true
		if placed:
			check_condition()
			_float_condition_label(active_ally["condition_float_label"], bracing_effect)
			for extra in bracing_effect.applies_on_apply:
				if extra == null or extra.resource_path.is_empty() or _is_same_condition(extra, bracing_effect):
					continue
				_apply_ally_condition(extra, ally_applied, exertion_target, applier)
			return

	var new_condition := load(condition_path) as StatusEffect
	if new_condition == null:
		push_error("Failed to load status effect: %s" % condition_path)
		check_condition()
		return
	if _is_condition_prevented_for_ally(new_condition):
		return
	# Remove any conditions listed in removes_on_apply from either slot.
	for to_remove in new_condition.removes_on_apply:
		if to_remove == null:
			continue
		if _is_same_condition(secondary_condition, to_remove):
			_clear_ally_slot(false)
		if _is_same_condition(condition, to_remove):
			_clear_ally_slot(true)
	# The same condition put on again while it is in the second slot starts over there.
	if _is_same_condition(secondary_condition, new_condition) and not _is_same_condition(condition, new_condition):
		_put_ally_condition(new_condition, false, _tracking_for(new_condition, exertion_target, applier))
		check_condition()
		_float_condition_label(active_ally["condition_float_label"], new_condition)
		return
	# A new condition takes the main slot. A different condition already there moves to the second slot if that
	# is free, so two conditions (such as CONFLAGRANT and EMPOISONED) can be on the ally together; with both
	# slots full, the main one is replaced. One that afflicts another condition (>e) needs the second slot for it.
	if condition != null and not _is_same_condition(condition, new_condition) and secondary_condition == null and new_condition.afflicts.is_empty():
		secondary_condition = condition
		secondary_condition_turns_remaining = condition_turns_remaining
		secondary_condition_fresh = condition_fresh
		secondary_condition_tracking = condition_tracking
	_put_ally_condition(new_condition, true, _tracking_for(new_condition, exertion_target, applier))
	var floating: Array[StatusEffect] = [new_condition]
	# Conditions it afflicts (>e) take the second slot and last until it ends.
	for linked in new_condition.afflicts:
		if secondary_condition != null:
			push_warning("%s has no free condition slot for %s, which %s afflicts" % [ally.name, linked.effect_name, new_condition.effect_name])
			break
		_put_ally_condition(linked, false, {"source": new_condition})
		floating.append(linked)
	check_condition()
	for status_effect in floating:
		_float_condition_label(active_ally["condition_float_label"], status_effect)
	for extra in new_condition.applies_on_apply:
		if extra == null or extra.resource_path.is_empty() or _is_same_condition(extra, new_condition):
			continue
		_apply_ally_condition(extra, ally_applied, exertion_target, applier)

# Finds the party entry of the ally whose resource file is ally_applied.
func _party_member_for(ally_applied: String) -> Dictionary:
	for member in party:
		if member["resource"].resource_path == ally_applied:
			return member
	push_error("No ally in the battle has the resource file %s" % ally_applied)
	return {}

# Whether the active ally currently has a condition with the given custom property, such as "is_bracing".
# Each ally's conditions are checked on their own, so one ally's BRACING ending never affects another's.
func _has_condition(property_name: String) -> bool:
	for status_effect in _active_conditions():
		if status_effect.custom_properties.has(property_name):
			return true
	return false

# Records the active ally's conditions in its resource file's current_condition, as condition name: condition path,
# e.g. {"CONFLAGRANT": "res://scripts/res/conditions/conflagrant.tres"}.
func _record_current_conditions() -> void:
	var recorded := {}
	for status_effect in _active_conditions():
		recorded[status_effect.effect_name] = status_effect.resource_path
	ally.current_condition = recorded

# Clears every ally's current_condition and alt_texture when the battle ends, since conditions don't carry over between battles.
func _clear_recorded_conditions() -> void:
	for ally_resource in State.party:
		ally_resource.current_condition = {}
		ally_resource.alt_texture = null

# Whether the active ally is the one whose turn it is.
func _is_acting_ally() -> bool:
	return not acting_ally.is_empty() and is_same(active_ally, acting_ally)

# How many turns a condition starts with. Only TURNS conditions (x[n]) count down; the others are kept at 1
# until whatever ends them happens.
func _starting_turns(status_effect: StatusEffect) -> int:
	return status_effect.duration_turns if status_effect.duration_type == "TURNS" else 1

# What a newly applied condition needs to track to know when it ends (see condition_tracking).
func _tracking_for(status_effect: StatusEffect, exertion_target: Resource, applier: Resource = null) -> Dictionary:
	var tracking: Dictionary = {}
	if status_effect.duration_type == "UNTIL_TARGET_UNALIVE":
		tracking["target"] = exertion_target if exertion_target != null else ally
	elif status_effect.duration_type == "ROUND":
		tracking["acted"] = {}
	if status_effect.remove_on_applier_unalive and applier != null:
		tracking["applier"] = applier
	return tracking

# Whether `incoming` is in the prevents_conditions of any active condition in `slots` (each [StatusEffect, turns]).
# It stays blocked for as long as the condition preventing it lasts. UNALIVE can't be prevented.
func _is_condition_prevented(incoming: StatusEffect, slots: Array) -> bool:
	if incoming == null or incoming.custom_properties.has("is_unalive"):
		return false
	for slot in slots:
		var active_effect: StatusEffect = slot[0]
		var turns: int = slot[1]
		if active_effect == null or turns <= 0:
			continue
		for prevented in active_effect.prevents_conditions:
			if prevented != null and _is_same_condition(prevented, incoming):
				return true
	return false

func _is_condition_prevented_for_ally(incoming: StatusEffect) -> bool:
	return _is_condition_prevented(incoming, [
		[condition, condition_turns_remaining],
		[secondary_condition, secondary_condition_turns_remaining],
	])

func _is_condition_prevented_for_enemy(incoming: StatusEffect) -> bool:
	return _is_condition_prevented(incoming, [
		[enemy_condition, enemy_condition_turns_remaining],
		[enemy_secondary_condition, enemy_secondary_condition_turns_remaining],
	])

# Applies each expired condition's `applies_on_expire` list to the active ally (if still in the fight).
func _apply_expired_ally_conditions(expired: Array[StatusEffect]) -> void:
	if ally == null or ally.current_WN <= 0 or active_ally.get("disengaged", false):
		return
	for expired_effect in expired:
		if expired_effect == null:
			continue
		for next_effect in expired_effect.applies_on_expire:
			if next_effect == null or next_effect.resource_path.is_empty() or _is_same_condition(next_effect, expired_effect):
				continue
			_apply_ally_condition(next_effect, ally.resource_path, ally, ally)

# Applies each expired condition's `applies_on_expire` list to the active enemy (if still standing).
func _apply_expired_enemy_conditions(expired: Array[StatusEffect]) -> void:
	if enemy == null or current_enemy_WN <= 0 or active_enemy.get("defeated", false):
		return
	for expired_effect in expired:
		if expired_effect == null:
			continue
		for next_effect in expired_effect.applies_on_expire:
			if next_effect == null or next_effect.resource_path.is_empty() or _is_same_condition(next_effect, expired_effect):
				continue
			_apply_enemy_condition(next_effect.resource_path, enemy)

# Puts a condition in the active ally's main slot (main = true) or second slot.
func _put_ally_condition(status_effect: StatusEffect, main: bool, tracking: Dictionary = {}) -> void:
	if main:
		condition = status_effect
		condition_turns_remaining = _starting_turns(status_effect)
		condition_fresh = _is_acting_ally()
		condition_tracking = tracking
	else:
		secondary_condition = status_effect
		secondary_condition_turns_remaining = _starting_turns(status_effect)
		secondary_condition_fresh = _is_acting_ally()
		secondary_condition_tracking = tracking

# Empties the active ally's main slot (main = true) or second slot. Call check_condition afterwards.
func _clear_ally_slot(main: bool) -> void:
	if main:
		condition = null
		condition_turns_remaining = 0
		condition_fresh = false
		condition_tracking = {}
	else:
		secondary_condition = null
		secondary_condition_turns_remaining = 0
		secondary_condition_fresh = false
		secondary_condition_tracking = {}

# Counts down the active ally's TURNS conditions whose tick_timing is `timing` ("TURN_START" or "TURN_END"),
# on that ally's own turn. Conditions put on the ally earlier in this same turn are skipped, so they last
# until its next turn. A condition that deals damage (CONFLAGRANT, EMPOISONED, ERODING) does so each time it counts down.
func _tick_ally_conditions(timing: String) -> void:
	var expired: Array[StatusEffect] = []
	for main in [true, false]:
		var status_effect: StatusEffect = condition if main else secondary_condition
		var fresh: bool = condition_fresh if main else secondary_condition_fresh
		if status_effect == null or fresh:
			continue
		if status_effect.duration_type != "TURNS" or status_effect.tick_timing != timing:
			continue
		if _deals_condition_damage(status_effect):
			_apply_condition_damage(status_effect)
		# A burn that leaves the ally unalive replaces its conditions with UNALIVE, which doesn't count down.
		if ally.current_WN <= 0:
			return
		if main:
			condition_turns_remaining = max(0, condition_turns_remaining - 1)
			if condition_turns_remaining <= 0:
				expired.append(status_effect)
		else:
			secondary_condition_turns_remaining = max(0, secondary_condition_turns_remaining - 1)
			if secondary_condition_turns_remaining <= 0:
				expired.append(status_effect)
				_clear_ally_slot(false)
	check_condition()
	if not expired.is_empty():
		_apply_expired_ally_conditions(expired)

# Ends the active ally's conditions that have the given custom property (such as "is_bracing"), in either slot.
func _remove_ally_condition(property_name: String) -> void:
	if secondary_condition != null and secondary_condition.custom_properties.has(property_name):
		_clear_ally_slot(false)
	if condition != null and condition.custom_properties.has(property_name):
		_clear_ally_slot(true)
	check_condition()

# Whether a condition ends immediately when its fighter receives damage.
func _ends_on_damage(status_effect: StatusEffect) -> bool:
	return status_effect != null and (status_effect.duration_type == "UNTIL_DAMAGED" or status_effect.remove_on_damage)

# Ends the active ally's conditions that break on damage (UNTIL_DAMAGED or remove_on_damage), in either slot.
func _end_ally_conditions_on_damage() -> void:
	var expired: Array[StatusEffect] = []
	if _ends_on_damage(secondary_condition):
		expired.append(secondary_condition)
		_clear_ally_slot(false)
	if _ends_on_damage(condition):
		expired.append(condition)
		_clear_ally_slot(true)
	if not expired.is_empty():
		check_condition()
		_apply_expired_ally_conditions(expired)

# Ends the active ally's conditions with the given duration_type, in either slot.
func _end_ally_conditions_by_duration(duration_type: String) -> void:
	var ended := false
	if secondary_condition != null and secondary_condition.duration_type == duration_type:
		_clear_ally_slot(false)
		ended = true
	if condition != null and condition.duration_type == duration_type:
		_clear_ally_slot(true)
		ended = true
	if ended:
		check_condition()

# Called when a fighter (ally or enemy, by its resource) completes a turn, skipped turns included. Every ally's
# and enemy's ROUND condition (CONSTRICTED) records it, and counts down once every fighter still in the battle
# has completed a turn since it was applied. The affected's own turn that it was applied in doesn't count.
func _note_turn_completed(fighter: Resource) -> void:
	var previous_ally := active_ally
	for member in party:
		_select_ally(member)
		var expired: Array[StatusEffect] = []
		for main in [true, false]:
			var status_effect: StatusEffect = condition if main else secondary_condition
			if status_effect == null or status_effect.duration_type != "ROUND":
				continue
			var fresh: bool = condition_fresh if main else secondary_condition_fresh
			if fighter == ally and fresh:
				continue
			var tracking: Dictionary = condition_tracking if main else secondary_condition_tracking
			var acted: Dictionary = tracking.get_or_add("acted", {})
			acted[fighter] = true
			if _everyone_has_acted(acted):
				if main:
					condition_turns_remaining = max(0, condition_turns_remaining - 1)
					if condition_turns_remaining <= 0:
						expired.append(status_effect)
						_clear_ally_slot(true)
					else:
						tracking["acted"] = {}
				else:
					secondary_condition_turns_remaining = max(0, secondary_condition_turns_remaining - 1)
					if secondary_condition_turns_remaining <= 0:
						expired.append(status_effect)
						_clear_ally_slot(false)
					else:
						tracking["acted"] = {}
		if not expired.is_empty():
			check_condition()
			_apply_expired_ally_conditions(expired)
	if not previous_ally.is_empty():
		_select_ally(previous_ally)

	var previous_enemy := active_enemy
	for enemy_entry in enemies:
		if enemy_entry["defeated"]:
			continue
		_select_enemy(enemy_entry)
		var expired: Array[StatusEffect] = []
		for main in [true, false]:
			var status_effect: StatusEffect = enemy_condition if main else enemy_secondary_condition
			if status_effect == null or status_effect.duration_type != "ROUND":
				continue
			var tracking: Dictionary = enemy_condition_tracking if main else enemy_secondary_condition_tracking
			if fighter == enemy and tracking.get("fresh", false):
				tracking["fresh"] = false
				continue
			var acted: Dictionary = tracking.get_or_add("acted", {})
			acted[fighter] = true
			if _everyone_has_acted(acted):
				if main:
					enemy_condition_turns_remaining = max(0, enemy_condition_turns_remaining - 1)
					if enemy_condition_turns_remaining <= 0:
						expired.append(status_effect)
						_clear_enemy_slot(true)
					else:
						tracking["acted"] = {}
				else:
					enemy_secondary_condition_turns_remaining = max(0, enemy_secondary_condition_turns_remaining - 1)
					if enemy_secondary_condition_turns_remaining <= 0:
						expired.append(status_effect)
						_clear_enemy_slot(false)
					else:
						tracking["acted"] = {}
		if not expired.is_empty():
			_check_enemy_condition()
			_apply_expired_enemy_conditions(expired)
	if not previous_enemy.is_empty():
		_select_enemy(previous_enemy)

# Whether every fighter still in the battle (standing allies and enemies) is in `acted`.
func _everyone_has_acted(acted: Dictionary) -> bool:
	for member in _living_allies():
		if not acted.has(member["resource"]):
			return false
	for enemy_entry in _living_enemies():
		if not acted.has(enemy_entry["resource"]):
			return false
	return true

# Whether a fighter (ally or enemy, by its resource) is Unalive: an ally with no WN left, or a defeated enemy.
func _is_fighter_unalive(fighter: Resource) -> bool:
	for member in party:
		if member["resource"] == fighter:
			return fighter.current_WN <= 0
	for enemy_entry in enemies:
		if enemy_entry["resource"] == fighter:
			return enemy_entry["defeated"]
	return true

# Ends every ally's and enemy's conditions that depend on a now-Unalive fighter:
# UNTIL_TARGET_UNALIVE (>t*) when its exertion target is Unalive, and remove_on_applier_unalive
# (such as ABDUCTED) when the specific fighter instance that applied it is Unalive.
func _end_conditions_on_unalive_targets() -> void:
	var previous_ally := active_ally
	for member in party:
		_select_ally(member)
		var expired: Array[StatusEffect] = []
		for main in [true, false]:
			var status_effect: StatusEffect = condition if main else secondary_condition
			if status_effect == null:
				continue
			var tracking: Dictionary = condition_tracking if main else secondary_condition_tracking
			var target_dead: bool = status_effect.duration_type == "UNTIL_TARGET_UNALIVE" and _is_fighter_unalive(tracking.get("target"))
			var applier_dead: bool = status_effect.remove_on_applier_unalive and tracking.has("applier") and _is_fighter_unalive(tracking.get("applier"))
			if target_dead or applier_dead:
				expired.append(status_effect)
				_clear_ally_slot(main)
		if not expired.is_empty():
			check_condition()
			_apply_expired_ally_conditions(expired)
	if not previous_ally.is_empty():
		_select_ally(previous_ally)

	var previous_enemy := active_enemy
	for entry in _living_enemies():
		_select_enemy(entry)
		var expired: Array[StatusEffect] = []
		for main in [true, false]:
			var status_effect: StatusEffect = enemy_condition if main else enemy_secondary_condition
			if status_effect == null or not status_effect.remove_on_applier_unalive:
				continue
			var tracking: Dictionary = enemy_condition_tracking if main else enemy_secondary_condition_tracking
			if tracking.has("applier") and _is_fighter_unalive(tracking.get("applier")):
				expired.append(status_effect)
				_clear_enemy_slot(main)
		if not expired.is_empty():
			_check_enemy_condition()
			_apply_expired_enemy_conditions(expired)
	if not previous_enemy.is_empty():
		_select_enemy(previous_enemy)

# Puts the active ally in COUNTERING. Like bracing, it sits beside a condition the ally already has
# (such as CONFLAGRANT) as the second icon, or takes the main slot if the ally has none.
func _apply_countering() -> void:
	var countering_effect := load(COUNTERING_CONDITION_PATH) as StatusEffect
	if countering_effect == null:
		push_error("Failed to load status effect: %s" % COUNTERING_CONDITION_PATH)
		return
	_put_ally_condition(countering_effect, condition == null)
	check_condition()
	_float_condition_label(active_ally["condition_float_label"], countering_effect)

# Whether the active ally is COUNTERING, in either condition slot.
func _is_countering() -> bool:
	for status_effect in [condition, secondary_condition]:
		if status_effect != null and status_effect.custom_properties.has("is_countering"):
			return true
	return false

# Ends the active ally's COUNTERING once a kinetic hit has used it up.
func _clear_countering() -> void:
	_remove_ally_condition("is_countering")

# The countering ally hits back at the attacking enemy for COUNTER_FACTOR of the damage it dealt.
# COUNTERING is used up, so the other enemies' kinetic attacks land as normal.
func _counter_enemy() -> void:
	player_damage = roundi(COUNTER_FACTOR * enemy_DO)
	display_text("%s counters the blow." % ally.name)
	await textbox_closed
	_clear_countering()
	_apply_enemy_damage(player_damage)
	await _play_enemy_animation(&"enemy_damaged")
	display_text("%s deals %d damage." % [ally.name, player_damage])
	await textbox_closed

# Marks the active ally as unalive once its WN reaches 0. Other allies' conditions that last until this
# ally is Unalive (>t*) end too.
func _apply_unalive() -> void:
	_lock_out_active_ally(UNALIVE_CONDITION_PATH)
	_end_conditions_on_unalive_targets()

# Marks the active ally as disengaged (the DISENGAGED condition). It keeps its WN, and while DISENGAGED lasts it
# is out of the fight: enemies can't target it and its turns are skipped. DISENGAGED is a TURNS condition, so it
# counts down on those skipped turns (an exertion's duration can make it last longer, such as RECALCITRATE's 2),
# and the ally comes back once it ends (see _tick_ally_conditions_with_return). If every ally still standing is
# disengaged at once, the battle ends as a disengagement.
func _apply_disengaged() -> void:
	active_ally["disengaged"] = true
	_lock_out_active_ally(DISENGAGED_CONDITION_PATH)

# Puts the active ally in ABDUCTED. Like DISENGAGED, the ally is out of the fight while it lasts: enemies can't
# target it and its turns are skipped. It still counts down on those skipped turns, and the ally comes back
# once it ends (see _return_from_abduction). Every condition the
# ally had is removed first, so ABDUCTED is its only one. (Applying an empty condition path would keep
# damage-over-time conditions, BRACING and COUNTERING, so both slots are emptied directly instead.)
func _apply_abducted(abducted: StatusEffect, applier: Resource = null) -> void:
	_clear_ally_slot(true)
	_clear_ally_slot(false)
	_put_ally_condition(abducted, true, _tracking_for(abducted, null, applier))
	check_condition()
	_float_condition_label(active_ally["condition_float_label"], abducted)

# The active ally's ABDUCTED condition, or null if it isn't abducted.
func _abduction() -> StatusEffect:
	for status_effect in _active_conditions():
		if status_effect.custom_properties.has("is_abducted"):
			return status_effect
	return null

# Whether an ally (a party entry) is abducted right now.
func _is_abducted(member: Dictionary) -> bool:
	_store_active_ally()
	for slot in [["condition", "condition_turns_remaining"], ["secondary_condition", "secondary_condition_turns_remaining"]]:
		var status_effect: StatusEffect = member[slot[0]]
		if status_effect != null and member[slot[1]] > 0 and status_effect.custom_properties.has("is_abducted"):
			return true
	return false

# The allies enemies can attack: those still in the fight who aren't abducted.
func _targetable_allies() -> Array[Dictionary]:
	var targetable: Array[Dictionary] = []
	for member in _living_allies():
		if not _is_abducted(member):
			targetable.append(member)
	return targetable

# Counts down the active ally's conditions (see _tick_ally_conditions). If that ends its ABDUCTED or
# DISENGAGED, the ally is back in the fight.
func _tick_ally_conditions_with_return(timing: String) -> void:
	var abduction := _abduction()
	var was_disengaged: bool = active_ally["disengaged"]
	_tick_ally_conditions(timing)
	if abduction != null and _abduction() == null and ally.current_WN > 0:
		await _return_from_abduction(abduction)
	if was_disengaged and not active_ally["disengaged"] and ally.current_WN > 0:
		display_text("%s rejoined the fight." % ally.name)
		await textbox_closed

# Brings the active ally back once its ABDUCTED ends. A randf roll decides whether it comes back harmed: at
# 0.5 or over, it gets a random condition (pick_random) from ABDUCTED's "post_abduction_conditions"; under
# 0.5, it comes back with nothing.
func _return_from_abduction(abduction: StatusEffect) -> void:
	display_text("%s was returned." % ally.name)
	await textbox_closed
	var post_conditions: Array = abduction.custom_properties.get("post_abduction_conditions", [])
	if post_conditions.is_empty():
		return
	if randf() >= 0.5:
		var picked: StatusEffect = post_conditions.pick_random()
		var returned := active_ally
		if _is_prevented_for(ally.resource_path, picked):
			return
		_apply_ally_condition(picked, ally.resource_path, ally)
		_select_ally(returned)
		await _announce_condition(ally.name, picked)

# Replaces every condition on the active ally with one that keeps it out of the battle, such as unalive
# or disengaged. UNALIVE never counts down; DISENGAGED counts down on the ally's skipped turns.
func _lock_out_active_ally(condition_path: String) -> void:
	var lock_out := load(condition_path) as StatusEffect
	if lock_out == null:
		push_error("Failed to load status effect: %s" % condition_path)
		return
	_clear_ally_slot(false)
	_put_ally_condition(lock_out, true)
	check_condition()
	_float_condition_label(active_ally["condition_float_label"], lock_out)

# Records the active ally's conditions in its current_condition, then refreshes its condition names (which
# its condition label switches between, see _refresh_condition_names) and icons. Whether that ally can act
# while constricted is decided when its turn starts, in _start_ally_turn.
func check_condition() -> void:
	var main_active := condition != null and condition_turns_remaining > 0
	# A LINKED condition (>e) ends with the condition that put it on.
	if secondary_condition != null and secondary_condition.duration_type == "LINKED":
		if not main_active or secondary_condition_tracking.get("source") != condition:
			_clear_ally_slot(false)
	if not main_active:
		_clear_ally_slot(true)
		# The second condition (such as BRACING) moves up when the main one ends, so it stays active.
		if secondary_condition != null and secondary_condition_turns_remaining > 0:
			condition = secondary_condition
			condition_turns_remaining = secondary_condition_turns_remaining
			condition_fresh = secondary_condition_fresh
			condition_tracking = secondary_condition_tracking
		_clear_ally_slot(false)
	# Once DISENGAGED has ended, the ally is back in the fight.
	if not active_ally.is_empty() and active_ally["disengaged"] and not _has_condition("is_disengaged"):
		active_ally["disengaged"] = false
	_record_current_conditions()
	_refresh_condition_names(active_ally)
	_sync_vhm_debuff(ally, _active_conditions())
	_show_condition_icons()
	_update_condition_portrait()
	_refresh_menu_selection()

# The conditions currently on the active ally: its main condition, then its second one.
func _active_conditions() -> Array[StatusEffect]:
	var active: Array[StatusEffect] = []
	if condition != null and condition_turns_remaining > 0:
		active.append(condition)
		if secondary_condition != null and secondary_condition_turns_remaining > 0:
			active.append(secondary_condition)
	return active

# Whether a condition's indicator is a portrait replacement: is_portrait is ticked and portrait_replace has
# portraits in it (keyed by ally index). If it is ticked but empty, the ally keeps its own portrait.
func _is_condition_portrait(status_effect: StatusEffect) -> bool:
	if status_effect == null or not status_effect.is_portrait:
		return false
	if status_effect.portrait_replace.is_empty():
		push_warning("%s has is_portrait ticked but no portrait_replace portraits, so the portrait isn't replaced" % status_effect.effect_name)
		return false
	return true

# Puts the portrait a condition assigns to an ally into that ally's alt_texture, picked from the condition's
# portrait_replace by the ally's index. With no condition (null), or none for this ally, alt_texture is cleared.
func _set_alt_texture(ally_resource: Resource, status_effect: StatusEffect) -> void:
	ally_resource.alt_texture = null
	if status_effect == null:
		return
	var alt_portrait: Texture = status_effect.portrait_replace.get(ally_resource.index)
	if alt_portrait == null:
		push_warning("%s has no portrait in portrait_replace for %s (index %d)" % [status_effect.effect_name, ally_resource.name, ally_resource.index])
		return
	ally_resource.alt_texture = alt_portrait

# Shows the active ally's alt portrait while it has a portrait condition (such as ERODING or DISENGAGED), and its
# own portrait again once that condition has ended. With two portrait conditions, the main one's is used.
func _update_condition_portrait() -> void:
	var portrait_condition: StatusEffect = null
	for status_effect in _active_conditions():
		if _is_condition_portrait(status_effect):
			portrait_condition = status_effect
			break
	_set_alt_texture(ally, portrait_condition)
	var portrait: TextureRect = active_ally["portrait"]
	portrait.texture = ally.alt_texture if ally.alt_texture != null else ally.texture

# Shows the active ally's condition icons in the slots their icon_pos asks for. "center" conditions
# (UNALIVE, DISENGAGED) go in CenterCondition; "top" conditions (TARGETED) go in TopCondition, above the
# portrait; "side" conditions fill SideCondition, then SideCondition2, in the order main condition, second condition.
func _show_condition_icons() -> void:
	var side_icons: Array = active_ally["side_condition_icons"]
	var center_icon: TextureRect = active_ally["center_condition_icon"]
	var top_icon: TextureRect = active_ally["top_condition_icon"]
	for icon_slot: TextureRect in side_icons:
		icon_slot.hide()
	center_icon.hide()
	top_icon.hide()

	var side_index := 0
	for status_effect in _active_conditions():
		if status_effect.icon_pos == "center":
			_condition_icon_for_status(center_icon, status_effect)
			continue
		if status_effect.icon_pos == "top":
			_condition_icon_for_status(top_icon, status_effect)
			continue
		if status_effect.icon_pos != "side":
			push_error("%s has icon_pos \"%s\"; expected \"side\", \"center\" or \"top\", so it is shown on the side" % [status_effect.effect_name, status_effect.icon_pos])
		if side_index < side_icons.size():
			_condition_icon_for_status(side_icons[side_index], status_effect)
			side_index += 1

# Puts a status effect's sprite, trimmed to its visible pixels, into the given icon slot and shows it.
#
# A condition whose icon is animated (see _is_condition_icon_animated) plays its animated_icon in the slot instead.
func _condition_icon_for_status(icon_slot: TextureRect, status_effect: StatusEffect) -> void:
	if icon_slot == null or status_effect == null:
		if icon_slot != null:
			icon_slot.hide()
		return
	if _is_condition_icon_animated(status_effect):
		_play_animated_condition_icon(icon_slot, status_effect.animated_icon)
		return
	_stop_animated_condition_icon(icon_slot)
	if status_effect.icon == null:
		icon_slot.hide()
		return
	var icon_image := status_effect.icon.get_image()
	if icon_image == null or icon_image.is_empty():
		push_error("Condition icon has no image data: %s" % status_effect.effect_name)
		icon_slot.hide()
		return
	var icon_texture := AtlasTexture.new()
	icon_texture.atlas = status_effect.icon
	icon_texture.region = Rect2(icon_image.get_used_rect())
	icon_slot.texture = icon_texture
	icon_slot.show()

# Whether a condition's icon is animated: is_icon_animated is ticked and animated_icon has an animation with
# frames in it. If it is ticked but there is nothing to play, the static icon is shown instead.
func _is_condition_icon_animated(status_effect: StatusEffect) -> bool:
	if status_effect == null or not status_effect.is_icon_animated:
		return false
	if _condition_icon_animation(status_effect.animated_icon) == &"":
		push_warning("%s has is_icon_animated ticked but no animated_icon frames, so its static icon is shown" % status_effect.effect_name)
		return false
	return true

# The animation an animated condition icon plays: the first one in its SpriteFrames that has frames, or &"" if none does.
func _condition_icon_animation(frames: SpriteFrames) -> StringName:
	if frames == null:
		return &""
	for animation_name in frames.get_animation_names():
		if frames.get_frame_count(animation_name) > 0:
			return animation_name
	return &""

# Plays an animated condition icon in an icon slot. The animation plays on an AnimatedSprite2D inside the slot
# (made the first time it is needed), scaled so its visible pixels fit the slot, the way static icons are trimmed.
func _play_animated_condition_icon(icon_slot: TextureRect, frames: SpriteFrames) -> void:
	var animated_icon := icon_slot.get_node_or_null("AnimatedIcon") as AnimatedSprite2D
	if animated_icon == null:
		animated_icon = AnimatedSprite2D.new()
		animated_icon.name = "AnimatedIcon"
		icon_slot.add_child(animated_icon)
	icon_slot.texture = null
	var animation_name := _condition_icon_animation(frames)
	var used_rect := _animated_icon_used_rect(frames, animation_name)
	animated_icon.centered = false
	var fit := minf(icon_slot.size.x / used_rect.size.x, icon_slot.size.y / used_rect.size.y)
	animated_icon.scale = Vector2(fit, fit)
	# Puts the centre of the visible pixels in the centre of the slot.
	animated_icon.position = icon_slot.size * 0.5 - (used_rect.position + used_rect.size * 0.5) * fit
	animated_icon.show()
	if animated_icon.sprite_frames != frames or animated_icon.animation != animation_name or not animated_icon.is_playing():
		animated_icon.sprite_frames = frames
		animated_icon.play(animation_name)
	icon_slot.show()

# Stops and hides the animated icon in an icon slot, if it has one, so a static icon can show there.
func _stop_animated_condition_icon(icon_slot: TextureRect) -> void:
	var animated_icon := icon_slot.get_node_or_null("AnimatedIcon") as AnimatedSprite2D
	if animated_icon != null:
		animated_icon.stop()
		animated_icon.hide()

# The area covering the visible pixels of every frame of an animated icon, worked out once per animation.
func _animated_icon_used_rect(frames: SpriteFrames, animation_name: StringName) -> Rect2:
	var key := [frames, animation_name]
	if _animated_icon_rects.has(key):
		return _animated_icon_rects[key]
	var used_rect := Rect2()
	for i in frames.get_frame_count(animation_name):
		var frame := frames.get_frame_texture(animation_name, i)
		if frame == null:
			continue
		var image := frame.get_image()
		var frame_rect := Rect2(image.get_used_rect()) if image != null and not image.is_empty() else Rect2(Vector2.ZERO, frame.get_size())
		if frame_rect.has_area():
			used_rect = frame_rect if not used_rect.has_area() else used_rect.merge(frame_rect)
	if not used_rect.has_area():
		used_rect = Rect2(Vector2.ZERO, Vector2.ONE)
	_animated_icon_rects[key] = used_rect
	return used_rect

# Deals a condition's damage to the active ally. Called each time the condition counts down on the ally's turn.
func _apply_condition_damage(status_effect: StatusEffect) -> void:
	var damage := _condition_damage(status_effect, ally.max_WN, ally.current_WN)
	if damage <= 0:
		return
	_apply_player_damage(damage)

# Whether a condition deals damage when it counts down: it has extra_max_wn_factor or extra_current_wn_factor
# in its stat_multipliers.
func _deals_condition_damage(status_effect: StatusEffect) -> bool:
	if status_effect == null:
		return false
	return status_effect.stat_multipliers.has("extra_max_wn_factor") or status_effect.stat_multipliers.has("extra_current_wn_factor")

# The damage a condition deals to a fighter with the given max and current WN: its max WN chip plus its
# current WN chip (a condition with only one of the two factors deals only that one).
func _condition_damage(status_effect: StatusEffect, max_wn: float, current_wn: float) -> int:
	return _max_wn_damage(status_effect, max_wn) + _current_wn_damage(status_effect, current_wn)

# extra_max_wn_factor chips away a share of the fighter's max WN (CONFLAGRANT 0.1, EMPOISONED). If the condition
# has "min_max_edf" [min, max] in its custom_properties, the damage is kept within that range
# (EMPOISONED: at least 5 and at most 17).
func _max_wn_damage(status_effect: StatusEffect, max_wn: float) -> int:
	if not status_effect.stat_multipliers.has("extra_max_wn_factor"):
		return 0
	var damage := int(max_wn * float(status_effect.stat_multipliers["extra_max_wn_factor"]))
	if status_effect.custom_properties.has("min_max_edf"):
		var damage_range: Variant = status_effect.custom_properties["min_max_edf"]
		damage = clampi(damage, int(damage_range[0]), int(damage_range[1]))
	return damage

# extra_current_wn_factor chips away a share of the fighter's current WN instead (ERODING 0.5): at 30/50 WN,
# a factor of 0.5 deals 30 * 0.5 = 15.
func _current_wn_damage(status_effect: StatusEffect, current_wn: float) -> int:
	if not status_effect.stat_multipliers.has("extra_current_wn_factor"):
		return 0
	return int(current_wn * float(status_effect.stat_multipliers["extra_current_wn_factor"]))

# Puts a fighter's VHM debuff on or takes it off so it matches its active conditions: on (once) while one of
# them has extra_vhm_factor (ERODING), off when none does. Called whenever the fighter's conditions change.
func _sync_vhm_debuff(fighter: Resource, active: Array) -> void:
	var factor := 0.0
	for status_effect in active:
		if status_effect != null and status_effect.stat_multipliers.has("extra_vhm_factor"):
			factor = float(status_effect.stat_multipliers["extra_vhm_factor"])
			break
	var applied: float = vhm_debuffs.get(fighter, 0.0)
	if is_equal_approx(applied, factor):
		return
	if applied != 0.0:
		_remove_vhm_debuff(fighter)
	if factor != 0.0:
		_apply_vhm_debuff(fighter, factor)

# Lowers a fighter's VHM by extra_vhm_factor: VHM * (1 - extra_vhm_factor). ERODING's 0.2 takes 12 VHM to 9.6.
func _apply_vhm_debuff(fighter: Resource, factor: float) -> void:
	if factor >= 1.0:
		push_error("extra_vhm_factor must be under 1, got %s" % factor)
		return
	fighter.VHM = fighter.VHM * (1.0 - factor)
	vhm_debuffs[fighter] = factor

# Gives a fighter its VHM back once the debuff ends: VHM / (1 - extra_vhm_factor), so 9.6 goes back to 12.
# Rounded to 3 decimals so repeated debuffs don't leave floating-point leftovers in the ally's VHM.
func _remove_vhm_debuff(fighter: Resource) -> void:
	var factor: float = vhm_debuffs.get(fighter, 0.0)
	vhm_debuffs.erase(fighter)
	if factor == 0.0:
		return
	fighter.VHM = snappedf(fighter.VHM / (1.0 - factor), 0.001)

# Enter, or Z (the overworld's interact key), confirms a choice or closes a message.
func _is_accept(event: InputEvent) -> bool:
	return event.is_action_pressed("ui_accept") or event.is_action_pressed("interact")

# Only Z (interact) or Enter closes the reward box.
func _is_reward_close(event: InputEvent) -> bool:
	if event.is_action_pressed("interact"):
		return true
	var key := event as InputEventKey
	return key != null and (key.keycode in [KEY_ENTER, KEY_KP_ENTER] or key.physical_keycode in [KEY_ENTER, KEY_KP_ENTER])

# X (menu_back) or Esc (ui_cancel) backs out of a sub-panel.
func _is_back(event: InputEvent) -> bool:
	return event.is_action_pressed("menu_back") or event.is_action_pressed("ui_cancel")

# Handles accept-key dismissal and keyboard navigation across the battle menu panels.
func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return

	if _is_message_open():
		var closes: bool = _is_reward_close(event) if $RewardBox.visible else _is_accept(event)
		if closes:
			var viewport := get_viewport()
			if viewport == null:
				return
			viewport.set_input_as_handled()
			_close_textbox(textbox_id, false)
		return

	# While picking an enemy, left/right/accept/back go to the target selection instead of the menu.
	if selecting_target:
		_target_selection_input(event)
		return
	# The same while picking who an article is used on.
	if selecting_article_target:
		_article_target_input(event)
		return

	var buttons := _get_active_menu_buttons()
	if buttons.is_empty():
		return

	var is_exertion_menu = $ExertPanel.visible
	var is_article_menu = $ArticlePanel.visible
	# X or Esc leaves the exertion or article panel and goes back to the action menu, like Backspace in the pause menu.
	if (is_exertion_menu or is_article_menu) and _is_back(event):
		if is_exertion_menu:
			_hide_exert_panel()
		else:
			_hide_article_panel()
		$NamePanel.show()
		$ControlPanel.show()
		_refresh_menu_selection()
		get_viewport().set_input_as_handled()
		return
	if (is_exertion_menu or is_article_menu) and (event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right")):
		var step: int = -1 if event.is_action_pressed("ui_left") else 1
		if is_exertion_menu:
			_switch_exertion_column(step)
		else:
			_switch_article_column(step)
		get_viewport().set_input_as_handled()
		return
	var selected_index = exertion_index if is_exertion_menu else article_index if is_article_menu else action_index
	if event.is_action_pressed("ui_up"):
		selected_index = posmod(selected_index - 1, buttons.size())
	elif event.is_action_pressed("ui_down"):
		selected_index = posmod(selected_index + 1, buttons.size())
	elif _is_accept(event):
		var viewport := get_viewport()
		if viewport == null:
			return
		viewport.set_input_as_handled()
		buttons[selected_index].emit_signal("pressed")
		return
	else:
		return

	if is_exertion_menu:
		exertion_index = selected_index
	elif is_article_menu:
		article_index = selected_index
	else:
		action_index = selected_index
	_refresh_menu_selection()
	get_viewport().set_input_as_handled()

# Shows a battle text box and temporarily hides the action menu while the message is on screen.
# The text box closes when the player presses enter or after TEXTBOX_AUTO_CLOSE_SECONDS, whichever comes first.
func display_text(text):
	$ControlPanel.hide()
	$NamePanel.hide()
	$CombatDialogue.hide()
	$Textbox.show()
	$Textbox/Message.text = text
	_refresh_menu_selection()
	_start_message_timer(TEXTBOX_AUTO_CLOSE_SECONDS)

# Shows a line spoken by an ally in the combat dialogue, with the speaker's name above it.
# It closes like the text box, from the enter key or after DIALOGUE_AUTO_CLOSE_SECONDS, and also emits textbox_closed.
# speaker_index is the speaking ally's index (0 Æ, 1 Elizyka, 2 Klêtzt, 3 Wilseffn); left out, it's the active ally.
func display_dialogue(speaker: String, text: String, speaker_index: int = -1) -> void:
	$ControlPanel.hide()
	$NamePanel.hide()
	$Textbox.hide()
	$CombatDialogue/Name/PlayerName.text = speaker
	$CombatDialogue/Message.text = text
	# Like the exertion panel, only the speaking ally's container stays on screen, in AE's spot.
	if ALLY_CONTAINERS.has(speaker_index):
		_focus_ally_container(get_node(ALLY_CONTAINERS[speaker_index]))
	else:
		_focus_active_ally_container()
	$CombatDialogue.show()
	_refresh_menu_selection()
	_start_message_timer(DIALOGUE_AUTO_CLOSE_SECONDS)

# Starts the auto-close timer for the message that was just shown.
func _start_message_timer(seconds: float) -> void:
	textbox_id += 1
	get_tree().create_timer(seconds).timeout.connect(_close_textbox.bind(textbox_id, true))

# Whether the text box or the combat dialogue is on screen.
func _is_message_open() -> bool:
	return $Textbox.visible or $CombatDialogue.visible or $RewardBox.visible

# Closes the text box or combat dialogue once, either from the enter key or from the auto-close timer.
# The ID check stops an old timer from closing a newer message that is already on screen.
func _close_textbox(id: int, timed_out: bool) -> void:
	if not _is_message_open() or (timed_out and id != textbox_id):
		return
	# The reward box never closes from a timer.
	if timed_out and $RewardBox.visible:
		return
	if $CombatDialogue.visible:
		$CombatDialogue.hide()
		_restore_ally_containers()
	$Textbox.hide()
	$RewardBox.hide()
	_refresh_menu_selection()
	textbox_closed.emit()

# Whether the fighter (a party or enemies entry) can use the exertion: it is off cooldown and under its usage limit.
func _is_exertion_available(entry: Dictionary, exertion: Resource) -> bool:
	return entry["cooldowns"].get(exertion.name, 0) <= 0 and entry["uses"].get(exertion.name, 0) < exertion.usage_limit

# Whether the enemy (an enemies entry) has any exertion it can use right now.
func _has_available_exertion(entry: Dictionary) -> bool:
	for exertion in entry["resource"].exertions_list.values():
		if exertion != null and _is_exertion_available(entry, exertion):
			return true
	return false

# Records that the fighter used an exertion: starts its cooldown and counts towards its usage limit.
# One extra turn is added to the cooldown because the turn it was used on counts down too, so a
# cooldown of 1 makes the fighter miss that exertion for its next turn.
func _set_cooldown_and_usage(entry: Dictionary, exertion: Resource) -> void:
	if exertion.cooldown > 0:
		entry["cooldowns"][exertion.name] = exertion.cooldown + 1
	entry["uses"][exertion.name] = entry["uses"].get(exertion.name, 0) + 1

# Counts down every exertion the fighter has on cooldown, at the end of its own turn.
func _advance_cooldowns(entry: Dictionary) -> void:
	for exertion_name in entry["cooldowns"]:
		entry["cooldowns"][exertion_name] = max(0, entry["cooldowns"][exertion_name] - 1)

# Returns the next living enemy to act this round: highest ERL first, breaking ties randomly.
func _next_enemy() -> Dictionary:
	var living := _living_enemies()
	if living.is_empty():
		return {}
	var candidates: Array[Dictionary] = []
	for entry in living:
		if entry["turns"] == 0:
			candidates.append(entry)
	if candidates.is_empty():
		for entry in enemies:
			entry["turns"] = 0
		candidates = living
	var best_erl: float = candidates[0]["resource"].ERL
	for entry in candidates:
		if entry["resource"].ERL > best_erl:
			best_erl = entry["resource"].ERL
	var tied: Array[Dictionary] = []
	for entry in candidates:
		if entry["resource"].ERL == best_erl:
			tied.append(entry)
	return tied.pick_random()

# The chosen enemy attacks the standing ally with the highest AGR (see _highest_agr_ally), its own condition ticks, and control passes to the next
# combatant by ERL. The allies' conditions don't count down here; each ally's count down on its own turn.
func enemy_turn(chosen_enemy: Dictionary = {}):
	_store_active_ally()
	if _living_allies().is_empty():
		await _party_out_of_battle()
		return
	var next_enemy := chosen_enemy if not chosen_enemy.is_empty() else _next_enemy()
	if next_enemy.is_empty():
		return
	next_enemy["turns"] = 1
	_select_enemy(next_enemy)
	# A condition that deals damage (CONFLAGRANT, EMPOISONED, ERODING) hurts the enemy at the start of its turn,
	# and may defeat it before it attacks.
	if _enemy_has_condition_damage():
		_apply_enemy_condition_damage()
		await _play_enemy_animation(&"enemy_damaged")
		if await _resolve_enemy_defeat():
			return
		if active_enemy["defeated"]:
			_next_turn()
			return
	# A constricted enemy loses its turn, like a constricted ally. With every ally still in the fight abducted, there
	# is nobody to attack, and the turn passes too.
	if _is_enemy_constricted() or _targetable_allies().is_empty():
		display_text(("%s misses the beat." if _is_enemy_constricted() else "%s finds no valid target.") % enemy.name)
		await textbox_closed
		_advance_enemy_condition_turn()
		_advance_cooldowns(active_enemy)
		_note_turn_completed(enemy)
		await _reposition_after_enemy_turn()
		_next_turn()
		return
	# The enemy makes a move, and again while it has extra turns left (FLEET), the same way as an ally (see
	# _end_ally_move). Its conditions and cooldowns count down only once, after its last move.
	var enemy_moves_made := 0
	enemy_is_acting = true
	while true:
		# The enemy attacks the standing ally with the highest AGR. Its resource_path identifies that ally so the
		# exertion's conditions are applied to (or removed from) that ally's current_condition only, never the others'.
		var attacked_ally: String = _highest_agr_ally()["resource"].resource_path
		var battle_over: bool = await _enemy_attack(attacked_ally)
		if battle_over:
			enemy_is_acting = false
			return
		_select_enemy(next_enemy)
		enemy_moves_made += 1
		if active_enemy["defeated"] or _is_enemy_constricted() or _living_allies().is_empty() or _targetable_allies().is_empty() \
				or enemy_moves_made > _enemy_extra_turns() or not _has_available_exertion(active_enemy):
			break
		display_text("%s moves again." % enemy.name)
		await textbox_closed
	enemy_is_acting = false
	if not active_enemy["defeated"]:
		_advance_enemy_condition_turn()
		_advance_cooldowns(active_enemy)
		_note_turn_completed(enemy)
	if _living_allies().is_empty():
		await _party_out_of_battle()
		return
	# Every enemy turn ends with the enemies that can reposition swapping places.
	await _reposition_after_enemy_turn()
	_next_turn()

# Returns how many extra moves the active enemy gets each turn: the extra_turns in its conditions'
# custom_properties added up (FLEET: 1), the same as _extra_turns for an ally.
func _enemy_extra_turns() -> int:
	var extra := 0
	for status_effect in _active_enemy_conditions():
		extra += int(status_effect.custom_properties.get("extra_turns", 0))
	return extra

# Picks which standing ally the enemy attacks by AGR (aggro), the same way _next_turn picks who acts by ERL:
# every standing ally's AGR (with its conditions, see _ally_agr) is collected into an array, which is traversed to find the highest AGR. The ally
# with the highest AGR is attacked; only when several share the highest AGR is one of them picked at random.
func _highest_agr_ally() -> Dictionary:
	var candidates: Array[Dictionary] = []
	for member in _targetable_allies():
		candidates.append({"entry": member, "agr": _ally_agr(member)})

	var best_agr: float = candidates[0]["agr"]
	for candidate in candidates:
		if candidate["agr"] > best_agr:
			best_agr = candidate["agr"]
	var tied: Array[Dictionary] = []
	for candidate in candidates:
		if candidate["agr"] == best_agr:
			tied.append(candidate)

	return tied.pick_random()["entry"]

# An ally's AGR right now. Its two condition slots are checked, main condition first: a condition with an
# "AGR" flat modifier (such as TARGETED, AGR 3) changes the ally's AGR to that value while it is active.
# With no such condition, it is the AGR in the ally's resource file.
func _ally_agr(member: Dictionary) -> float:
	# The active ally's slots live in the shared condition variables until saved to its party entry.
	_store_active_ally()
	var slots := [
		[member["condition"], member["condition_turns_remaining"]],
		[member["secondary_condition"], member["secondary_condition_turns_remaining"]],
	]
	for slot in slots:
		var status_effect: StatusEffect = slot[0]
		if status_effect != null and slot[1] > 0 and status_effect.flat_modifiers.has("AGR"):
			return float(status_effect.flat_modifiers["AGR"])
	return float(member["resource"].AGR)

# The active enemy's attack on the ally whose resource file is attacked_ally (picked in enemy_turn):
# resolves one of the enemy's exertions on that ally.
# Returns true if the battle has ended (a counter defeated the last enemy), so the enemy turn stops.
func _enemy_attack(attacked_ally: String) -> bool:
	var target := _party_member_for(attacked_ally)
	if target.is_empty():
		return false
	_select_ally(target)
	display_text("%s attacks %s" % [enemy.name, ally.name])
	await textbox_closed
	enemy_DO = 0
	enemy_DI = 0
	# `exertions` repeats names to weigh the odds. Only the ones off cooldown and under their limit are rolled.
	var pool: Array[Resource] = []
	for exertion_name in enemy.exertions:
		var candidate: Resource = enemy.exertions_list.get(exertion_name)
		if candidate == null:
			push_error("%s has no %s in its exertions_list" % [enemy.name, exertion_name])
		elif _is_exertion_available(active_enemy, candidate):
			pool.append(candidate)
	if pool.is_empty():
		push_error("%s has no available exertions" % enemy.name)
		return false
	var exertion: Resource = pool.pick_random()
	_set_cooldown_and_usage(active_enemy, exertion)
	display_text("%s decides to %s" % [enemy.name, exertion.name])
	await textbox_closed
	target_was_bracing = _has_condition("is_bracing")
	# Checked before the exertion's conditions land, since they can push other conditions out.
	target_was_countering = _is_countering()
	await _apply_exertion_conditions(exertion, enemy, attacked_ally)
	await _apply_metric_changes(exertion, enemy)
	# A countering target takes none of a kinetic hit and strikes back. Other delivery types, and exertions
	# that deal no damage, aren't countered and don't use COUNTERING up.
	if target_was_countering and enemy_DO > 0 and exertion.delivery_type == "Kinetic":
		await _counter_enemy()
		if await _resolve_enemy_defeat():
			return true
		if active_enemy["defeated"]:
			return false
	return false

# A fighter's damage output with the given EM: (VHM + EB) * EM * condition modifiers * damage variance.
func _damage_output(attacker: Resource, exertion_modifier: float) -> float:
	var DV := randf_range(0.95, 1.05)
	return (attacker.VHM + attacker.EB) * exertion_modifier * attacker.pi_ACM * DV

# Applies an exertion's user_metric_changes and target_metric_changes. With `affects_user` off, it leaves its user
# alone (every target after the first of an exertion with targets_all_in_group).
func _apply_metric_changes(exertion: Resource, user: Resource, target: Dictionary = {}, affects_user: bool = true) -> void:
	var user_changes: Dictionary = exertion.user_metric_changes if affects_user else {}
	var target_changes: Dictionary = exertion.target_metric_changes
	# User MT cost / gain.
	if user == ally and (user_changes.has("MT") or user_changes.has("MT_percent")):
		var mt_cost := Exertions.mt_price(exertion)
		if user_changes.has("MT_percent"):
			mt_cost += roundi(ally.max_MT * float(user_changes["MT_percent"]))
		ally.current_MT = clampi(ally.current_MT - mt_cost, 0, ally.max_MT)
		_update_ally_stats(active_ally)
	# User WN cost / gain (positive takes WN, negative restores WN).
	var user_wn_cost := float(user_changes.get("WN", 0))
	var user_wn_pct := float(user_changes.get("WN_percent", 0))
	if user == ally:
		user_wn_cost += ally.max_WN * user_wn_pct
		if user_wn_cost < 0:
			_restore_ally_wn(active_ally, -user_wn_cost)
		elif user_wn_cost > 0:
			_apply_player_damage(ceili(user_wn_cost))
	elif user == enemy:
		user_wn_cost += enemy.WN * user_wn_pct
		if user_wn_cost < 0:
			_restore_enemy_wn(-user_wn_cost)
		elif user_wn_cost > 0:
			_apply_enemy_damage(roundi(user_wn_cost))
	# Target direct metric changes (WN, MT, WN_percent, MT_percent — positive restores, negative damages/drains).
	var resolved_target := target
	if resolved_target.is_empty():
		resolved_target = {"ally": active_ally} if user == enemy else ({"enemy": active_enemy} if exertion.get("targets_enemy") else {"ally": active_ally})
	if target_changes.has("WN") or target_changes.has("MT") or target_changes.has("WN_percent") or target_changes.has("MT_percent"):
		var user_entry := active_ally
		var wn_delta := float(target_changes.get("WN", 0))
		var mt_delta := int(target_changes.get("MT", 0))
		var wn_pct := float(target_changes.get("WN_percent", 0))
		var mt_pct := float(target_changes.get("MT_percent", 0))
		if resolved_target.has("enemy"):
			wn_delta += enemy.WN * wn_pct
			if wn_delta > 0:
				_restore_enemy_wn(wn_delta)
			elif wn_delta < 0:
				_apply_enemy_damage(roundi(-wn_delta))
		else:
			var target_member: Dictionary = resolved_target["ally"]
			var target_res: Resource = target_member["resource"]
			wn_delta += target_res.max_WN * wn_pct
			mt_delta += roundi(target_res.max_MT * mt_pct)
			if wn_delta > 0:
				_restore_ally_wn(target_member, wn_delta)
			elif wn_delta < 0:
				_select_ally(target_member)
				_apply_player_damage(ceili(-wn_delta))
			if mt_delta != 0:
				target_res.current_MT = clampi(target_res.current_MT + mt_delta, 0, target_res.max_MT)
				_update_ally_stats(target_member)
			if not user_entry.is_empty():
				_select_ally(user_entry)
	# Target EM damage.
	if not target_changes.has("EM"):
		return
	var em := float(target_changes["EM"])
	if user == ally and exertion.hits_user and affects_user:
		await _apply_shared_damage(em)
		return
	var damage_output := _damage_output(user, em)
	if user == enemy:
		enemy_DO = int(damage_output)
		_damage_active_ally(exertion)
		return
	if resolved_target.has("enemy"):
		player_damage = roundi(damage_output * (_debile_multiplier(_active_enemy_conditions()) if exertion.delivery_type == "Kinetic" else 1.0))
		await _damage_active_enemy()
	else:
		var user_entry := active_ally
		var target_member: Dictionary = resolved_target["ally"]
		_select_ally(target_member)
		var dmg := roundi(damage_output * (_debile_multiplier(_active_conditions()) if exertion.delivery_type == "Kinetic" else 1.0))
		_apply_player_damage(dmg)
		display_text("%s took %d damage" % [ally.name, dmg])
		await textbox_closed
		_select_ally(user_entry)

# For an exertion that hits both the chosen enemy and its user (PULVERISE). Both take the same damage:
#   DO = VHM * EM * DV
#   DI = the lowest of the enemy's WN, the user's WN and DO
# So it never deals more than the weaker of the two has left: with the enemy at 40 WN and the user at 15,
# both take 15. The user can use it even at 1 WN, and then both take 1.
func _apply_shared_damage(exertion_modifier: float) -> void:
	var DV := randf_range(0.95, 1.05)
	var damage_output := roundi(ally.VHM * exertion_modifier * DV)
	player_damage = mini(damage_output, mini(int(current_enemy_WN), int(ally.current_WN)))
	await _damage_active_enemy()
	_apply_player_damage(player_damage)
	display_text("%s took %d damage" % [ally.name, player_damage])
	await textbox_closed

# Deals player_damage to the active enemy and announces it.
func _damage_active_enemy() -> void:
	_apply_enemy_damage(player_damage)
	await _play_enemy_animation(&"enemy_damaged")
	display_text("%s dealt %d damage" % [ally.name, player_damage])
	await textbox_closed

# Returns the kinetic DI multiplier from DEBILE if present in `status_effects`, otherwise 1.0.
func _debile_multiplier(status_effects: Array[StatusEffect]) -> float:
	for status_effect in status_effects:
		if status_effect != null and status_effect.custom_properties.has("is_debile"):
			return float(status_effect.flat_modifiers.get("pi_tDIM", 1.5))
	return 1.0

# Works out enemy_DI from enemy_DO and deals it to the ally under attack. Bracing only reduces Kinetic
# exertions, and is used up by the first one that hits; any other delivery type doesn't use it up.
# DEBILE increases incoming Kinetic damage by its pi_tDIM factor (1.5x).
func _damage_active_ally(exertion: Resource) -> void:
	enemy_DI = enemy_DO
	if exertion.delivery_type == "Kinetic" and enemy_DO > 0:
		enemy_DI = int(enemy_DI * _debile_multiplier(_active_conditions()))
	if target_was_bracing and exertion.delivery_type == "Kinetic" and enemy_DO > 0:
		var bracing_effect := load(BRACING_CONDITION_PATH) as StatusEffect
		if bracing_effect == null:
			push_error("Failed to load the bracing status effect")
			return
		# Read only: the bracing resource is shared by every ally, so its values are never changed here.
		enemy_DI = int(enemy_DI * float(bracing_effect.flat_modifiers.get("pi_tDIM", 0.5)))
		_remove_ally_condition("is_bracing")
	if target_was_countering and enemy_DO > 0 and exertion.delivery_type == "Kinetic":
		enemy_DI = 0
	if enemy_DI > 0:
		_apply_player_damage(enemy_DI)

# Applies an exertion's User Effects (user_condition_remove, user_condition_add) and Target Effects
# (target_condition_remove, target_condition_add). With `affects_user` off, it skips the User Effects and
# conditions_on_party (every target after the first of an exertion with targets_all_in_group).
func _apply_exertion_conditions(exertion: Resource, user: Resource, attacked_ally: String = "", target: Dictionary = {}, affects_user: bool = true) -> void:
	var user_remove: Dictionary = exertion.user_condition_remove if affects_user else {}
	var user_add: Dictionary = exertion.user_condition_add if affects_user else {}
	var target_remove: Dictionary = exertion.target_condition_remove
	var target_add: Dictionary = exertion.target_condition_add

	# 1. User condition removals & additions.
	if not user_remove.is_empty():
		var user_target := {"enemy": active_enemy} if user == enemy else {"ally": active_ally}
		await _remove_conditions_from_target(user_remove, user_target)
	if not user_add.is_empty():
		var user_landed := _roll_condition_chances(user_add)
		for status_effect: StatusEffect in user_landed:
			if user == enemy:
				if current_enemy_WN <= 0:
					break
				if _is_condition_prevented_for_enemy(status_effect):
					continue
				_apply_enemy_condition(status_effect.resource_path, enemy)
				_override_condition_duration(status_effect, user_landed[status_effect], true)
				await _announce_condition(enemy.name, status_effect)
			else:
				if ally.current_WN <= 0:
					break
				var target_ref: Resource = enemy if target.has("enemy") else ally
				if _is_prevented_for(ally.resource_path, status_effect):
					continue
				_apply_ally_condition(status_effect, ally.resource_path, target_ref, ally)
				_override_condition_duration(status_effect, user_landed[status_effect], false)
				await _announce_condition(ally.name, status_effect)

	# 2. Target condition removals.
	var resolved_target := target
	if resolved_target.is_empty():
		resolved_target = {"ally": _party_member_for(attacked_ally)} if user == enemy else ({"enemy": active_enemy} if exertion.get("targets_enemy") else {"ally": active_ally})
	if not target_remove.is_empty():
		var prev_ally := active_ally
		await _remove_conditions_from_target(target_remove, resolved_target)
		if user == ally and not prev_ally.is_empty():
			_select_ally(prev_ally)

	# 3. Target condition additions.
	var landed := _roll_condition_chances(target_add)

	if user == enemy:
		for status_effect: StatusEffect in landed:
			if _is_prevented_for(attacked_ally, status_effect):
				continue
			_apply_ally_condition(status_effect, attacked_ally, ally, enemy)
			_override_condition_duration(status_effect, landed[status_effect], false)
			if status_effect.custom_properties.has("is_abducted"):
				display_text("%s was abducted." % ally.name)
				await textbox_closed
			elif status_effect.custom_properties.has("is_disengaged") and active_ally["disengaged"]:
				await _announce_condition(ally.name, status_effect)
		return
	if exertion.get("conditions_on_party"):
		if affects_user:
			await _apply_party_conditions(landed)
		return
	var user_entry := active_ally
	var on_enemy: bool = resolved_target.has("enemy")
	for status_effect: StatusEffect in landed:
		if on_enemy:
			if current_enemy_WN <= 0:
				return
			if _is_condition_prevented_for_enemy(status_effect):
				continue
			_apply_enemy_condition(status_effect.resource_path, user_entry["resource"])
			_override_condition_duration(status_effect, landed[status_effect], true)
			await _announce_condition(enemy.name, status_effect)
		else:
			var dest_member: Dictionary = resolved_target.get("ally", user_entry)
			var dest_res: Resource = dest_member["resource"]
			if dest_res.current_WN <= 0:
				return
			if _is_prevented_for(dest_res.resource_path, status_effect):
				continue
			_apply_ally_condition(status_effect, dest_res.resource_path, enemy if exertion.targets_enemy else dest_res, user_entry["resource"])
			_override_condition_duration(status_effect, landed[status_effect], false)
			await _announce_condition(dest_res.name, status_effect)
	_select_ally(user_entry)

# Rolls each condition in an exertion's condition_add against its "chance" and returns the ones that land, as
# condition: duration. Each roll is randf(), between 0 and 1: the condition lands if the roll is below its chance,
# and isn't applied otherwise. So a chance of 1 always lands, 0.5 lands half the time and 0 never does.
func _roll_condition_chances(condition_add: Dictionary) -> Dictionary:
	var landed := {}
	for status_effect in condition_add:
		if not status_effect is StatusEffect:
			push_error("condition_add keys must be condition files, not %s" % status_effect)
			continue
		var entry: Dictionary = condition_add[status_effect]
		var chance := float(entry.get("chance", 1.0))
		if chance >= 1.0 or randf() < chance:
			landed[status_effect] = entry.get("duration")
	return landed

# Makes a condition that was just put on last `duration` of the affected's turns instead of its own duration_turns,
# so an exertion can give a condition a different duration from the one in its resource file. A null duration keeps
# the condition's own. on_enemy says whether it went on the active enemy or the active ally. Only TURNS conditions
# count down, so other kinds (such as CONSTRICTED's ROUND or UNALIVE's ENCOUNTER) keep their own way of ending and
# their duration should be null.
func _override_condition_duration(status_effect: StatusEffect, duration: Variant, on_enemy: bool) -> void:
	if duration == null:
		return
	if status_effect.duration_type != "TURNS" and status_effect.duration_type != "ROUND":
		push_warning("%s's duration can't be overridden: it is a %s condition, not TURNS or ROUND" % [status_effect.effect_name, status_effect.duration_type])
		return
	var turns := int(duration)
	if on_enemy:
		if _is_same_condition(enemy_condition, status_effect):
			enemy_condition_turns_remaining = turns
		elif _is_same_condition(enemy_secondary_condition, status_effect):
			enemy_secondary_condition_turns_remaining = turns
		_check_enemy_condition()
	else:
		if _is_same_condition(condition, status_effect):
			condition_turns_remaining = turns
		elif _is_same_condition(secondary_condition, status_effect):
			secondary_condition_turns_remaining = turns
		check_condition()

# Gives the conditions that landed (condition: duration, from _roll_condition_chances) to every ally still in the
# fight, the user included (conditions_on_party, such as FOREDOOM's UNALIVE). The user is the active ally again afterwards.
func _apply_party_conditions(landed: Dictionary) -> void:
	var user := active_ally
	# Taken before any condition lands, since an ally made unalive drops out of _living_allies().
	var members := _living_allies()
	for status_effect: StatusEffect in landed:
		for member in members:
			if member["resource"].current_WN <= 0 or member["disengaged"]:
				continue
			if _is_prevented_for(member["resource"].resource_path, status_effect):
				continue
			_apply_ally_condition(status_effect, member["resource"].resource_path, user["resource"], user["resource"])
			_override_condition_duration(status_effect, landed[status_effect], false)
			await _announce_condition(member["resource"].name, status_effect)
	_select_ally(user)

# Whether a condition on the ally whose resource file is ally_applied blocks status_effect (prevents_conditions).
# Selects that ally, as _apply_ally_condition does. Checked before a condition is applied and announced, so a
# blocked one gets no "is now ..." message and its duration override isn't used.
func _is_prevented_for(ally_applied: String, status_effect: StatusEffect) -> bool:
	var member := _party_member_for(ally_applied)
	if member.is_empty():
		return false
	_select_ally(member)
	return _is_condition_prevented_for_ally(status_effect)

# Puts a condition on the ally whose resource file is ally_applied, through the process that condition uses.
# exertion_target is the target of the exertion causing it (see _apply_condition).
func _apply_ally_condition(status_effect: StatusEffect, ally_applied: String, exertion_target: Resource = null, applier: Resource = null) -> void:
	var member := _party_member_for(ally_applied)
	if member.is_empty():
		return
	_select_ally(member)
	if _is_condition_prevented_for_ally(status_effect):
		return
	var properties: Dictionary = status_effect.custom_properties
	if properties.has("is_unalive"):
		# Losing the rest of its WN is what makes an ally unalive.
		_apply_player_damage(ceili(ally.current_WN))
	elif properties.has("is_disengaged"):
		# An ally the hit has just made unalive stays unalive.
		if ally.current_WN > 0:
			_apply_disengaged()
	elif properties.has("is_abducted"):
		_apply_abducted(status_effect, applier)
	elif properties.has("is_countering"):
		_apply_countering()
	else:
		_apply_condition(status_effect.resource_path, ally_applied, exertion_target, applier)

# Announces the condition a fighter just received from an ally's exertion. UNALIVE shows on its own.
func _announce_condition(fighter_name: String, status_effect: StatusEffect) -> void:
	if status_effect.custom_properties.has("is_unalive"):
		return
	if status_effect.custom_properties.has("is_disengaged"):
		display_text(DISENGAGED_ANNOUNCEMENTS.pick_random() % fighter_name)
	else:
		display_text("%s is now %s." % [fighter_name, status_effect.effect_name.capitalize()])
	await textbox_closed

# Restores the allies after a loss, shows the defeat text, and sends the player to limbo, where AE stands on
# the tile it is placed on in limbo.tscn. Unalive allies (0 WN) come back with only 1 WN; anyone still
# standing is restored to full WN.
func player_defeated() -> void:
	display_text("The ensemble has failed.")
	await textbox_closed

	for ally_resource in State.party:
		ally_resource.current_WN = 1 if ally_resource.current_WN <= 0 else ally_resource.max_WN
		ally_resource.current_MT = ally_resource.max_MT
		ally_resource.turns = 0
	_clear_recorded_conditions()
	# No spawn point, so AE keeps its position from limbo.tscn.
	State.next_spawn = &""
	var scene_change_error = TransitionAnimation.change_scene("res://scenes/test/limbo/limbo.tscn")
	if scene_change_error != OK:
		push_error("Failed to load the limbo scene: %s" % scene_change_error)

# Ends the battle after every ally still standing has disengaged. Disengaged allies keep their WN,
# while unalive allies (0 WN) are restored to 1 WN so the party leaves with nobody at 0.
# The enemy isn't recorded as defeated; the outside scene puts AE back near the enemy, a step away from it.
func party_disengaged() -> void:
	display_text("The party disengaged.")
	await textbox_closed

	for member in party:
		if not member["disengaged"] and member["resource"].current_WN <= 0:
			member["resource"].current_WN = 1
		member["resource"].turns = 0
	_clear_recorded_conditions()
	State.disengaged_from_enemy = true
	var scene_change_error = TransitionAnimation.change_scene("res://scenes/test/act1/test_scene_player_house_outside.tscn")
	if scene_change_error != OK:
		State.disengaged_from_enemy = false
		push_error("Failed to load the outside scene: %s" % scene_change_error)

# ASSAULT first asks which enemy to hit; _assault resolves it once one is chosen.
func _on_assault_pressed() -> void:
	_begin_target_selection(_assault)

# Resolves the active ally's assault on the chosen enemy (the active enemy), then ends the ally's turn,
# or ends the battle if that was the last enemy standing.
func _assault() -> void:
	display_text("%s commits an assault!" % ally.name)
	await textbox_closed

	player_damage = roundi(_damage_output(ally, ally.EM) * _debile_multiplier(_active_enemy_conditions()))
	await _damage_active_enemy()

	if await _resolve_enemy_defeat():
		return

	_end_ally_move()

# If the active enemy has just run out of WN, plays its defeat. Returns true once every enemy is
# defeated and the battle is being left, so the caller stops instead of carrying on with the turn.
func _resolve_enemy_defeat() -> bool:
	if current_enemy_WN > 0 or active_enemy["defeated"]:
		return false
	await _enemy_defeated()
	if _living_enemies().is_empty():
		await _win_battle()
		return true
	return false

# Plays the active enemy's defeat. It stays in its slot, faded out, and can't be targeted or attack again.
func _enemy_defeated() -> void:
	active_enemy["defeated"] = true
	# Allies' conditions that last until this enemy is Unalive (>t*) end now.
	_end_conditions_on_unalive_targets()
	_clear_enemy_conditions()
	await _play_enemy_animation(&"enemy_dead")
	await _reposition_after_defeat()

# Whether an enemy entry currently has a condition with the given custom property (e.g. "is_constricted").
func _enemy_entry_has_condition(entry: Dictionary, property_name: String) -> bool:
	for slot in [["enemy_condition", "enemy_condition_turns_remaining"], ["enemy_secondary_condition", "enemy_secondary_condition_turns_remaining"]]:
		var status_effect: StatusEffect = entry[slot[0]]
		if status_effect != null and entry[slot[1]] > 0 and status_effect.custom_properties.has(property_name):
			return true
	return false

# The living enemies that can reposition (can_reposition and not constricted), in random order.
func _repositioning_enemies() -> Array[Dictionary]:
	_store_active_enemy()
	var repositioning_enemy: Array[Dictionary] = []
	for entry in _living_enemies():
		if entry["resource"].get("can_reposition") and not _enemy_entry_has_condition(entry, "is_constricted"):
			repositioning_enemy.append(entry)
	repositioning_enemy.shuffle()
	return repositioning_enemy

# After each enemy's turn, the enemies that can reposition are spread at random over the empty slots and
# the slots they are in. Each picks a random slot from that list, which is cut from it, so an enemy may
# move into an empty slot, swap with another repositioning enemy, or stay where it is.
func _reposition_after_enemy_turn() -> void:
	var repositioning_enemy := _repositioning_enemies()
	var open_slot_index := _empty_slot_indexes()
	for entry in repositioning_enemy:
		open_slot_index.append(entry["slot"])
	await _move_enemies_to_slots(_assign_random_slots(repositioning_enemy, open_slot_index))

# After an enemy dies, each enemy that can reposition moves to a random empty slot. Once none are left, the
# rest stay put.
func _reposition_after_defeat() -> void:
	await _move_enemies_to_slots(_assign_random_slots(_repositioning_enemies(), _empty_slot_indexes()))

# The slots the battle uses with no living enemy in them: their enemy was defeated, or the battle doesn't
# put an enemy there.
func _empty_slot_indexes() -> Array[int]:
	var empty_slot_index: Array[int] = []
	for slot_index in range(used_slot_count):
		if _living_enemy_in_slot(slot_index).is_empty():
			empty_slot_index.append(slot_index)
	return empty_slot_index

# Gives each enemy (already in random order) a random slot from slot_indexes, cutting each slot from the
# list once it is taken so two enemies never get the same one. Enemies left over once the list runs out
# get nothing and stay put. Returns [enemy entry, slot] pairs for _move_enemies_to_slots.
func _assign_random_slots(repositioning_enemy: Array[Dictionary], slot_indexes: Array[int]) -> Array:
	var moves: Array = []
	for entry in repositioning_enemy:
		if slot_indexes.is_empty():
			break
		var new_index := randi_range(0, slot_indexes.size() - 1)
		moves.append([entry, slot_indexes[new_index]])
		slot_indexes.remove_at(new_index)
	return moves

# The living enemy in a slot, or an empty dictionary if there isn't one.
func _living_enemy_in_slot(slot_index: int) -> Dictionary:
	for entry in enemies:
		if entry["slot"] == slot_index and not entry["defeated"]:
			return entry
	return {}

# Moves enemies into new slots, all at once. moves holds [enemy entry, slot] pairs. The panels left in the
# slots they take (a defeated enemy's, or an unused one) move into the slots they leave, so no two panels
# share a spot.
func _move_enemies_to_slots(moves: Array) -> void:
	var moving_panels: Array[Control] = []
	var vacated: Array[int] = []
	var taken: Array[int] = []
	for move in moves:
		moving_panels.append(move[0]["panel"])
		vacated.append(move[0]["slot"])
		taken.append(move[1])
	var new_slot_panels: Array[Control] = slot_panels.duplicate()
	var displaced: Array[Control] = []
	for slot_index in taken:
		if slot_panels[slot_index] not in moving_panels:
			displaced.append(slot_panels[slot_index])
	for move in moves:
		new_slot_panels[move[1]] = move[0]["panel"]
	var freed: Array[int] = []
	for slot_index in vacated:
		if slot_index not in taken:
			freed.append(slot_index)
	for i in range(displaced.size()):
		new_slot_panels[freed[i]] = displaced[i]

	slot_panels = new_slot_panels
	var tween: Tween = null
	for slot_index in range(slot_panels.size()):
		var panel := slot_panels[slot_index]
		for entry in enemies:
			if entry["panel"] == panel:
				entry["slot"] = slot_index
		if panel.position == slot_positions[slot_index] and panel.scale == slot_scales[slot_index]:
			continue
		if tween == null:
			tween = create_tween().set_parallel(true)
		tween.tween_property(panel, "position", slot_positions[slot_index], ENEMY_REPOSITION_SECONDS)
		tween.tween_property(panel, "scale", slot_scales[slot_index], ENEMY_REPOSITION_SECONDS)
	# Keeps the enemy list in left-to-right slot order, which target selection goes by.
	enemies.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["slot"] < b["slot"])
	if tween != null:
		await tween.finished

# Adds every enemy's droppings ({dropping: quantity}) to what Æ owns, and returns a Dictionary of
# {dropping: quantity_gained_in_this_encounter}, in the order they were first found. A dropping is either a
# name, or an article resource, whose own quantity goes up (the one the article panels show). "DEBRIS" adds
# to the DEBRIS article (State.debris_article), and any other name is counted in State.droppings.
func _collect_droppings() -> Dictionary:
	var gained: Dictionary = {}
	for entry: Dictionary in enemies:
		var enemy_droppings: Variant = entry["resource"].get("droppings")
		if not enemy_droppings is Dictionary:
			continue
		for dropping in enemy_droppings:
			var quantity := int(enemy_droppings[dropping])
			if quantity <= 0:
				continue
			if dropping is Resource:
				dropping.quantity += quantity
			elif str(dropping) == "DEBRIS":
				State.debris_article.quantity += quantity
			else:
				State.droppings[dropping] = int(State.droppings.get(dropping, 0)) + quantity
			gained[dropping] = int(gained.get(dropping, 0)) + quantity
	return gained

# The display name of a dropping, for the reward box.
func _dropping_name(dropping: Variant) -> String:
	if dropping is Resource:
		return dropping.name
	return str(dropping)

# Once every enemy is defeated, shows each dropping gained from the current encounter in the reward box,
# one row per dropping, attributed to a random party member from this encounter. Nothing shows if no
# dropping was gained.
func _announce_droppings() -> void:
	var member_names: Array[String] = []
	for member in party:
		if member.has("resource") and member["resource"] != null:
			member_names.append(member["resource"].name)
	if member_names.is_empty():
		member_names.append(State.party[0].name if not State.party.is_empty() else "Æ")
	var gained := _collect_droppings()
	var lines: Array = []
	for dropping in gained:
		var seizer_name: String = member_names.pick_random()
		lines.append("%s seized %d %s." % [seizer_name, gained[dropping], _dropping_name(dropping)])
	if lines.is_empty():
		return
	# The reward box only closes from a key press, so input must be on while it's open, even if something
	# (such as the devtool's instant victory) turned it off.
	var had_input := is_processing_input()
	set_process_input(true)
	display_rewards(lines)
	await textbox_closed
	set_process_input(had_input)

# Shows the reward box with one row per line. The IndividualMessages panel in the scene is the first row
# and the template for the others, which are stacked straight below it. The box's height fits the rows,
# with the same gap above the first row and below the last as the template has from the box's top border.
# Unlike the text box, it doesn't close by itself: only Z or Enter closes it (see _is_reward_close).
func display_rewards(lines: Array) -> void:
	var box: Panel = $RewardBox
	var template: Control = $RewardBox/IndividualMessages
	for row in box.get_children():
		if row != template:
			box.remove_child(row)
			row.queue_free()
	var margin := template.position.y
	var row_height := template.size.y
	for i in lines.size():
		var row: Control = template if i == 0 else template.duplicate()
		if i > 0:
			box.add_child(row)
			row.position = template.position + Vector2(0, row_height * i)
		row.get_node("Message").text = lines[i]
	box.offset_bottom = box.offset_top + margin * 2 + row_height * lines.size()
	$ControlPanel.hide()
	$NamePanel.hide()
	$CombatDialogue.hide()
	$Textbox.hide()
	box.show()
	_refresh_menu_selection()
	# No auto-close timer; the new ID also stops an earlier message's timer from closing the box.
	textbox_id += 1

# Once every enemy is defeated, records the overworld enemy as beaten so it stays gone, and returns to the outside scene.
func _win_battle() -> void:
	if State.active_enemy_id.is_empty():
		push_error("Cannot record victory: active enemy ID is empty")
		return

	await _announce_droppings()
	var scene_tree: SceneTree = get_tree()
	await scene_tree.create_timer(0.25).timeout
	# Mark the return destination before leaving the battle scene. Each ally's WN is
	# already kept in its resource file, which State.party holds onto between battles.
	# Unalive allies (0 WN) leave with 1 WN.
	for ally_resource in State.party:
		if ally_resource.current_WN <= 0:
			ally_resource.current_WN = 1
	_clear_recorded_conditions()
	State.return_player_to_enemy = true
	State.defeated_enemy_tiles[State.active_enemy_tile] = true
	var scene_change_error = TransitionAnimation.change_scene("res://scenes/test/act1/test_scene_player_house_outside.tscn")
	if scene_change_error != OK:
		State.return_player_to_enemy = false
		State.defeated_enemy_tiles.erase(State.active_enemy_tile)
		push_error("Failed to load the outside scene: %s" % scene_change_error)


# Uses the brace action to apply the bracing condition and end the active ally's turn.
func _on_brace_pressed() -> void:
	display_text("%s braces for impact." % ally.name)
	await textbox_closed
	_apply_condition(BRACING_CONDITION_PATH, ally.resource_path)
	_end_ally_move()


# Opens the exertion menu so the player can choose a strategic action instead of a basic attack.
func _on_exert_pressed() -> void:
	_show_exert_panel()

# Opens the exertion panel with the active ally's container moved to AE's spot and every other ally's container hidden.
func _show_exert_panel() -> void:
	$ControlPanel.hide()
	_focus_active_ally_container()
	exertion_column = 0
	exertion_index = 0
	exertion_scroll = [0, 0, 0]
	exertion_buttons = exertion_columns[0]
	$ExertPanel.show()
	$DescriptionPanel.show()
	_refresh_menu_selection()

# Closes the exertion panel and puts every ally container back where it started.
func _hide_exert_panel() -> void:
	$ExertPanel.hide()
	$DescriptionPanel.hide()
	_restore_ally_containers()
	_refresh_menu_selection()

# Opens the article panel, on the first column that has articles in it. Like the exertion panel, only
# the active ally's container stays on screen, in AE's spot.
func _on_article_pressed() -> void:
	var first_column: int = article_columns.find_custom(func(rows: Array) -> bool: return not rows.is_empty())
	if first_column == -1:
		display_text("%s has no articles" % ally.name)
		await textbox_closed
		$NamePanel.show()
		$ControlPanel.show()
		_refresh_menu_selection()
		return
	$ControlPanel.hide()
	_focus_active_ally_container()
	article_column = first_column
	article_index = 0
	article_scroll = [0, 0]
	article_buttons = article_columns[first_column]
	$ArticlePanel.show()
	$DescriptionPanel.show()
	_refresh_menu_selection()

# Closes the article panel and the description panel, and puts every ally container back where it started.
func _hide_article_panel() -> void:
	$ArticlePanel.hide()
	$DescriptionPanel.hide()
	_restore_ally_containers()
	_refresh_menu_selection()

# Uses the highlighted article. A disabled one (none left) says so in the description panel instead.
# One that can only go on its user is used straight away. One with targets_all_in_group goes on everyone it can
# target at once, which the player only confirms; otherwise the player picks who it goes on.
func _on_article_used(article_name: String) -> void:
	var article: Resource = inventory.get(article_name)
	if article == null:
		return
	var reason := _article_unavailable_reason(article)
	if not reason.is_empty():
		$DescriptionPanel/Description.text = reason
		return
	var targets := _collect_targets(article)
	if targets.is_empty():
		$DescriptionPanel/Description.text = "There is no one to use %s on" % article.name
		return
	_hide_article_panel()
	if not article.targets_ally and not article.targets_enemy:
		_use_article(article, [targets[0]])
		return
	var start_index := 0
	if not article.targets_enemy:
		var user := active_ally
		start_index = maxi(0, targets.find_custom(func(target: Dictionary) -> bool: return is_same(target.get("ally"), user)))
	_begin_multi_target_selection(
		targets,
		start_index,
		article.targets_all_in_group,
		func(chosen: Array[Dictionary]) -> void:
			_use_article(article, chosen),
		func() -> void:
			_focus_active_ally_container()
			$ArticlePanel.show()
			$DescriptionPanel.show()
			_refresh_menu_selection()
	)

# Why an article can't be used, or an empty string if it can: a disabled one (none left) can't be used.
func _article_unavailable_reason(article: Resource) -> String:
	if _check_article_disabled(article):
		return "There is no %s left" % article.name
	return ""

# Checks an article's reusable flag once it has been used: a reusable article keeps its quantity, and one
# that isn't loses one. The quantity is the party's, kept in the article's resource file, so it carries over
# after the battle.
func _check_article_reusable(article: Resource) -> void:
	if not article.reusable:
		article.quantity = maxi(0, article.quantity - 1)
	_check_article_disabled(article)

# Checks whether an article is disabled: it is when its quantity is 0, and it can't be used until the party
# gets more of it. Returns whether it is disabled.
func _check_article_disabled(article: Resource) -> bool:
	article.disabled = article.quantity <= 0
	return article.disabled

# Who an article or exertion can be used on, in the order the arrow moves through them: the enemies still
# standing by index (if targets_enemy), then the targetable allies by index (the user if targets_self, the
# others if targets_ally). One with no target flags goes on its user. Each is {"enemy": entry} or
# {"ally": party entry}.
func _collect_targets(action: Resource) -> Array[Dictionary]:
	var targets: Array[Dictionary] = []
	if action.targets_enemy:
		for entry in _living_enemies():
			targets.append({"enemy": entry})
	var on_self: bool = action.targets_self or not (action.targets_ally or action.targets_enemy)
	var user := active_ally
	var allies := _targetable_allies()
	allies.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["resource"].index < b["resource"].index)
	for member in allies:
		var is_user := is_same(member, user)
		if (is_user and on_self) or (not is_user and action.targets_ally):
			targets.append({"ally": member})
	return targets

# Starts picking a target from `targets` starting at `start_index`, or confirming all of them if `whole_group`.
# Calls `on_confirm(chosen)` on accept, with an array of the one target picked or of all of them, and
# `on_cancel()` on back.
func _begin_multi_target_selection(targets: Array[Dictionary], start_index: int, whole_group: bool, on_confirm: Callable, on_cancel: Callable) -> void:
	article_targets = targets
	article_target_index = start_index
	selecting_target_group = whole_group
	article_target_confirm = on_confirm
	article_target_cancel = on_cancel
	selecting_article_target = true
	$NamePanel.hide()
	$EnemyNamePanel.show()
	_refresh_article_target_selection()

# Shows the arrow on the selected target only (over an enemy, or in the top right corner of an ally's panel),
# and puts its name in the name panel. For a whole group, shows every target's arrow and lists all their names.
func _refresh_article_target_selection() -> void:
	article_target_index = posmod(article_target_index, article_targets.size())
	_hide_target_arrows()
	if selecting_target_group:
		for target in article_targets:
			_article_target_arrow(target).show()
		_show_target_names(_article_target_names(article_targets), article_targets.size() > 1)
		return
	var selected: Dictionary = article_targets[article_target_index]
	_article_target_arrow(selected).show()
	_show_target_names(_article_target_resource(selected).name, false)

# The names of all the given targets, as "Roughage Vehicle, Lignolus, Flying Saucer".
func _article_target_names(targets: Array[Dictionary]) -> String:
	var names := ""
	for target in targets:
		if not names.is_empty():
			names += ", "
		names += _article_target_resource(target).name
	return names

# Hides the arrows and the targets' name panel once an article's or exertion's target is chosen or the selection is
# cancelled, and brings back the active ally's name panel (the "used" / "decides to" message hides it again straight away).
func _end_article_target_selection() -> void:
	selecting_article_target = false
	$NamePanel.show()
	_hide_target_arrows()
	$EnemyNamePanel.hide()

# Hides every enemy's and ally's target arrow.
func _hide_target_arrows() -> void:
	for entry in enemies:
		entry["arrow"].hide()
	for member in party:
		member["arrow"].hide()

# The arrow and the resource of an article target ({"enemy": entry} or {"ally": party entry}).
func _article_target_arrow(target: Dictionary) -> TextureRect:
	return target["enemy"]["arrow"] if target.has("enemy") else target["ally"]["arrow"]

func _article_target_resource(target: Dictionary) -> Resource:
	return target["enemy"]["resource"] if target.has("enemy") else target["ally"]["resource"]

# Handles the keys while picking an article's target: left and right move through the targets (wrapping
# from the enemies to the allies and back), accept uses the article on the selected one, and X/Esc goes
# back to the article panel. With a whole group there is nothing to move through, and accept picks them all.
func _article_target_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_left"):
		article_target_index -= 1
		_refresh_article_target_selection()
	elif event.is_action_pressed("ui_right"):
		article_target_index += 1
		_refresh_article_target_selection()
	elif _is_accept(event):
		var chosen: Array[Dictionary] = [article_targets[article_target_index]]
		if selecting_target_group:
			chosen = article_targets
		_end_article_target_selection()
		article_target_confirm.call(chosen)
	elif _is_back(event):
		_end_article_target_selection()
		article_target_cancel.call()
	else:
		return
	get_viewport().set_input_as_handled()

# Uses an article on its targets (just one, unless it has targets_all_in_group), the same way _resolve_exertion
# resolves an exertion. Each target in turn gets its metric_changes, then loses the conditions it removes
# (condition_remove), then gets the ones it adds (condition_add). Then one is taken off its quantity, its reusable
# flag is checked, and the turn ends (or the battle, if that was the last enemy or ally standing).
func _use_article(article: Resource, targets: Array[Dictionary]) -> void:
	var user := active_ally
	if targets.size() == 1 and is_same(targets[0].get("ally"), user):
		display_text("%s used %s" % [ally.name, article.name])
	else:
		display_text("%s used %s on %s" % [ally.name, article.name, _article_targets_name(article, targets)])
	await textbox_closed
	await _play_action_animation(article.animation)
	for target in targets:
		if target.has("enemy"):
			_select_enemy(target["enemy"])
		await _apply_article_metric_changes(article, target)
		await _remove_article_conditions(article, target)
		await _apply_article_conditions(article, target, user)
	_select_ally(user)
	_check_article_reusable(article)
	# Enemies it defeated go down once every target has had its effects.
	for target in targets:
		if target.has("enemy"):
			_select_enemy(target["enemy"])
			if await _resolve_enemy_defeat():
				return
	if _living_allies().is_empty():
		await _party_out_of_battle()
		return
	_end_ally_move()

# Who an article is used on, for its "used ... on ..." message: the target's name, or the group's for an article
# with targets_all_in_group.
func _article_targets_name(article: Resource, targets: Array[Dictionary]) -> String:
	if targets.size() == 1:
		return _article_target_resource(targets[0]).name
	if not article.targets_enemy:
		return "all allies"
	return "everyone" if article.targets_ally else "all enemies"

# Applies an article's metric_changes to its target. They work like an exertion's (see _apply_metric_changes)
# with the opposite sign: an exertion's MT is taken from its user, while an article's WN and MT are given to
# its target, up to its max (a negative value takes them away instead). Enemies have no MT.
func _apply_article_metric_changes(article: Resource, target: Dictionary) -> void:
	var changes: Dictionary = article.metric_changes
	var wn_change := float(changes.get("WN", 0))
	var mt_change := int(changes.get("MT", 0))
	var wn_percent := float(changes.get("WN_percent", 0))
	var mt_percent := float(changes.get("MT_percent", 0))
	var gained: Array[String] = []
	if target.has("enemy"):
		wn_change += enemy.WN * wn_percent
		if wn_change > 0:
			gained.append("%d WN" % _restore_enemy_wn(wn_change))
		elif wn_change < 0:
			_apply_enemy_damage(roundi(-wn_change))
	else:
		var member: Dictionary = target["ally"]
		var target_resource: Resource = member["resource"]
		wn_change += target_resource.max_WN * wn_percent
		mt_change += roundi(target_resource.max_MT * mt_percent)
		if wn_change > 0:
			gained.append("%d WN" % _restore_ally_wn(member, wn_change))
		elif wn_change < 0:
			_select_ally(member)
			_apply_player_damage(ceili(-wn_change))
		if mt_change != 0:
			var mt_before: int = target_resource.current_MT
			target_resource.current_MT = clampi(mt_before + mt_change, 0, target_resource.max_MT)
			_update_ally_stats(member)
			if mt_change > 0:
				gained.append("%d MT" % (target_resource.current_MT - mt_before))
	if not gained.is_empty():
		display_text("%s regained %s" % [_article_target_resource(target).name, " and ".join(gained)])
		await textbox_closed

# Takes the conditions in an article's or exertion's condition_remove off its target, announcing each one that it had.
func _remove_conditions_from_target(condition_remove: Dictionary, target: Dictionary) -> void:
	var to_remove: Array = condition_remove.values()
	if to_remove.is_empty():
		return
	var removed: Array[StatusEffect] = _remove_enemy_conditions(to_remove) if target.has("enemy") else _remove_ally_conditions(target["ally"], to_remove)
	for status_effect in removed:
		display_text("%s is no longer %s." % [_article_target_resource(target).name, status_effect.effect_name.capitalize()])
		await textbox_closed

# Takes the conditions in an article's condition_remove off its target, announcing each one that it had.
func _remove_article_conditions(article: Resource, target: Dictionary) -> void:
	await _remove_conditions_from_target(article.condition_remove, target)

# Puts the conditions in an article's condition_add on its target, the same way an exertion's are put on
# (see _apply_exertion_conditions), and announces each. A target the article has just defeated gets none.
func _apply_article_conditions(article: Resource, target: Dictionary, user: Dictionary) -> void:
	for status_effect: StatusEffect in article.condition_add.values():
		if target.has("enemy"):
			if current_enemy_WN <= 0:
				return
			if _is_condition_prevented_for_enemy(status_effect):
				continue
			_apply_enemy_condition(status_effect.resource_path, user["resource"])
			await _announce_condition(enemy.name, status_effect)
		else:
			var target_resource: Resource = target["ally"]["resource"]
			if target_resource.current_WN <= 0:
				return
			if _is_prevented_for(target_resource.resource_path, status_effect):
				continue
			_apply_ally_condition(status_effect, target_resource.resource_path, user["resource"], user["resource"])
			await _announce_condition(target_resource.name, status_effect)

# Whether two conditions are the same one: the same resource, or the same id.
func _is_same_condition(a: StatusEffect, b: StatusEffect) -> bool:
	if a == null or b == null:
		return false
	return a == b or (not a.id.is_empty() and a.id == b.id) or (not a.resource_path.is_empty() and a.resource_path == b.resource_path)

# Takes any of the given conditions off an ally, from either slot, and returns the ones it had.
func _remove_ally_conditions(member: Dictionary, conditions: Array) -> Array[StatusEffect]:
	_select_ally(member)
	var removed: Array[StatusEffect] = []
	# The second slot first, since emptying the main slot moves the second condition up into it.
	for main in [false, true]:
		var status_effect: StatusEffect = condition if main else secondary_condition
		var turns: int = condition_turns_remaining if main else secondary_condition_turns_remaining
		if status_effect != null and turns > 0 and conditions.any(func(c: Variant) -> bool: return c is StatusEffect and _is_same_condition(status_effect, c)):
			removed.append(status_effect)
			_clear_ally_slot(main)
	if not removed.is_empty():
		check_condition()
	return removed

# Takes any of the given conditions off the active enemy, from either slot, and returns the ones it had.
func _remove_enemy_conditions(conditions: Array) -> Array[StatusEffect]:
	var removed: Array[StatusEffect] = []
	# The second slot first, since emptying the main slot moves the second condition up into it.
	for main in [false, true]:
		var status_effect: StatusEffect = enemy_condition if main else enemy_secondary_condition
		var turns: int = enemy_condition_turns_remaining if main else enemy_secondary_condition_turns_remaining
		if status_effect != null and turns > 0 and conditions.any(func(c: Variant) -> bool: return c is StatusEffect and _is_same_condition(status_effect, c)):
			removed.append(status_effect)
			_clear_enemy_slot(main)
	if not removed.is_empty():
		_check_enemy_condition()
	return removed

# Moves the active ally's container to AE's spot and hides every other ally's container.
func _focus_active_ally_container() -> void:
	_focus_ally_container(active_ally["container"])

# Moves an ally's container to AE's spot and hides every other ally's container.
func _focus_ally_container(focused: Control) -> void:
	for container in ally_container_layouts:
		container.visible = container == focused
	focused.position = ally_container_layouts[$AeContainer]["position"]

# Plays an exertion's or article's `animation` once over the whole battle, as large as fits the screen, and waits for
# it to end. Does nothing if it has none. It plays the first animation in the SpriteFrames that has frames.
func _play_action_animation(frames: SpriteFrames) -> void:
	var animation_name := _condition_icon_animation(frames)
	if animation_name == &"":
		return
	if frames.get_animation_speed(animation_name) <= 0.0:
		push_warning("An animation with a speed of 0 FPS never ends, so it is skipped: %s" % frames.resource_path)
		return
	var frame_size := Vector2.ONE
	for i in frames.get_frame_count(animation_name):
		var frame := frames.get_frame_texture(animation_name, i)
		if frame != null:
			frame_size = frame_size.max(frame.get_size())
	var sprite := AnimatedSprite2D.new()
	# A copy with looping off, since a looping animation (the default for SpriteFrames) never finishes.
	sprite.sprite_frames = frames.duplicate()
	sprite.sprite_frames.set_animation_loop(animation_name, false)
	sprite.position = size * 0.5
	sprite.scale = Vector2.ONE * minf(size.x / frame_size.x, size.y / frame_size.y)
	add_child(sprite)
	sprite.play(animation_name)
	await sprite.animation_finished
	sprite.queue_free()

# Plays an exertion's dialogue in the combat dialogue, one line at a time, each with its speaker's name and
# panel. The dialogue holds conversations, each {speaker info: message} in the order the lines are said,
# where the speaker info is {name: portrait}, like Elizyka's spawnpoints_dialogues. A speaker's repeated
# lines have trailing spaces on the name to keep the keys apart, so names are stripped. See _exertion_conversation
# for which conversation plays.
func _play_exertion_dialogue(exertion: Resource) -> void:
	var dialogue: Variant = exertion.get("dialogue")
	if not dialogue is Dictionary:
		return
	var conversation := _exertion_conversation(dialogue)
	for speaker_info in conversation:
		if not speaker_info is Dictionary or speaker_info.is_empty():
			continue
		var speaker: String = str(speaker_info.keys()[0]).strip_edges()
		display_dialogue(speaker, str(conversation[speaker_info]), _speaker_index(speaker))
		await textbox_closed

# The conversation an exertion's dialogue plays. Keyed by enemy resources (INQUIRE), it is the one about the
# chosen enemy, matched by id since each enemy in battle is a copy of its resource; an enemy with none gets
# no dialogue. Keyed by anything else (JEST's 0 to 9), it is a random one.
func _exertion_conversation(dialogue: Dictionary) -> Dictionary:
	if dialogue.is_empty():
		return {}
	var conversation: Variant = null
	if dialogue.keys()[0] is Resource:
		for key in dialogue:
			if key is Resource and enemy != null and key.get("id") == enemy.get("id"):
				conversation = dialogue[key]
				break
	else:
		conversation = dialogue[dialogue.keys().pick_random()]
	return conversation if conversation is Dictionary else {}

# The index of the ally in the battle with the given name, or -1 if none is (then the active ally's panel shows).
func _speaker_index(speaker: String) -> int:
	for member in party:
		if member["resource"].name == speaker:
			return member["resource"].index
	return -1

# Puts every ally container back where it started, with its starting visibility.
func _restore_ally_containers() -> void:
	for container in ally_container_layouts:
		container.position = ally_container_layouts[container]["position"]
		container.visible = ally_container_layouts[container]["visible"]

# Picks an exertion. Self-only ones resolve straight away; otherwise the player picks a target among the
# allowed enemies and/or allies, or confirms all of them at once for one with targets_all_in_group. If the active ally can't use it or there is no valid target, the
# description panel says why and another exertion can be picked.
func _on_exertion_pressed(exertion_name: String) -> void:
	var exertion: Resource = ally.exertions_list[exertion_name]
	var reason := _exertion_unavailable_reason(exertion)
	if not reason.is_empty():
		$DescriptionPanel/Description.text = reason
		return
	var targets := _collect_targets(exertion)
	if targets.is_empty():
		$DescriptionPanel/Description.text = "There is no one to use %s on" % exertion.name
		return
	if not exertion.targets_ally and not exertion.targets_enemy:
		_resolve_exertion(exertion, [targets[0]])
		return
	_hide_exert_panel()
	_begin_multi_target_selection(
		targets,
		0,
		exertion.targets_all_in_group,
		func(chosen: Array[Dictionary]) -> void:
			_resolve_exertion(exertion, chosen),
		func() -> void:
			_focus_active_ally_container()
			$ExertPanel.show()
			$DescriptionPanel.show()
			_refresh_menu_selection()
	)

# Why the active ally can't use an exertion, or an empty string if it can.
func _exertion_unavailable_reason(exertion: Resource) -> String:
	if not _is_exertion_available(active_ally, exertion):
		var turns: int = active_ally["cooldowns"].get(exertion.name, 0)
		if turns > 0:
			return "%s is on cooldown for %d more %s" % [exertion.name, turns, "turn" if turns == 1 else "turns"]
		return "%s can't be used again in this battle" % exertion.name
	if ally.current_MT < Exertions.mt_price(exertion):
		return "Not enough MT for %s" % exertion.name
	return ""

# Resolves any exertion for the active ally from its resource file, on its targets (just one, unless it has
# targets_all_in_group), and ends the turn, or ends the battle if that was the last enemy or ally standing.
# Each target gets the exertion's metric changes, then its conditions. What it does to its user, and its
# conditions_on_party, only happen once, with the first target.
func _resolve_exertion(exertion: Resource, targets: Array[Dictionary]) -> void:
	var user := active_ally
	if targets[0].has("enemy"):
		_select_enemy(targets[0]["enemy"])
	_set_cooldown_and_usage(user, exertion)
	_hide_exert_panel()
	display_text("%s decides to %s." % [ally.name, exertion.name])
	await textbox_closed
	await _play_action_animation(exertion.animation)
	await _play_exertion_dialogue(exertion)
	for i in targets.size():
		if targets[i].has("enemy"):
			_select_enemy(targets[i]["enemy"])
		await _apply_metric_changes(exertion, ally, targets[i], i == 0)
		_select_ally(user)
		await _apply_exertion_conditions(exertion, ally, "", targets[i], i == 0)
		_select_ally(user)
	# Enemies it defeated go down once every target has had its effects.
	for target in targets:
		if target.has("enemy"):
			_select_enemy(target["enemy"])
			if await _resolve_enemy_defeat():
				return
	if _living_allies().is_empty():
		await _party_out_of_battle()
		return
	_end_ally_move()
