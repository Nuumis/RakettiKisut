extends Node3D
## She digs: three strokes with the spade, a wooden "tok!", and up comes the chest. The lid opens,
## there is light on her face, coins fly into her pocket and the treasure rises and turns. In a
## wrong place there is something else: a worm on its way to a party, a boot, a potato, or Myyrä,
## who was asleep.
##
##     var dig := Dig.new()
##     dig.player, dig.world, dig.spot = …      where the hole comes, a direction
##     dig.find = "chest" / "worm" / "boot" / "potato" / "mole" / ""
##     dig.treasure = "king_cup"; dig.coins = 12; dig.gift = ""     what is in the chest
##     dig.point_at = dir                       where Myyrä points (Vector3.ZERO: it only grumbles)
##     dig.opened / dig.finished                signals
##
## The place looks along +Z toward her: she stands at (0, 0, STAND) and the hole is at the origin.
## Whenever something else takes her away, everything is tidied up and nothing is lost.

const Garden := preload("res://scripts/garden.gd")
const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Clay := preload("res://scripts/clay.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Tools := preload("res://scripts/treasure/tools.gd")
const Noises := preload("res://scripts/treasure/noises.gd")
const Treasures := preload("res://scripts/treasures.gd")
const Card := preload("res://scripts/treasure/card.gd")
const HOLE := preload("res://shaders/treasure_hole.gdshader")
const RAYS := preload("res://shaders/treasure_rays.gdshader")

signal opened     # the lid is up
signal finished   # she stands on her feet again

const STAND := 0.70
## What comes up in a wrong place turns this much aside from her, so that one sees its face.
const ASIDE := 1.2
const GRIP := 0.655      # from the tip of the blade to the handle
const LOW_GRIP := 0.40
const STEP := 0.30       # she steps to her place
const STROKE := 1.12
## How wide and how deep the hole is after each stroke.
const HOLES := [Vector2(0.0, 0.02), Vector2(0.20, 0.09), Vector2(0.28, 0.16), Vector2(0.345, 0.23)]
const TOK := 0.75        # the spade meets wood
const HEAVE := 1.25      # she pulls
const LOOK := 0.55       # it stands there, shut
const OPEN := 1.30
const COINS_AT := 0.75   # after the lid has begun to open
const RISE_AT := 1.30
const RISE := 1.4
const CARD_AT := 1.0     # after the treasure has begun to rise

## One stroke: seconds, tip of the blade, the way from the tip to the handle, how far she leans, how
## deep she bends, her right foot on the blade, how far she turns. (Seen from her: -Z is ahead.)
const KEYS := [
	[0.00, Vector3(0.05, 0.05, -0.50), Vector3(0.02, 0.93, 0.36), 0.06, 0.00, 0.0, 0.0],
	[0.24, Vector3(0.07, 0.30, -0.66), Vector3(0.02, 0.60, 0.80), -0.20, 0.00, 0.25, 0.0],
	[0.35, Vector3(0.03, -0.06, -0.64), Vector3(0.02, 0.84, 0.54), 0.42, 0.05, 0.75, 0.0],
	[0.45, Vector3(0.03, -0.07, -0.64), Vector3(0.02, 0.87, 0.49), 0.20, 0.00, 1.0, 0.0],
	[0.56, Vector3(0.03, -0.18, -0.64), Vector3(0.02, 0.84, 0.54), 0.46, 0.07, 1.0, 0.0],
	[0.70, Vector3(0.03, -0.12, -0.62), Vector3(0.02, 0.58, 0.81), 0.50, 0.12, 0.1, 0.0],
	[0.84, Vector3(-0.08, 0.28, -0.64), Vector3(0.24, 0.36, 0.90), 0.05, 0.04, 0.0, 0.12],
	[0.94, Vector3(-0.44, 0.44, -0.46), Vector3(0.72, 0.10, 0.68), -0.10, 0.00, 0.0, 0.70],
	[1.12, Vector3(0.05, 0.05, -0.50), Vector3(0.02, 0.93, 0.36), 0.06, 0.00, 0.0, 0.0],
]

var world: Node3D
var player: Node3D
var girl: Node3D
var spot := Vector3.UP
var find := "chest"
var treasure := ""
var coins := 0
var gift := ""
var point_at := Vector3.ZERO
var _near := 0.0             # how near the camera is to what came up in a wrong place
var _aside := 0.0
var _beside_point := Vector3.ZERO
## The chest of each family has metal and wood of its own.
var chest_colors := {}

var _time := 0.0
var _stage := ""
var _seat: Node3D
var _from := Transform3D.IDENTITY
var _spade: Node3D
var _spade_keeps := 1.0      # 1: she holds it; 0: it stands in the heap
var _hole: MeshInstance3D
var _paint: ShaderMaterial
var _size := Vector2(0.0, 0.02)
var _heap: MeshInstance3D
var _heap_size := 0.0
var _heap_at := Vector3.ZERO
var _chest: Node3D
var _lid: Node3D
var _light: OmniLight3D
var _rays: MeshInstance3D
var _prize: Node3D
var _thing: Node3D
var _card: Card
var _flying := []            # [node, from, to, how high, began, how long, what then]
var _strokes := 3
var _heard := {}
var _hushed := false
## There is one more map: at the bottom of the chest, or the mole has it. She sees it stick out, and takes it with her.
var another := false
var _roll: Node3D
var _given := false
var _leaving := false
var _over := false
var _pose_mine: Callable
var _sway := 0.0


func _ready() -> void:
	process_priority = 20          # after she has moved her arms
	process_physics_priority = -10
	add_to_group("interactable")
	girl = player.girl
	_hush(true)
	if find != "chest":
		_strokes = 2
	# Where she stands, the hole lies toward where she is looking from: she only takes a step.
	var up := spot.normalized()
	var planet: Node3D = world.planet
	var toward: Vector3 = player.global_position - world.global_position
	var basis_there: Basis = planet.upright_basis(up, toward)  # (its -Z is toward her)
	global_transform = Transform3D(basis_there.rotated(basis_there.y.normalized(), PI), world.global_position + planet.ground_point(up))  # (up is not away from the middle on the cube)
	_heap_at = _on_ground(Vector3(-0.60, 0.0, -0.24))
	_seat = Node3D.new()
	add_child(_seat)
	_from = global_transform.affine_inverse() * player.global_transform
	_seat.transform = _from
	player.board(_seat)
	girl.hold_thing(Node3D.new())
	girl.hold_thing(Node3D.new(), false)
	_pose_mine = _pose
	girl.pose_as(_pose_mine, 0.18)

	Garden.mow_on(world, planet.ground_point(up), 0.75)
	Garden.mow_on(world, planet.ground_point((global_transform * Vector3(-0.60, 0.0, -0.24) - world.global_position).normalized()), 0.35)
	_spade = Tools.spade()
	add_child(_spade)
	var leaf := PlaneMesh.new()
	leaf.size = Vector2.ONE * 1.06
	_paint = ShaderMaterial.new()
	_paint.shader = HOLE
	_paint.set_shader_parameter("light", lerpf(0.5, 1.0, player.daylight))
	var sun: Vector3 = world.sun_dir if "sun_dir" in world else Vector3.UP
	_paint.set_shader_parameter("toward_sun", global_basis.inverse() * sun)
	_hole = MeshInstance3D.new()
	_hole.mesh = leaf
	_hole.material_override = _paint
	_hole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hole.transform = _lying(Vector3.ZERO, 0.018)
	add_child(_hole)
	_heap = Clay.still(self, "treasure_heap", {}, _heap_at, Vector3(0.0, 40.0, 0.0), Vector3.ONE * 0.001)
	_show_hole()
	player.rig.show_from(_view_digging, 1.0, true)
	_begin("step")


## A place of the hole's own as it lies on the true ground.
func _on_ground(at: Vector3) -> Vector3:
	var there := global_transform * at
	var dir: Vector3 = (there - world.global_position).normalized()
	return global_transform.affine_inverse() * (world.global_position + world.planet.ground_point(dir))


## Something flat that lies on the ground there, `above` it.
func _lying(at: Vector3, above: float) -> Transform3D:
	var a := _on_ground(at + Vector3(0.3, 0.0, 0.0)) - _on_ground(at - Vector3(0.3, 0.0, 0.0))
	var b := _on_ground(at + Vector3(0.0, 0.0, 0.3)) - _on_ground(at - Vector3(0.0, 0.0, 0.3))
	var up := b.cross(a).normalized()
	var x := (a - up * a.dot(up)).normalized()
	return Transform3D(Basis(x, up, x.cross(up)), _on_ground(at) + up * above)


func _begin(stage: String) -> void:
	_stage = stage
	_time = 0.0
	_heard = {}


## True once in each stage, when its time has come: for sounds and all that happens once.
func _now(at: float, what: String) -> bool:
	if _time < at or _heard.has(what):
		return false
	_heard[what] = true
	return true


## Is she still ours, or has something else taken her away?
func _have_her() -> bool:
	return is_instance_valid(player) and player.riding and player._seat == _seat


func _physics_process(_delta: float) -> void:
	if _stage == "step":
		var k := smoothstep(0.0, 1.0, _time / STEP)
		var there := Transform3D(Basis.IDENTITY, _on_ground(Vector3(0.0, 0.0, STAND)))
		var at := _from.interpolate_with(there, k)
		at.origin.y += sin(k * PI) * 0.06
		_seat.transform = at


func _process(delta: float) -> void:
	_time += delta
	_move_flying()
	if _over:
		return
	if not _have_her():
		_tidy(false)
		return
	match _stage:
		"step":
			if _time >= STEP + 0.05:
				_seat.transform = Transform3D(Basis.IDENTITY, _on_ground(Vector3(0.0, 0.0, STAND)))
				_begin("dig")
		"dig":
			_dig()
		"tok":
			_tok()
		"heave":
			_heave()
		"open":
			_open()
		"show":
			_show(delta)
		"other":
			_other()
		"close":
			_close()
	_show_hole()
	_move_spade()
	_move_arms()


# ------------------------------------------------------------ digging

func _dig() -> void:
	var stroke := int(_time / STROKE)
	var t := fmod(_time, STROKE)
	if stroke >= _strokes:
		_begin("tok" if find == "chest" else "other")
		return
	var part := "%d" % stroke
	if t > 0.31 and _once("in" + part):
		Noises.play("dig", -4.0, randf_range(0.92, 1.1))
	if t > 0.50 and _once("press" + part):
		Noises.play("dig", -8.0, randf_range(0.72, 0.8))
		_shake(0.18, 0.0, 0.08)
	if t > 0.66 and _once("crack" + part):
		_grow_to(stroke + 1)
	if t > 0.86 and _once("throw" + part):
		Noises.play("throw", -7.0, randf_range(0.9, 1.1))
		_throw_soil(stroke)


func _once(what: String) -> bool:
	if _heard.has(what):
		return false
	_heard[what] = true
	return true


func _grow_to(step: int) -> void:
	var tween := create_tween()
	tween.tween_method(func(size: Vector2) -> void: _size = size, _size, HOLES[mini(step, 3)], 0.26).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


func _throw_soil(stroke: int) -> void:
	var blade := _spade.transform * Vector3(0.0, 0.10, 0.0)
	for k in 7:
		var clod := Build.sphere(self, randf_range(0.022, 0.045), Mat.pair([Color("7a513a"), Color("4d3022")] if k % 3 else [Color("94674b"), Color("66432f")]), blade, Vector3(1.0, 0.8, 0.9), 6)
		var to := _heap_at + Vector3(randf_range(-0.18, 0.16), 0.05 + 0.03 * stroke, randf_range(-0.16, 0.16))
		_fly(clod, blade + Vector3(randf_range(-0.05, 0.05), randf_range(0.0, 0.06), randf_range(-0.05, 0.05)), to, randf_range(0.14, 0.34), k * 0.012, randf_range(0.30, 0.40))
	var tween := create_tween()
	var full: float = [0.52, 0.80, 1.0][stroke] if find == "chest" else [0.45, 0.66, 0.8][stroke]
	tween.tween_interval(0.30)
	tween.tween_method(func(size: float) -> void: _heap_size = size, _heap_size, full, 0.24).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.parallel().tween_callback(func() -> void: Noises.play("soil", -9.0, randf_range(0.9, 1.15)))


func _tok() -> void:
	if _now(0.31, "tok"):
		Noises.play("tok", 0.0, 1.0)
		_shake(0.5, 0.35, 0.14)
		_chest = Tools.chest(chest_colors)
		_lid = _chest.get_node(^"Lid")
		add_child(_chest)
		_chest.position = Vector3(0.0, -0.42, 0.0)
	if _time > TOK:
		# The spade is stuck in the heap: both hands are needed now.
		create_tween().tween_property(self, "_spade_keeps", 0.0, 0.34).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)
		_begin("heave")


