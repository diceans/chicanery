extends Control
signal textbox_closed
# The exertion functions shared with the pause menu.
const Exertions := preload("res://scripts/stats/exertion_functions.gd")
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
# The first row of the Mechanics and Imageries panels, copied once per exertion in the ally's exertions_list.
var exertion_row_templates: Dictionary = {}
# Every ally container in the scene, so the others can be hidden while the exertion panel is open.
const ALL_ALLY_CONTAINERS := ["AeContainer", "Elizyka", "Kletzt", "Wilseffn"]
# Each ally container's starting position and visibility, restored when the exertion panel closes.
var ally_container_layouts: Dictionary = {}
# Each menu button's original normal style and its highlighted copy.
var menu_button_styles: Dictionary = {}
const HIGHLIGHT_COLOR := Color(1, 1, 1, 0.25)
var condition: StatusEffect = null
var secondary_condition: StatusEffect = null
var condition_turns_remaining: int = 0
var secondary_condition_turns_remaining: int = 0
var bracing_pending: bool = false
var conflagrant_burn_applied_this_turn: bool = false
const TEXTBOX_AUTO_CLOSE_SECONDS := 2.0
var textbox_id: int = 0
const ENEMY_DAMAGE_OFFSET := Vector2(0, 0)
const UNALIVE_CONDITION_PATH := "res://scripts/res/conditions/unalive.tres"
const DISENGAGED_CONDITION_PATH := "res://scripts/res/conditions/disengaged.tres"
const DISENGAGED_ANNOUNCEMENTS: Array[String] = [
	"%s flees.",
	"%s is now Disengaged.",
	"%s slipped away from the fight.",
]
# The HUD container for each ally, keyed by the id in the ally's resource file.
const ALLY_CONTAINERS := {0: "AeContainer", 1: "Elizyka", 2: "Kletzt", 3: "Wilseffn"}
# Condition values that belong to one ally. They are copied into the variables above while that ally is active.
const ALLY_CONDITION_KEYS := ["condition", "secondary_condition", "condition_turns_remaining", "secondary_condition_turns_remaining", "bracing_pending", "conflagrant_burn_applied_this_turn"]
# One entry per ally in battle, holding its resource file, its HUD nodes and its own condition values.
var party: Array[Dictionary] = []
# The party entry and resource file of the ally the battle is currently resolving.
var active_ally: Dictionary = {}
var ally: Resource = null
# The enemy slots in EnemiesController. Each is filled with its own copy of the contacted enemy's resource.
const ENEMY_SLOTS := ["EnemiesController/1", "EnemiesController/2", "EnemiesController/3", "EnemiesController/4"]
# Encounters with up to SMALL_LINEUP_SIZE enemies only use the first SMALL_LINEUP_SLOTS slots, leaving the last one empty.
const SMALL_LINEUP_SIZE := 2
const SMALL_LINEUP_SLOTS := 3
# Values that belong to one enemy. They are copied into the variables below while that enemy is active,
# the same way ALLY_CONDITION_KEYS works for allies.
const ENEMY_STATE_KEYS := ["current_enemy_WN", "enemy_condition", "enemy_condition_turns_remaining"]
# One entry per enemy slot, holding its resource copy, its nodes, its own values and whether it is defeated.
var enemies: Array[Dictionary] = []
# The entry of the enemy the battle is currently resolving: the one attacking, or the one being hit.
# `enemy` above is its resource.
var active_enemy: Dictionary = {}
# The active enemy's condition, counted down at the end of its own attack like an ally's.
var enemy_condition: StatusEffect = null
var enemy_condition_turns_remaining: int = 0
# The active enemy's ConditionIcon. The icon keeps the spot and size it has in the editor.
var enemy_condition_icon: TextureRect
# Target selection after ASSAULT or an exertion that hits an enemy: the arrow over the chosen enemy is
# shown and its name is in EnemyNamePanel. Left and right move between enemies still standing.
var selecting_target: bool = false
var target_index: int = 0
# What to do once a target is confirmed, such as resolving ASSAULT on it.
var target_action: Callable
# COUNTERING lasts until the end of the next enemy turn. If the enemy hits
# that ally, the ally takes no damage and hits back for COUNTER_FACTOR of the enemy's damage output.
const COUNTERING_CONDITION_PATH := "res://scripts/res/conditions/countering.tres"
const COUNTER_FACTOR := 0.75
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
	$CombatDialogue.position = Vector2(381, 701)
	$Textbox.position = Vector2(18, 9)

	_build_party()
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
	$EnemyNamePanel.hide()

	# The textbox, name panel and action menu are set up by display_text below; the action menu is shown
	# when the first ally's turn starts (_start_party_turn).
	$CombatDialogue.hide()
	$ExertPanel.hide()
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
	for ally_resource in State.party:
		if not ALLY_CONTAINERS.has(ally_resource.id):
			continue
		var container: Control = get_node(ALLY_CONTAINERS[ally_resource.id])
		var data: Node = container.get_node("PlayerPanel/PlayerData")
		# AE's and Elizyka's containers name a few nodes differently, so check both names.
		var member := {
			"resource": ally_resource,
			"container": container,
			"portrait": _first_existing_node(container, ["Portrait", "TextureRect"]),
			"damage_label": _first_existing_node(container, ["Damage", "Damage2"]),
			# Conditions whose icon_pos is "side" fill these in order; "center" ones use CenterCondition.
			"side_condition_icons": [container.get_node("SideCondition"), container.get_node("SideCondition2")],
			"center_condition_icon": container.get_node("CenterCondition"),
			"wn_label": data.get_node("Wholeness/Stat"),
			"mt_label": data.get_node("Mentality/Stat"),
			"condition_label": _first_existing_node(data, ["ConditionPanel/Condition", "Condition", "Panel/Condition"]),
			"condition": null,
			"secondary_condition": null,
			"condition_turns_remaining": 0,
			"secondary_condition_turns_remaining": 0,
			"bracing_pending": false,
			"conflagrant_burn_applied_this_turn": false,
			# The ally's exertions by category, each as [name, MT price], for the exertion panel.
			"exertions": Exertions.sort_exertions(ally_resource.exertions_list),
			# Turns left until each exertion on cooldown is available, and how often each has been used this battle.
			"cooldowns": {},
			"uses": {},
			# Set by DISENGAGED. A disengaged ally keeps its WN but is out of the battle for good.
			"disengaged": false,
		}
		ally_resource.turns = 0
		if ally_resource.texture != null:
			member["portrait"].texture = ally_resource.texture
		member["damage_label"].visible = false
		member["damage_label"].modulate.a = 1.0
		# The icon slots keep the size and spot they have in the editor, and each icon is fitted inside its slot.
		for icon_slot: TextureRect in member["side_condition_icons"] + [member["center_condition_icon"]]:
			icon_slot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon_slot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			icon_slot.hide()
		_update_ally_stats(member)
		party.append(member)

