extends Resource

@export var name: String
@export var id: String
@export var description: String
@export var category: String
@export var delivery_type: String
@export_group("User Effects", "user_")
# Metric changes applied to the user (e.g. "MT", "MT_percent", "WN", "WN_percent"; positive takes, negative restores).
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
# Who the exertion can target: the user (targets_self), other allies (targets_ally), or enemies
# (targets_enemy). If none are set, it only affects its user and resolves straight away.
@export var targets_self: bool = false
@export var targets_ally: bool = false
@export var targets_enemy: bool = false
# Whether it goes on everyone it can target at once, instead of on one the player picks.
@export var targets_all_in_group: bool = false
# Whether its damage also lands on the user.
@export var hits_user: bool = false
# Whether its conditions go to every ally still in the fight, the user included (FOREDOOM: everyone dies).
@export var conditions_on_party: bool = false
# A dialogue in the combat dialogue before the exertion takes effect.
@export var dialogue: Dictionary
@export var animation: SpriteFrames
