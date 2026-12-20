extends Node3D
## What the little stories on the planets have in common. On each planet
## somebody needs help, and helping them gives her something new:
##   mushroom_quest.gd   the snail, and a jetpack
##   race_quest.gd       the sled race, a snow cannon and the sled factory
##   bubble_quest.gd     the seal, and a surfboard
##   fawn_quest.gd       the lost fawn, and glowing antlers
##   mars_quest.gd       the wheels, the greenhouse, and a rover
##   jungle_quest.gd     the bananas, the monkey race, and a baby monkey
##   maze_quest.gd       hide and seek in the giant maze, and butterfly wings
##   winter_quest.gd     the Christmas lights, and an elf's cap
##   cube_quest.gd       a house for Palikka, and a magic hammer to build with
##   climb_quest.gd      the bells on top of the cat trees, a grappling hook and ninja clothes
## (The first planet has the story of the rocket instead, in quests.gd.)
##
## Where she is in a story is one number, saved in Game.extra under `key`. Each
## planet makes its own quest, sets `world` and adds it to itself; quests.gd
## asks for tasks() to fill the list in the corner of the screen.
##
## On the first planet signs show the way all the time. Here she may look around
## and find things herself: a sign comes to help only when nothing has moved on
## for PATIENCE seconds, and it goes away again when something does.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Decor := preload("res://scripts/decor.gd")
const StoryCat := preload("res://scripts/story_cat.gd")
const PATIENCE := 75.0

## Set by the planet before this is added to it.
var world
## The name its step is saved under. Every quest sets its own.
var key := ""

var _hud_node: Node
var _searched := 0.0  # for how long she has looked for the next thing, in seconds
var _found := ""  # how far she was when that began


func _enter_tree() -> void:
	add_to_group("pointed_at")
	if not Game.changed.is_connected(refresh):
		Game.changed.connect(refresh)
	if not Game.changed.is_connected(_notice):
		Game.changed.connect(_notice)


func _exit_tree() -> void:
	if Game.changed.is_connected(refresh):
		Game.changed.disconnect(refresh)
	if Game.changed.is_connected(_notice):
		Game.changed.disconnect(_notice)


## Something may have moved on: then she gets all the time again.
func _notice() -> void:
	if not can_process():
		return
	var now := "%d %s" % [step(), tasks()]
	if now != _found:
		_found = now
		_searched = 0.0


## Where the next thing is, for the sign that helps (see pointer.gd), or {} for nothing.
func way() -> Dictionary:
	return {}


## Asked by pointer.gd in every picture in which there may be signs.
func pointer_info() -> Dictionary:
	var info := way()
	if info.is_empty():
		return {}
	_searched += get_process_delta_time()
	return info if _searched >= PATIENCE else {}


## Somebody has just told her to follow the arrow: then it comes at once.
func show_way() -> void:
	_searched = PATIENCE


func step() -> int:
	return int(Game.extra.get(key, 0))


## Moves the story on, saves it, and lets everything that shows it know.
func go_to(next: int) -> void:
	Game.extra[key] = next
	Game.save_game()
	Game.changed.emit()


## Puts the "!" and "?" marks where they belong. Called whenever anything changes.
func refresh() -> void:
	pass


## What the list in the corner says while she is on this planet:
## [heading, [[line, done], ...]], or an empty list for nothing.
func tasks() -> Array:
	return []


func hud() -> Node:
	if not is_instance_valid(_hud_node):
		_hud_node = get_tree().root.find_child("Hud", true, false)
	return _hud_node


func say(speaker: String, lines: Array, done := Callable()) -> void:
	var screen := hud()
	if screen != null:
		screen.say(speaker, lines, done)


func player() -> Node3D:
	return world.player


## How far she is from a place in the world, in metres.
func away(from: Vector3) -> float:
	return player().global_position.distance_to(from)


## True while she can walk about and talk: not in the rocket and not at home.
func on_foot() -> bool:
	return not world.space.rocket.in_flight() and not player().indoors


## Someone to talk to, who looks like `model` (see animals.gd). It sits at `dir`,
## facing the place `toward`. Without a model it is a cat with this `coat`.
func add_friend(friend_name: String, model: Node3D, dir: Vector3, toward: Vector3, talk: Callable, name_height := 0.85, voice := "chirp", coat := {}) -> StoryCat:
	var friend := StoryCat.new()
	friend.cat_name = friend_name
	friend.model = model
	friend.coat = coat
	friend.name_height = name_height
	friend.voice = voice
	friend.talk = talk
	friend.player = world.player
	world.stand(friend, dir, toward)
	return friend
