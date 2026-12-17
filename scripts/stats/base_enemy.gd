extends Resource

@export var name: String = "Enemy" 
# The enemy ID, such as "enemy_anfugel".
@export var id: String = ""
@export var texture: Texture = null
@export var WN: float = 20
@export var VHM: float = 20
@export var ERL: float = 20
@export var EB: float = 0
@export var EM: float = 1
@export var pi_ACM: float = 1
@export var pi_tDIM: float = 1
@export var can_reposition: bool
@export var exertions: Array = []
@export var exertions_list: Dictionary = {}
@export var droppings: Dictionary = {}
