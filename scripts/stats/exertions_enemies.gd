extends Resource

@export var name: String
@export var id: String
@export var descriptions: Array = []
@export var category: String
@export var delivery_type: String
@export var metric_changes: Dictionary = {}
# The conditions it puts on, as condition file: {"chance": 0 to 1, "duration": turns or null}. Each lands only if
# its chance roll passes. A duration (in the affected's turns) overrides the condition's own duration_turns.
@export var condition_add: Dictionary = {}
@export var condition_remove: Dictionary = {}
@export var cooldown: int
@export var usage_limit: int
# Whether its conditions go to the enemy using it instead of the ally it attacks (CAREER: FLEET on itself).
@export var conditions_on_user: bool = false
