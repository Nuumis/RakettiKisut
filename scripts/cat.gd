extends "res://scripts/walking_cat.gd"
## A cat at its work: a shopkeeper, or the driver of a train. It sits in its
## place, and turns its head to watch whoever comes close. What each of them
## looks like is in cat_cast.gd. It faces -Z.

const Cast := preload("res://scripts/cat_cast.gd")

## How much bigger than a cat in the street it is, so that it shows over the counter.
const BIG := 1.55
## It looks at whoever is nearer than this, in metres.
const NOTICE := 9.0

## Which shop or train it works in: a name from KEEPERS in cat_cast.gd.
var kind := "kiosk"
## Who the cat watches (the player).
var look_target: Node3D


func _init() -> void:
	sitting = true
	scale = Vector3.ONE * BIG


func _ready() -> void:
	Cast.dress(self, Cast.KEEPERS[kind])
	super()


func _process(delta: float) -> void:
	if look_target != null:
		watching = look_target.global_position.distance_to(global_position) < NOTICE
		watch_point = look_target.global_position + global_basis.y.normalized() * 1.1
	super(delta)
