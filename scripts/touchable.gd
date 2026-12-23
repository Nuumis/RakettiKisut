extends Node3D
## Something small to touch: "[E]  Soita" beside a bell, "[E]  Maista" beside a giant ice cream. What happens then is
## told by `done`, a function without arguments. It is not a thing to buy and nothing goes to the bag.
##
##     var bell := Touchable.new()
##     bell.word = "Soita"
##     bell.done = func() -> void: Sfx.play("bell")
##     bell.position = Vector3(0.0, 0.9, -1.0)
##     add_child(bell)

const REACH := 2.4  # how far the player reaches (player.gd)

var word := ""
## How near she must be, in metres from her feet.
var near := 1.2
var done: Callable
## Seconds before it can be touched again, and the thing that is squashed a little when touched (may be missing).
var rest := 0.35
var moving: Node3D

var _still := 0.0
var _time := -1.0


func _ready() -> void:
	add_to_group("interactable")


func reach_distance(from: Vector3) -> float:
	return from.distance_to(global_position) * REACH / near


func prompt() -> String:
	return "[E]  " + word


func interact(_who: Node) -> void:
	if _still > 0.0:
		return
	_still = rest
	_time = 0.0
	if done.is_valid():
		done.call()


func _process(delta: float) -> void:
	_still = maxf(0.0, _still - delta)
	if _time < 0.0 or moving == null:
		return
	_time += delta
	var wave := sin(_time * 24.0) * exp(-_time * 7.0) * 0.16
	moving.scale = Vector3(1.0 + wave * 0.6, 1.0 - wave, 1.0 + wave * 0.6)
	if _time > 0.8:
		_time = -1.0
		moving.scale = Vector3.ONE