# Places each enemy in the encounter lineup into a random available slot, hiding unused slots.
# Each enemy gets its own duplicated resource so damage, conditions and cooldowns stay independent.
func _build_enemies(lineup: Array[Resource]) -> void:
	var slot_count: int = SMALL_LINEUP_SLOTS if lineup.size() <= SMALL_LINEUP_SIZE else ENEMY_SLOTS.size()
	var slot_indices: Array = range(slot_count)
	slot_indices.shuffle()

	var assigned: Dictionary = {}
	for i in range(lineup.size()):
		assigned[slot_indices[i]] = lineup[i]

	# Iterate in left-to-right slot order so target selection moves cleanly across the screen.
	for slot_index in range(ENEMY_SLOTS.size()):
		var panel: Control = get_node(ENEMY_SLOTS[slot_index])
		if not assigned.has(slot_index):
			panel.hide()
			continue
		panel.show()
		var enemy_resource: Resource = assigned[slot_index].duplicate()
		var entry := {
			"resource": enemy_resource,
			"panel": panel,
			"sprite": panel.get_node("Enemy"),
			"bar": panel.get_node("ProgressBar"),
			"damage_label": panel.get_node("Damage"),
			"condition_icon": panel.get_node("ConditionIcon"),
			"arrow": panel.get_node("Arrow"),
			"current_enemy_WN": enemy_resource.WN,
			"enemy_condition": null,
			"enemy_condition_turns_remaining": 0,
			"exertions": Exertions.sort_exertions(enemy_resource.exertions_list, Exertions.ENEMY_CATEGORIES),
			"cooldowns": {},
			"uses": {},
			"defeated": false,
			"turns": 0,
		}
		entry["sprite"].texture = enemy_resource.texture
		set_WN(entry["bar"], enemy_resource.WN, enemy_resource.WN)
		# The Damage label stays in place, invisible; a copy of it floats up when the enemy is hit.
		entry["damage_label"].modulate.a = 0.0
		entry["arrow"].hide()
		var icon_slot: TextureRect = entry["condition_icon"]
		icon_slot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_slot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon_slot.hide()
		enemies.append(entry)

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
	enemy_condition_icon = entry["condition_icon"]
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
# chosen enemy, and back returns to the menu it came from.
func _begin_target_selection(on_confirm: Callable) -> void:
	var living := _living_enemies()
	if living.is_empty():
		return
	target_action = on_confirm
	selecting_target = true
	target_index = clampi(target_index, 0, living.size() - 1)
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
	$EnemyNamePanel/EnemyName.text = selected["resource"].name

# Hides the arrows and the enemy name panel once a target is chosen or the selection is cancelled.
func _end_target_selection() -> void:
	selecting_target = false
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
		return a["resource"].id < b["resource"].id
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
	for member in _living_allies():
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
		for member in _living_allies():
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

# Hands the turn to the chosen ally. A constricted ally loses the turn instead.
func _start_ally_turn(next_ally: Dictionary) -> void:
	_select_ally(next_ally)
	check_condition()
	$NamePanel/PlayerName.text = ally.name
	if condition != null and condition.custom_properties.get("is_constricted", false):
		display_text("%s missed the beat." % ally.name)
		await textbox_closed
		_end_ally_turn()
		return
	_load_ally_menus()
	action_index = 0
	$NamePanel.show()
	$ControlPanel.show()
	$ExertPanel.hide()
	$DescriptionPanel.hide()
	_refresh_menu_selection()

