extends Marker3D
## A place where she can do something with □: a bell to ring, a stone to pick up, a bench to
## sit on. The one line it shows is `line`; `used` is sent when she presses.

signal used

var line := ""
## How near she must be, in metres.
var near := 1.5
## Whether it can be used just now: func() -> bool.
var may := Callable()
## It is preferred to other things that are as near (or not, when above 1): an animal that sits
## there too must not take the button from the game.
var weight := 0.7


func _ready() -> void:
	add_to_group("interactable")


func reach_distance(from: Vector3) -> float:
	if may.is_valid() and not may.call():
		return INF
	var far := from.distance_to(global_position)
	return far * weight if far < near else INF


func prompt() -> String:
	return line


func interact(_who: Node) -> void:
	used.emit()