func _heave() -> void:
	# Two tugs that nearly do it, and then up it comes.
	var y := -0.42
	var tilt := 0.0
	if _time < 0.80:
		var pull := maxf(0.0, sin((_time - 0.12) * TAU / 0.36)) * smoothstep(0.1, 0.2, _time)
		y = lerpf(-0.42, -0.245, smoothstep(0.05, 0.75, _time)) + 0.05 * pull
		tilt = 0.10 * sin(_time * 21.0) * smoothstep(0.1, 0.3, _time)
		if _now(0.20, "tug1") or _now(0.56, "tug2"):
			Noises.play("soil", -7.0, randf_range(0.7, 0.85))
			_shake(0.25, 0.0, 0.1)
	else:
		var k := clampf((_time - 0.80) / 0.36, 0.0, 1.0)
		y = lerpf(-0.20, 0.006, k) + 0.34 * sin(minf(k * 1.0, 1.0) * PI)
		tilt = -0.16 * sin(k * PI)
		if _now(0.80, "up"):
			Noises.play("pop_up", -3.0)
			_burst(12)
			create_tween().tween_method(func(size: Vector2) -> void: _size = size, _size, Vector2(0.36, 0.045), 0.3)
		if _now(1.15, "down"):
			Noises.play("thump", -2.0)
			_shake(0.6, 0.5, 0.16)
			Puffs.ring(world, global_transform * Vector3(0.0, 0.03, 0.0), global_basis.y, 9, 0.62)
	_chest.position = Vector3(0.0, y, 0.0)
	_chest.rotation = Vector3(0.0, PI, tilt)
	if _time > HEAVE:
		var land := create_tween()
		_chest.scale = Vector3(1.08, 0.88, 1.08)
		land.tween_property(_chest, "scale", Vector3.ONE, 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)
		player.rig.show_from(_view, 1.1, true)
		_begin("open")


