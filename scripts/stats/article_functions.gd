extends RefCounted

# Article functions, like exertion_functions.gd: the battle scene and the pause menu preload this script, so
# which panel an article is listed in always comes from its resource file.

# The category of each 2nd-level array made by sort_articles, in order: Edible articles, then Tools.
const CATEGORIES := ["Edible", "Tool"]

# The party's shared inventory resource, edited in one place in the Godot Inspector.
const PARTY_INVENTORY_PATH := "res://scripts/res/party_inventory.tres"
# Tracks which article resources have already had their starting quantity applied this run, so using,
# dropping, or picking up articles isn't overwritten the next time party_inventory() is called.
static var _seeded_quantities: Dictionary = {}

# The party's inventory: reads from PARTY_INVENTORY_PATH (falling back to merging the given allies'
# articles_list if missing), listed once in alphabetical order, as name -> resource file.
# Supports both {article Resource: int quantity} (current) and {String name: article Resource} (legacy).
static func party_inventory(allies: Array = []) -> Dictionary:
	var merged := {}
	var master := ResourceLoader.load(PARTY_INVENTORY_PATH, "", ResourceLoader.CACHE_MODE_IGNORE) as PartyInventory
	if master != null:
		for key in master.articles:
			var value: Variant = master.articles[key]
			if key is Resource and (value is int or value is float):
				var qty := maxi(0, int(value))
				if not _seeded_quantities.has(key):
					key.quantity = qty
					key.disabled = qty <= 0
					_seeded_quantities[key] = true
				merged[key.name] = key
			elif key is String and value is Resource:
				merged[key] = value
	else:
		for ally_resource in allies:
			merged.merge(ally_resource.articles_list)
	var names := merged.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
	var inventory := {}
	for article_name in names:
		inventory[article_name] = merged[article_name]
	return inventory

# Turns an articles_list (or the party inventory) into a three-dimensional array, like sort_exertions: one
# array per category, each holding a [name, quantity] pair for every article of that category, in the order
# they are in the list.
# For example: [[["Drake", 3], ["Instant Noodles", 5], ...], [["Deaf Whistle", 8], ...]]
static func sort_articles(articles_list: Dictionary) -> Array:
	var sorted: Array = []
	for _category in CATEGORIES:
		sorted.append([])
	for article_name in articles_list:
		var article: Resource = articles_list[article_name]
		var index: int = CATEGORIES.find(article.category)
		if index == -1:
			push_error("%s has category \"%s\"; expected one of %s" % [article_name, article.category, CATEGORIES])
			continue
		sorted[index].append([article_name, article.quantity])
	return sorted

# Shows an article in a description panel (the battle's DescriptionPanel or the pause menu's ArticleDescription):
# its description (a flavour line) in the panel's FlavourText, and what it does (its effect) in its Description.
# With no article, both are emptied.
static func show_descriptions(panel: Node, article: Resource) -> void:
	panel.get_node("FlavourText").text = article.description if article != null else ""
	panel.get_node("Description").text = article.effect if article != null else ""
