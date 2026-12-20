extends "res://scripts/jetpack.gd"
## Butterfly wings (perhossiivet), from the heart of the giant maze. Like the
## jetpack they come and go with △, and they sit in the same place on her back,
## so she has one or the other. ✕ in the air flaps them, a few times before she
## has to land, and ✕ held down makes her glide.

## How fast she sinks while she glides, and how fast she goes forward.
const SINK := 1.35
const GLIDE_SPEED := 9.6
## How much one flap lifts her, and how many there are before she must land.
const FLAP := 6.6
const FLAPS := 5

var gliding := false

var _beat := 0.0  # a flap is under way: 1 at its beginning


func _init() -> void:
	item = "butterfly_wings"
	only_outside = "Perhossiivet lentävät vain ulkona!"


func _ready() -> void:
	add_to_group("butterfly_wings")


## Asked in the same way as the jetpack.
func lift(_delta: float, rising: float, airborne: bool, held: bool) -> float:
	gliding = false
	if not worn():
		height = 0.0
		player.girl.gliding = false
		return rising
	height = above_ground()
	if airborne and held and rising < 0.0:
		gliding = true
		rising = maxf(rising, -SINK)
	player.girl.gliding = gliding
	return rising


func works_here() -> bool:
	return true


## How many flaps she has before she must land. Where she must not fly yet it is only one.
func flaps() -> int:
	var world: Node = player.get_parent().get("here")
	return FLAPS if world == null or world.may_fly() else 1


func flap() -> void:
	_beat = 1.0
	Sfx.play("whoosh", -8.0, randf_range(1.5, 1.7))


func _process(delta: float) -> void:
	_time += delta
	if _flying != null:
		_fly_in(delta)
	if not worn():
		return
	_beat = move_toward(_beat, 0.0, delta * 2.6)
	var open := 0.5 + 0.12 * sin(_time * 2.2)  # breathing quietly
	if gliding:
		open = 0.1 + 0.1 * sin(_time * 5.0)
	elif not player.is_on_floor() and not player.riding:
		open = 0.35
	if _beat > 0.0:
		open = 0.25 + 0.95 * sin(_beat * TAU) * _beat
	pose(player.girl, open)


## Folds the wings back by `open` radians (0 is spread out flat).
static func pose(girl: Node3D, open: float) -> void:
	for wing in girl.parts.get("wings", []):
		if is_instance_valid(wing):
			wing.rotation.y = -float(wing.get_meta("side")) * open
