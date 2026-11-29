extends Node3D
## A coat rack (naulakko) she can use: it opens the window for changing clothes.
## Add this as a child of the rack model.

func _ready() -> void:
	add_to_group("interactable")


## A little further than the true distance, so that a shop counter next to the
## rack wins when she stands between the two.
func reach_distance(from: Vector3) -> float:
	return from.distance_to(global_position) + 0.5


func prompt() -> String:
	return "[E]  Naulakko"


func interact(_player: Node) -> void:
	Game.shop_requested.emit("wardrobe")
