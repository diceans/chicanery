extends NodeState

@export var player: AE
@export var animate_sprite_2d: AnimatedSprite2D
@export var speed: int = 400

var target_position: Vector2
var is_stepping: bool = false

func _ready() -> void:
	# AE stops where it is when an encounter starts, even if an enemy stepped into it mid-step.
	TileManager.encounter_triggered.connect(_on_encounter_triggered)

# Runs any frame-based logic while the character is walking.
func _on_process(_delta : float) -> void:
	pass


# Moves the player one tile at a time: a step is committed to on key press and always finishes
# on the next tile, then chains into another step if a direction is still held.
func _on_physics_process(delta : float) -> void:
	var is_sprint: bool = GameInputEvents.check_sprint()
	speed = 700 if is_sprint else 400

	if not is_stepping:
		_try_start_step(GameInputEvents.movement_input())
	if not is_stepping:
		return

	var remaining: Vector2 = target_position - player.global_position
	var step_length: float = speed * delta
	if remaining.length() <= step_length:
		# Snap onto the tile and immediately continue if a direction is still held.
		player.global_position = target_position
		player.velocity = Vector2.ZERO
		is_stepping = false
		player.tile_position = target_position
		TileManager.finish_step(player)
		_try_start_step(GameInputEvents.movement_input())
	else:
		player.velocity = remaining.normalized() * speed
		player.move_and_slide()

# Stops the current step and puts AE back on the tile it started from, keeping AE on the movement grid.
func _cancel_step() -> void:
	if not is_stepping:
		return
	player.global_position = player.tile_position
	player.velocity = Vector2.ZERO
	is_stepping = false
	TileManager.cancel_step(player)
	animate_sprite_2d.stop()

func _on_encounter_triggered(_enemy: Node2D, encounter_player: Node2D) -> void:
	if encounter_player == player:
		_cancel_step()


# Faces the given direction and asks the tile manager for the neighbouring tile. The step is refused if a
# wall is in the way or anyone owns that tile (standing on it, or stepping into or out of it). Walking into
# an enemy starts the encounter instead; walking into an NPC or interactable leaves AE facing it.
# A blocked step leaves AE facing that way, and it tries again next frame while the key is held.
func _try_start_step(direction: Vector2) -> void:
	if direction == Vector2.ZERO or not player.can_move:
		return
	player.ae_direction = direction

	if direction == Vector2.UP:
		animate_sprite_2d.play("walk_back")
	elif direction == Vector2.DOWN:
		animate_sprite_2d.play("walk_front")
	elif direction == Vector2.LEFT:
		animate_sprite_2d.play("walk_left")
	elif direction == Vector2.RIGHT:
		animate_sprite_2d.play("walk_right")

	if not TileManager.try_step(player, direction):
		animate_sprite_2d.stop()
		return
	player.tile_position = player.global_position
	target_position = player.global_position + direction * TileManager.TILE_SIZE
	is_stepping = true

# Returns to the idle state once the current step is finished and no movement input is present.
func _on_next_transitions() -> void:
	if not is_stepping and !GameInputEvents.is_movement_input():
		transition.emit("idle")


# Prepares the walking state when it is activated.
func _on_enter() -> void:
	is_stepping = false


# Stops the walking animation when the state ends.
func _on_exit() -> void:
	_cancel_step()
	animate_sprite_2d.stop()