# ------------------------------------------------------------ the chest opens

## While she digs: from her side, so that one sees the hole and what comes out of it.
func _view_digging() -> Transform3D:
	if _stage == "other" and find != "":
		_near = minf(1.0, _near + get_process_delta_time() / 0.7)
	elif _stage == "close" and find != "chest":
		_near = maxf(0.0, _near - get_process_delta_time() / 0.7)
	if _near > 0.0:
		# Nearer to what came up, and round to where one sees its face, and hers over it.
		var k := smoothstep(0.0, 1.0, _near)
		var from := Vector3(1.75, 1.05, 0.42).lerp(Vector3(1.30, 0.78, -0.50), k)
		return _look_from(from.lerp(_beside_point, smoothstep(0.0, 1.0, _aside)), Vector3(-0.05, 0.34, 0.26).lerp(Vector3(0.0, 0.30, 0.20), k))
	return _look_from(Vector3(1.75, 1.05, 0.42), Vector3(-0.05, 0.34, 0.26))


func _view() -> Transform3D:
	# From beside the chest: her face over it, and the light on her face.
	return _look_from(Vector3(1.42, 0.86, -0.56), Vector3(0.0, 0.42 + 0.06 * _sway, 0.26))


func _look_from(from: Vector3, on: Vector3) -> Transform3D:
	var up := global_basis.y.normalized()
	var eye := global_transform * from
	var ground := world.planet.ground_point((eye - world.global_position).normalized()) as Vector3
	var high := (eye - world.global_position).length() - ground.length()
	if high < 0.6:
		eye += up * (0.6 - high)
	return Transform3D(Basis(), eye).looking_at(global_transform * on, up)


