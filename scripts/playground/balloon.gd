extends Node3D
## A cat balloon on a rope from the tip of the rocket, with a mouse in its basket. On a round planet the rocket itself
## goes down behind the roofs of the village; this is what tells from far away where the playground is.
## It leans with the wind and looks round, and nods when there is steam from the engine or the bell rings. And who
## flies up to it and gives it a push gets an answer.

const Clay := preload("res://scripts/clay.gd")

const Puffs := preload("res://scripts/puffs.gd")

const STIFF := 5.5
const BIG := 1.3
## Its middle, and how near is touching it.
const MIDDLE := Vector3(0.0, 3.95, 0.0) * BIG
const TOUCH := 2.1

var world
var nods := 0

var _time := randf() * 20.0
var _lean := Vector2.ZERO
var _going := Vector2.ZERO
var _said := 0.0


func _ready() -> void:
	Clay.still(self, "playground_balloon", {}, Vector3.ZERO, Vector3.ZERO, Vector3.ONE * BIG)


## Something has shaken it.
func nod(how := 1.0) -> void:
	nods += 1
	_going += Vector2(0.34, 0.16 * (1.0 if randf() < 0.5 else -1.0)) * how


func _process(delta: float) -> void:
	_time += delta
	_said -= delta
	var her: Vector3 = world.player.global_position
	if _said <= 0.0 and to_local(her).distance_to(MIDDLE) < TOUCH:
		_said = 2.5
		nod(1.8)
		Sfx.play("meow2", -6.0, randf_range(0.62, 0.70))
		Puffs.stars(world.player, her + her.normalized() * 0.9, her.normalized())
	# The wind has a gust now and then; the rope pulls it upright again, and it swings past and comes to rest.
	var gust := 0.5 + 0.5 * sin(_time * 0.23) * sin(_time * 0.61 + 1.0)
	var wind := Vector2(0.05 + 0.11 * gust * sin(_time * 0.47), 0.10 * gust * sin(_time * 0.71 + 0.8))
	_going += ((wind - _lean) * STIFF - _going * 1.1) * minf(delta, 0.05)
	_lean += _going * minf(delta, 0.05)
	basis = Basis(Vector3.RIGHT, _lean.x) * Basis(Vector3.BACK, _lean.y) * Basis(Vector3.UP, 0.42 * sin(_time * 0.19) + 0.12 * sin(_time * 0.53))
