extends Resource
class_name PartyInventory

# Master article inventory shared by every party member (article .tres Resource -> starting int quantity).
# Editable in one place in the Godot Inspector instead of each ally's articles_list or each article's quantity.
@export var articles: Dictionary = {}