func _open() -> void:
	var t := _time - LOOK
	if _now(0.12, "knock"):
		Noises.play("lock", -6.0)
	if t < 0.0:
		_chest.rotation.z = 0.05 * sin(_time * 38.0) * smoothstep(0.1, 0.2, _time) * smoothstep(0.5, 0.38, _time)
		return
	_chest.rotation.z = 0.0
	if _now(LOOK, "creak"):
		Noises.play("creak", -7.0)
		_light = OmniLight3D.new()
		_light.light_color = Color("ffcf6b")
		_light.omni_range = 1.7
		_light.omni_attenuation = 1.2
		_light.light_energy = 0.0
		_light.position = Vector3(0.0, 0.34, 0.02)
		add_child(_light)
	var k := clampf(t / OPEN, 0.0, 1.0)
	# It hangs a moment on a crack, and then goes all the way and swings a little.
	var wide := 0.16 * smoothstep(0.0, 0.30, k) + 0.84 * smoothstep(0.34, 0.72, k)
	wide += 0.05 * sin((k - 0.72) * 24.0) * smoothstep(1.0, 0.74, k) * (1.0 if k > 0.72 else 0.0)
	_lid.rotation.x = deg_to_rad(112.0) * wide
	_light.light_energy = 1.25 * wide
	if _now(LOOK + OPEN * 0.42, "fanfare"):
		Noises.play("fanfare", -3.0)
		_glow_up()
		_give()
		opened.emit()
	if another and _roll == null and wide > 0.3:
		_roll = Tools.map_roll()
		_roll.scale = Vector3.ONE * 1.35
		_roll.position = Vector3(-0.09, 0.28, -0.03)
		_roll.rotation = Vector3(0.35, 0.3, 0.85)
		add_child(_roll)
	if _now(LOOK + COINS_AT, "coins"):
		_throw_coins()
	if _now(LOOK + RISE_AT, "rise"):
		_prize = Treasures.model(treasure) if treasure != "" else Node3D.new()
		_prize.scale = Vector3.ONE * 0.2
		_prize.position = Vector3(0.0, 0.16, 0.0)
		add_child(_prize)
		Noises.play("rise", -8.0)
		_begin("show")


func _glow_up() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 1.9
	var paint := ShaderMaterial.new()
	paint.shader = RAYS
	_rays = MeshInstance3D.new()
	_rays.mesh = quad
	_rays.material_override = paint
	_rays.position = Vector3(0.0, 0.30, -0.02)
	_rays.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_rays)
	create_tween().tween_method(func(much: float) -> void: paint.set_shader_parameter("much", much), 0.0, 0.42, 0.7)


## All that was in the chest is hers from here on, whatever happens.
func _give() -> void:
	if _given or find != "chest":
		return
	_given = true
	Game.coins += coins
	Game.changed.emit()


func _throw_coins() -> void:
	var many := clampi(coins, 6, 14)
	for k in many:
		var coin := Build.cylinder(self, 0.030, 0.030, 0.009, Mat.pair(Pal.YELLOW), Vector3.ZERO, Vector3.ZERO, 12)
		coin.rotation = Vector3(randf() * TAU, randf() * TAU, 0.0)
		coin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var from := Vector3(randf_range(-0.14, 0.14), 0.18, randf_range(-0.06, 0.06))
		var to := Vector3(randf_range(-0.08, 0.08), 0.40, STAND - 0.05)
		_fly(coin, from, to, randf_range(0.42, 0.72), k * 0.055, randf_range(0.46, 0.60), func() -> void: Sfx.play("coin", -13.0, 0.9 + 0.045 * k))


func _show(_delta: float) -> void:
	var k := clampf(_time / RISE, 0.0, 1.0)
	var up := 1.0 - pow(1.0 - k, 3.0)
	_sway = up
	_prize.position = Vector3(0.0, lerpf(0.16, 0.66, up) + 0.018 * sin(_time * 2.2) * k, 0.02)
	_prize.scale = Vector3.ONE * lerpf(0.2, 1.25, 1.0 - pow(1.0 - k, 2.0) * cos(k * 5.0))
	# It turns quickly at first, and then slowly, so that one can look at it from all sides.
	_prize.rotation.y = 0.9 + 9.0 * (1.0 - pow(1.0 - k, 2.0)) + 0.75 * maxf(_time - RISE, 0.0)
	if _rays != null:
		_rays.position.y = lerpf(0.30, 0.78, up)
	_light.position.y = lerpf(0.34, 0.60, up)
	if _now(0.55, "stars"):
		Puffs.stars(world, global_transform * Vector3(0.0, 0.62, 0.0), global_basis.y.normalized())
	if _now(CARD_AT, "card") and treasure != "":
		_card = Card.new()
		_card.custom_viewport = get_tree().root
		_card.treasure = treasure
		_card.coins = coins
		add_child(_card)
	if gift != "" and _card != null and _card.age > 1.6 and _card.gift == "":
		_card.gift = gift


# ------------------------------------------------------------ something else

