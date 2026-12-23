extends Area2D

# The transmission tower. Like Elizyka, it owns its tiles in the tile manager (every tile its collision box
# covers), so AE can't walk onto it, and pressing interact (Z) while AE stands next to it and faces it opens
# the destination list (transmission_tower_selection.tscn). This runs as unhandled input, so Z still goes to
# closing an open textbox first.

# The tile manager's script, for its static grid maths (tiles_covered_by).
const TileGrid := preload("res://scripts/tile_manager.gd")

@export var selection: Control

func _ready() -> void:
	# Only the box's tiles are used; nothing needs to know what overlaps it.
	monitoring = false
	monitorable = false
	TileManager.interaction_triggered.connect(_on_interaction_triggered)
	# Deferred, like Elizyka's, so the tiles are claimed once the scene is fully in place.
	TileManager.register_tiles.call_deferred(self, TileManager.Kind.INTERACTABLE, TileGrid.tiles_covered_by($CollisionShape2D))

# Z while facing the tower from a neighbouring tile. Nothing else in the room handles interact, so the tower
# asks the tile manager itself, as the outside scene does for Elizyka.
func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact") or event.is_echo():
		return
	if selection == null or selection.visible or TransitionAnimation.is_transitioning:
		return
	var player := get_tree().current_scene.get_node_or_null("AePlaceholder")
	# Not while a textbox or dialogue has AE held in place.
	if player == null or not player.get("can_move"):
		return
	if TileManager.interact(player, player.ae_direction):
		get_viewport().set_input_as_handled()

func _on_interaction_triggered(target: Node2D, _player: Node2D) -> void:
	if target == self:
		selection.open()
