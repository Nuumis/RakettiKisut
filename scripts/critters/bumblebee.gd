extends "res://scripts/critters/bee.gd"
## The bumblebee: too heavy for its wings, and it does not know it.


func _init() -> void:
	super()
	model = "bumblebee"
	heavy = 1.5
	quick = 0.8
