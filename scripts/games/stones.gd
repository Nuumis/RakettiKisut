extends Node3D
## Skipping stones at the lake. She picks a flat stone and throws it low over the water. Each
## time it is about to touch, a ring closes on the place: pressed in time the stone jumps on,
## and the better in time, the less of its power it loses (a full one lasts to the other shore). Out of time
## it keeps low and loses a third. The frogs on their leaves hop when it goes by, a fish leaps after
## a good throw, and every fifth stone is a golden one that sheds sparks and coins. The best throw is
## piled up on the shore, a stone for each jump. The cat Lätty throws too when somebody comes, so
## that one sees how it goes.
##
## Places are metres on a patch (patch.gd): she stands at zero and throws toward minus y.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Clay := preload("res://scripts/clay.gd")
const Cast := preload("res://scripts/cat_cast.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Style := preload("res://scripts/ui_style.gd")
const Patch := preload("res://scripts/games/patch.gd")
const Stance := preload("res://scripts/games/stance.gd")
const Spot := preload("res://scripts/games/spot.gd")
const FieldCat := preload("res://scripts/games/field_cat.gd")
const Noises := preload("res://scripts/games/noises.gd")
const ScorePop := preload("res://scripts/games/score_pop.gd")
const Confetti := preload("res://scripts/games/confetti.gd")
const FishModels := preload("res://scripts/fish_models.gd")

## On the north-eastern shore, across from the beach of the fishing contest (village metres).
const SHORE := Vector2(39.0, 36.4)
const TOWARD := Vector2(20.0, 54.0)  # (jarvi keeps this line free of its jetty)
const LAKE := Vector2(30.0, 46.0)
const CAT_AT := Vector2(-1.65, 0.25)
const POST_AT := Vector2(1.55, 0.15)
const FROGS := [Vector2(0.95, -4.4), Vector2(-1.0, -7.2), Vector2(1.15, -10.4), Vector2(-1.1, -14.0), Vector2(1.0, -17.4)]
## A press counts this long before the stone touches, and this long after it.
const EARLY := 0.20
const LATE := 0.13
const PERFECT := 0.065
## A press this soon after a touch was meant for that touch.
const FORGIVEN := 0.14
## What a touch costs of the stone's power: just in time, in time, out of time.
const COSTS := [0.030, 0.075, 0.34]
## Seconds and metres in a jump: with no power left, and with all of it.
const TAKES := [0.36, 0.74]
const FAR := [0.60, 2.0]
const GOLDEN := 5
## In the air it is bigger than in her hand, to be seen from afar.
const SIZE := 2.4
const FISH := ["trout", "fish", "pike"]
const PICKS := 0.44
const WINDS := 0.42
const GOES := 0.09
## The scale of the jumps: a pentatonic one, so that it is always a tune.
const STEPS := [0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24]


const GOLD := {"stone": [Color("f7d35c"), Color("c98f2c")], "vein": [Color("fff0b0"), Color("e6c465")]}


## One stone in the air.
class Flight:
	var node: Node3D
	var from := Vector2.ZERO
	var way := Vector2(0.0, -1.0)
	var jumps := 0
	var t := 0.0
	var takes := 0.7      # seconds in this jump
	var far := 2.0        # metres in it
	var high := 0.4
	var start := 0.6      # how high above the water it begins
	var spin := 0.0
	var alive := false
	var hers := false
	var pressed := INF    # when she pressed, against the touch (seconds)
	var power := 1.0
	var golden := false
	var will := 4         # Lätty's: how many jumps it will make

	func at() -> Vector2:
		return from + way * far * clampf(t / takes, 0.0, 1.0)

	func lands() -> Vector2:
		return from + way * far

	func height() -> float:
		var k := clampf(t / takes, 0.0, 1.0)
		return start * (1.0 - k) + high * 4.0 * k * (1.0 - k)


## Set before it is added.
var world
var games

var ground: Patch
var cat: FieldCat
var stance: Stance
## "rest", "wait", "pick", "wind", "flies", "sinks", "ends"
var phase := "rest"
var stone := Flight.new()
var his := Flight.new()
var record := 0

var _t := 0.0
var _shot := Transform3D.IDENTITY
var _wanted := Transform3D.IDENTITY
var _rings: Array = []           # [node, material, age, size]
var _next_ring := 0
var _target: MeshInstance3D
var _closing: MeshInstance3D
var _frogs: Array = []           # [node, place, time of its hop, turn]
var _pile: MultiMeshInstance3D
var _number: Label3D
var _cat_time := 4.0
var _cat_acts := ""
var _cat_t := 0.0
var _pressed_early := false
var _pile_hop := -1.0
var _throws := 0
var _golden: Node3D
var _grey: Node3D
var _fish: Array = []            # [node, from, way, seconds]
var _coins := 0
var _drawn_at := Vector2.ZERO


func _ready() -> void:
	ground = Patch.new()
	ground.name = "StoneShore"
	ground.lay(world, _dry_place(), world.village(TOWARD))
	add_child(ground)
	stance = Stance.new()
	stance.world = world
	stance.widest = 0.16
	stance.turning = 0.4
	stance.pressed.connect(_press)
	stance.gone.connect(_leave)
	add_child(stance)
	var spot := Spot.new()
	spot.line = "[E]  Heitä leipiä"
	spot.near = 1.7
	spot.may = func() -> bool: return phase == "rest"
	spot.used.connect(begin)
	ground.add_child(spot)
	spot.position = ground.spot(Vector2(0.0, 0.1), 0.4)
	for one: Flight in [stone, his]:
		one.node = Node3D.new()
		var grey := Clay.still(one.node, "game_pebble")
		if one == stone:
			_grey = grey
			_golden = Clay.still(one.node, "game_pebble", GOLD)
			_golden.visible = false
		one.node.scale = Vector3.ONE * SIZE
		one.node.visible = false
		add_child(one.node)
	_build_rings()
	_build_frogs()
	_build_post()
	cat = FieldCat.new()
	Cast.dress(cat, Cast.named("Lätty"))
	cat.name = "Latty"
	cat.voice = "Lätty"
	cat.ground = ground
	cat.at = CAT_AT
	cat.way = Vector2(0.3, -1.0).normalized()
	cat.sitting = true
	cat.watching = true
	add_child(cat)
	cat.settle(0.016)
	ground.keep(Vector2(0.0, 0.6), Vector2(2.0, 1.0))
	world.horizon.watch(self, ground.dir(Vector2(0.0, -6.0)), 13.0, 1.6, true)


## Half a metre from the water, wherever the shore is just there.
func _dry_place() -> Vector3:
	var dir: Vector3 = world.village(SHORE)
	var lake: Vector3 = world.village(LAKE)
	var way := (lake - dir * lake.dot(dir)).normalized()
	for k in 60:
		var here: Vector3 = (dir + way * (20 - k) * 0.1 / float(world.planet.ground_radius)).normalized()
		if world.planet.bank_distance(here) > 0.55:
			return here
	return dir


func _build_rings() -> void:
	var flat := _ring_mesh(0.80)
	for k in 10:
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.albedo_color = Color(Pal.WHITE[0], 0.0)
		var node := MeshInstance3D.new()
		node.mesh = flat
		node.material_override = paint
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visible = false
		add_child(node)
		_rings.append([node, paint, 9.0, 1.0])
	for size: float in [0.0, 0.84]:
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.albedo_color = Color(Pal.LEMON, 0.85 if size > 0.0 else 0.50)
		var node := MeshInstance3D.new()
		node.mesh = _ring_mesh(size)
		node.material_override = paint
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visible = false
		add_child(node)
		if size > 0.0:
			_closing = node
		else:
			_target = node


## A flat ring one metre from its middle to its edge.
static func _ring_mesh(inner: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES := 36
	for k in SIDES + 1:
		var a := TAU * k / SIDES
		for r: float in [inner, 1.0]:
			tool.set_normal(Vector3.UP)
			tool.add_vertex(Vector3(cos(a) * r, 0.0, sin(a) * r))
	for k in SIDES:
		for i: int in [0, 1, 2, 1, 3, 2]:
			tool.add_index(k * 2 + i)
	return tool.commit()


func _build_frogs() -> void:
	for k in FROGS.size():
		var node := Node3D.new()
		Clay.still(node, "game_pad_frog")
		node.scale = Vector3.ONE * [1.35, 1.1, 1.5, 1.2, 1.4][k]
		add_child(node)
		_frogs.append([node, FROGS[k], -1.0, 0.0])


func _build_post() -> void:
	var post := Node3D.new()
	Clay.still(post, "game_record_post")
	ground.stand_at(post, POST_AT, Vector2(0.4, 6.0))
	_number = Label3D.new()
	_number.font = Style.NAME
	_number.font_size = 96
	_number.pixel_size = 0.0021
	_number.outline_size = 0
	_number.modulate = Pal.COFFEE
	_number.position = Vector3(0.0, 0.727, -0.062)
	_number.rotation.y = PI
	_number.double_sided = false
	post.add_child(_number)
	# The pile: one flat stone for each jump of the best throw.
	_pile = MultiMeshInstance3D.new()
	_pile.multimesh = MultiMesh.new()
	_pile.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_pile.multimesh.mesh = Clay.mesh("game_pebble")
	_pile.multimesh.instance_count = 24
	_pile.material_override = Clay.paint("game_pebble")
	_pile.transform = ground.frame(POST_AT + Vector2(-0.52, -0.12), Vector2(0.0, 6.0))
	add_child(_pile)
	record = int(games.noted("stones", "most"))
	_show_record()


func _show_record() -> void:
	_number.text = str(record) if record > 0 else ""
	var up := 0.0
	for k in 24:
		var big := lerpf(2.1, 0.75, minf(1.0, k / 20.0))
		var turn := k * 2.3
		if k < record:
			up += 0.020 * big
			_pile.multimesh.set_instance_transform(k, Transform3D(Basis(Vector3.UP, turn).scaled(Vector3(big, big * 0.95, big)), Vector3(sin(k * 1.7) * 0.012, up, cos(k * 2.9) * 0.012)))
			up += 0.018 * big
		else:
			_pile.multimesh.set_instance_transform(k, Transform3D(Basis().scaled(Vector3.ONE * 0.001), Vector3.ZERO))


# ------------------------------------------------------------ the game

func begin() -> void:
	stance.start(ground.frame(Vector2.ZERO, Vector2(0.0, -6.0)))
	world.player.girl.pose_as(_stand, 0.2)
	_shot = world.player.rig.camera.global_transform
	_wanted = _behind()
	world.player.rig.show_from(func() -> Transform3D: return _shot, 0.5)
	stance.line = "[E]  Heitä kivi"
	# (The press that began it is the first throw: no waiting.)
	_go("pick")


func _go(what: String) -> void:
	phase = what
	_t = 0.0


func _leave() -> void:
	_go("rest")
	stance.stop()
	stone.alive = false
	stone.node.visible = false
	_target.visible = false
	_closing.visible = false


func _press() -> void:
	match phase:
		"wait":
			_go("pick")
		"flies":
			if stone.pressed != INF or _pressed_early:
				return
			var left := stone.takes - stone.t
			if left <= EARLY:
				stone.pressed = -left
			elif stone.t > FORGIVEN or stone.jumps == 0:
				# Much too early.
				_pressed_early = true
				Noises.play("pebble", -20.0, 0.7)


func _physics_process(delta: float) -> void:
	_t += delta
	match phase:
		"pick":
			if _t >= PICKS:
				_go("wind")
				world.player.girl.hold_thing(_stone_in_hand())
				Noises.play("pebble", -11.0, randf_range(0.95, 1.1))
		"wind":
			if _t >= WINDS and _t - delta < WINDS:
				Noises.play("swish", -9.0, 1.15)
			if _t >= WINDS + GOES:
				_let_fly()
		"flies":
			_fly(stone, delta)
			_follow()
			if not stone.alive:
				_go("sinks")
				_target.visible = false
				_closing.visible = false
		"sinks":
			if _t > 0.35 and _t - delta <= 0.35:
				_tell()
			if _t > 1.15:
				_wanted = _behind()
				_go("ends")
		"ends":
			if _t > 0.45:
				stance.line = "[E]  Heitä kivi"
				stance.may_turn = true
				_go("wait")
	_mind_cat(delta)
	_move_fish(delta)
	_closing_ring()


func _stone_in_hand() -> Node3D:
	var node := Node3D.new()
	Clay.still(node, "game_pebble", GOLD if _is_golden() and phase != "rest" else {}).position = Vector3(0.0, -0.035, 0.0)
	return node


func _is_golden() -> bool:
	return _throws % GOLDEN == GOLDEN - 1


func _let_fly() -> void:
	var player: CharacterBody3D = world.player
	player.girl.hold_thing(null)
	var way3 := ground.flat(player.global_position, stance.ahead())
	_start(stone, Vector2(0.10, -0.25), Vector2(way3.x, way3.z).normalized(), true)
	stone.golden = _is_golden()
	_golden.visible = stone.golden
	_grey.visible = not stone.golden
	_throws += 1
	_coins = 0
	stance.line = "[E]  Hyppy!"
	stance.may_turn = false
	_go("flies")


func _start(one: Flight, from: Vector2, way: Vector2, hers: bool) -> void:
	one.from = from
	one.way = way
	one.hers = hers
	one.jumps = 0
	one.t = 0.0
	one.takes = 0.66
	one.far = 3.1
	one.high = 0.10
	one.start = 0.50
	one.power = 1.0
	one.pressed = INF
	one.alive = true
	one.node.visible = true
	_pressed_early = false


## One step of a stone, and what happens where it touches.
func _fly(one: Flight, delta: float) -> void:
	one.t += delta
	one.spin += delta * 26.0
	var wait := LATE if one.hers and one.pressed == INF and not _pressed_early else 0.0
	var at := one.at()
	var dir := ground.dir(at)
	var level: float = world.planet.water_level + world.planet.swell(dir)
	if one.t <= one.takes + wait:
		var up := maxf(0.0, one.height()) + 0.02
		var ahead := ground.way_at(dir * level, one.way)
		one.node.global_transform = Transform3D(Basis(ahead.cross(dir), dir, -ahead) * Basis(Vector3.UP, one.spin) * SIZE, dir * (level + up)).rotated_local(Vector3.RIGHT, 0.10)
		if one.t < one.takes or one.pressed == INF and wait > 0.0:
			if one.t >= one.takes:
				one.t = minf(one.t, one.takes + LATE)
				one.node.global_position = dir * (level + 0.005)
			return
	# It touches.
	_ripple(at, 0.55 + 0.25 * minf(one.takes, 1.0))
	var good := false
	if one.hers:
		good = one.pressed != INF
	else:
		good = one.jumps < one.will
	var exact := one.hers and good and absf(one.pressed) < PERFECT
	one.power -= COSTS[0 if exact else (1 if good else 2)]
	if world.planet.water_depth(dir) < 0.03:
		_reach_land(one, at)
		return
	if one.power <= 0.0 or (not one.hers and not good):
		one.alive = false
		one.node.visible = false
		_ripple(at, 1.0)
		Noises.at(world, dir * level, "sink", -5.0, randf_range(0.95, 1.05))
		return
	one.jumps += 1
	var note: int = STEPS[mini(one.jumps - 1, STEPS.size() - 1)]
	Noises.at(world, dir * level, "skip", -3.0, 0.9 + 0.03 * one.jumps)
	if one.hers:
		Noises.play("mallet", -7.0 if good else -16.0, pow(2.0, note / 12.0) * 0.75)
		if exact or one.golden:
			Puffs.stars(self, dir * (level + 0.1), dir)
		if one.golden and good and one.jumps % 2 == 0:
			_coins += 1
			Sfx.play("coin", -16.0, 1.0 + 0.03 * one.jumps)
		if one.jumps == 6 or one.jumps == 11:
			_a_fish(at, one.way, one.jumps == 11)
	_frogs_hop(at)
	# The next jump is as long and high as the power it has left; out of time it is a low one.
	one.from = at
	one.takes = lerpf(TAKES[0], TAKES[1], one.power) * (1.0 if good else 0.80)
	one.far = lerpf(FAR[0], FAR[1], one.power) * (1.0 if good else 0.6)
	one.high = 0.55 * one.takes * (1.0 if good else 0.4)
	one.start = 0.0
	one.t = 0.0
	one.pressed = INF
	_pressed_early = false


## All the way to the other shore!
func _reach_land(one: Flight, at: Vector2) -> void:
	one.alive = false
	if not one.hers:
		one.node.visible = false
		return
	# What it had left takes it up the beach, tick, tick, tick, and every tick counts.
	one.jumps += 1 + int(one.power / 0.12)
	var point := ground.spot(at, 0.1)
	one.node.global_position = point
	for k in 1 + int(one.power / 0.12):
		get_tree().create_timer(0.09 * k).timeout.connect(func() -> void:
			if is_inside_tree():
				var here := ground.spot(at + one.way * 0.22 * k, 0.06)
				one.node.global_position = here
				Noises.at(world, here, "pebble", -2.0, 1.0 + 0.06 * k)
				Puffs.one(self, here, here.normalized() * 0.2, 0.05))
	Noises.at(world, world.player.global_position, "cheer", -4.0)
	Confetti.burst(world, point + point.normalized() * 0.8, 40)


## Something wakes up under the stone: a fish leaps right over its way, or two of them.
func _a_fish(at: Vector2, way: Vector2, two: bool) -> void:
	for k in 2 if two else 1:
		var side := 1.0 if (_throws + k) % 2 == 0 else -1.0
		var node := FishModels.sized(FISH[(_throws + k) % FISH.size()], 1.05)
		add_child(node)
		node.wiggle(3.0)
		node.visible = false
		_fish.append([node, at + way * (2.6 + 0.6 * k) + way.orthogonal() * 1.15 * side, way.orthogonal() * -side, -0.28 - 0.18 * k])


func _move_fish(delta: float) -> void:
	for one: Array in _fish.duplicate():
		var before: float = one[3]
		one[3] += delta
		var k := float(one[3]) / 1.05
		if k < 0.0:
			continue
		var node: Node3D = one[0]
		var at: Vector2 = (one[1] as Vector2) + (one[2] as Vector2) * 2.3 * k
		var dir := ground.dir(at)
		var level: float = world.planet.water_level
		if before < 0.0:
			node.visible = true
			_ripple(at, 0.8)
			Noises.at(world, dir * level, "skip", -4.0, 0.7)
		if k >= 1.0:
			_ripple(at, 1.0)
			Noises.at(world, dir * level, "sink", -5.0, 1.15)
			node.queue_free()
			_fish.erase(one)
			continue
		var ahead := ground.way_at(dir * level, one[2])
		var climb := (1.0 - 2.0 * k) * 1.1
		var nose := (ahead + dir * climb).normalized()
		var up := (dir - nose * dir.dot(nose)).normalized()
		node.global_transform = Transform3D(Basis(nose.cross(up), up, -nose) * Basis(Vector3.UP, 0.25 * sin(k * 16.0)), dir * (level - 0.15 + 4.4 * k * (1.0 - k)))




func _frogs_hop(at: Vector2) -> void:
	for frog: Array in _frogs:
		if (frog[1] as Vector2).distance_to(at) < 2.3 and float(frog[2]) < 0.0:
			frog[2] = 0.0
			Noises.at(world, ground.spot(frog[1]), "croak", -3.0, randf_range(0.9, 1.25))


func _tell() -> void:
	var many := stone.jumps
	if many < 1:
		return
	var at := stone.at()
	var dir := ground.dir(at)
	ScorePop.show_at(self, dir * (float(world.planet.water_level) + 0.35), str(many), 1.7, 0.85)
	if _coins > 0:
		games.reward("stones", _coins)
	if many > record and many >= 3:
		record = many
		games.best("stones", "most", many)
		_show_record()
		_pile_hop = 0.0
		cat.play("cheer", 0.15)
		Sfx.play("sparkle", -6.0)
		world.player.girl.celebrate()
		games.reward("stones", clampi(many / 3, 1, 6))
	elif many >= 7:
		cat.play("clap", 0.15)
	if many >= 7 and games.noted("stones", "won") == 0:
		games.won("stones", ground.spot(Vector2(0.5, 1.1)))


# ------------------------------------------------------------ rings

func _ripple(at: Vector2, size: float) -> void:
	var one: Array = _rings[_next_ring]
	_next_ring = (_next_ring + 1) % _rings.size()
	var dir := ground.dir(at)
	one[0].global_transform = Transform3D(world.planet.upright_basis(dir, ground.dir(at + Vector2(0.0, -2.0))), dir * (float(world.planet.water_level) + float(world.planet.swell(dir)) + 0.025))
	one[0].visible = true
	one[2] = 0.0
	one[3] = size


## Where the stone will touch, and how soon: a ring that closes round it.
func _closing_ring() -> void:
	var show_it := phase == "flies" and stone.alive and stone.t < stone.takes + LATE
	_target.visible = show_it
	_closing.visible = show_it
	if not show_it:
		return
	var at := stone.lands()
	var dir := ground.dir(at)
	var frame := Transform3D(world.planet.upright_basis(dir, ground.dir(at + Vector2(0.0, -2.0))), dir * (float(world.planet.water_level) + float(world.planet.swell(dir)) + 0.04))
	var left := clampf((stone.takes - stone.t) / 0.6, 0.0, 1.0)
	var hit := stone.pressed != INF
	_target.global_transform = frame.scaled_local(Vector3.ONE * (0.27 if not hit else 0.34))
	_closing.global_transform = frame.scaled_local(Vector3.ONE * (0.27 + 0.95 * left))
	var color := Pal.WHITE[0] if hit else Pal.LEMON
	(_target.material_override as StandardMaterial3D).albedo_color = Color(color, 0.85 if hit else 0.45)
	(_closing.material_override as StandardMaterial3D).albedo_color = Color(color, 0.0 if hit else 0.9)


func _process(delta: float) -> void:
	for one: Array in _rings:
		if float(one[2]) > 1.5:
			continue
		one[2] += delta
		var k := float(one[2]) / 1.5
		if k >= 1.0:
			one[0].visible = false
			continue
		one[0].scale = Vector3.ONE * float(one[3]) * (0.12 + 1.0 * (1.0 - pow(1.0 - k, 2.2)))
		(one[1] as StandardMaterial3D).albedo_color.a = 0.85 * pow(1.0 - k, 1.4)
	if phase != "rest":
		_shot = _shot.interpolate_with(_wanted, 1.0 - exp(-(6.5 if phase == "flies" else 3.6) * delta))
	for frog: Array in _frogs:
		var dir := ground.dir(frog[1])
		var hop := 0.0
		var squash := 0.0
		if float(frog[2]) >= 0.0:
			frog[2] += delta
			var k := float(frog[2]) / 0.55
			if k >= 1.0:
				frog[2] = -1.0
			else:
				hop = 0.30 * sin(PI * k)
				squash = 0.16 * sin(TAU * k)
		var node: Node3D = frog[0]
		var level: float = world.planet.water_level + world.planet.swell(dir)
		node.global_transform = Transform3D(world.planet.upright_basis(dir, ground.dir(Vector2(0.0, -1.0) if hop == 0.0 else stone.at())), dir * (level + 0.012 + hop * 0.5))
		var big: float = [1.35, 1.1, 1.5, 1.2, 1.4][_frogs.find(frog)]
		node.scale = Vector3(big * (1.0 - squash * 0.5), big * (1.0 + squash), big * (1.0 - squash * 0.5))
	if _pile_hop >= 0.0:
		_pile_hop += delta
		_pile.scale = Vector3.ONE * (1.0 + 0.18 * exp(-_pile_hop * 5.0) * sin(_pile_hop * 24.0))
		if _pile_hop > 1.2:
			_pile_hop = -1.0
			_pile.scale = Vector3.ONE


# ------------------------------------------------------------ Lätty

func _mind_cat(delta: float) -> void:
	var player: CharacterBody3D = world.player
	var away := player.global_position.distance_to(ground.spot(Vector2.ZERO))
	_cat_time -= delta
	_cat_t += delta
	cat.watch_point = stone.node.global_position if phase == "flies" else (his.node.global_position if his.alive else player.global_position + player.global_position.normalized() * 0.7)
	if his.alive:
		_fly(his, delta)
	match _cat_acts:
		"":
			if phase == "rest" and away < 12.0 and _cat_time <= 0.0:
				_cat_acts = "up"
				_cat_t = 0.0
				cat.sitting = false
			elif not cat.is_busy():
				cat.linger(delta, Vector2(0.0, -6.0) if phase != "wait" else Vector2(0.0, 0.0), 0.8)
		"up":
			if cat.face(CAT_AT + Vector2(0.25, -4.0), delta) and _cat_t > 0.5:
				_cat_acts = "aim"
				_cat_t = 0.0
				cat.give(_stone_in_hand())
				cat.drawn = 0.0
				cat.play("aim", 0.2)
		"aim":
			cat.drawn = smoothstep(0.2, 0.7, _cat_t)
			if _cat_t > 0.85:
				cat.play("swing", 0.05)
				_cat_acts = "swing"
				_cat_t = 0.0
		"swing":
			if _cat_t >= 0.15:
				cat.give(null)
				_start(his, CAT_AT + Vector2(0.1, -0.3), Vector2(0.06, -1.0).normalized(), false)
				his.will = randi_range(2, 5)
				_cat_acts = ""
				_cat_time = randf_range(9.0, 14.0)
	cat.settle(delta)


# ------------------------------------------------------------ how she throws

static func _ease(t: float, from: float, to: float) -> float:
	return smoothstep(0.0, 1.0, clampf((t - from) / (to - from), 0.0, 1.0))


func _stand(t: float, _girl: Node3D) -> Dictionary:
	var breath := sin(t * 2.2) * 0.02
	var calm := [0.04, -0.04, 0.04, 0.04, 0.08 + breath, 0.06 - breath, 0.22, 0.22, 0.25, 0.25, 0.05, -0.02]
	match phase:
		"pick":
			# Down on her heels, one hand among the stones, and up again.
			var down := sin(PI * clampf(_t / PICKS, 0.0, 1.0))
			return {"pose": [0.15 + 1.25 * down, -0.1 + 1.15 * down, 1.75 * down, 1.85 * down, 0.4 * down, 1.0 * down, 0.35, 0.10, 0.4, 0.05, 0.06, -0.75 * down], "up": -0.185 * down, "head": Vector3(0.10 * down, 0.0, 0.0)}
		"wind", "flies", "sinks":
			# From the side, low: she twists back, steps in, and the arm whips through.
			var back := _ease(_t, 0.0, WINDS - 0.08) if phase == "wind" else 1.0
			var whip := _ease(_t, WINDS - 0.05, WINDS + 0.13) if phase == "wind" else 1.0
			var after := _ease(_t, 0.0, 0.22) if phase == "flies" else (1.0 if phase == "sinks" else 0.0)
			var home := _ease(_t, 0.35, 0.95) if phase == "flies" else (1.0 if phase == "sinks" else 0.0)
			var twist := lerpf(-0.95 * back, 0.55, whip)
			twist = lerpf(twist, 0.85, after)
			var arm := lerpf(-0.55 * back, 0.75, whip)
			arm = lerpf(arm, 1.25, after)
			var out := lerpf(0.25 + 0.85 * back, 0.65, whip)
			out = lerpf(out, 0.1, after)
			var low := back * (1.0 - 0.35 * after)
			var pose := [0.30 + 0.45 * low, -0.40 * low, 0.65 * low, 0.75 * low, 0.35 * back - 0.6 * whip, arm, 0.55 * back, out, 0.35, lerpf(0.75 * back, 0.05, whip), 0.05, -0.34 * low]
			for i in 12:
				pose[i] = lerpf(pose[i], calm[i], home)
			# She watches it go, up on her toes.
			var glad := clampf(stone.jumps * 0.12, 0.0, 1.0) * home
			pose[4] += 0.55 * glad
			pose[5] += 0.55 * glad
			pose[8] += 0.9 * glad
			pose[9] += 0.9 * glad
			return {"pose": pose, "up": lerpf(-0.075 * low, 0.0, home), "turn": Vector3(0.0, twist * (1.0 - home), 0.0), "head": Vector3(0.0, -twist * 0.7 * (1.0 - home), 0.0), "laugh": glad > 0.8}
	return {"pose": calm, "up": 0.0}


# ------------------------------------------------------------ the camera

func _behind() -> Transform3D:
	var from := ground.spot(Vector2(-0.70, 1.25), 1.30)
	return Transform3D(Basis(), from).looking_at(ground.spot(Vector2(-0.1, -4.0), 0.35), from.normalized())


## Low over the water, behind the stone.
func _follow() -> void:
	var at := stone.at()
	if stone.jumps == 0 and stone.t < 0.18:
		return
	var from := ground.spot(at - stone.way * 2.5 + stone.way.orthogonal() * (0.55 if stone.jumps > 0 else 0.95), 0.0)
	var level: float = world.planet.water_level
	from = from.normalized() * maxf(level + 1.3, from.length() + 1.1)
	var look := ground.dir(at + stone.way * 1.3) * (level + 0.12)
	_wanted = Transform3D(Basis(), from).looking_at(look, from.normalized())
