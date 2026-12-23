extends "res://scripts/home/goods/thing.gd"
## A place in which a cat of its own moves in as soon as it is bought: a climbing tree like a palm, a
## basket, a nest at a window. She can stroke the cat there.

const Pat := preload("res://scripts/home/goods/pat.gd")

## Set by those that are made of this (palm.gd, basket.gd, nest.gd): where the cat is, how it is (busy_cat.gd), and how high the hand goes over that place.
var place := Transform3D.IDENTITY
var how := {}
var hand := 0.26
var word := "Silitä"
var cat: Node3D
var hearts: Node3D


func move_in(stand: Vector3, reach := 0.95) -> void:
	cat = room.cat(in_room(place), how)
	hearts = Rising.of("heart")
	add_child(hearts)
	spot(stand, "[E]  " + word, func(who: Node) -> void:
		Pat.start(who, func() -> Vector3: return there(place.origin + Vector3(0.0, hand, 0.0)), hand + place.origin.y < 0.62, hearts), Vector2(0.18, 0.15), reach)
