extends Resource

@export var name: String
@export var icon: Texture2D
@export var description: String
@export var effect: String
@export var id: String
@export_enum("Edible", "Tool") var category: String
@export var metric_changes: Dictionary = {}
@export var condition_add: Dictionary = {}
@export var condition_remove: Dictionary = {}
@export var reusable: bool = false
@export var disabled: bool = false
@export var targets_self: bool = false
@export var targets_ally: bool = false
@export var targets_enemy: bool = false
@export var quantity: int
@export var favoured_by: String
