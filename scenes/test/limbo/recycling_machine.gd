extends Area2D

# The recycling room's machine. Like the transmission tower, it owns every tile its collision box covers, so AE
# can't walk onto it, and pressing interact (Z) while AE stands next to it and faces it recycles all the party's
# DEBRIS (State.debris_article's quantity): every party member's max WN goes up by that much, and the DEBRIS is used up. The room's
# textbox says what happened.

const TileGrid := preload("res://scripts/tile_manager.gd")

func _ready() -> void:
	# Only the box's tiles are used; nothing needs to know what overlaps it.
	monitoring = false
	monitorable = false
	TileManager.interaction_triggered.connect(_on_interaction_triggered)
	# Deferred, like the tower's, so the tiles are claimed once the scene is fully in place.
	TileManager.register_tiles.call_deferred(self, TileManager.Kind.INTERACTABLE, TileGrid.tiles_covered_by($CollisionShape2D))

# Z while facing the machine from a neighbouring tile. Nothing else in the room handles interact, so the
# machine asks the tile manager itself, as the transmission tower does.
func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact") or event.is_echo():
		return
	if TransitionAnimation.is_transitioning:
		return
	var player := get_tree().current_scene.get_node_or_null("AePlaceholder")
	if player == null or not player.get("can_move"):
		return
	if TileManager.interact(player, player.ae_direction):
		get_viewport().set_input_as_handled()

func _on_interaction_triggered(target: Node2D, _player: Node2D) -> void:
	if target != self:
		return
	var debris: int = State.debris_article.quantity
	var gained := recycle_debris()
	var message := "There is no DEBRIS to recycle."
	if gained > 0:
		message = "Recycled %d DEBRIS. Each party member's max WN rose by %d." % [debris, gained]
	var scene := get_tree().current_scene
	if scene and scene.has_method("display_textbox"):
		scene.display_textbox(message)

# Turns all the party's DEBRIS into max WN: each party member's max_WN goes up by the amount of DEBRIS, then the
# DEBRIS is used up. Returns how much max WN each member gained (0 if there was no DEBRIS).
func recycle_debris() -> int:
	var amount: int = State.debris_article.quantity
	if amount <= 0:
		return 0
	for ally_resource in State.party:
		ally_resource.max_WN += amount
	State.debris_article.quantity = 0
	return amount
