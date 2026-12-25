extends Resource
class_name StatusEffect

@export var effect_name: String = "Status"
# The condition ID, such as "con_bracing".
@export var id: String = ""
@export var is_portrait: bool
@export var is_icon_animated: bool
@export var icon: Texture2D
@export var animated_icon: SpriteFrames
@export var icon_pos: String
@export var portrait_replace: Dictionary
# How long the condition lasts, with the docs' shorthand for each:
#   TURNS (x[n]):                 until the affected completes its next duration_turns turns, skipped turns included.
#   ROUND:                        until every fighter still in the battle has completed a turn since it was
#                                 applied (CONSTRICTED). The affected's turn it was applied in doesn't count.
#   UNTIL_DAMAGED (>a#):          until the affected is dealt damage.
#   UNTIL_UNALIVE (>a*):          until the affected is Unalive.
#   UNTIL_TARGET_UNALIVE (>t*):   until the target of the exertion that caused it is Unalive.
#   LINKED (>e):                  put on by another condition (in that one's afflicts), and ends when it does.
#   ENCOUNTER (>|):               until the encounter ends.
@export_enum("TURNS", "ROUND", "UNTIL_DAMAGED", "UNTIL_UNALIVE", "UNTIL_TARGET_UNALIVE", "LINKED", "ENCOUNTER") var duration_type: String = "TURNS"
# Only for TURNS: how many of the affected's turns it lasts.
@export var duration_turns: int = 1
# Only for TURNS: when it counts down, always on the affected fighter's own turn: "TURN_START" as that turn
# begins (before the fighter moves), "TURN_END" once that turn is over.
@export_enum("TURN_START", "TURN_END") var tick_timing: String = "TURN_END"
# If true, this condition is immediately removed whenever the affected fighter receives damage,
# regardless of its duration_type (e.g. a TURNS condition that also breaks on damage).
@export var remove_on_damage: bool = false
# If true, this condition instance is immediately removed when the specific fighter that applied it
# becomes Unalive (e.g. ABDUCTED ending early when the Flying Saucer that used ABDUCT is defeated).
@export var remove_on_applier_unalive: bool = false
# Conditions this one puts on the same fighter (>e). Give them duration_type LINKED so they end when this one does.
@export var afflicts: Array[StatusEffect] = []
# Conditions this one removes from the same fighter when it is applied (e.g. BRACING removing DEBILE).
@export var removes_on_apply: Array[StatusEffect] = []
# Conditions this one applies to the same fighter when it is applied (independent of this condition's duration,
# unlike afflicts which pairs with LINKED).
@export var applies_on_apply: Array[StatusEffect] = []
# Conditions this one applies to the same fighter when this condition expires.
@export var applies_on_expire: Array[StatusEffect] = []
# Conditions this one prevents from being applied to the same fighter for as long as it is in effect.
@export var prevents_conditions: Array[StatusEffect] = []
@export var flat_modifiers: Dictionary = {}
@export var stat_multipliers: Dictionary = {}
@export var custom_properties: Dictionary = {}
