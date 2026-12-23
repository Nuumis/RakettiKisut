extends Node3D
## Wishes in the fountain of the square: she throws a coin in from its south or north side (at the other sides one sits on the
## rim), there is a little tune and sparkles, and now and then something more: a rainbow over the water, a fish that jumps out
## of the bowl, or a rain of coins. She can also jump in and splash.

const Pal := preload("res://scripts/pal.gd")
const Touchable := preload("res://scripts/touchable.gd")
const Marks := preload("res://scripts/water_marks.gd")
const Painted := preload("res://scripts/painted.gd")
const FishModels := preload("res://scripts/fish_models.gd")
const RAINBOW := preload("res://shaders/village_rainbow.gdshader")

## The water in the basin: how high, and from where to where (metres from the middle).
const WATER := 0.245
const FROM := 0.42
const TO := 1.17
## The rainbow stands this long, in seconds.
const STANDS := 11.0
## Soft tunes, in notes of a pentatonic scale, for a wish.
const TUNE := [1.0, 1.122, 1.26, 1.498, 1.682, 2.0]

var world
var village

var _marks: Marks
var _wet := false
var _step := 0.0
var _coin: ArrayMesh
var _bow: MeshInstance3D


func _ready() -> void:
	for side: float in [1.0, -1.0]:
		var spot := Touchable.new()
		spot.word = "Heitä kolikko"
		spot.near = 1.15
		spot.rest = 2.4
		spot.done = _throw.bind(side)
		spot.position = Vector3(0.0, 0.0, 1.78 * side)
		village.fountain.add_child(spot)


func _splashes() -> Marks:
	if _marks == null:
		_marks = Marks.new()
		add_child(_marks)
	return _marks


# ------------------------------------------------------------ a coin

func _throw(side: float) -> void:
	if Game.coins < 1:
		Sfx.play("nope", -8.0)
		return
	Game.coins -= 1
	Game.changed.emit()
	var wishes := int(Game.extra.get("wishes", 0)) + 1
	Game.extra["wishes"] = wishes
	Game.save_game()
	var bowl: Node3D = village.fountain
	var up := bowl.global_basis.y.normalized()
	var from: Vector3 = world.player.global_position + up * 0.75
	var aside := randf_range(-0.35, 0.35)
	var to: Vector3 = bowl.to_global(Vector3(aside, WATER, 0.82 * side))
	var coin := _make_coin()
	coin.global_position = from
	Sfx.play("coin", -6.0, 1.1)
	var fly := coin.create_tween()
	fly.tween_method(func(k: float) -> void:
		coin.global_position = from.lerp(to, k) + up * sin(k * PI) * 0.85
		coin.rotation += Vector3(0.31, 0.05, 0.0), 0.0, 1.0, 0.72)
	fly.tween_callback(func() -> void:
		coin.queue_free()
		_splashes().splash(to, 0.3)
		_marks.ring(to, 0.5, 1.6, 0.25)
		Sfx.play("plop", -3.0)
		_wish(to, wishes, side))


func _make_coin() -> MeshInstance3D:
	if _coin == null:
		var shape := Painted.new()
		shape.put(Painted.lathe([Vector2(0.0, -0.008), Vector2(0.05, -0.008), Vector2(0.056, 0.0), Vector2(0.05, 0.008), Vector2(0.0, 0.008)], 12), Vector3.ZERO, Pal.YELLOW)
		_coin = shape.mesh()
	var coin := MeshInstance3D.new()
	coin.mesh = _coin
	coin.material_override = Painted.coat()
	add_child(coin)
	return coin


## The tune, the sparkles, and every now and then a surprise: the first wish of all has the rainbow.
func _wish(at: Vector3, wishes: int, side: float) -> void:
	var walk := randi() % 3
	for i in 5:
		var note: float = TUNE[clampi([0, 2, 1, 3, 5][i] + (walk if i < 3 else 0), 0, 5)]
		get_tree().create_timer(0.3 + i * 0.2).timeout.connect(func() -> void:
			Sfx.play("chime", -13.0 + (2.0 if i == 4 else 0.0), note * 0.5)
			_marks.stars(at + at.normalized() * (0.1 + 0.16 * i), 5, Marks.GOLDEN, 1.5, 0.05, 1.1))
	if wishes % 3 != 1:
		return
	@warning_ignore("integer_division")
	var which := (wishes / 3) % 3
	get_tree().create_timer(1.5).timeout.connect([_rainbow, _fish.bind(side), _coins][which])


