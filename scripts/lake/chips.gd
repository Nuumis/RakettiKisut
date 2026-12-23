extends Node3D
## A paper boat of chips on the beach table. When nobody minds it, a gull takes one and flies off with it in its beak. gulls.gd does the flying.

const Props := preload("res://scripts/props.gd")
const Clay := preload("res://scripts/clay.gd")

var world


func build() -> void:
	add_child(Props.make("lake_chips", {}, {"solid": false}))


## Where the thief stands: on the edge of the table beside them.
func perch() -> Vector3:
	return to_global(Vector3(0.215, 0.0, 0.02))