func _other() -> void:
	if _now(0.0, "come") and find != "":
		_thing = Node3D.new()
		add_child(_thing)
		if find == "mole":
			var mole := Clay.body("treasure_mole")
			mole.name = "Mole"
			_thing.add_child(mole)
			Noises.play("mole", -4.0)
		else:
			Clay.still(_thing, "treasure_" + find)
			Noises.play("pop_up", -8.0, 1.25)
		_thing.rotation.y = PI + ASIDE
	if _thing == null:
		if _time > 0.35:
			_begin("close")
		return
	match find:
		"mole":
			_mole()
		"worm":
			# Up it comes, looks round, bows, and goes back down.
			var up := smoothstep(0.0, 0.35, _time) * smoothstep(2.5, 2.2, _time)
			_thing.position = Vector3(0.0, lerpf(-0.27, 0.0, up) + 0.02 * sin(_time * 14.0) * up, 0.0)
			_thing.rotation = Vector3(-0.55 * maxf(0.0, sin((_time - 1.3) * 3.4)) * smoothstep(1.3, 1.4, _time), PI + ASIDE + 0.5 * sin(_time * 2.6), 0.12 * sin(_time * 5.0))
			if _now(1.35, "hello"):
				Noises.play("squeak", -10.0, 1.2)
			if _time > 2.55:
				_begin("close")
		_:
			# Out it flies, turns over in the air and lands beside the hole.
			var k := clampf(_time / 0.62, 0.0, 1.0)
			_thing.position = Vector3(lerpf(0.0, 0.40, k), lerpf(-0.1, _on_ground(Vector3(0.40, 0.0, -0.36)).y, k) + 0.75 * sin(k * PI) * (1.0 - 0.25 * k), -0.36 * k)
			_thing.rotation = Vector3(0.0, PI + 0.55, -TAU * smoothstep(0.0, 1.0, k))
			_thing.scale = Vector3.ONE * smoothstep(0.0, 0.25, k)
			if _now(0.62, "flop"):
				Noises.play("thump", -9.0, 1.4 if find == "potato" else 1.1)
				_thing.scale = Vector3(1.15, 0.8, 1.15)
				create_tween().tween_property(_thing, "scale", Vector3.ONE, 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_ELASTIC)
			if _time > 1.75:
				_begin("close")


func _mole() -> void:
	var bones: Skeleton3D = _thing.get_node(^"Mole")
	var up := 1.0 - pow(1.0 - clampf(_time / 0.30, 0.0, 1.0), 3.0)
	var down := smoothstep(3.55, 3.85, _time)
	_thing.position = Vector3(0.0, lerpf(-0.52, -0.015, up * (1.0 - down)) + 0.05 * sin(clampf(_time / 0.42, 0.0, 1.0) * PI), 0.0)
	# First it glares at her and shakes its paws; then it turns, and points where she should dig.
	var points := point_at != Vector3.ZERO
	var turn := smoothstep(1.35, 1.65, _time) if points else 0.0
	var there := 0.0
	if points:
		var way: Vector3 = global_basis.inverse() * (world.global_position + world.planet.ground_point(point_at) - global_position)
		there = angle_difference(0.0, atan2(-way.x, -way.z) - PI)
	if points and _beside_point == Vector3.ZERO:
		# One must see its face and its paw, and the way it points: from its side, not through the child.
		var ahead := Vector2(sin(there), cos(there))
		var best := -INF
		for side: float in [-1.0, 1.0]:
			var c := ahead.rotated(side * 1.25)
			var worth := -c.y + 0.35 * c.x
			if worth > best:
				best = worth
				_beside_point = Vector3(c.x * 1.45, 0.80, c.y * 1.45)
	if points and _time < 3.5:
		_aside = minf(1.0, _aside + get_process_delta_time() / 0.8) if _time > 1.1 else 0.0
	_thing.rotation.y = lerp_angle(PI + ASIDE, PI + there, turn)
	var cross := sin(_time * 26.0) * smoothstep(0.4, 0.5, _time) * smoothstep(1.35, 1.15, _time)
	_bend(bones, "head", Vector3(-0.10, 0.22 * sin(_time * 9.0) * smoothstep(0.35, 0.5, _time) * smoothstep(1.3, 1.1, _time), 0.0))
	_bend(bones, "arm_l", Vector3(0.5 + 0.35 * cross, 0.0, -0.2))
	var point := smoothstep(1.62, 1.80, _time)
	_bend(bones, "arm_r", Vector3(0.5 - 0.35 * cross, 0.0, 0.2).lerp(Vector3(0.95 + 0.14 * sin(_time * 9.0), -0.25, 0.1), point))
	if _now(1.7, "there") and points:
		Noises.play("mole", -7.0, 1.25)
	if _time > 3.9:
		_begin("close")


static func _bend(bones: Skeleton3D, bone: String, turn: Vector3) -> void:
	bones.set_bone_pose_rotation(bones.find_bone(bone), Quaternion.from_euler(turn))


# ------------------------------------------------------------ and away again

## The button: puts the treasure away and gets up.
func reach_distance(_from_there: Vector3) -> float:
	return -1.0 if _stage == "show" and _time > CARD_AT + 0.35 and not _over else INF


func prompt() -> String:
	return "[E]  Ota talteen"


func interact(_who: Node) -> void:
	if _stage == "show":
		_begin("close")


