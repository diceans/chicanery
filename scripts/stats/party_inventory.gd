extends Resource
class_name PartyInventory

# Master article inventory shared by every party member (name -> article .tres).
# Editable in one place in the Godot Inspector instead of each ally's articles_list.
@export var articles: Dictionary = {}
