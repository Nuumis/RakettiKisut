extends Node3D
## A magic copy made by the magic banana: a copy of the girl, or of a cat. It
## pops out with a sparkle, runs about near where it appeared for a while,
## and then pops away again. Copies are not solid and cannot be used for
## anything; they are just for fun. Made out at sea, they swim.
##
## Make one with Clone.new(), set `planet`, `model` (a girl from girl.gd or a
## cat from walking_cat.gd, not yet added anywhere), `home` and `life`, and
## add it to the world.

const Planet := preload("res://scripts/planet.gd")

## How far from where it appeared a copy runs about, in metres.
const ROAM := 6.0
## Running speed in metres per second, and how quickly it turns.
const GIRL_SPEED := 3.2
const CAT_SPEED := 1.8
const TURN_SPEED := 6.0
## Where the water is deeper than this a copy floats, its feet this far under. As in player.gd.
const FLOAT_DEPTH := 0.5

var planet: Planet
var model: Node3D
## Where it appeared, as a direction from the planet's centre.
var home := Vector3.UP
## Seconds until it pops away.
var life := 30.0

var _is_cat := false
var _at_sea := false
var _place := Vector3.UP
var _goal := Vector3.UP
var _facing := Vector3.FORWARD
var _speed := 0.0
var _wait := 0.0
var _leaving := false


func _ready() -> void:
	_is_cat = "pace" in model
	_at_sea = planet.is_water(home)
	add_child(model)
	_place = _near_home()
	_goal = _place
	_facing = (Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1))).cross(_place).normalized()
	_wait = randf_range(0.0, 0.6)
	_show()
	# Pop in: grow from nothing with a little bounce.
	scale = Vector3.ONE * 0.05
	var pop := create_tween()
	pop.tween_property(self, "scale", Vector3.ONE * 1.15, 0.18)
	pop.tween_property(self, "scale", Vector3.ONE, 0.12)


func _process(delta: float) -> void:
	if _leaving:
		return
	life -= delta
	if life <= 0.0:
		_pop_away()
		return

	var top := CAT_SPEED if _is_cat else GIRL_SPEED
	if _wait > 0.0:
		_wait -= delta
		_speed = move_toward(_speed, 0.0, delta * 8.0)
	else:
		var to_goal := _goal - _place * _goal.dot(_place)
		if planet.arc(_place, _goal) < 0.3 or to_goal.length() < 0.0001:
			_wait = randf_range(0.3, 2.0)
			_goal = _near_home()
		else:
			var want := to_goal.normalized()
			_facing = _facing.slerp(want, minf(1.0, TURN_SPEED * delta)).normalized()
			_speed = move_toward(_speed, top, delta * 6.0)
	if _speed > 0.01:
		var next := (_place + _facing * (_speed * delta / planet.ground_radius)).normalized()
		if (planet.is_water(next) and not _at_sea) or planet.arc(home, next) > ROAM:
			_goal = _near_home()
			_speed = 0.0
		else:
			_place = next
	_facing = (_facing - _place * _facing.dot(_place)).normalized()
	_show()
	if _is_cat:
		model.set("pace", _speed)
	else:
		model.set("speed", _speed)
		model.set("on_floor", true)


func _show() -> void:
	var floats := planet.water_depth(_place) > FLOAT_DEPTH
	var height := planet.water_level - FLOAT_DEPTH + planet.swell(_place) if floats else planet.height(_place)
	var up := planet.up_at(_place * height)
	transform = Transform3D(Basis.looking_at((_facing - up * _facing.dot(up)).normalized(), up).scaled(scale), _place * height)
	if not _is_cat:
		model.call("swim", floats)


## A random dry place near home (any place, if home is out at sea).
func _near_home() -> Vector3:
	for i in 12:
		var aside := Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)).cross(home).normalized()
		var spot := (home + aside * (randf_range(0.5, ROAM) / planet.ground_radius)).normalized()
		if _at_sea or not planet.is_water(spot):
			return spot
	return home


func _pop_away() -> void:
	_leaving = true
	var pop := create_tween()
	pop.tween_property(self, "scale", Vector3.ONE * 1.2, 0.1)
	pop.tween_property(self, "scale", Vector3.ONE * 0.02, 0.18)
	pop.tween_callback(queue_free)
