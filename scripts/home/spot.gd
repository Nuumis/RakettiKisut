extends Node3D
## A place at home where □ does something: a rail of clothes, a chair, a bathtub. The node stands in
## the middle of the place where she stands or what she reaches for.
##
##     room.spot(at, "[E]  Peili", func(who): …, Vector2(0.6, 0.2), 1.0)

## What the button does, "[E]  Peili", or a function that gives it. "" is: nothing just now.
var text: Variant = ""
## Called with her when she presses it.
var does := Callable()
## The place is this big: so far to its left and right, and ahead and behind.
var half := Vector2(0.2, 0.2)
## She can use it from so many metres outside that.
var reach := 1.1
## Set by room.gd.
var room: Node3D


func _init() -> void:
	add_to_group("interactable")


func reach_distance(from: Vector3) -> float:
	if room == null or not room.seen or prompt() == "":
		return INF
	var at := global_transform.affine_inverse() * from
	var off := Vector3(maxf(absf(at.x) - half.x, 0.0), at.y * 1.4, maxf(absf(at.z) - half.y, 0.0)).length()
	# (2.4 is as far as she reaches, see player.gd. In the middle of the place it is nearest.)
	return off / reach * 2.4 + Vector2(at.x / half.x, at.z / half.y).length() * 0.02


func prompt() -> String:
	return text.call() if text is Callable else text


func interact(who: Node) -> void:
	does.call(who)
