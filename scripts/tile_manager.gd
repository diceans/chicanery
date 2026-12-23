extends Node

# Keeps track of who is on every tile of the overworld grid.
#
# Every party member, NPC, enemy and interactable registers here and owns the tile it stands on.
# While a character is stepping it also owns the tile it is stepping into, so it owns two tiles until
# the step finishes (the tile it left is released) or is cancelled (the tile it was entering is released).
# Nobody can step into a tile someone else owns.
#
# A tile is a 120x120 cell of the world, counted from the world origin: tile (x, y) covers
# x * 120 to x * 120 + 120 across and y * 120 to y * 120 + 120 down. A character is on the tile that holds
# the centre of its collision shape (its footprint), not its node position, since the sprites are drawn
# above their feet.
#
# Adjacent tiles: the four tiles that share a side with (x, y), namely (x+1, y), (x-1, y), (x, y+1) and (x, y-1).

enum Kind { PLAYER, NPC, ENEMY, INTERACTABLE }

const TILE_SIZE := 120

# The player and an enemy are on adjacent tiles and one of them tried to step into the other's tile.
# Both are stopped, and no one can step again until the next scene registers a player.
signal encounter_triggered(enemy: Node2D, player: Node2D)
# The player pressed interact while facing an adjacent NPC or interactable.
signal interaction_triggered(target: Node2D, player: Node2D)

# Set when an encounter starts, so nothing moves while the battle loads.
var encounter_started := false

# Tile (Vector2i) -> the node that owns it.
var _occupants: Dictionary = {}
# Node -> the tiles it owns: [standing tile] or, mid-step, [tile it's leaving, tile it's entering].
var _owned: Dictionary = {}
# Node -> its Kind.
var _kinds: Dictionary = {}
# Node -> its footprint's offset from its node position.
var _offsets: Dictionary = {}


# --- Grid maths -------------------------------------------------------------------------------------

# Whether tiles a and b share a side.
static func is_adjacent(a: Vector2i, b: Vector2i) -> bool:
	return absi(a.x - b.x) + absi(a.y - b.y) == 1

# The world position of a tile's centre.
static func tile_center(tile: Vector2i) -> Vector2:
	return Vector2(tile) * TILE_SIZE + Vector2.ONE * (TILE_SIZE / 2.0)

# The tile a world position falls in.
static func tile_at(world_position: Vector2) -> Vector2i:
	return Vector2i((world_position / TILE_SIZE).floor())

# The tiles whose centres are inside a CollisionShape2D's rectangle (for an interactable that is bigger than one
# tile, such as the transmission tower). Empty if its shape isn't a RectangleShape2D.
static func tiles_covered_by(shape_node: CollisionShape2D) -> Array[Vector2i]:
	var tiles: Array[Vector2i] = []
	var box := shape_node.shape as RectangleShape2D
	if box == null:
		return tiles
	var rect := Rect2(shape_node.global_position - box.size / 2, box.size)
	var first := tile_at(rect.position)
	var last := tile_at(rect.end)
	for x in range(first.x, last.x + 1):
		for y in range(first.y, last.y + 1):
			var tile := Vector2i(x, y)
			if rect.has_point(tile_center(tile)):
				tiles.append(tile)
	return tiles

# The tile a node is on, worked out from where its footprint is now.
func tile_of(node: Node2D) -> Vector2i:
	return tile_at(node.global_position + _footprint_offset(node))

# Moves a node so its footprint sits in the middle of the given tile.
func place_on_tile(node: Node2D, tile: Vector2i) -> void:
	node.global_position = tile_center(tile) - _footprint_offset(node)


# --- Registration -----------------------------------------------------------------------------------

# Gives a node ownership of the tile it is on. Set snap for characters that walk, so they sit exactly in
# the middle of their tile and every step lands on the next tile's centre. Call it after the node is in
# its final starting place (the overworld scenes move some nodes in their own _ready).
func register(node: Node2D, kind: Kind, snap := false) -> void:
	if not is_instance_valid(node) or not node.is_inside_tree() or node.is_queued_for_deletion():
		return
	unregister(node)
	_offsets[node] = _footprint_offset(node)
	var tile := tile_of(node)
	if snap:
		place_on_tile(node, tile)
	var current: Node2D = occupant(tile)
	if current != null:
		push_warning("%s and %s are both on tile %s; %s keeps it" % [node.name, current.name, tile, current.name])
	else:
		_occupants[tile] = node
	_owned[node] = [tile]
	_kinds[node] = kind
	_watch(node)
	# A new player means a new overworld scene, so any earlier encounter is over.
	if kind == Kind.PLAYER:
		encounter_started = false

# Gives something that never moves and covers several tiles (such as the transmission tower) ownership of
# all of them: nobody can step onto any of them, and facing any of them counts as facing it, for interact.
# Only for things that stay put: the step functions treat a node owning more than one tile as mid-step.
func register_tiles(node: Node2D, kind: Kind, tiles: Array[Vector2i]) -> void:
	if not is_instance_valid(node) or not node.is_inside_tree() or node.is_queued_for_deletion() or tiles.is_empty():
		return
	unregister(node)
	var owned: Array = []
	for tile in tiles:
		var current: Node2D = occupant(tile)
		if current != null:
			push_warning("%s and %s are both on tile %s; %s keeps it" % [node.name, current.name, tile, current.name])
			continue
		_occupants[tile] = node
		owned.append(tile)
	_owned[node] = owned
	_kinds[node] = kind
	_watch(node)

