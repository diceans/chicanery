extends RefCounted

# Article functions, like exertion_functions.gd: the battle scene and the pause menu preload this script, so
# which panel an article is listed in always comes from its resource file.

# The category of each 2nd-level array made by sort_articles, in order: Edible articles, then Tools.
const CATEGORIES := ["Edible", "Tool"]

# The party's inventory: every article any of the given allies has (their articles_list), listed once, in
# alphabetical order, as name -> resource file. The inventory is shared and always the same for every party
# member, so it doesn't matter which ally is using it. (favoured_by doesn't decide who has an article; it is
# kept for later, for extra gains when an ally who favours an article uses it.)
static func party_inventory(allies: Array) -> Dictionary:
	var merged := {}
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
