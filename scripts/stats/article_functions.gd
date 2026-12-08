extends RefCounted

# Article functions, like exertion_functions.gd: the battle scene preloads this script, so which panel
# an article is listed in always comes from its resource file.

# The category of each 2nd-level array made by sort_articles, in order: Edible articles, then Tools.
const CATEGORIES := ["Edible", "Tool"]

# Turns an articles_list into a two-dimensional array: one array per category, each holding the name of
# every article of that category, in the order they are in articles_list. For example:
# [["Drake", "Instant Noodles", ...], ["Deaf Whistle", "Decelsifier", ...]]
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
		sorted[index].append(article_name)
	return sorted