# Marks the active ally as having acted and hands control to the next combatant by ERL.
func _end_ally_turn() -> void:
	ally.turns += 1
	_advance_cooldowns(active_ally)
	_next_turn()

# Builds the action menu from the active ally's resource file, and the exertion panel from its exertions_list.
func _load_ally_menus() -> void:
	action_buttons = _get_menu_buttons($ControlPanel, ally.actions)
	var exertions: Array = active_ally["exertions"]
	exertion_columns[0] = _get_standard_buttons(exertions[0])
	exertion_columns[1] = _build_exertion_rows($ExertPanel/Mechanics, exertions[1])
	exertion_columns[2] = _build_exertion_rows($ExertPanel/Imageries, exertions[2])
	exertion_buttons = exertion_columns[exertion_column]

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

# The row templates are kept out of the scene tree, so free them with the battle.
func _exit_tree() -> void:
	for template in exertion_row_templates.values():
		template.free()

# Shows only the rows of each scrolling column that fit in its panel, keeping the selected row in view.
func _scroll_exertion_rows() -> void:
	var panels := [$ExertPanel/Standard, $ExertPanel/Mechanics, $ExertPanel/Imageries]
	for column in [1, 2]:
		var rows: Array = exertion_columns[column]
		if rows.is_empty():
			continue
		var row_height: float = rows[0].size.y
		var visible_rows: int = max(1, int(panels[column].size.y / row_height))
		if column == exertion_column:
			if exertion_index < exertion_scroll[column]:
				exertion_scroll[column] = exertion_index
			elif exertion_index >= exertion_scroll[column] + visible_rows:
				exertion_scroll[column] = exertion_index - visible_rows + 1
		for i in rows.size():
			var shown: bool = i >= exertion_scroll[column] and i < exertion_scroll[column] + visible_rows
			rows[i].visible = shown
			if shown:
				rows[i].position.y = (i - exertion_scroll[column]) * row_height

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

	var selected_index = exertion_index if $ExertPanel.visible else action_index
	selected_index = posmod(selected_index, buttons.size())
	if $ExertPanel.visible:
		exertion_index = selected_index
	else:
		action_index = selected_index

	var selected_button = buttons[selected_index]
	selected_button.add_theme_stylebox_override("normal", menu_button_styles[selected_button]["highlight"])
	if $ExertPanel.visible:
		_scroll_exertion_rows()
		_update_exertion_description(selected_index)

# Shows the flavour text and description of the highlighted exertion in the description panel.
func _update_exertion_description(selected_index: int) -> void:
	var exertion_name: String = exertion_buttons[selected_index].get_meta("exertion_name", "")
	Exertions.show_descriptions($DescriptionPanel, ally.exertions_list.get(exertion_name))

# Updates an enemy progress bar and its numeric label, hiding the label once the enemy is defeated.
func set_WN(progress_bar, WN, max_WN):
	progress_bar.value = WN
	progress_bar.max_value = max_WN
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

# Takes WN off the active enemy, updates its bar and floats the damage number over it.
func _apply_enemy_damage(amount: int) -> void:
	if amount <= 0:
		return
	current_enemy_WN = max(0, current_enemy_WN - amount)
	set_WN(active_enemy["bar"], current_enemy_WN, enemy.WN)
	_show_enemy_damage(amount)

# Puts a status effect on the enemy for its full duration, replacing any condition it already has.
# The resource is copied because load() hands every caller the same instance, and the allies' condition
# code switches flags such as is_conflagrant on and off; a shared copy would let an ally's CONFLAGRANT
# expiring switch off the enemy's.
func _apply_enemy_condition(condition_path: String) -> void:
	var status_effect := load(condition_path) as StatusEffect
	if status_effect == null:
		push_error("Failed to load status effect: %s" % condition_path)
		return
	_set_condition_active(enemy_condition, false)
	enemy_condition = status_effect.duplicate(true)
	enemy_condition_turns_remaining = enemy_condition.duration_turns
	_set_condition_active(enemy_condition, true)
	_check_enemy_condition()

# Shows the active enemy's condition icon in its ConditionIcon slot, or clears the condition once it has run out.
func _check_enemy_condition() -> void:
	if enemy_condition == null or enemy_condition_turns_remaining <= 0:
		_set_condition_active(enemy_condition, false)
		enemy_condition = null
		enemy_condition_turns_remaining = 0
		enemy_condition_icon.hide()
		return
	_condition_icon_for_status(enemy_condition_icon, enemy_condition)

# Burns the enemy for a share of its max WN while it is conflagrant, using the same extra_dmg_factor as the allies' burn.
func _apply_enemy_conflagrant_burn() -> void:
	if enemy_condition == null or not enemy_condition.custom_properties.get("is_conflagrant", false):
		return
	var burn_factor: float = float(enemy_condition.stat_multipliers.get("extra_dmg_factor", 0.1))
	_apply_enemy_damage(int(enemy.WN * burn_factor))

