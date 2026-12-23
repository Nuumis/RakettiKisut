extends Node3D
## Something bought for her home that moves, sounds or can be used. The room makes one when she has
## bought it (offer() in room.gd): it sets `room` and calls set_up(). Its own frame is the place the
## room gave it: for what stands or hangs on a wall x is to the right along the wall, y up and +Z
## toward the room; what stands on the floor has its front toward -Z.
##
## What it looks like is in static functions paint...(p), so that the shop's picture shows the same
## thing (furniture.gd). It rests while its room is out of sight.

const Pal := preload("res://scripts/pal.gd")
const Paint := preload("res://scripts/home/paint.gd")
const Join := preload("res://scripts/home/joinery.gd")
const Plush := preload("res://scripts/home/plush.gd")
const Props := preload("res://scripts/props.gd")
const Bath := preload("res://scripts/home/bath.gd")
const Tones := preload("res://scripts/home/goods/tones.gd")
const Rising := preload("res://scripts/home/goods/rising.gd")

const CREAM := [Color("f5ecd3"), Color("cfbc98")]
const GOLD := [Color("f0c95e"), Color("bb8f36")]
const ROSE := [Color("e9938a"), Color("bd6c6b")]
const TEAL := [Color("4fa39b"), Color("357873")]
const OAK := [Color("bd8656"), Color("8a5b3c")]
const NUT := [Color("8d5d40"), Color("633d2d")]

var room: Node3D
var her: Node3D:
	get:
		return room.home.space.player


func set_up() -> void:
	pass


## Shapes of its own that can move by themselves, under `parent` or this.
func part(make: Callable, at := Transform3D.IDENTITY, parent: Node3D = null, shadow := true) -> MeshInstance3D:
	return room.part(make, at, parent if parent != null else self, shadow)


## Something for her hand (girl.hold_thing()), painted by `make`: she takes it with her, so it is not a part of the room.
func in_hand(make: Callable, at: Transform3D) -> Node3D:
	var p := Paint.new()
	make.call(p)
	var it := Node3D.new()
	var own := p.shown(false)
	own.transform = at
	it.add_child(own)
	return it


## An empty node to turn or move what is put into it.
func joint(at := Vector3.ZERO, parent: Node3D = null) -> Node3D:
	var it := Node3D.new()
	it.position = at
	(parent if parent != null else self).add_child(it)
	return it


## Where a place of its own is in the frame of the room.
func in_room(at := Transform3D.IDENTITY) -> Transform3D:
	return (get_parent() as Node3D).transform * transform * at


## She cannot walk through this box; the floor is darker under it. `at` is the middle of its underside.
func stands(size: Vector3, at := Vector3.ZERO) -> void:
	room.solid(size, in_room(Transform3D(Basis(), at)))
	shades(Vector2(size.x, size.z), at)


func shades(size: Vector2, at := Vector3.ZERO) -> void:
	room.ground_under(size, in_room(Transform3D(Basis(), at)))


## □ does something here (see spot.gd). `at` is where she stands or what she reaches for.
func spot(at: Vector3, text: Variant, does: Callable, half := Vector2(0.25, 0.2), reach := 0.95) -> Node3D:
	return room.spot(in_room(Transform3D(Basis(), at)), text, does, half, reach)


## A place in its own frame, in the world.
func there(at: Vector3) -> Vector3:
	return global_transform * at


## How far she is from `at`, in metres along the floor.
func away(at := Vector3.ZERO) -> float:
	var off := global_transform.affine_inverse() * her.global_position - at
	return Vector2(off.x, off.z).length()
