extends "res://scripts/farm/work.gd"
## Rolling down the hill: she lies down on her side in the grass at the top and rolls, over and over, laughing, faster and
## faster; at the bottom she sits up and the world goes on turning for a while.
## `way`: where it begins and where it ends (directions). This node stands at the top and looks down (-Z).

const GRASS := [Color("9fc768"), Color("6a9a4f")]
const THICK := 0.17
const LONG := 0.42

var way: Array = []
var _rolled := 0.0
var _far := 0.0
var _next := 0.0
var _end := -1.0


func _ready() -> void:
	add_to_group("interactable")


func reach_distance(from: Vector3) -> float:
	if busy:
		return -1.0
	var away := to_local(from).length()
	return away if away < 1.8 else INF


func prompt() -> String:
	return "" if busy else "[E]  Kierry alas"


func interact(_who: Node) -> void:
	if busy:
		return
	begin()
	_rolled = 0.0
	_far = 0.0
	_end = -1.0
	show_round(func() -> Array: return [seat.position if _end >= 0.0 else _ground(_far), 38.0, 3.3, 1.35, Vector3(0.0, 0.30, 0.0)], 1.2)


func _length() -> float:
	return world.planet.arc(way[0], way[1])


## The ground so many metres down the way, in this node's metres.
func _ground(far: float) -> Vector3:
	return to_local(world.planet.ground_point((way[0] as Vector3).slerp(way[1], far / _length()).normalized()))


func _act(delta: float) -> void:
	const LIES := 0.75
	if time < LIES:
		# Down into the grass, on her side.
		var k := smoothstep(0.0, 1.0, time / LIES)
		var lying := _lying(0.0)
		seat.transform = _from.interpolate_with(lying, k)
		seat.position.y += 0.10 * sin(k * PI)
		body.want([0.15, 0.15, 0.2, 0.2, 2.9, 2.9, 0.12, 0.12, 0.35, 0.35, 0.04, 0.0])
		return
	if _end < 0.0:
		var t := time - LIES
		var speed := minf(0.7 + t * 1.9, 4.6) * (1.0 - 0.75 * smoothstep(_length() - 1.6, _length(), _far))
		_far = minf(_length(), _far + speed * delta)
		_rolled += speed * delta / THICK * 0.62
		seat.transform = _lying(_rolled)
		seat.position.y += 0.05 * absf(sin(_far * 2.1)) * clampf(speed / 4.0, 0.0, 1.0)
		body.want([0.10, 0.10, 0.15, 0.15, 2.95, 2.95, 0.10, 0.10, 0.25, 0.25, 0.03, 0.0])
		body.laugh = true
		_next -= delta
		if _next <= 0.0:
			_next = 0.10
			puff(_ground(_far) + Vector3(0.0, 0.05, 0.0), GRASS, 2, 0.4, 0.5)
			if randf() < 0.35:
				Sfx.play("cloth", -13.0, randf_range(1.1, 1.4))
		if t < 0.05 or (t > 1.3 and t - delta <= 1.3):
			Sfx.play("wee", -8.0, randf_range(1.0, 1.15))
		if _far >= _length() - 0.05:
			_end = 0.0
			_from = seat.transform
		return
	# She sits up, and it all goes round.
	_end += delta
	var ground := _ground(_length())
	var up := to_local(world.planet.ground_point(way[1]) + (way[1] as Vector3)) - ground
	var ahead := (Vector3.FORWARD + Vector3(0.6, 0.0, 0.0)).slide(up.normalized()).normalized()
	var sits := Transform3D(Basis.looking_at(ahead, up.normalized()), ground + up.normalized() * 0.0)
	var k := smoothstep(0.0, 0.45, _end)
	seat.transform = _from.interpolate_with(sits, k)
	var fades := 1.0 - smoothstep(1.4, 2.3, _end)
	if _end < 2.2:
		body.want([1.45, 1.45, 0.25, 0.25, -0.35, -0.35, 0.35, 0.35, 0.1, 0.1, 0.30, 0.10 + 0.08 * sin(_end * 5.0) * fades])
		body.up_goal = Puppet.SEAT
	else:
		body.want([0.0, 0.0, 0.03, 0.03, 0.1, 0.1, 0.2, 0.2, 0.2, 0.2, 0.05, 0.0])
		body.up_goal = 0.0
	body.head_goal = Vector3(sin(_end * 5.0) * 0.22, 0.0, cos(_end * 5.0) * 0.28) * fades
	body.eyes_goal = 1.0 if _end > 0.35 and _end < 1.0 else 0.0
	body.laugh = _end > 0.9
	_next -= delta
	if _next <= 0.0 and _end > 0.3 and _end < 1.8:
		_next = 0.16
		var a := _end * 5.0
		var over := seat.transform * Vector3(cos(a) * 0.24, 0.78, sin(a) * 0.24)
		var on := seat.transform * Vector3(cos(a + 1.2) * 0.24, 0.80, sin(a + 1.2) * 0.24)
		Puffs._fly(world, to_global(over), to_global(on), 0.035, Mat.pair([Color("ffe58a"), Color("e9b94f")]), 0.4)
	if _end > 2.7:
		let_go(Vector3.ZERO)


## On her side across the way, turned over by `angle`.
func _lying(angle: float) -> Transform3D:
	var here := _ground(_far)
	var on := _ground(minf(_far + 0.2, _length() + 0.2)) - here
	var up := global_basis.inverse() * (to_global(here).normalized())
	var ahead := on.normalized()
	var across := ahead.cross(up).normalized()
	var face := ahead.rotated(across, -angle)
	var middle := here + up * THICK
	return Transform3D(Basis(across.cross(-face), across, -face).orthonormalized(), middle - across * LONG)


func _stopped() -> void:
	body.up_goal = 0.0
	body.eyes_goal = 0.0
	body.laugh = false
	body.head_goal = Vector3.ZERO
