extends Node3D
## A place where the button does one thing: small interactables without a script of their own each.
##
##   var spot := Spot.new()
##   spot.words = func() -> String: return "Syötä sorsia"      "" : nothing to do here now
##   spot.does = func() -> void: ...
##   spot.reach = 1.0                                          less than 1: she must come nearer

var words := Callable()
var does := Callable()
var reach := 1.0


func _ready() -> void:
	add_to_group("interactable")


func reach_distance(from: Vector3) -> float:
	return INF if words.call() == "" else from.distance_to(global_position) / reach


func prompt() -> String:
	return "[E]  " + words.call()


func interact(_who: Node) -> void:
	does.call()
