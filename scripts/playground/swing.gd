extends Node3D
## The big swing: two seats and a nest one can lie in, on one beam. Each of them is a pendulum of
## its own (swinger.gd). A kitten sits on the outer seat and swings a little all the time.
## The frame stands still and is melted into the yard (playground.gd).

const Swinger := preload("res://scripts/playground/swinger.gd")
const BusyCat := preload("res://scripts/busy_cat.gd")
const Timber := preload("res://scripts/playground/timber.gd")

const SEAT := -0.52
const KITTENS := -1.62
const NEST := 1.12

## Set before it is added to the world.
var world
var seat: Swinger
var nest: Swinger
var kitten: Node3D

var _swing: Node3D            # the kitten's
var _time := 0.0


func _ready() -> void:
	seat = _hang(SEAT, false)
	nest = _hang(NEST, true)
	_swing = Node3D.new()
	_swing.position = Vector3(KITTENS, Swinger.BEAM, 0.0)
	add_child(_swing)
	Timber.still(_swing, "playground_swing_seat")
	var on := Node3D.new()
	on.position = Vector3(0.0, -Swinger.DROP + 0.018, 0.02)
	_swing.add_child(on)
	kitten = BusyCat.place(world, Vector3.ZERO, Vector3.ZERO, {"coat": {"build": "kitten", "fur": Color("f0c98f"), "belly": Color("fff4dc"), "socks": Color("fff4dc"), "stripes": Color("d79a56")},
			"seat": on, "moves": true, "work": "", "also": ["sit"], "greets": true, "pet": false})


func _hang(x: float, is_nest: bool) -> Swinger:
	var one := Swinger.new()
	one.world = world
	one.set_up(x, is_nest)
	add_child(one)
	return one


func _process(delta: float) -> void:
	if world.player.global_position.distance_squared_to(global_position) > 1600.0:
		return
	_time += delta
	# (Now and then it nearly stops, and begins again.)
	_swing.rotation.x = sin(_time * 2.38) * 0.30 * (0.62 + 0.38 * sin(_time * 0.21))
