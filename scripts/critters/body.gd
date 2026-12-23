extends Node3D
## What the bodies of the animals build on. Each species has a script of its own in
## this folder, named after it (fox.gd), or after its kin (see KIN in critter.gd),
## which builds on this one or on something that builds on this (four_legs.gd and so
## on). critter.gd makes it, sets `critter` and adds it.
##
## The body faces -Z and its feet are on this node's position. It asks `critter` what
## the animal is doing: species, variant, pace, turning, mood, watching, watch_point,
## flying and swimming.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Clay := preload("res://scripts/clay.gd")

## The Critter that wears this body.
var critter


func _ready() -> void:
	build()


## Makes the model.
func build() -> void:
	pass


## Moves it. Called every frame while the animal is awake.
func live(_delta: float) -> void:
	pass


## She pets it, or something surprises it: a happy little hop, or whatever this animal does.
func joy() -> void:
	pass


## How high its back or head is, for the little heart that floats up when she pets it.
func top() -> float:
	return 0.75
