extends Node2D

# The recycling room. Its textbox shows plain messages, such as what the recycling machine did. It works like the
# outside scene's: AE can't walk while it's open, accept or interact closes it, and the pause menu stays shut.
# It sits on a CanvasLayer, so it stays at the top of the screen even where the camera stops at the map's edge.

func _ready() -> void:
	$TextboxLayer/Textbox.hide()

# Shows the textbox with a plain message (no speaker). AE can't walk while it's open.
func display_textbox(text: String) -> void:
	$TextboxLayer/Textbox/Message.text = text
	$TextboxLayer/Textbox.show()
	$AePlaceholder.can_move = false

# Closes the textbox and lets AE walk again.
func hide_text() -> void:
	$TextboxLayer/Textbox.hide()
	$AePlaceholder.can_move = true

# Accept or interact closes an open textbox. This runs before the machine's and the pause menu's input, so the
# same Z doesn't recycle again, and C doesn't open the pause menu over the message.
func _input(event: InputEvent) -> void:
	if event.is_echo() or not $TextboxLayer/Textbox.visible:
		return
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		hide_text()
	elif event.is_action_pressed("open_pause_menu"):
		get_viewport().set_input_as_handled()