# Counts the enemy's condition down by one turn at the end of the enemy's turn.
func _advance_enemy_condition_turn() -> void:
	if enemy_condition == null:
		return
	enemy_condition_turns_remaining = max(0, enemy_condition_turns_remaining - 1)
	_check_enemy_condition()

# Writes the name of the first condition the active ally received into its condition label.
# Later supplemental statuses such as bracing only show as icons, so the name never changes underneath.
func set_condition(condition_label: Label, condition_name: String) -> void:
	if condition_label == null:
		return
	condition_label.text = condition_name.strip_edges()

# Applies or clears a status effect on the active ally while preserving its main condition.
# Bracing is kept as a supplemental effect instead of replacing the active status, so
# states like CONFLAGRANT can coexist with the defensive bracing modifier.
func _apply_condition(condition_path: String) -> void:
	if condition_path == "res://scripts/res/conditions/bracing.tres":
		if condition != null and not condition.custom_properties.get("is_restricted", false):
			var bracing_effect := load(condition_path) as StatusEffect
			if bracing_effect == null:
				push_error("Failed to load the bracing status effect")
				return
			secondary_condition = bracing_effect
			secondary_condition_turns_remaining = bracing_effect.duration_turns
			_set_condition_active(secondary_condition, true)
			condition.custom_properties["is_bracing"] = true
			bracing_pending = true
			check_condition()
			return
		if condition == null:
			condition = load(condition_path) as StatusEffect
			if condition == null:
				push_error("Failed to load the bracing status effect")
				return
			condition_turns_remaining = condition.duration_turns
			_set_condition_active(condition, true)
			check_condition()
			return

	if condition != null and condition.custom_properties.get("is_bracing", false):
		bracing_pending = true

	if condition_path.is_empty():
		if condition != null and condition.custom_properties.get("is_conflagrant", false):
			check_condition()
			return
		_set_condition_active(condition, false)
		condition = null
		condition_turns_remaining = 0
		check_condition()
		return

	_set_condition_active(condition, false)
	condition = null
	condition = load(condition_path) as StatusEffect
	if condition == null:
		push_error("Failed to load status effect: %s" % condition_path)
		condition_turns_remaining = 0
		check_condition()
		return
	_set_condition_active(condition, true)
	if condition != null and condition.custom_properties.get("is_conflagrant", false):
		# The status timer and the burn-tick timer are separate concerns.
		# Keep the actual duration intact and only suppress the burn on the turn the
		# condition first lands so PROJECT's raw hit resolves without an immediate burn.
		condition_turns_remaining = condition.duration_turns
		conflagrant_burn_applied_this_turn = true
	else:
		condition_turns_remaining = condition.duration_turns if condition != null else 0
	check_condition()

# Puts the active ally in COUNTERING. Like bracing, it sits beside a condition the ally already has
# (such as CONFLAGRANT) as the second icon, or takes the main slot if the ally has none.
# The resource is copied so each ally's COUNTERING flag is its own, since load() shares one instance.
func _apply_countering() -> void:
	var countering_effect := load(COUNTERING_CONDITION_PATH) as StatusEffect
	if countering_effect == null:
		push_error("Failed to load status effect: %s" % COUNTERING_CONDITION_PATH)
		return
	countering_effect = countering_effect.duplicate(true)
	if condition != null:
		_set_condition_active(secondary_condition, false)
		secondary_condition = countering_effect
		secondary_condition_turns_remaining = countering_effect.duration_turns
	else:
		condition = countering_effect
		condition_turns_remaining = countering_effect.duration_turns
	_set_condition_active(countering_effect, true)
	check_condition()

# Whether the active ally is COUNTERING, in either condition slot.
func _is_countering() -> bool:
	for status_effect in [condition, secondary_condition]:
		if status_effect != null and status_effect.custom_properties.get("is_countering", false):
			return true
	return false

# Ends the active ally's COUNTERING, whether or not the enemy attacked them.
func _clear_countering() -> void:
	if secondary_condition != null and secondary_condition.custom_properties.get("is_countering", false):
		_set_condition_active(secondary_condition, false)
		secondary_condition = null
		secondary_condition_turns_remaining = 0
	if condition != null and condition.custom_properties.get("is_countering", false):
		_set_condition_active(condition, false)
		condition = null
		condition_turns_remaining = 0
	check_condition()

# The countering ally hits back at the attacking enemy for COUNTER_FACTOR of the damage it dealt.
# COUNTERING is used up, so the other enemies' attacks this turn land as normal.
func _counter_enemy() -> void:
	player_damage = roundi(COUNTER_FACTOR * enemy_DO)
	display_text("%s countered" % ally.name)
	await textbox_closed
	_clear_countering()
	_apply_enemy_damage(player_damage)
	await _play_enemy_animation(&"enemy_damaged")
	display_text("%s dealt %d damage" % [ally.name, player_damage])
	await textbox_closed

# Marks the active ally as unalive once its WN reaches 0.
func _apply_unalive() -> void:
	_lock_out_active_ally(UNALIVE_CONDITION_PATH)

# Marks the active ally as disengaged after FORSAKE. It keeps its WN, but like unalive it is out of the battle for good.
func _apply_disengaged() -> void:
	active_ally["disengaged"] = true
	_lock_out_active_ally(DISENGAGED_CONDITION_PATH)

