extends Resource

@export var name: String = "Ally"
# The party member ID, such as "player_ae".
@export var id: String = ""
# Where the ally stands in the party: 0 Æ, 1 Elizyka, 2 Klêtzt, 3 Wilseffn. The battle uses it for the HUD
# containers, turn-order ties and targeting, and the pause menu for the character panels.
@export var index: int = 1
@export var texture: Texture = null
@export var alt_texture: Texture = null
@export var current_WN: float = 20
@export var max_WN: float = 20
@export var AGR: int = 2
@export var current_MT: int = 20
@export var max_MT: int = 20
@export var VHM: float = 20
@export var ERL: float = 20
@export var EB: float = 0
@export var EM: float = 1
@export var pi_ACM: float = 1
@export var pi_tDIM: float = 1
@export var actions: Array = []
@export var exertions_list: Dictionary = {}
@export var articles_list: Dictionary = {}
# The conditions this ally has right now in battle, as condition name: condition path, like exertions_list.
@export var current_condition: Dictionary = {}
@export var turns: int = 0
@export var spawnpoints_dialogues: Dictionary = {}
