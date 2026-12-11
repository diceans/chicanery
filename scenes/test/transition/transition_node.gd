extends Area2D

# A door or staircase: when AE touches it, the blink transition plays and target_scene loads, with AE
# placed at the spawn point named target_spawn in that scene (a Marker2D with spawn_point.gd).
# Leave target_spawn empty to use AE's default position in the target scene.

@export_file("*.tscn") var target_scene: String
@export var target_spawn: StringName

func _on_body_entered(body: Node2D) -> void:
	if body.name != "AePlaceholder":
		return
	# Only remembered when the transition actually starts, so a busy or failed one leaves no stale spawn.
	if TransitionAnimation.change_scene(target_scene) == OK:
		State.next_spawn = target_spawn
