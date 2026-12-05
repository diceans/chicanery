class_name Walking_NPC
extends CharacterBody2D

@export var min_walk_cycle: int = 2
@export var max_walk_cycle: int = 6
# What the NPC says when the player faces it and presses interact; one line is picked at random.
@export var dialogue_lines: Array[String] = []

var walk_cycles: int
var current_walk_cycles: int
# Last direction the NPC moved in, so the idle state keeps facing the same way.
var facing: Vector2 = Vector2.DOWN

func _ready() -> void:
	# Deferred so the tile is claimed once the scene has finished placing everything.
	TileManager.register.call_deferred(self, TileManager.Kind.NPC, true)
