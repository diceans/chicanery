extends Sprite2D

var stats = preload("res://scripts/res/articles/consumables/tools/hellshroom.tres")

# Identifies this hellshroom across scene reloads (the scene and its place in it), so one that was
# picked up stays gone after a battle or after leaving and coming back.
var pickup_key: String
# AE while it is inside the hellshroom's collision box, otherwise null.
var player_inside: Node2D = null


func _ready() -> void:
	pickup_key = "%s:%s" % [owner.scene_file_path if owner else "", get_path()]
	if State.collected_articles.has(pickup_key):
		queue_free()
		return
	$Area2D.body_entered.connect(_on_body_entered)
	$Area2D.body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node2D) -> void:
	if body.name == "AePlaceholder":
		player_inside = body


func _on_body_exited(body: Node2D) -> void:
	if body == player_inside:
		player_inside = null


# Pressing interact (Z) while AE is inside the collision box picks the hellshroom up. This runs as
# unhandled input, so Z still goes to closing an open textbox or talking to whoever AE faces first.
func _unhandled_input(event: InputEvent) -> void:
	if player_inside == null or not event.is_action_pressed("interact") or event.is_echo():
		return
	if not player_inside.get("can_move"):
		return
	get_viewport().set_input_as_handled()
	_collect()


# The party gains one, the textbox says so, and the hellshroom leaves the map.
func _collect() -> void:
	player_inside = null
	set_process_unhandled_input(false)
	stats.quantity += 1
	State.collected_articles[pickup_key] = true
	var scene := get_tree().current_scene
	var message := "Obtained %ss" % stats.name
	if scene and scene.has_method("display_textbox"):
		scene.display_textbox(message)
	elif scene and scene.has_method("display_text"):
		scene.display_text(message)
	queue_free()
