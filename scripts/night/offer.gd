extends Node3D
## One thing she can do at a place: a word for the button, how near she must be, and what happens.
##
##     var it := Offer.new("[E]  Ota keksi", 0.9, func(who: Node) -> void: ...)
##     it.position = ...
##     stall.add_child(it)
##
## `free` may be a function that says whether there is anything to do there now.

var text := ""
var reach := 0.8
var act := Callable()
var free := Callable()


func _init(words := "", near := 0.8, what := Callable(), may := Callable()) -> void:
	text = words
	reach = near
	act = what
	free = may


func _ready() -> void:
	add_to_group("interactable")


## (The player reaches 1.6 m or so: `reach` metres round the place count as nothing.)
func reach_distance(from: Vector3) -> float:
	if free.is_valid() and not free.call():
		return INF
	return maxf(0.0, from.distance_to(global_position) - reach + 0.8)


func prompt() -> String:
	return text


func interact(who: Node) -> void:
	act.call(who)