# Frees a node's tiles when it leaves the scene (defeated, or the scene changes). Connected only once per node.
func _watch(node: Node2D) -> void:
	if not node.has_meta(&"tile_manager_watched"):
		node.set_meta(&"tile_manager_watched", true)
		node.tree_exiting.connect(unregister.bind(node))

# Releases every tile a node owns, e.g. when it leaves the scene.
func unregister(node: Node2D) -> void:
	for tile: Vector2i in _owned.get(node, []):
		if _occupants.get(tile) == node:
			_occupants.erase(tile)
	_owned.erase(node)
	_kinds.erase(node)
	_offsets.erase(node)


# --- Queries ----------------------------------------------------------------------------------------

# Who owns a tile, or null if it's free.
func occupant(tile: Vector2i) -> Node2D:
	var node: Variant = _occupants.get(tile)
	if node == null or not is_instance_valid(node):
		_occupants.erase(tile)
		return null
	return node

# The tile a registered node stands on (mid-step, the tile it is leaving).
func standing_tile(node: Node2D) -> Vector2i:
	return _owned[node][0]

func is_registered(node: Node2D) -> bool:
	return _owned.has(node)

func is_stepping(node: Node2D) -> bool:
	return _owned.has(node) and _owned[node].size() > 1

func kind_of(node: Node2D) -> int:
	return _kinds.get(node, -1)


# --- Movement ---------------------------------------------------------------------------------------

# Asks to step a registered node one tile in direction (UP, DOWN, LEFT or RIGHT). Returns true and gives it
# the next tile as well when the step can start. Returns false when a wall is in the way or someone owns
# that tile; if that someone is the player and the other an enemy, the encounter starts.
func try_step(mover: Node2D, direction: Vector2) -> bool:
	if encounter_started or not _owned.has(mover) or is_stepping(mover):
		return false
	var next_tile: Vector2i = standing_tile(mover) + Vector2i(direction)
	if _wall_in_the_way(mover, direction * TILE_SIZE):
		return false
	var other := occupant(next_tile)
	if other != null:
		_check_encounter(mover, other)
		return false
	_occupants[next_tile] = mover
	_owned[mover].append(next_tile)
	return true

# The step reached its tile: the tile it left is released.
func finish_step(mover: Node2D) -> void:
	if not is_stepping(mover):
		return
	var left_tile: Vector2i = _owned[mover].pop_front()
	if _occupants.get(left_tile) == mover:
		_occupants.erase(left_tile)

# The step was called off and the mover is back on the tile it started from: the tile it was entering is released.
func cancel_step(mover: Node2D) -> void:
	if not is_stepping(mover):
		return
	var entering_tile: Vector2i = _owned[mover].pop_back()
	if _occupants.get(entering_tile) == mover:
		_occupants.erase(entering_tile)


# --- Interaction ------------------------------------------------------------------------------------

# Called when the player presses interact. If the player is standing still and facing an adjacent NPC or
# interactable, emits interaction_triggered and returns true.
func interact(player: Node2D, facing: Vector2) -> bool:
	if encounter_started or not _owned.has(player) or is_stepping(player) or facing == Vector2.ZERO:
		return false
	var target := occupant(standing_tile(player) + Vector2i(facing))
	if target == null or kind_of(target) not in [Kind.NPC, Kind.INTERACTABLE]:
		return false
	interaction_triggered.emit(target, player)
	return true


# --- Helpers ----------------------------------------------------------------------------------------

# Starts an encounter if one of the two is the player and the other an enemy. Only called when one tried
# to step into the other's tile, so they are already on adjacent tiles.
func _check_encounter(mover: Node2D, other: Node2D) -> void:
	var kinds := [kind_of(mover), kind_of(other)]
	if not (Kind.PLAYER in kinds and Kind.ENEMY in kinds):
		return
	# A blink is already playing (into a battle or through a door), so the bump is ignored.
	if TransitionAnimation.is_transitioning:
		return
	var player: Node2D = mover if kind_of(mover) == Kind.PLAYER else other
	var enemy: Node2D = other if player == mover else mover
	encounter_started = true
	encounter_triggered.emit(enemy, player)

# Whether a wall or other solid body (that isn't a registered character) blocks a body from moving by offset.
# Registered characters are left to the tile checks, so a solid enemy still triggers its encounter.
func _wall_in_the_way(mover: Node2D, offset: Vector2) -> bool:
	if not mover is CharacterBody2D:
		return false
	var collision: KinematicCollision2D = mover.move_and_collide(offset, true)
	return collision != null and not _owned.has(collision.get_collider())

# Where a node's footprint is relative to its node position: the centre of its first collision shape,
# or the node position itself if it has none.
func _footprint_offset(node: Node2D) -> Vector2:
	if _offsets.has(node):
		return _offsets[node]
	var shapes := node.find_children("*", "CollisionShape2D", true, false)
	if shapes.is_empty():
		return Vector2.ZERO
	return (shapes[0] as Node2D).global_position - node.global_position