# Replaces every condition on the active ally with one that keeps it out of the battle, such as unalive
# or disengaged. The condition never counts down, because allies out of the fight are skipped when
# conditions tick each enemy turn.
func _lock_out_active_ally(condition_path: String) -> void:
	var lock_out := load(condition_path) as StatusEffect
	if lock_out == null:
		push_error("Failed to load status effect: %s" % condition_path)
		return
	_set_condition_active(condition, false)
	_set_condition_active(secondary_condition, false)
	secondary_condition = null
	secondary_condition_turns_remaining = 0
	bracing_pending = false
	condition = lock_out
	condition_turns_remaining = lock_out.duration_turns
	_set_condition_active(condition, true)
	check_condition()

# Toggles the custom status-effect flags used by the condition system, such as bracing and restriction states.
func _set_condition_active(status_effect: StatusEffect, is_active: bool) -> void:
	if status_effect == null:
		return
	for property_name in ["is_bracing", "is_constricted", "is_conflagrant", "is_countering"]:
		if status_effect.custom_properties.has(property_name):
			status_effect.custom_properties[property_name] = is_active
	status_effect.locked = is_active and status_effect.duration_turns > 0

# Refreshes the active ally's condition name and icons. Whether that ally can act while
# constricted is decided when its turn starts, in _start_party_turn.
func check_condition() -> void:
	var condition_label: Label = active_ally["condition_label"]
	var primary_name: String = ""
	if condition != null and condition_turns_remaining > 0:
		primary_name = condition.effect_name
	if condition == null or condition_turns_remaining <= 0:
		_set_condition_active(condition, false)
		condition = null
		condition_turns_remaining = 0
		set_condition(condition_label, primary_name)
	else:
		condition.locked = true
		set_condition(condition_label, primary_name)
	_show_condition_icons()
	_update_portrait_opacity()
	_refresh_menu_selection()

# The conditions currently on the active ally: its main condition, then its second one.
func _active_conditions() -> Array[StatusEffect]:
	var active: Array[StatusEffect] = []
	if condition != null and condition_turns_remaining > 0:
		active.append(condition)
		if secondary_condition != null and secondary_condition_turns_remaining > 0:
			active.append(secondary_condition)
	return active

# Fades the active ally'ss portrait while it has a condition with a "portrait_opacity" custom property,
# such as DISENGAGED (0.3). With several, the lowest opacity is used; with none, the portrait is fully opaque.
func _update_portrait_opacity() -> void:
	var opacity := 1.0
	for status_effect in _active_conditions():
		if status_effect.custom_properties.has("portrait_opacity"):
			opacity = min(opacity, float(status_effect.custom_properties["portrait_opacity"]))
	var portrait: TextureRect = active_ally["portrait"]
	portrait.modulate.a = opacity

# Shows the active ally's condition icons in the slots their icon_pos asks for. "center" conditions
# (UNALIVE, DISENGAGED) go in CenterCondition; "side" conditions fill SideCondition, then SideCondition2,
# in the order main condition, second condition.
func _show_condition_icons() -> void:
	var side_icons: Array = active_ally["side_condition_icons"]
	var center_icon: TextureRect = active_ally["center_condition_icon"]
	for icon_slot: TextureRect in side_icons:
		icon_slot.hide()
	center_icon.hide()

	var side_index := 0
	for status_effect in _active_conditions():
		if status_effect.icon_pos == "center":
			_condition_icon_for_status(center_icon, status_effect)
			continue
		if status_effect.icon_pos != "side":
			push_error("%s has icon_pos \"%s\"; expected \"side\" or \"center\", so it is shown on the side" % [status_effect.effect_name, status_effect.icon_pos])
		if side_index < side_icons.size():
			_condition_icon_for_status(side_icons[side_index], status_effect)
			side_index += 1

# Puts a status effect's sprite, trimmed to its visible pixels, into the given icon slot and shows it.
func _condition_icon_for_status(icon_slot: TextureRect, status_effect: StatusEffect) -> void:
	if icon_slot == null or status_effect == null:
		if icon_slot != null:
			icon_slot.hide()
		return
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

# Resolves the conflagrant burn tick once per active turn using the extra_dmg_factor value from the status effect.
func _apply_conflagrant_burn() -> void:
	if conflagrant_burn_applied_this_turn:
		return
	if condition == null or not condition.custom_properties.get("is_conflagrant", false):
		return
	if condition_turns_remaining <= 0:
		return
	var burn_factor: float = float(condition.stat_multipliers.get("extra_dmg_factor", 0.1))
	var burn_damage := int(ally.max_WN * burn_factor)
	if burn_damage <= 0:
		return
	_apply_player_damage(burn_damage)
	conflagrant_burn_applied_this_turn = true