func _close() -> void:
	if find == "chest":
		if _now(0.0, "take"):
			if _card != null:
				_card.close()
				_card = null
			player.rig.stop_showing(1.0)
			Sfx.play("catch", -6.0)
			var from := _prize.transform
			var to := Vector3(0.0, 0.42, STAND - 0.06)
			var tween := create_tween()
			tween.tween_method(func(k: float) -> void:
				_prize.position = from.origin.lerp(to, k) + Vector3(0.0, 0.22 * sin(k * PI), 0.0)
				_prize.scale = Vector3.ONE * lerpf(1.25, 0.15, k * k), 0.0, 1.0, 0.42)
			tween.tween_callback(_prize.hide)
			if _rays != null:
				create_tween().tween_property(_rays, "scale", Vector3.ONE * 0.01, 0.3)
		if _roll != null and _now(0.18, "roll"):
			_take_roll()
		if _now(0.55 if _roll != null else 0.35, "shut"):
			var tween := create_tween()
			tween.tween_property(_lid, "rotation:x", 0.0, 0.26).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			tween.tween_callback(func() -> void: Noises.play("thump", -8.0, 1.5))
			tween.tween_property(_chest, "position:y", -0.46, 0.40).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
			if _light != null:
				create_tween().tween_property(_light, "light_energy", 0.0, 0.4)
	elif another and _now(0.0, "roll"):
		_roll = Tools.map_roll()
		add_child(_roll)
		_roll.position = Vector3(0.10, 0.36, 0.12)
		_roll.scale = Vector3.ONE * 1.35
		_take_roll()
	var after := (1.0 if _roll != null else 0.80) if find == "chest" else (0.5 if another else 0.0)
	if _now(after, "fill"):
		_fill()
	if _time > after + 0.55:
		_tidy(true)


## The rolled map jumps up, turns round once and goes into her pocket.
func _take_roll() -> void:
	Noises.play("paper", -6.0, 1.15)
	var from := _roll.transform
	var tween := create_tween()
	tween.tween_method(func(k: float) -> void:
		_roll.position = from.origin.lerp(Vector3(0.0, 0.46, STAND - 0.06), smoothstep(0.35, 1.0, k)) + Vector3(0.0, 0.42 * sin(k * PI), 0.0)
		_roll.rotation = from.basis.get_euler() + Vector3(0.0, 0.0, TAU * k)
		_roll.scale = Vector3.ONE * lerpf(1.35, 0.3, smoothstep(0.7, 1.0, k)), 0.0, 1.0, 0.62)
	tween.tween_callback(_roll.hide)


