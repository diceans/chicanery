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
# Who the exertion can target: the user (targets_self), other allies (targets_ally), or enemies
# (targets_enemy). If none are set, it only affects its user and resolves straight away.
@export var targets_self: bool = false
@export var targets_ally: bool = false
@export var targets_enemy: bool = false
# Whether its damage also lands on the user.
@export var hits_user: bool = false
# Whether its conditions go to the user, even though it targets an enemy.
@export var conditions_on_user: bool = false
# Whether its conditions go to every ally still in the fight, the user included (FOREDOOM: everyone dies).
@export var conditions_on_party: bool = false
# A dialogue in the combat dialogue before the exertion takes effect.
@export var dialogue: Dictionary
