extends Node3D
## A blue tit that lives in the bird house on the crooked birch (wild.gd). When she comes near it puts its head out of the
## hole, looks about, sings a little and goes in again. If she comes right under it, it is shy and hides.
## Zero is the middle of the hole, which looks along -Z.

const Nature := preload("res://scripts/nature.gd")

const HEARS := 7.5  # so near she must be
const SHY := 1.9
const INSIDE := Vector3(0.0, -0.125, 0.11)
const OUTSIDE := Vector3(0.0, -0.118, -0.005)

## Set by whoever puts it up.
var her: Node3D

var _bird: Node3D
var _out := 0.0     # 0: in its house, 1: its head is out
var _wants := 0.0
var _wait := 1.2    # until it changes its mind
var _songs := 0
var _time := 0.0


func _ready() -> void:
	_bird = Nature.shape("tit")
	add_child(_bird)
	_bird.visible = false


func _process(delta: float) -> void:
	if her == null or not her.is_inside_tree():
		return
	var off := her.global_position - global_position
	var far := (off - her.global_basis.y * off.dot(her.global_basis.y)).length()  # (along the ground)
	if far > HEARS + 12.0 and _out <= 0.0:
		return
	_wait -= delta
	_time += delta
	if far < SHY or far > HEARS:
		_wants = 0.0
		_wait = maxf(_wait, 1.4)
	elif _wait <= 0.0:
		_wants = 1.0 - _wants
		_wait = randf_range(3.2, 5.5) if _wants > 0.0 else randf_range(2.5, 6.0)
		_songs = randi_range(1, 2)
	_out = move_toward(_out, _wants, delta * (3.4 if _wants > 0.0 else 7.0))
	_bird.visible = _out > 0.01
	if not _bird.visible:
		return
	if _out >= 1.0 and _songs > 0 and _wait < 2.4 + _songs:
		_songs -= 1
		Sfx.play("chirp", -11.0, randf_range(1.15, 1.35))
	var much := smoothstep(0.0, 1.0, _out)
	_bird.position = INSIDE.lerp(OUTSIDE, much)
	# It turns its head in small jerks, as birds do.
	_bird.rotation = Vector3(0.0, sin(floorf(_time * 1.7) * 2.4) * 0.45, sin(floorf(_time * 1.1) * 1.9) * 0.16) * much
