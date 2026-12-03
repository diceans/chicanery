extends Resource

@export var name: String
@export var id: String
@export var descriptions: Array = []
@export var category: String
@export var delivery_type: String
@export var metric_changes: Dictionary = {}
@export var condition_add: Dictionary = {}
@export var condition_remove: Dictionary = {}
@export var cooldown: int
@export var usage_limit: int
