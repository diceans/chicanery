extends Resource

@export var name: String
@export var id: String
@export var descriptions: Array = []
@export var category: String
@export var delivery_type: String
@export_group("User Effects", "user_")
# Metric changes applied to the user (e.g. "WN", "WN_percent"; positive takes, negative restores).
@export var user_metric_changes: Dictionary = {}
# Conditions put on the user, as condition file: {"chance": 0 to 1, "duration": turns or null}.
@export var user_condition_add: Dictionary = {}
# Conditions removed from the user, as condition name: condition file.
@export var user_condition_remove: Dictionary = {}

@export_group("Target Effects", "target_")
# Metric changes applied to the target (e.g. "EM" for damage, or "WN", "MT", "WN_percent", "MT_percent"; positive restores, negative damages/drains).
@export var target_metric_changes: Dictionary = {}
# Conditions put on the target, as condition file: {"chance": 0 to 1, "duration": turns or null}.
@export var target_condition_add: Dictionary = {}
# Conditions removed from the target, as condition name: condition file.
@export var target_condition_remove: Dictionary = {}

@export_group("")
@export var cooldown: int
@export var usage_limit: int
