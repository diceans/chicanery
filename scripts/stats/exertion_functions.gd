extends RefCounted

# Exertion functions shared by the battle scene and the pause menu. Both preload this script, so an
# exertion's panel, MT price and descriptions always come from its resource file.

# The category of each 2nd-level array made by sort_exertions, in order.
const ALLY_CATEGORIES := ["Standard", "Mechanic", "Imagery"]
const ENEMY_CATEGORIES := ["Enemy"]

# Turns an exertions_list into a three-dimensional array: one array per category, each holding a
# [name, MT price] pair for every exertion of that category. For an ally:
# [[["FORBEAR", -15], ...], [["JEST", 5], ...], [["DEVOLVE", 60], ...]]
static func sort_exertions(exertions_list: Dictionary, categories: Array = ALLY_CATEGORIES) -> Array:
	var sorted: Array = []
	for _category in categories:
		sorted.append([])
	for exertion_name in exertions_list:
		var exertion: Resource = exertions_list[exertion_name]
		var index: int = categories.find(exertion.category)
		if index == -1:
			push_error("%s has category \"%s\"; expected one of %s" % [exertion_name, exertion.category, categories])
			continue
		sorted[index].append([exertion_name, mt_price(exertion)])
	return sorted

# The MT an exertion costs. A negative price gives MT back.
static func mt_price(exertion: Resource) -> int:
	return int(exertion.user_metric_changes.get("MT", 0))

# Shows an exertion's descriptions in a description panel: the first is the flavour text, the second is
# what it does. Without an exertion, both labels are cleared.
static func show_descriptions(panel: Node, exertion: Resource) -> void:
	var descriptions: Array = exertion.descriptions if exertion != null else []
	panel.get_node("FlavourText").text = descriptions[0] if descriptions.size() > 0 else ""
	panel.get_node("Description").text = descriptions[1] if descriptions.size() > 1 else ""