## A rainbow grows over the square and fades again.
func _rainbow() -> void:
	if _bow != null:
		return
	_bow = MeshInstance3D.new()
	_bow.mesh = _arch(5.2, 1.15)
	var ink := ShaderMaterial.new()
	ink.shader = RAINBOW
	_bow.material_override = ink
	_bow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_bow)
	# Crosswise before her, behind the fountain.
	var middle: Vector3 = village.fountain.global_position
	var up := middle.normalized()
	var away: Vector3 = middle - world.player.global_position
	away = (away - up * away.dot(up)).normalized()
	_bow.global_transform = Transform3D(Basis.looking_at(away, up), middle + away * 1.0 - up * 0.35)
	Sfx.play("sparkle", -6.0, 0.7)
	var grow := _bow.create_tween()
	grow.tween_method(func(k: float) -> void: ink.set_shader_parameter("grown", k), 0.0, 1.0, 2.2).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	grow.tween_interval(STANDS)
	grow.tween_method(func(k: float) -> void: ink.set_shader_parameter("there", k), 1.0, 0.0, 2.5)
	grow.tween_callback(func() -> void:
		_bow.queue_free()
		_bow = null)


func _arch(far: float, wide: float) -> ArrayMesh:
	var points := PackedVector3Array()
	var along := PackedVector2Array()
	var corners := PackedInt32Array()
	var steps := 48
	for i in steps + 1:
		var a := PI * i / steps
		for j in 2:
			var r := far - wide * j
			points.append(Vector3(-cos(a) * r, sin(a) * r, 0.0))
			along.append(Vector2(float(i) / steps, j))
		if i < steps:
			var k := i * 2
			corners.append_array([k, k + 1, k + 2, k + 2, k + 1, k + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = along
	arrays[Mesh.ARRAY_INDEX] = corners
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## A goldfish that nobody knew of jumps out of the water, turns over in the air and is gone.
func _fish(side: float) -> void:
	var bowl: Node3D = village.fountain
	var fish: Node3D = FishModels.sized("goldfish", 0.42)
	bowl.add_child(fish)
	var from := Vector3(-0.85, WATER, 0.45 * side)
	var to := Vector3(0.85, WATER, 0.45 * side)
	_splashes().splash(bowl.to_global(from), 0.5)
	Sfx.play("splash", -8.0, 1.2)
	var fly := fish.create_tween()
	fly.tween_method(func(k: float) -> void:
		fish.position = from.lerp(to, k) + Vector3(0.0, sin(k * PI) * 1.5, 0.35 * side * sin(k * PI))
		var way := Vector3(to.x - from.x, cos(k * PI) * 1.5 * PI, 0.0).normalized()
		fish.basis = Basis.looking_at(way, Vector3.UP.slerp(Vector3(-0.3, 0.9, 0.2 * side).normalized(), k)), 0.0, 1.0, 1.15)
	fly.tween_callback(func() -> void:
		fish.queue_free()
		_marks.splash(bowl.to_global(to), 0.7)
		_marks.stars(bowl.to_global(to) + bowl.global_basis.y * 0.5, 12)
		Sfx.play("splash", -5.0))


## The fountain gives coins back: five of them leap from the bowl to her.
func _coins() -> void:
	var bowl: Node3D = village.fountain
	var up := bowl.global_basis.y.normalized()
	for i in 5:
		get_tree().create_timer(i * 0.16).timeout.connect(func() -> void:
			var coin := _make_coin()
			var from := bowl.to_global(Vector3(0.0, 1.7, 0.0))
			var fly := coin.create_tween()
			fly.tween_method(func(k: float) -> void:
				coin.global_position = from.lerp(world.player.global_position + up * 0.5, k * k) + up * sin(k * PI) * 1.3
				coin.rotation += Vector3(0.22, 0.05, 0.0), 0.0, 1.0, 1.0)
			fly.tween_callback(func() -> void:
				coin.queue_free()
				Game.coins += 1
				Game.changed.emit()
				Sfx.play("coin", -5.0, 1.0 + i * 0.09)
				if i == 4:
					Game.save_game()))


# ------------------------------------------------------------ in the water

func _physics_process(delta: float) -> void:
	var player: Node3D = world.player
	var here: Vector3 = village.fountain.global_transform.affine_inverse() * player.global_position
	if absf(here.x) > 2.0 or absf(here.z) > 2.0:
		_wet = false
		return
	var far := Vector2(here.x, here.z).length()
	var wet := far < TO + 0.05 and here.y < WATER + 0.02 and here.y > -0.3
	var top: Vector3 = village.fountain.to_global(Vector3(here.x, WATER, here.z))
	if wet and not _wet:
		_splashes().splash(top, 1.0)
		Sfx.play("splash", -2.0, 0.9)
		_step = 0.0
	elif wet:
		_step += (player.velocity as Vector3).length() * delta
		if _step > 0.42:
			_step = 0.0
			_marks.splash(top, 0.32)
			Sfx.play("splash", -13.0, randf_range(1.2, 1.5))
	_wet = wet