# Advances each of the active ally's statuses by one turn after the enemy resolves its action.
# This keeps the primary condition timer and any supplemental bracing timer in sync with the
# battle flow so status effects expire at the correct point in the turn order.
func _advance_condition_turn(condition_at_turn_start: StatusEffect) -> void:
	if condition == null or condition != condition_at_turn_start:
		return
	condition_turns_remaining = max(0, condition_turns_remaining - 1)
	if secondary_condition != null and secondary_condition.custom_properties.get("is_bracing", false):
		secondary_condition_turns_remaining = max(0, secondary_condition_turns_remaining - 1)
		if secondary_condition_turns_remaining <= 0:
			_set_condition_active(secondary_condition, false)
			secondary_condition = null
			secondary_condition_turns_remaining = 0
	check_condition()

# Enter, or Z (the overworld's interact key), confirms a choice or closes a message.
func _is_accept(event: InputEvent) -> bool:
	return event.is_action_pressed("ui_accept") or event.is_action_pressed("interact")

# X (menu_back) or Esc (ui_cancel) backs out of a sub-panel.
func _is_back(event: InputEvent) -> bool:
	return event.is_action_pressed("menu_back") or event.is_action_pressed("ui_cancel")

# Handles accept-key dismissal and keyboard navigation across the battle menu panels.
func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return

	if _is_message_open():
		if _is_accept(event):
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

	var buttons := _get_active_menu_buttons()
	if buttons.is_empty():
		return

	var is_exertion_menu = $ExertPanel.visible
	# X or Esc leaves the exertion panel and goes back to the action menu, like Backspace in the pause menu.
	if is_exertion_menu and _is_back(event):
		_hide_exert_panel()
		$NamePanel.show()
		$ControlPanel.show()
		_refresh_menu_selection()
		get_viewport().set_input_as_handled()
		return
	if is_exertion_menu and (event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right")):
		_switch_exertion_column(-1 if event.is_action_pressed("ui_left") else 1)
		get_viewport().set_input_as_handled()
		return
	var selected_index = exertion_index if is_exertion_menu else action_index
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
func display_dialogue(speaker: String, text: String) -> void:
	$ControlPanel.hide()
	$NamePanel.hide()
	$Textbox.hide()
	$CombatDialogue/Name/PlayerName.text = speaker
	$CombatDialogue/Message.text = text
	# Like the exertion panel, only the speaking ally's container stays on screen, in AE's spot.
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
	return $Textbox.visible or $CombatDialogue.visible

# Closes the text box or combat dialogue once, either from the enter key or from the auto-close timer.
# The ID check stops an old timer from closing a newer message that is already on screen.
func _close_textbox(id: int, timed_out: bool) -> void:
	if not _is_message_open() or (timed_out and id != textbox_id):
		return
	if $CombatDialogue.visible:
		$CombatDialogue.hide()
		_restore_ally_containers()
	$Textbox.hide()
	_refresh_menu_selection()
	textbox_closed.emit()

# Whether the fighter (a party or enemies entry) can use the exertion: it is off cooldown and under its usage limit.
func _is_exertion_available(entry: Dictionary, exertion: Resource) -> bool:
	return entry["cooldowns"].get(exertion.name, 0) <= 0 and entry["uses"].get(exertion.name, 0) < exertion.usage_limit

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

# The chosen enemy attacks a random standing ally, then conditions tick and control passes to the next combatant by ERL.
func enemy_turn(chosen_enemy: Dictionary = {}):
	_store_active_ally()
	for member in party:
		member["conflagrant_burn_applied_this_turn"] = false
	if _living_allies().is_empty():
		await _party_out_of_battle()
		return
	# Record every ally's condition now, so a condition applied by this enemy doesn't tick down straight away.
	var conditions_at_turn_start: Array = party.map(func(member): return member["condition"])
	var next_enemy := chosen_enemy if not chosen_enemy.is_empty() else _next_enemy()
	if next_enemy.is_empty():
		return
	next_enemy["turns"] = 1
	_select_enemy(next_enemy)
	# If this enemy is conflagrant, it burns at the start of its turn and may burn out before attacking.
	if enemy_condition != null and enemy_condition.custom_properties.get("is_conflagrant", false):
		_apply_enemy_conflagrant_burn()
		await _play_enemy_animation(&"enemy_damaged")
		if await _resolve_enemy_defeat():
			return
		if active_enemy["defeated"]:
			_next_turn()
			return
	var battle_over: bool = await _enemy_attack()
	if battle_over:
		return
	if not active_enemy["defeated"]:
		_advance_enemy_condition_turn()
		_advance_cooldowns(active_enemy)
	# Allies who weren't targeted still take their own burn tick (an ally who already burned this turn
	# doesn't burn again), and every standing ally's conditions count down. COUNTERING lasts until the end
	# of the enemy turn, so it ends here if no enemy attacked that ally.
	for i in party.size():
		var member: Dictionary = party[i]
		if member["resource"].current_WN <= 0 or member["disengaged"]:
			continue
		_select_ally(member)
		_apply_conflagrant_burn()
		_clear_countering()
		_advance_condition_turn(conditions_at_turn_start[i])
	if _living_allies().is_empty():
		await _party_out_of_battle()
		return
	_next_turn()

# The active enemy's attack: it picks a random standing ally and resolves one of its exertions on it.
# Returns true if the battle has ended (a counter defeated the last enemy), so the enemy turn stops.
func _enemy_attack() -> bool:
	var living := _living_allies()
	# Allies are ordered by id, so with AE (id 0) and Elizyka (id 1) both standing this rolls 0 or 1 to pick the target.
	var target: Dictionary = living[randi_range(0, living.size() - 1)]
	_select_ally(target)
	display_text("%s attacks %s" % [enemy.name, ally.name])
	await textbox_closed
	enemy_DO = 0
	enemy_DI = 0
	if condition != null and condition.custom_properties.get("is_conflagrant", false):
		_apply_conflagrant_burn()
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
	display_text("%s used %s" % [enemy.name, exertion.name])
	await textbox_closed
	target_was_bracing = bracing_pending or (
		condition != null and condition.custom_properties.get("is_bracing", false)
	)
	# Checked before the exertion resolves, because an exertion without conditions clears the target's main slot.
	target_was_countering = _is_countering()
	await _apply_exertion_conditions(exertion, enemy)
	await _apply_metric_changes(exertion, enemy)
	# A countering target takes none of the hit and strikes back. An exertion that deals no damage can't be countered.
	if target_was_countering and enemy_DO > 0:
		await _counter_enemy()
		if await _resolve_enemy_defeat():
			return true
		if active_enemy["defeated"]:
			return false
	if not conflagrant_burn_applied_this_turn and condition != null and condition.custom_properties.get("is_conflagrant", false):
		_apply_conflagrant_burn()
	return false

# A fighter's damage output with the given EM: (VHM + EB) * EM * condition modifiers * damage variance.
func _damage_output(attacker: Resource, exertion_modifier: float) -> float:
	var DV := randf_range(0.95, 1.05)
	return (attacker.VHM + attacker.EB) * exertion_modifier * attacker.pi_ACM * DV

# Applies an exertion's metric_changes for its user, the active ally or the active enemy.
# MT is paid by the ally (or given back, if it is negative). An exertion with EM also deals damage: an
# ally's to the chosen enemy, and an enemy's to the ally it is attacking.
func _apply_metric_changes(exertion: Resource, user: Resource) -> void:
	var changes: Dictionary = exertion.metric_changes
	if user == ally and changes.has("MT"):
		ally.current_MT = clampi(ally.current_MT - Exertions.mt_price(exertion), 0, ally.max_MT)
		_update_ally_stats(active_ally)
	if not changes.has("EM"):
		return
	if user == ally and exertion.hits_user:
		await _apply_shared_damage(changes["EM"])
		return
	var damage_output := _damage_output(user, changes["EM"])
	if user == enemy:
		enemy_DO = int(damage_output)
		_damage_active_ally(exertion)
		return
	player_damage = roundi(damage_output)
	await _damage_active_enemy()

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

# Works out enemy_DI from enemy_DO and deals it to the ally under attack. Bracing only reduces Kinetic
# exertions, and any other delivery type doesn't use it up. The burn from CONFLAGRANT is a separate
# status effect and isn't reduced by bracing.
func _damage_active_ally(exertion: Resource) -> void:
	enemy_DI = enemy_DO
	if target_was_bracing and exertion.delivery_type == "Kinetic" and enemy_DO > 0:
		var bracing_effect := load("res://scripts/res/conditions/bracing.tres") as StatusEffect
		if bracing_effect == null:
			push_error("Failed to load the bracing status effect")
			return
		bracing_effect.flat_modifiers["pi_tDIM"] = 0.5
		enemy_DI = int(enemy_DO * bracing_effect.flat_modifiers["pi_tDIM"])
		bracing_pending = false
	if target_was_countering and enemy_DO > 0:
		enemy_DI = 0
	if enemy_DI > 0:
		_apply_player_damage(enemy_DI)

# Applies every condition in an exertion's condition_add. An enemy's go to the ally it is attacking. An
# ally's go to the chosen enemy, or to the ally itself if the exertion has no target or sets conditions_on_user.
func _apply_exertion_conditions(exertion: Resource, user: Resource) -> void:
	if user == enemy:
		if exertion.condition_add.is_empty():
			_apply_condition("")
		for status_effect: StatusEffect in exertion.condition_add.values():
			_apply_ally_condition(status_effect)
		return
	var on_enemy: bool = exertion.targets_enemy and not exertion.conditions_on_user
	for status_effect: StatusEffect in exertion.condition_add.values():
		# A fighter the exertion has just defeated doesn't receive its conditions.
		if (current_enemy_WN if on_enemy else ally.current_WN) <= 0:
			return
		if on_enemy:
			_apply_enemy_condition(status_effect.resource_path)
		else:
			_apply_ally_condition(status_effect)
		await _announce_condition(enemy.name if on_enemy else ally.name, status_effect)

# Puts a condition on the active ally through the process that condition uses.
func _apply_ally_condition(status_effect: StatusEffect) -> void:
	var properties: Dictionary = status_effect.custom_properties
	if properties.has("is_unalive"):
		# Losing the rest of its WN is what makes an ally unalive.
		_apply_player_damage(ceili(ally.current_WN))
	elif properties.has("is_disengaged"):
		_apply_disengaged()
	elif properties.has("is_countering"):
		_apply_countering()
	else:
		_apply_condition(status_effect.resource_path)

# Announces the condition a fighter just received from an ally's exertion. UNALIVE shows on its own.
func _announce_condition(fighter_name: String, status_effect: StatusEffect) -> void:
	if status_effect.custom_properties.has("is_unalive"):
		return
	if status_effect.custom_properties.has("is_disengaged"):
		display_text(DISENGAGED_ANNOUNCEMENTS.pick_random() % fighter_name)
	else:
		display_text("%s is now %s." % [fighter_name, status_effect.effect_name.capitalize()])
	await textbox_closed

# Restores the allies after a loss, shows the defeat text, and sends the player back to the first-floor scene.
# Unalive allies (0 WN) come back with only 1 WN; anyone still standing is restored to full WN.
func player_defeated() -> void:
	display_text("Æ's ensemble failed.")
	await textbox_closed

	for ally_resource in State.party:
		ally_resource.current_WN = 1 if ally_resource.current_WN <= 0 else ally_resource.max_WN
		ally_resource.current_MT = ally_resource.max_MT
		ally_resource.turns = 0
	var scene_change_error = TransitionAnimation.change_scene("res://scenes/test/act1/test_scene_player_house_first_floor.tscn")
	if scene_change_error != OK:
		push_error("Failed to load the first-floor scene: %s" % scene_change_error)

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
	display_text("%s ASSAULTs" % ally.name)
	await textbox_closed

	player_damage = roundi(_damage_output(ally, ally.EM))
	await _damage_active_enemy()

	if await _resolve_enemy_defeat():
		return

	_end_ally_turn()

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
	_set_condition_active(enemy_condition, false)
	enemy_condition = null
	enemy_condition_turns_remaining = 0
	enemy_condition_icon.hide()
	display_text("%s is defeated" % enemy.name.to_upper())
	await textbox_closed

	await _play_enemy_animation(&"enemy_dead")

# Once every enemy is defeated, records the overworld enemy as beaten so it stays gone, and returns to the outside scene.
func _win_battle() -> void:
	if State.active_enemy_id.is_empty():
		push_error("Cannot record victory: active enemy ID is empty")
		return

	var scene_tree: SceneTree = get_tree()
	await scene_tree.create_timer(0.25).timeout
	# Mark the return destination before leaving the battle scene. Each ally's WN is
	# already kept in its resource file, which State.party holds onto between battles.
	# Unalive allies (0 WN) leave with 1 WN.
	for ally_resource in State.party:
		if ally_resource.current_WN <= 0:
			ally_resource.current_WN = 1
	State.return_player_to_enemy = true
	State.defeated_enemy_tiles[State.active_enemy_tile] = true
	var scene_change_error = TransitionAnimation.change_scene("res://scenes/test/act1/test_scene_player_house_outside.tscn")
	if scene_change_error != OK:
		State.return_player_to_enemy = false
		State.defeated_enemy_tiles.erase(State.active_enemy_tile)
		push_error("Failed to load the outside scene: %s" % scene_change_error)


# Uses the brace action to apply the bracing condition and end the active ally's turn.
func _on_brace_pressed() -> void:
	display_text("%s braced" % ally.name)
	await textbox_closed
	_apply_condition("res://scripts/res/conditions/bracing.tres")
	_end_ally_turn()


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

# Moves the active ally's container to AE's spot and hides every other ally's container.
func _focus_active_ally_container() -> void:
	var active_container: Control = active_ally["container"]
	for container in ally_container_layouts:
		container.visible = container == active_container
	active_container.position = ally_container_layouts[$AeContainer]["position"]

# Puts every ally container back where it started, with its starting visibility.
func _restore_ally_containers() -> void:
	for container in ally_container_layouts:
		container.position = ally_container_layouts[container]["position"]
		container.visible = ally_container_layouts[container]["visible"]

# Picks an exertion. One that targets an enemy asks which enemy first; the rest resolve straight away.
# If the active ally can't use it, the description panel says why and another exertion can be picked.
func _on_exertion_pressed(exertion_name: String) -> void:
	var exertion: Resource = ally.exertions_list[exertion_name]
	var reason := _exertion_unavailable_reason(exertion)
	if not reason.is_empty():
		$DescriptionPanel/Description.text = reason
		return
	if exertion.targets_enemy:
		_begin_target_selection(_resolve_exertion.bind(exertion))
	else:
		_resolve_exertion(exertion)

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

# Resolves any exertion for the active ally from its resource file, on the active enemy if it targets one,
# and ends the turn, or ends the battle if that was the last enemy or ally standing.
func _resolve_exertion(exertion: Resource) -> void:
	_set_cooldown_and_usage(active_ally, exertion)
	_hide_exert_panel()
	display_text("%s exerted %s" % [ally.name, exertion.name])
	await textbox_closed
	if not exertion.dialogue.is_empty():
		display_dialogue(ally.name, exertion.dialogue)
		await textbox_closed
	await _apply_metric_changes(exertion, ally)
	await _apply_exertion_conditions(exertion, ally)
	if await _resolve_enemy_defeat():
		return
	if _living_allies().is_empty():
		await _party_out_of_battle()
		return
	_end_ally_turn()