## The soil goes back where it came from, and the grass closes over it.
func _fill() -> void:
	Noises.play("soil", -8.0, 0.9)
	var tween := create_tween().set_parallel()
	tween.tween_method(func(size: Vector2) -> void: _size = size, _size, Vector2(0.0, 0.02), 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_method(func(size: float) -> void: _heap_size = size, _heap_size, 0.0, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)
	for k in 8:
		var clod := Build.sphere(self, randf_range(0.02, 0.04), Mat.pair([Color("7a513a"), Color("4d3022")]), _heap_at, Vector3.ONE, 6)
		_fly(clod, _heap_at + Vector3(randf_range(-0.1, 0.1), 0.08, randf_range(-0.1, 0.1)), Vector3(randf_range(-0.1, 0.1), 0.0, randf_range(-0.1, 0.1)), 0.28, k * 0.03, 0.3)
	if _thing != null and find in ["boot", "potato"]:
		create_tween().tween_property(_thing, "scale", Vector3.ONE * 0.01, 0.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK)


## Everything back as it was. `well`: she has finished, and is ours to put on her feet.
func _tidy(well: bool) -> void:
	if _over:
		return
	_over = true
	_give()
	if is_instance_valid(girl):
		if girl._posture == _pose_mine:
			girl.pose_as(Callable(), 0.25)
		girl.hold_thing(null)
		girl.hold_thing(null, false)
	if is_instance_valid(player):
		player.rig.stop_showing(0.8)
		if well and _have_her():
			var at: Vector3 = (player.global_position - world.global_position).normalized()
			player.leave(at, spot)
			if find == "chest":
				girl.celebrate()
	if _card != null:
		_card.close()
		_card = null
	_hush(false)
	finished.emit()
	remove_from_group("interactable")
	set_process(false)
	set_physics_process(false)
	var tween := create_tween().set_parallel()
	for node: Node3D in [_spade, _heap, _hole, _chest, _prize, _thing, _light, _rays, _roll]:
		if node != null:
			tween.tween_property(node, "scale", Vector3.ONE * 0.001, 0.18)
	tween.chain().tween_callback(queue_free)


## The notes, hints and tasks of the screen are away while she digs.
func _hush(yes: bool) -> void:
	if yes == _hushed:
		return
	_hushed = yes
	var hud := get_tree().root.find_child("Hud", true, false)
	if hud != null:
		hud.ceremony = yes


func _exit_tree() -> void:
	_hush(false)
	# (The planet is put away in the middle of it.)
	if not _over:
		_give()
		if is_instance_valid(player) and is_instance_valid(girl) and girl._posture == _pose_mine:
			girl.pose_as()
			girl.hold_thing(null)
			girl.hold_thing(null, false)
			player.rig.stop_showing(0.2)


# ------------------------------------------------------------ what moves

func _show_hole() -> void:
	_hole.visible = _size.x > 0.01
	_paint.set_shader_parameter("wide", maxf(_size.x, 0.001))
	_paint.set_shader_parameter("deep", maxf(_size.y, 0.01))
	_heap.visible = _heap_size > 0.02
	_heap.scale = Vector3(1.0, 0.95, 1.0) * maxf(_heap_size, 0.001) * 0.92


func _fly(node: Node3D, from: Vector3, to: Vector3, high: float, wait: float, seconds: float, then := Callable()) -> void:
	node.position = from
	node.visible = wait <= 0.0
	_flying.append([node, from, to, high, Time.get_ticks_msec() * 0.001 + wait, seconds, then])


func _move_flying() -> void:
	var now := Time.get_ticks_msec() * 0.001
	for one: Array in _flying.duplicate():
		var k: float = (now - one[4]) / one[5]
		if k < 0.0:
			continue
		var node: Node3D = one[0]
		node.visible = true
		if k >= 1.0:
			_flying.erase(one)
			node.queue_free()
			if (one[6] as Callable).is_valid():
				one[6].call()
			continue
		node.position = (one[1] as Vector3).lerp(one[2], k) + Vector3(0.0, float(one[3]) * 4.0 * k * (1.0 - k), 0.0)
		node.rotation += Vector3(0.21, 0.13, 0.0)


func _burst(many: int) -> void:
	for k in many:
		var a := k * TAU / many + randf_range(-0.2, 0.2)
		var clod := Build.sphere(self, randf_range(0.02, 0.042), Mat.pair([Color("7a513a"), Color("4d3022")]), Vector3.ZERO, Vector3.ONE, 6)
		_fly(clod, Vector3(cos(a), 0.0, sin(a)) * 0.2, Vector3(cos(a), 0.0, sin(a)) * randf_range(0.45, 0.75), randf_range(0.18, 0.4), 0.0, randf_range(0.34, 0.5))


## Which moment of a stroke it is: the row of KEYS between two of them.
func _moment() -> Array:
	var t := 0.0
	if _stage == "dig":
		t = fmod(_time, STROKE)
	elif _stage == "tok":
		# The fourth time the blade meets wood and springs back.
		t = minf(_time, 0.35)
	var i := 0
	while i < KEYS.size() - 2 and t >= KEYS[i + 1][0]:
		i += 1
	var a: Array = KEYS[i]
	var b: Array = KEYS[i + 1]
	var k := clampf((t - a[0]) / (b[0] - a[0]), 0.0, 1.0)
	k = k * k * (3.0 - 2.0 * k)
	var row := [t]
	for j in range(1, a.size()):
		row.append(lerp(a[j], b[j], k))
	if _stage == "tok" and _time > 0.35:
		var back := (_time - 0.35)
		var spring := exp(-back * 7.0) * sin(back * 30.0)
		row[1] += Vector3(0.0, 0.09 * smoothstep(0.0, 0.12, back) + 0.05 * spring, 0.12 * smoothstep(0.0, 0.12, back))
		row[3] = lerpf(row[3], -0.12, smoothstep(0.0, 0.15, back))
		row[5] = lerpf(row[5], 0.0, smoothstep(0.0, 0.12, back))
	elif _stage in ["other", "close"]:
		row[1] += Vector3(0.0, 0.0, 0.10)
	return row


## Where the spade is, seen from the hole.
func _spade_at() -> Transform3D:
	var row := _moment()
	var way: Vector3 = (row[2] as Vector3).normalized()
	var flat := Vector3(0.0, 0.0, 1.0).slerp(Vector3(0.75, 0.0, 0.66).normalized(), clampf(float(row[6]) * 1.6, 0.0, 1.0))
	var side := way.cross(flat).normalized()
	var held := _seat.transform * Transform3D(Basis(side, way, side.cross(way)), row[1])
	var up := Vector3(0.10, 1.0, 0.10).normalized()
	var stuck := Transform3D(Basis(Vector3(0.94, 0.0, 0.34).normalized(), up, Vector3(0.94, 0.0, 0.34).normalized().cross(up)).orthonormalized(), _heap_at + Vector3(-0.02, 0.02, -0.03))
	return stuck.interpolate_with(held, _spade_keeps)


func _move_spade() -> void:
	_spade.transform = _spade_at()
	var small := 1.0
	if _stage == "step":
		small = smoothstep(0.0, 0.2, _time)
	elif _stage == "close":
		small = smoothstep(0.35, 0.1, _time - (0.80 if find == "chest" else 0.0))
	_spade.scale = Vector3.ONE * maxf(small, 0.001)


## Both hands: on the spade, on the chest, in the air.
func _move_arms() -> void:
	if girl._posture != _pose_mine or not girl.has_method("_reach"):
		return
	var hands := []
	if _stage in ["step", "dig", "tok"] or (_stage == "other" and _spade_keeps > 0.5) or (_stage == "close" and find != "chest"):
		hands = [_spade.transform * Vector3(-0.030, LOW_GRIP, 0.0), _spade.transform * Vector3(0.0, GRIP, 0.0)]
	elif _stage == "heave" and _chest != null:
		hands = [_chest.transform * Vector3(0.22, 0.14, -0.14), _chest.transform * Vector3(-0.22, 0.14, -0.14)]
	if hands.is_empty():
		return
	var into: Transform3D = (girl._arm_l as Node3D).get_parent_node_3d().global_transform.affine_inverse() * global_transform
	var part := smoothstep(0.0, 0.2, _time) if _stage in ["step", "heave"] else 1.0
	girl._reach(girl._arm_l, girl._fore_l, into * (hands[0] as Vector3), Vector3(-0.8, -1.0, 0.4), part)
	girl._reach(girl._arm_r, girl._fore_r, into * (hands[1] as Vector3), Vector3(0.8, -1.0, 0.4), part)


## How she holds herself in each moment (the words are explained in girl.gd).
func _pose(_seconds: float, _girl: Node3D) -> Dictionary:
	match _stage:
		"step", "dig", "tok":
			return _pose_digging()
		"heave":
			var pull := sin(clampf((_time - 0.80) / 0.36, 0.0, 1.0) * PI)
			var tug := maxf(0.0, sin((_time - 0.12) * TAU / 0.36)) if _time < 0.8 else 0.0
			var bend := 1.0 - 0.75 * smoothstep(0.78, 0.98, _time)
			return {"pose": [0.95 * bend, 0.95 * bend, 1.5 * bend, 1.5 * bend, 0.6, 0.6, -0.15, 0.15, 0.3, 0.3, 0.18, -0.62 * bend + 0.12 * tug + 0.16 * pull], "turn": Vector3.ZERO, "up": -0.12 * bend + 0.02 * tug,
					"head": Vector3(0.18 * bend, 0.0, 0.0), "eyes": 0.75 * tug, "ears": tug}
		"open":
			return _pose_kneeling(smoothstep(LOOK, LOOK + 0.8, _time), 0.0)
		"show":
			return _pose_kneeling(1.0, smoothstep(0.1, 0.7, _time))
		"other":
			if find == "mole":
				var start := smoothstep(0.0, 0.12, _time) * smoothstep(1.0, 0.5, _time)
				return {"pose": [0.0, 0.0, 0.0, 0.0, 0.3, 0.3, -0.2 - 0.7 * start, 0.2 + 0.7 * start, 0.6, 0.6, 0.08, 0.12 * start], "turn": Vector3.ZERO, "up": 0.02 * start, "head": Vector3(-0.32, 0.0, 0.0), "ears": start,
						"laugh": _time > 1.0 and _time < 3.4, "gaze": Vector2(0.0, -0.5)}
			return {"pose": [0.25, 0.25, 0.4, 0.4, 0.4, 0.4, -0.15, 0.15, 0.6, 0.6, 0.08, -0.22], "turn": Vector3.ZERO, "up": -0.02, "head": Vector3(-0.15, 0.0, 0.0), "laugh": _time > 0.5, "gaze": Vector2(0.0, -0.5)}
		"close":
			var k := smoothstep(0.1, 0.6, _time) if find == "chest" else 1.0
			var kneel: Dictionary = _pose_kneeling(1.0, 0.6)
			var stand := [0.0, 0.0, 0.0, 0.0, 0.3, 0.3, -0.1, 0.1, 0.5, 0.5, 0.05, 0.0]
			var angles := []
			for i in 12:
				angles.append(lerpf(kneel["pose"][i], stand[i], k))
			return {"pose": angles, "turn": Vector3.ZERO, "up": lerpf(kneel["up"], 0.0, k), "head": Vector3.ZERO, "laugh": find != ""}
	return {}


func _pose_digging() -> Dictionary:
	var row := _moment()
	var lean: float = row[3]
	var bend: float = row[4]
	var foot: float = row[5]
	var knees := bend * 9.0
	var surprise := smoothstep(0.31, 0.40, _time) if _stage == "tok" else 0.0
	return {"pose": [0.10 + knees * 0.55, 0.05 + knees * 0.55 + 0.95 * foot, 0.10 + knees, 0.10 + knees + 0.80 * foot, 0.8, 0.9, 0.0, 0.0, 0.7, 0.7, 0.10, -lean], "turn": Vector3(0.0, float(row[6]), 0.0),
			"up": -bend - 0.004, "head": Vector3(-0.22 + lean * 0.4, -0.3 * float(row[6]), 0.0), "eyes": 0.55 * clampf(foot * 1.2 - 0.3, 0.0, 1.0) * (1.0 - surprise), "ears": surprise, "gaze": Vector2(0.0, -0.6)}


## On her knees before the chest; `wonder`: she leans in, `joy`: her hands fly up.
func _pose_kneeling(wonder: float, joy: float) -> Dictionary:
	var wave := 0.10 * sin(_time * 7.0) * joy
	return {"pose": [0.10, 0.10, 1.62, 1.62, lerpf(0.55, 0.85, wonder) + 1.15 * joy + wave, lerpf(0.55, 0.85, wonder) + 1.15 * joy - wave, -0.10 - 0.55 * joy, 0.10 + 0.55 * joy, 0.9 + 0.3 * wonder - 0.5 * joy, 0.9 + 0.3 * wonder - 0.5 * joy, 0.10,
			-0.10 - 0.16 * wonder + 0.24 * joy], "turn": Vector3.ZERO, "up": -0.150, "head": Vector3(-0.10 * wonder + 0.26 * joy, 0.0, 0.0), "laugh": joy > 0.3, "ears": 0.6 * joy, "tail": joy, "gaze": Vector2(0.0, -0.3 + 0.8 * joy)}


func _shake(quick: float, slow: float, seconds: float) -> void:
	if Controls.last_pad >= 0:
		Input.start_joy_vibration(Controls.last_pad, quick, slow, seconds)
