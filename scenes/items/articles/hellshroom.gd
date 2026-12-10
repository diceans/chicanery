extends Sprite2D

var stats = preload("res://scripts/res/articles/consumables/tools/hellshroom.tres")

# Identifies this hellshroom across scene reloads (the scene and its place in it), so one that was
# picked up stays gone after a battle or after leaving and coming back.
var pickup_key: String


func _ready() -> void:
	pickup_key = "%s:%s" % [owner.scene_file_path if owner else "", get_path()]
	if State.collected_articles.has(pickup_key):
		queue_free()
		return
	$Area2D.body_entered.connect(_on_body_entered)


# When AE walks into the hellshroom, the party gains one, the textbox says so, and it leaves the map.
func _on_body_entered(body: Node2D) -> void:
	if body.name != "AePlaceholder":
		return
	$Area2D.body_entered.disconnect(_on_body_entered)
	stats.quantity += 1
	State.collected_articles[pickup_key] = true
	var scene := get_tree().current_scene
	var message := "Obtained %ss" % stats.name
	if scene and scene.has_method("display_textbox"):
		scene.display_textbox(message)
	elif scene and scene.has_method("display_text"):
		scene.display_text(message)
	queue_free()
