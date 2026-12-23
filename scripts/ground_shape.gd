extends Resource
## How high the ground of one planet is, worked out beforehand and kept in models/ground/. The game used to do the same
## sums for a hundred thousand places every time it started, and that took half of the start (planet.gd, _heights()).
##
## After changing the shape of a planet (its hills, pools, rivers, flat spots ...) everything still works: the game then
## does the sums itself, only slower. To keep the new shape:
##   godot --headless --path . -- --nosave --grounds

## Every number the shape depends on, and the height in some places: is this still the same planet?
@export var numbers := PackedFloat32Array()
## How far the ground is from the middle of the planet at each corner of its grid.
@export var heights := PackedFloat32Array()


func fits(others: PackedFloat32Array) -> bool:
	if others.size() != numbers.size():
		return false
	for i in others.size():
		if absf(others[i] - numbers[i]) > 0.0005:
			return false
	return true
