extends "res://scripts/touchable.gd"
## The top of a pile of flat stones (wild.gd): everybody who passes lays one more on it. When there are too many of them they
## tumble down, and one begins again. Zero is the top of the pile.

const Nature := preload("res://scripts/nature.gd")

const MOST := 5         # so many stay on it
const THICK := 0.062    # one of them, in metres

## The player.
var her: Node3D
## How high the pile is: the stones that tumble down fall so far.
var high := 1.3

var _stones: Array[Node3D] = []


func _init() -> void:
	word = "Lisää kivi"
	rest = 0.8
	done = _lay


func reach_distance(from: Vector3) -> float:
	var off := to_local(from)
	return Vector2(off.x, off.z).length() * REACH / near if absf(off.y + high) < 1.2 else INF


func _lay() -> void:
	if _stones.size() > MOST:
		# (What tumbled down last time is gone when one begins again.)
		for stone in _stones:
			stone.queue_free()
		_stones.clear()
	var k := _stones.size()
	var stone := Nature.shape("step_stone" if k % 2 == 0 else "step_stone_long")
	stone.scale = Vector3(0.40, 0.42, 0.40) * (1.0 - 0.07 * k)
	add_child(stone)
	_stones.append(stone)
	var from := to_local(her.global_position + her.global_basis.y * 0.9 - her.global_basis.z * 0.3) if her != null else Vector3(0.0, 0.4, 1.0)
	var to := Vector3(sin(k * 2.4) * 0.018, 0.01 + THICK * k, cos(k * 2.4) * 0.018)
	stone.rotation.y = k * 1.9
	var way := func(t: float) -> void: stone.position = from.lerp(to, t) + Vector3.UP * 0.35 * sin(PI * t)
	way.call(0.0)
	var hop := stone.create_tween()  # (it ends with the stone)
	hop.tween_method(way, 0.0, 1.0, 0.38)
	hop.tween_callback(func() -> void:
		Sfx.paws("cat_knock", -5.0, 0.62 + 0.05 * k)
		if k == MOST:
			_tumble())


## One too many: they slide off, each its own way, and lie in the grass.
func _tumble() -> void:
	for i in _stones.size():
		var stone := _stones[i]
		var from := stone.position
		var way := Vector2.from_angle(i * 2.4 + 0.6) * (0.75 + 0.09 * i)
		var fall := stone.create_tween()
		fall.tween_interval(0.16 + 0.05 * (_stones.size() - i))
		fall.tween_method(func(t: float) -> void:
			stone.position = Vector3(from.x + way.x * t, lerpf(from.y, 0.03 - high, t * t) + 0.18 * sin(PI * minf(t * 1.4, 1.0)), from.z + way.y * t)
			stone.rotation = Vector3(t * 5.0 * float(i % 3 - 1), stone.rotation.y, t * TAU * 0.5 * float(i % 2)), 0.0, 1.0, 0.55 + 0.04 * i)
		fall.tween_callback(func() -> void:
			stone.rotation = Vector3(0.0, stone.rotation.y, 0.0)
			Sfx.paws("cat_knock", -8.0, 0.5 + 0.06 * i))
