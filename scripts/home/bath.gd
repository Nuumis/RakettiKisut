extends "res://scripts/props/rest.gd"
## A place where one sits and the button does something, over and over; one gets up by walking away.

## What the button says before she sits and while she does.
var asks := "Istu"
var plays := "Leiki"
var does := Callable()


func prompt() -> String:
	return "[E]  " + (plays if _who != null else asks)


func interact(who: Node3D) -> void:
	if _who == null:
		_sit(who)
	elif not _off and does.is_valid():
		does.call()
