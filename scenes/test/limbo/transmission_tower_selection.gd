extends Control

# The transmission tower's destination list. Up/Down (or W/S) moves the highlight, Z/Enter travels to the
# highlighted destination, and X/Esc closes the list. The game is paused while it is open, like the pause
# menu. It is keyboard-only: the rows ignore the mouse.
#
# Each row is a destination, named by its Name label in the scene. destination_scenes holds the scene each
# row loads, in row order. A destination whose scene is an empty string can't be travelled to yet; choosing
# it does nothing.

signal closed

# Background of the highlighted row: see-through white, as in the pause menu.
const HIGHLIGHT_COLOR := Color(1, 1, 1, 0.25)

# The Receptium (row 1) loads the house's first floor; the others have no scene yet.
@export_file("*.tscn") var destination_scenes: PackedStringArray = ["res://scenes/test/act1/test_scene_player_house_first_floor.tscn", "", "", "", "", ""]

@onready var rows: Array[Node] = $SelectionPanel/EquippableList.get_children()

var selected := 0
# True from open() until Z/Enter is let go, so the press that opened the list doesn't also pick a destination.
var _wait_for_release := false
var _normal_style: StyleBox
var _highlight_style: StyleBoxFlat

func _ready() -> void:
	# Keeps running while it pauses the game, so it can still be navigated and closed.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_normal_style = rows[0].get_theme_stylebox("normal")
	# A copy of the normal style, so the highlight keeps its margins and the text doesn't shift.
	_highlight_style = _normal_style.duplicate() if _normal_style is StyleBoxFlat else StyleBoxFlat.new()
	_highlight_style.bg_color = HIGHLIGHT_COLOR
	for i in rows.size():
		var row: Button = rows[i]
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.focus_mode = Control.FOCUS_NONE
	# Run on its own (F6), it opens straight away; placed in a room, it waits for open().
	if get_tree().current_scene == self:
		open()
	else:
		hide()

# Shows the list with the first destination highlighted and pauses the game.
func open() -> void:
	selected = 0
	_update_highlight()
	_wait_for_release = true
	show()
	get_tree().paused = true

# Hides the list and lets the game carry on.
func close() -> void:
	hide()
	get_tree().paused = false
	closed.emit()

func _input(event: InputEvent) -> void:
	# Keeps the pause menu shut while the list is open.
	if visible and event.is_action_pressed("open_pause_menu"):
		get_viewport().set_input_as_handled()

func _physics_process(_delta: float) -> void:
	if not visible or TransitionAnimation.is_transitioning:
		return
	if _wait_for_release and not Input.is_action_pressed("ui_accept") and not Input.is_action_pressed("interact"):
		_wait_for_release = false
	if Input.is_action_just_pressed("menu_back") or Input.is_action_just_pressed("ui_cancel"):
		close()
	elif Input.is_action_just_pressed("walk_down"):
		_move(1)
	elif Input.is_action_just_pressed("walk_up"):
		_move(-1)
	elif not _wait_for_release and (Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("interact")):
		_travel(selected)

# Moves the highlight, wrapping around at either end of the list.
func _move(step: int) -> void:
	selected = wrapi(selected + step, 0, rows.size())
	_update_highlight()

func _update_highlight() -> void:
	for i in rows.size():
		rows[i].add_theme_stylebox_override("normal", _highlight_style if i == selected else _normal_style)

# Loads the destination's scene, with AE at that scene's usual position. Does nothing for a destination
# without a scene.
func _travel(index: int) -> void:
	var scene_path := destination_scenes[index] if index < destination_scenes.size() else ""
	if scene_path.is_empty():
		return
	close()
	if TransitionAnimation.change_scene(scene_path) == OK:
		State.next_spawn = &""
