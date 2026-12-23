extends "res://scripts/home/room.gd"
## Leikkihuone: the toys, and the end of the slide. A cat that rocks, blocks that make a tower until it falls,
## a tent to hide in, an easel, a music box, a train over the doors and a house for the smallest cats.

const Props := preload("res://scripts/props.gd")
const Plush := preload("res://scripts/home/plush.gd")
const Slide := preload("res://scripts/home/slide.gd")
const ToyTrain := preload("res://scripts/home/toy_train.gd")

const WOOD := [Color("c79058"), Color("8f5f3d")]
const PALE := [Color("dcae76"), Color("a57d54")]
const CREAM := [Color("fbf0d2"), Color("d6c096")]
const CORAL := [Color("ea8a72"), Color("b75d50")]
const TEAL := [Color("66b5ab"), Color("3f8583")]
const GOLD := [Color("f4c95d"), Color("c3913c")]

const TOWER := Vector3(11.05, 0.0, 2.72)
const PICTURES := ["cat", "rocket", "flower", "fish", "boat", "hill", "moon", "bird"]
## What the music box plays: [how high, beats].
const TUNE := [[1.26, 1.0], [1.50, 1.0], [2.0, 2.0], [1.68, 1.0], [1.50, 1.0], [1.26, 2.0], [1.12, 1.0], [1.26, 1.0], [1.50, 1.0], [1.26, 1.0], [1.12, 2.0],
		[1.26, 1.0], [1.50, 1.0], [2.0, 1.0], [2.25, 1.0], [2.0, 2.0], [1.68, 1.0], [1.50, 1.0], [1.12, 1.0], [1.26, 1.0], [1.0, 3.0]]

var slide: Slide
var _rocker: Node3D
var _rocks: Node
var _swing := 0.03
var _blocks: Array[Node3D] = []
var _lying: Array[Transform3D] = []
var _stacked := 0
var _base := TOWER
var _moving: Array[Dictionary] = []
var _pictures: Array[Node3D] = []
var _shown := 0
var _drawing := false
var _lid: Node3D
var _dancer: Node3D
var _note := -1
var _next_note := 0.0
var _balloon: Node3D
var _planes: Node3D
var _train: ToyTrain
var _dolls: Array[Node3D] = []
var _doll_lamps: Node3D
var _time := 0.0


func _init() -> void:
	super()
	corners = Plan.LEIKKIHUONE
	high = 5.5
	walls_look = {"color": [Color("f8e6a2"), Color("d6b878")], "kind": 2, "figure": 4, "cell": 0.46, "a": [Color("fff6da"), Color("e2cd9a")], "b": [Color("fff6da"), Color("e2cd9a")],
			"dado": 0.85, "panel": [Color("d97b5c"), Color("a4564a")], "ceiling": [Color("f1e3c0"), Color("c2a883")]}
	floor_look = {"color": [Color("d6a873"), Color("9f744c")], "a": [Color("c99762"), Color("926842")], "kind": 0, "cell": 0.3, "turned": PI * 0.5}
	windows = [{"wall": 1, "u": -1.2, "wide": 1.6, "low": 0.75, "top": 2.3, "arch": 0.8, "deep": 0.4},
			{"wall": 1, "u": 1.6, "wide": 1.6, "low": 0.75, "top": 2.3, "arch": 0.8, "deep": 0.4}]


## The ceiling slopes: it is high where the slide comes out, and low at the back.
func ceiling_at(_x: float, z: float) -> float:
	return lerpf(5.5, 3.0, clampf((z + 1.4) / 7.2, 0.0, 1.0))


func furnish() -> void:
	slide = Slide.new()
	add_child(slide)
	slide.set_up(self)
	paint.group = STAYS
	slide.build(paint)
	await home.breathe()
	_build_rug()
	_build_rocker()
	_build_blocks()
	await home.breathe()
	_build_tent()
	_build_easel()
	await home.breathe()
	_build_music_box()
	_build_shelves()
	await home.breathe()
	_build_walls_things()
	_build_sky()
	for_sale("furn_train", Transform3D.IDENTITY, func(it: Node3D) -> void:
		_train = ToyTrain.new()
		it.add_child(_train)
		_train.set_up(self, Vector2(5.77, -1.23), Vector2(12.63, 5.63), 2.50)
		spot(on_wall(3, -1.02, 1.05, 0.05), "Vihellä", func(_who: Node) -> void: _train.whistle(), Vector2(0.2, 0.2), 1.0))
	paint.group = 2
	for_sale("furn_dollhouse", on_wall(2, 0.0, 0.33, 0.30), _dollhouse)
	await home.breathe()
	await _sell()


## What else she can buy for this room (scripts/home/goods/).
func _sell() -> void:
	sample_book(on_wall(3, 1.45, 1.50), Vector3(6.4, 1.9, 0.2), Vector3(12.0, 0.7, -1.3))
	paint.group = STAYS
	offer("furn_swing", on_floor(7.20, 4.05), preload("res://scripts/home/goods/garden_swing.gd"))
	await home.breathe()
	offer("furn_tea", on_floor(6.62, -0.30, 90.0), preload("res://scripts/home/goods/tea.gd"))
	await home.breathe()
	paint.group = STAYS
	offer("furn_hopscotch", on_floor(7.12, 2.0, -90.0), preload("res://scripts/home/goods/hopscotch.gd"))
	await home.breathe()
	offer("furn_mushroom", on_floor(12.36, 3.28, 90.0), preload("res://scripts/home/goods/mushroom.gd"))
	await home.breathe()
	paint.group = CEILING
	offer("furn_lanterns", on_floor(9.2, 3.0), preload("res://scripts/home/goods/lanterns.gd"))
	await home.breathe()


# ------------------------------------------------------------ on the floor

func _build_rug() -> void:
	paint.group = STAYS
	var at := on_floor(9.15, 3.45)
	Join.round_rug(paint, at, [[1.42, TEAL, 20], [1.24, CREAM], [1.16, CORAL], [0.72, CREAM], [0.64, GOLD]])
	paint.add(Paint.plate(Paint.star(5, 0.50, 0.24), 0.014, 0.004), at * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.040, 0.0)), CREAM)
	for k in 10:
		var a := k * TAU / 10.0
		paint.add(Paint.plate(Paint.round_edge(0.085, 14) if k % 2 == 0 else Paint.heart(0.19), 0.012, 0.003), at * Transform3D(Basis(Vector3.UP, -a - PI * 0.5) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(cos(a) * 0.94, 0.034, sin(a) * 0.94)), CREAM if k % 2 == 0 else Join.VELVET)
	# A ball, a top and three skittles that were left where they fell.
	var ball := Vector3(10.35, ground + 0.13, 4.55)
	paint.put(Paint.ball(0.13, 16, 10), ball, Join.VELVET)
	for k in 3:
		paint.add(Paint.hoop(0.128, 0.007, 22, 5), Transform3D(Basis.from_euler(Vector3(0.4, k * PI / 3.0, PI * 0.5)), ball), CREAM)
	for k in 3:
		var pin := Transform3D(Basis.from_euler(Vector3(PI * 0.5 if k == 1 else 0.0, 0.7 * k, 0.0)), Vector3(10.75 + 0.22 * k, ground + (0.045 if k == 1 else 0.0), 4.85 + 0.16 * (k % 2)))
		paint.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.032, 0.0), Vector2(0.046, 0.07), Vector2(0.040, 0.13), Vector2(0.018, 0.185), Vector2(0.030, 0.225), Vector2(0.0, 0.255)], 12), pin, CREAM)
		paint.add(Paint.hoop(0.026, 0.008, 12, 5), pin * Transform3D(Basis(), Vector3(0.0, 0.165, 0.0)), [Join.VELVET, TEAL, GOLD][k])


func _build_rocker() -> void:
	_rocker = Node3D.new()
	_rocker.transform = on_floor(6.16, 5.08, -140.0)
	add_child(_rocker)
	paint.group = STAYS
	note_loose(_rocker)
	put_clay(_rocker, "home_rocker")
	_rocks = Props.rest(_rocker, "sit", [[Vector3(0.0, 0.498, 0.06), 0.0]])
	_rocks.word = "Keinu"
	_rocks.sat.connect(func(_seat: int) -> void: home.space.player.girl.pose_as(_riding, 0.4))
	_rocks.rose.connect(func(_seat: int) -> void: home.space.player.girl.pose_as(Callable(), 0.25))
	ground_under(Vector2(0.44, 0.9), on_floor(6.16, 5.08, -140.0))
	solid(Vector3(0.40, 0.45, 0.72), on_floor(6.16, 5.08, -140.0))


func _riding(t: float, _girl: Node3D) -> Dictionary:
	var beat := sin(_time * 4.2)
	return {"pose": [1.30, 1.30, 1.15 - beat * 0.2, 1.15 - beat * 0.2, 1.15 + beat * 0.12, 1.15 + beat * 0.12, 0.06, 0.06, 0.35, 0.35, 0.0, 0.05 + beat * 0.07], "up": -0.29, "turn": Vector3.ZERO,
			"head": Vector3(-0.05 + beat * 0.08, 0.20 * sin(t * 0.5), 0.04 * sin(t * 0.9)), "laugh": t > 1.2 and sin(t * 0.7) > -0.2}


## Blocks with letters. One after the other goes on the tower; the last one is too many.
func _build_blocks() -> void:
	paint.group = STAYS
	Join.round_rug(paint, on_floor(TOWER.x, TOWER.z), [[0.60, CREAM, 16], [0.50, TEAL]])
	var letters := ["K", "I", "S", "S", "A", "T", "!"]
	var fronts := [Join.VELVET, GOLD, TEAL, CORAL, Pal.CLOTH["SKY"], Pal.CLOTH["LILAC"], Pal.LEAF]
	for k in 7:
		var a := k * TAU / 7.0 + 0.5
		var far := 0.52 + 0.20 * (k % 2)
		var up := 0.081
		if k == 6:
			a = 2.95
			far = 0.60
			up = 0.243
		var place := on_floor(TOWER.x + cos(a) * far, TOWER.z + sin(a) * far, rad_to_deg(0.7 * k), up)
		var one := Node3D.new()
		one.transform = place
		add_child(one)
		note_loose(one)
		part(func(p: Paint) -> void:
			p.add(Paint.block(Vector3(0.160, 0.160, 0.160), 0.018), Transform3D.IDENTITY, WOOD, 0.6)
			for side in 6:
				var face := Basis(Vector3.UP, side * PI * 0.5) if side < 4 else Basis(Vector3.RIGHT, PI * 0.5 * (1.0 if side == 4 else -1.0))
				p.add(Paint.plate(Paint.round_rect(0.126, 0.126, 0.02, 3), 0.010, 0.003), Transform3D(face, face.z * 0.079), CREAM)
				if side < 4:
					p.add(Paint.letters(letters[k], 0.095, 0.010), Transform3D(face, face.z * 0.087), fronts[k])
				else:
					p.add(Paint.plate(Paint.star(5, 0.046, 0.021), 0.008, 0.002), Transform3D(face, face.z * 0.086), fronts[k]), Transform3D.IDENTITY, one)
		_blocks.append(one)
		_lying.append(place)
	spot(on_floor(TOWER.x, TOWER.z, 0.0, 0.2), func() -> String: return "" if not _moving.is_empty() and _stacked == 0 else "Pinoa", _stack, Vector2(0.35, 0.35), 0.95)


func _stack(_who: Node) -> void:
	if _stacked >= _blocks.size() or (_stacked == 0 and not _moving.is_empty()):
		return
	var k := _stacked
	if k == 0:
		# Beside her, when she stands where it should rise.
		var her: Vector3 = global_transform.affine_inverse() * (home.space.player as Node3D).global_position
		var off := Vector2(TOWER.x - her.x, TOWER.z - her.z)
		_base = TOWER
		if off.length() < 0.45:
			off = off.normalized() * 0.45 if off.length() > 0.05 else Vector2(0.45, 0.0)
			_base = Vector3(her.x + off.x, TOWER.y, her.z + off.y)
	_stacked += 1
	var up := 0.081 + k * 0.161 + 0.022
	_toss(_blocks[k], on_floor(_base.x + 0.012 * sin(k * 2.1), _base.z + 0.012 * cos(k * 1.7), 9.0 * sin(k * 1.9), up), 0.30, 0.42)
	Sfx.play("pop", -8.0, 0.8 + 0.09 * k)
	if _stacked == _blocks.size():
		# ...and down they come.
		await get_tree().create_timer(1.15).timeout
		Sfx.play("squeak", -10.0, 0.8)
		for j in _blocks.size():
			_toss(_blocks[j], _lying[j], 0.10 + 0.05 * j, 0.62 + 0.03 * j, 0.25 + 0.03 * (_blocks.size() - j), 5.0 + j)
		await get_tree().create_timer(0.75).timeout
		for j in 3:
			Sfx.play("pop", -9.0, 0.55 + 0.08 * j)
			await get_tree().create_timer(0.09).timeout
		_stacked = 0


## `one` flies to `to` in a bow, `high` metres over the straight way; `tumbles`: it turns over on its way.
func _toss(one: Node3D, to: Transform3D, high: float, seconds: float, wait := 0.0, tumbles := 0.0) -> void:
	_moving = _moving.filter(func(it: Dictionary) -> bool: return it["one"] != one)
	_moving.append({"one": one, "from": one.transform, "to": to, "high": high, "quick": 1.0 / seconds, "part": -wait / seconds, "tumbles": tumbles})


func _move_things(delta: float) -> void:
	for it: Dictionary in _moving:
		it["part"] += delta * it["quick"]
		var part: float = clampf(it["part"], 0.0, 1.0)
		var soft := smoothstep(0.0, 1.0, part)
		var one: Node3D = it["one"]
		var at: Transform3D = (it["from"] as Transform3D).interpolate_with(it["to"], soft)
		at.origin.y = lerpf(it["from"].origin.y, it["to"].origin.y, soft if it["to"].origin.y > it["from"].origin.y else part * part) + sin(part * PI) * float(it["high"])
		if it["tumbles"] > 0.0:
			at.basis = at.basis * Basis(Vector3(1.0, 0.3, 0.6).normalized(), sin(part * PI * 0.5) * TAU if part < 1.0 else 0.0)
		one.transform = at
	_moving = _moving.filter(func(it: Dictionary) -> bool: return it["part"] < 1.0)


## A tent of blankets in the corner, with a light inside.
func _build_tent() -> void:
	paint.group = STAYS
	var at := on_floor(11.72, 4.72, -135.0)
	var tall := 1.36
	var half := 0.72
	var deep := 1.30
	var two := [CREAM, CORAL]
	for k in 7:
		var rows := []
		for j in 2:
			var z := -deep * 0.5 + (k + j) * deep / 7.0
			var row := []
			for i in 13:
				var t := i / 12.0 * 2.0 - 1.0
				var sag := 0.07 * sin(absf(t) * PI) + 0.02 * sin((k + j) * 2.6 + t * 6.0) * absf(t)
				row.append(at * Vector3(t * half - signf(t) * sag, tall * (1.0 - absf(t)) - sag * 0.8 + 0.01, z))
			rows.append(row)
		paint.skin(rows, two[k % 2], false, 0.0, true)
	# The poles, crossed over it, and its back.
	for z: float in [-deep * 0.5, deep * 0.5]:
		for side: float in [-1.0, 1.0]:
			paint.add(Paint.tube([Vector3(side * (half + 0.03), 0.0, z), Vector3(-side * 0.13, tall + 0.22, z)], [0.026, 0.020], 8, 1), at, WOOD)
	paint.add(Paint.tube([Vector3(0.0, tall + 0.01, -deep * 0.5 - 0.06), Vector3(0.0, tall + 0.01, deep * 0.5 + 0.10)], 0.022, 8, 1), at, WOOD)
	paint.add(Paint.plate([Vector2(-half + 0.05, 0.01), Vector2(half - 0.05, 0.01), Vector2(0.0, tall - 0.03)], 0.012, 0.003), at * Transform3D(Basis(), Vector3(0.0, 0.0, -deep * 0.5 + 0.02)), TEAL)
	paint.add(Paint.plate(Paint.star(5, 0.17, 0.08), 0.010, 0.002), at * Transform3D(Basis(), Vector3(0.0, 0.62, -deep * 0.5 + 0.032)), GOLD)
	for side: float in [-1.0, 1.0]:
		Join.lights(paint, at * Vector3(0.0, tall + 0.03, deep * 0.5 + 0.05), at * Vector3(side * (half + 0.02), 0.22, deep * 0.5 + 0.05), 0.05, 6)
	paint.add(Paint.plate(Paint.heart(0.17), 0.02, 0.006), at * Transform3D(Basis(), Vector3(0.0, tall + 0.12, deep * 0.5 + 0.03)), Join.VELVET)
	# Inside: a mattress, pillows, a lantern and an open book.
	paint.add(Paint.cushion(Vector3(1.12, 0.10, 1.10), 0.02, 0.035, 5), at * Transform3D(Basis(), Vector3(0.0, 0.05, -0.02)), Pal.CLOTH["SKY"])
	Join.pillow(paint, at * Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(-0.20, 0.23, -0.44)), 0.34, GOLD, "star")
	Join.pillow(paint, at * Transform3D(Basis.from_euler(Vector3(-0.35, -0.2, 0.0)), Vector3(0.18, 0.23, -0.42)), 0.32, Join.VELVET, "heart")
	for side: float in [-1.0, 1.0]:
		paint.add(Paint.cushion(Vector3(0.13, 0.024, 0.18), 0.006, 0.006, 2), at * Transform3D(Basis(Vector3.BACK, side * 0.16), Vector3(0.32 + side * 0.066, 0.122, 0.20)), Pal.WHITE)
	paint.add(Paint.ball(0.075, 12, 8), at * Transform3D(Basis(), Vector3(0.0, tall - 0.26, 0.05)), [Color("ffe6a0")])
	paint.add(Paint.tube([Vector3(0.0, tall - 0.19, 0.05), Vector3(0.0, tall, 0.05)], 0.004, 4, 1), at, Pal.DARK)
	note_loose(lamp(at * Vector3(0.0, 0.85, 0.15), Color(1.0, 0.80, 0.48), 0.6, 1.9), STAYS)
	var node := Node3D.new()
	node.transform = at
	add_child(node)
	var seat = Props.rest(node, "floor", [[Vector3(-0.05, 0.11, -0.12), 180.0]])
	# From behind the blankets would hide her: the camera looks in at the opening while she sits there.
	seat.sat.connect(func(_seat: int) -> void:
		home.space.rig.show_from(func() -> Transform3D:
			return Transform3D(Basis(), node.global_transform * Vector3(0.62, 1.02, 2.45)).looking_at(node.global_transform * Vector3(-0.02, 0.56, 0.0), node.global_basis.y.normalized()), 0.8))
	seat.rose.connect(func(_seat: int) -> void: home.space.rig.stop_showing())
	for side: float in [-1.0, 1.0]:
		solid(Vector3(0.10, 0.9, deep), at * Transform3D(Basis(Vector3.BACK, side * 0.42), Vector3(side * (half - 0.04), 0.0, 0.0)))
	solid(Vector3(1.2, 0.9, 0.08), at * Transform3D(Basis(), Vector3(0.0, 0.0, -deep * 0.5)))
	ground_under(Vector2(1.4, 1.3), at)


## The easel by the window: a new picture each time.
func _build_easel() -> void:
	paint.group = 1
	var at := on_wall(1, 0.20, 0.0, 0.62)
	for side: float in [-1.0, 1.0]:
		paint.add(Paint.bar([Vector3(side * 0.34, 0.0, 0.10), Vector3(side * 0.07, 1.24, -0.06)], 0.040, 0.030, Vector3.BACK, 0.008), at, WOOD, 0.7)
		paint.add(Paint.ball(0.026, 8, 5), at * Transform3D(Basis(), Vector3(side * 0.07, 1.25, -0.06)), Join.VELVET)
	paint.add(Paint.bar([Vector3(0.0, 0.0, -0.42), Vector3(0.0, 1.18, -0.09)], 0.036, 0.028, Vector3.BACK, 0.008), at, WOOD, 0.7)
	paint.add(Paint.block(Vector3(0.72, 0.035, 0.11), 0.010), at * Transform3D(Basis(), Vector3(0.0, 0.42, 0.105)), WOOD, 0.8)
	var sheet := at * Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0.0, 0.735, 0.055))
	paint.add(Paint.block(Vector3(0.70, 0.60, 0.022), 0.008), sheet, PALE, 0.6)
	paint.add(Paint.block(Vector3(0.635, 0.535, 0.006), 0.001), sheet * Transform3D(Basis(), Vector3(0.0, 0.0, 0.014)), Pal.WHITE)
	for k in 5:
		paint.add(Paint.drum(0.026, 0.026, 0.045, 10, 0.006), at * Transform3D(Basis(), Vector3(-0.26 + 0.13 * k, 0.438, 0.125)), [Join.VELVET, GOLD, Pal.LEAF, Pal.CLOTH["SKY"], Pal.CLOTH["LILAC"]][k])
	for k in PICTURES.size():
		var one := Node3D.new()
		one.transform = sheet * Transform3D(Basis(), Vector3(0.0, 0.0, 0.020))
		add_child(one)
		var what: String = PICTURES[k]
		part(func(p: Paint) -> void: Join.picture(p, Transform3D.IDENTITY, 0.56, 0.46, what, Pal.WHITE), Transform3D.IDENTITY, one, false)
		one.visible = k == 0
		note_loose(one)
		_pictures.append(one)
	_show_picture()
	# Her older ones hang behind it on a string.
	paint.add(Paint.tube([on_wall(1, -0.22, 2.28, 0.03).origin, on_wall(1, 0.20, 2.20, 0.03).origin, on_wall(1, 0.62, 2.28, 0.03).origin], 0.005, 4, 3), Transform3D.IDENTITY, CREAM)
	solid(Vector3(0.70, 1.1, 0.34), on_wall(1, 0.20, 0.0, 0.52))
	ground_under(Vector2(0.7, 0.5), on_wall(1, 0.20, 0.0, 0.52))
	paint.group = 1
	spot(on_wall(1, 0.20, 0.55, 0.85), "Piirrä", _draw, Vector2(0.3, 0.2), 1.0)


## (Pictures that are not shown must stay hidden when their wall comes back.)
func _show_picture() -> void:
	for k in _pictures.size():
		_loose = _loose.filter(func(it: Array) -> bool: return it[0] != _pictures[k])
		_pictures[k].visible = k == _shown and not is_gone(1)
	note_loose(_pictures[_shown], 1)


func _draw(who: Node) -> void:
	if _drawing or who.riding:
		return
	_drawing = true
	step_to(who, on_wall(1, 0.20, 0.0, 0.92))
	var pen := Node3D.new()
	var p := Paint.new()
	p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.011, 0.03), Vector2(0.011, 0.17), Vector2(0.0, 0.175)], 7), Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0.0, 0.10, 0.0)), Join.VELVET)
	pen.add_child(p.shown())
	who.girl.hold_thing(pen)
	Sfx.play("cloth", -16.0, 1.9)
	who.girl.pose_as(func(t: float, _girl: Node3D) -> Dictionary:
		var up := smoothstep(0.0, 0.3, t)
		return {"pose": [0.0, 0.0, 0.0, 0.0, 0.2, 1.55 * up + 0.22 * sin(t * 13.0) * up, 0.12, 0.10 + 0.24 * sin(t * 8.0) * up, 0.3, 0.35, 0.0, 0.0], "head": Vector3(-0.06, 0.12 * sin(t * 8.0), 0.10)}, 0.2)
	await get_tree().create_timer(0.75).timeout
	Sfx.play("cloth", -16.0, 2.2)
	await get_tree().create_timer(0.75).timeout
	_shown = (_shown + 1) % _pictures.size()
	_show_picture()
	who.girl.pose_as()
	who.girl.hold_thing(null)
	who.girl.celebrate()
	Sfx.play("sparkle", -10.0, 1.1)
	_drawing = false


# ------------------------------------------------------------ along the walls

func _build_music_box() -> void:
	# The toy chest under the window, with the music box on it.
	paint.group = 1
	var at := on_wall(1, -1.2)
	Join.cupboard(paint, at, 1.36, 0.42, 0.44, 1, TEAL, WOOD, true, true)
	paint.add(Paint.plate(Paint.heart(0.20), 0.022, 0.007), at * Transform3D(Basis(), Vector3(0.0, 0.215, 0.452)), GOLD)
	var top := at * Transform3D(Basis(), Vector3(0.0, 0.42, 0.0))
	ground_under(Vector2(1.36, 0.44), on_wall(1, -1.2, 0.0, 0.22))
	paint.group = 1
	solid(Vector3(1.38, 0.44, 0.46), on_wall(1, -1.2, 0.0, 0.23))
	Plush.bear(paint, top * Transform3D(Basis(Vector3.UP, PI - 0.35), Vector3(-0.47, 0.0, 0.20)), 0.36)
	var box := top * Transform3D(Basis(Vector3.UP, -0.12), Vector3(0.16, 0.0, 0.23))
	paint.add(Paint.block(Vector3(0.34, 0.13, 0.24), 0.016), box * Transform3D(Basis(), Vector3(0.0, 0.065, 0.0)), Join.VELVET)
	paint.add(Paint.block(Vector3(0.30, 0.012, 0.20), 0.003), box * Transform3D(Basis(), Vector3(0.0, 0.130, 0.0)), GOLD)
	for side: float in [-1.0, 1.0]:
		paint.add(Paint.ball(0.022, 8, 5), box * Transform3D(Basis.from_scale(Vector3(1.0, 0.7, 1.0)), Vector3(side * 0.145, 0.010, 0.10)), Join.BRASS)
		paint.add(Paint.plate(Paint.star(5, 0.034, 0.016), 0.008, 0.002), box * Transform3D(Basis(), Vector3(side * 0.09, 0.068, 0.122)), GOLD)
	paint.add(Paint.plate(Paint.heart(0.07), 0.010, 0.003), box * Transform3D(Basis(), Vector3(0.0, 0.066, 0.122)), GOLD)
	_lid = Node3D.new()
	_lid.transform = box * Transform3D(Basis(), Vector3(0.0, 0.135, -0.12))
	add_child(_lid)
	note_loose(_lid)
	part(func(p: Paint) -> void:
		p.add(Paint.block(Vector3(0.345, 0.030, 0.245), 0.010), Transform3D(Basis(), Vector3(0.0, 0.015, 0.12)), Join.VELVET)
		p.add(Paint.plate(Paint.round_rect(0.27, 0.18, 0.03, 4), 0.006, 0.001), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, -0.002, 0.12)), [Color("d8eef0"), Color("a9ccd4")]), Transform3D.IDENTITY, _lid)
	_dancer = Node3D.new()
	_dancer.transform = box * Transform3D(Basis(), Vector3(0.0, 0.136, 0.0))
	add_child(_dancer)
	note_loose(_dancer)
	part(func(p: Paint) -> void:
		p.add(Paint.tube([Vector3.ZERO, Vector3(0.0, 0.05, 0.0)], 0.006, 5, 1), Transform3D.IDENTITY, Join.BRASS)
		p.add(Paint.lathe([Vector2(0.0, 0.052), Vector2(0.075, 0.045), Vector2(0.080, 0.052), Vector2(0.024, 0.085), Vector2(0.030, 0.115), Vector2(0.0, 0.13)], 14), Transform3D.IDENTITY, [Color("f6b7c0"), Color("cf8493")])
		for side: float in [-1.0, 1.0]:
			p.add(Paint.tube([Vector3(side * 0.024, 0.108, 0.0), Vector3(side * 0.055, 0.145, 0.0), Vector3(side * 0.018, 0.205, 0.0)], 0.008, 5, 2), Transform3D.IDENTITY, [Color("e2a765"), Color("ae7445")])
		Join.clay(p, "home_cat_head", Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * 0.21), Vector3(0.0, 0.098, 0.0)), {"foot": [Color("e2a765"), Color("ae7445")]}), Transform3D.IDENTITY, _dancer)
	_dancer.visible = true
	spot(on_wall(1, -1.2, 0.5, 0.42), "Soittorasia", func(_who: Node) -> void:
		if _note < 0:
			Sfx.play("drawer", -14.0, 1.6)
			_note = 0
			_next_note = 0.55, Vector2(0.45, 0.2), 1.0)


func _build_shelves() -> void:
	# Low shelves between the stairs and the window: boxes in all colours, and friends on top.
	var at := on_wall(0, 2.42)
	paint.add(Paint.block(Vector3(1.80, 0.82, 0.02), 0.003), at * Transform3D(Basis(), Vector3(0.0, 0.42, 0.012)), Paint.tone(PALE, -0.15))
	for x: float in [-0.90, -0.30, 0.30, 0.90]:
		paint.add(Paint.block(Vector3(0.045, 0.84, 0.36), 0.012), at * Transform3D(Basis(), Vector3(x, 0.42, 0.185)), PALE, 0.7)
	for up: float in [0.05, 0.44, 0.84]:
		paint.add(Paint.block(Vector3(1.86, 0.036, 0.38), 0.011), at * Transform3D(Basis(), Vector3(0.0, up, 0.19)), PALE, 0.8)
	var boxes := [CORAL, GOLD, TEAL, Pal.CLOTH["SKY"], Pal.LEAF, Join.VELVET]
	for k in 6:
		if k == 4:
			continue
		var bin := at * Transform3D(Basis(), Vector3(-0.60 + 0.60 * (k % 3), 0.068 if k < 3 else 0.458, 0.20))
		paint.add(Paint.block(Vector3(0.50, 0.26, 0.31), 0.022), bin * Transform3D(Basis(), Vector3(0.0, 0.13, 0.0)), boxes[k])
		paint.add(Paint.plate(Paint.round_rect(0.17, 0.10, 0.03, 4), 0.012, 0.004), bin * Transform3D(Basis(), Vector3(0.0, 0.15, 0.156)), CREAM)
		paint.add(Paint.plate([Paint.star(5, 0.040, 0.018), Paint.heart(0.07), Paint.round_edge(0.034, 14), Paint.star(4, 0.045, 0.016), [], Paint.round_edge(0.038, 12, 6, 0.012)][k], 0.008, 0.002), bin * Transform3D(Basis(), Vector3(0.0, 0.15, 0.164)), boxes[k])
		if k in [1, 5]:
			for j in 4:
				paint.add(Paint.ball(0.062, 9, 6), bin * Transform3D(Basis(), Vector3(-0.16 + 0.105 * j, 0.26 + 0.02 * (j % 2), 0.02 * sin(j * 2.0))), [Join.VELVET, Pal.CLOTH["SKY"], GOLD, Pal.LEAF][j])
	Join.books(paint, at * Transform3D(Basis(), Vector3(0.0, 0.458, 0.05)), 0.50, 0.28, 31)
	Plush.bunny(paint, at * Transform3D(Basis(Vector3.UP, PI + 0.2), Vector3(-0.62, 0.858, 0.20)), 0.42)
	Plush.kitten(paint, at * Transform3D(Basis(Vector3.UP, PI - 0.1), Vector3(-0.20, 0.858, 0.20)), 0.34, {"wood": [Color("c9bfb2"), Color("938a80")], "mark": [Color("9b9188"), Color("6f675f")]}, GOLD)
	_robot(at * Transform3D(Basis(Vector3.UP, -0.2), Vector3(0.24, 0.858, 0.20)))
	_ring_toy(at * Transform3D(Basis(), Vector3(0.64, 0.858, 0.20)))
	ground_under(Vector2(1.8, 0.38), on_wall(0, 2.42, 0.0, 0.19))
	paint.group = 0
	solid(Vector3(1.88, 0.88, 0.40), on_wall(0, 2.42, 0.0, 0.20))
	# The low bench along the back: her things at both ends, and in the middle room for a house.
	at = on_wall(2, 0.0)
	Join.cupboard(paint, at, 3.10, 0.33, 0.56, 5, CREAM, PALE, true, false)
	for k in 5:
		paint.add(Paint.plate(Paint.round_edge(0.085, 18) if k % 2 == 0 else Paint.star(5, 0.10, 0.046), 0.014, 0.004), at * Transform3D(Basis(), Vector3((k - 2) * 0.605, 0.165, 0.578)), [CORAL, GOLD, TEAL, GOLD, CORAL][k])
	Plush.bear(paint, at * Transform3D(Basis(Vector3.UP, PI + 0.3), Vector3(-1.22, 0.33, 0.28)), 0.50)
	Plush.kitten(paint, at * Transform3D(Basis(Vector3.UP, PI - 0.35), Vector3(-0.84, 0.33, 0.30)), 0.30, {}, TEAL)
	Plush.bunny(paint, at * Transform3D(Basis(Vector3.UP, PI - 0.25), Vector3(1.24, 0.33, 0.26)), 0.46)
	paint.pour(Props.make("basket"), at * Transform3D(Basis(), Vector3(0.88, 0.33, 0.30)))
	for k in 5:
		paint.add(Paint.ball(0.060, 9, 6), at * Transform3D(Basis(), Vector3(0.88 + 0.075 * cos(k * 1.26), 0.52 + 0.012 * (k % 2), 0.30 + 0.075 * sin(k * 1.26))), [Join.VELVET, GOLD, TEAL, Pal.CLOTH["LILAC"], Pal.LEAF][k])
	ground_under(Vector2(3.1, 0.56), on_wall(2, 0.0, 0.0, 0.28))
	paint.group = 2
	solid(Vector3(3.12, 0.35, 0.58), on_wall(2, 0.0, 0.0, 0.29))


func _robot(at: Transform3D) -> void:
	var tin := [Color("9fb4bd"), Color("6d828f")]
	paint.add(Paint.block(Vector3(0.15, 0.15, 0.11), 0.018), at * Transform3D(Basis(), Vector3(0.0, 0.135, 0.0)), tin)
	paint.add(Paint.block(Vector3(0.12, 0.10, 0.10), 0.018), at * Transform3D(Basis(), Vector3(0.0, 0.275, 0.0)), Join.VELVET)
	paint.add(Paint.tube([Vector3(0.0, 0.32, 0.0), Vector3(0.0, 0.37, 0.0)], 0.005, 5, 1), at, tin)
	paint.add(Paint.ball(0.014, 7, 5), at * Transform3D(Basis(), Vector3(0.0, 0.375, 0.0)), GOLD)
	for side: float in [-1.0, 1.0]:
		paint.add(Paint.drum(0.020, 0.020, 0.012, 12, 0.003), at * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(side * 0.028, 0.285, 0.048)), CREAM)
		paint.add(Paint.ball(0.009, 6, 4), at * Transform3D(Basis(), Vector3(side * 0.028, 0.285, 0.061)), Pal.DARK)
		paint.add(Paint.tube([Vector3(side * 0.08, 0.18, 0.0), Vector3(side * 0.115, 0.14, 0.01), Vector3(side * 0.110, 0.09, 0.03)], 0.016, 7, 2), at, tin)
		paint.add(Paint.block(Vector3(0.052, 0.062, 0.085), 0.012), at * Transform3D(Basis(), Vector3(side * 0.040, 0.031, 0.010)), Join.VELVET)
	for k in 3:
		paint.add(Paint.ball(0.011, 7, 5), at * Transform3D(Basis(), Vector3(-0.036 + 0.036 * k, 0.150, 0.056)), [GOLD, TEAL, CORAL][k])


func _ring_toy(at: Transform3D) -> void:
	paint.add(Paint.drum(0.095, 0.095, 0.024, 16, 0.007), at, WOOD)
	for k in 5:
		paint.add(Paint.hoop(0.066 - 0.008 * k, 0.024 - 0.002 * k, 18, 8), at * Transform3D(Basis(), Vector3(0.0, 0.048 + 0.043 * k, 0.0)), [Join.VELVET, CORAL, GOLD, Pal.LEAF, Pal.CLOTH["SKY"]][k])
	paint.add(Paint.ball(0.026, 9, 6), at * Transform3D(Basis(), Vector3(0.0, 0.275, 0.0)), Join.VELVET)


func _build_walls_things() -> void:
	# Curtains for the two windows.
	paint.group = 1
	for u: float in [-1.2, 1.6]:
		curtains(func(p: Paint, cloth: Array, tie: Array) -> void: Join.curtains(p, on_wall(1, u, 2.40, 0.10), 2.16, 1.62, 0.32, cloth, tie), CORAL, CREAM)
		Join.valance(paint, on_wall(1, u, 2.40, 0.13), 2.10, 0.17, 9, CREAM, TEAL)
	# A long cat to measure oneself against: its paws are at her height.
	paint.group = 3
	var long := on_wall(3, -1.60, 0.0, 0.02)
	paint.add(Paint.plate(Paint.round_rect(0.24, 1.36, 0.10, 5), 0.022, 0.008), long * Transform3D(Basis(), Vector3(0.0, 0.78, 0.0)), [Color("e9a25c"), Color("b56f3f")])
	Join.clay(paint, "home_cat_head", long * Transform3D(Basis(Vector3.UP, PI).scaled(Vector3(0.95, 0.95, 0.30)), Vector3(0.0, 1.34, 0.02)), {"foot": [Color("e9a25c"), Color("b56f3f")]})
	for k in 12:
		var wide := 0.12 if k % 5 == 0 else 0.06
		paint.add(Paint.block(Vector3(wide, 0.012, 0.010), 0.003), long * Transform3D(Basis(), Vector3(-0.115 + wide * 0.5, 0.30 + k * 0.10, 0.013)), CREAM)
	paint.add(Paint.plate(Paint.heart(0.085), 0.010, 0.003), long * Transform3D(Basis(), Vector3(0.055, 1.0, 0.014)), Join.VELVET)
	paint.add(Paint.plate(Paint.heart(0.055), 0.010, 0.003), long * Transform3D(Basis(), Vector3(0.055, 0.82, 0.014)), GOLD)
	for side: float in [-1.0, 1.0]:
		paint.add(Paint.ball(0.055, 9, 6), long * Transform3D(Basis.from_scale(Vector3(1.0, 0.8, 0.8)), Vector3(side * 0.08, 0.08, 0.03)), CREAM)
	paint.add(Paint.tube([Vector3(0.10, 0.16, 0.01), Vector3(0.26, 0.20, 0.015), Vector3(0.30, 0.42, 0.015), Vector3(0.23, 0.52, 0.015)], [0.036, 0.038, 0.036, 0.030], 8, 3), long, [Color("e9a25c"), Color("b56f3f")])
	Join.picture(paint, on_wall(3, -2.36, 1.62, 0.02), 0.50, 0.40, "drawing", GOLD)
	Join.picture(paint, on_wall(3, -2.95, 1.40, 0.02), 0.36, 0.42, "rocket", TEAL)
	Join.picture(paint, on_wall(3, 2.35, 1.62, 0.02), 0.62, 0.50, "hill", CORAL)
	Join.picture(paint, on_wall(3, 1.84, 1.42, 0.02), 0.32, 0.38, "heart", CREAM)
	Join.picture(paint, on_wall(3, 3.05, 1.46, 0.02), 0.34, 0.34, "fish", GOLD)
	# A bench with a cushion under them.
	var at := on_wall(3, 2.35)
	paint.add(Paint.block(Vector3(1.50, 0.05, 0.38), 0.016), at * Transform3D(Basis(), Vector3(0.0, 0.265, 0.22)), WOOD, 0.9)
	for x: float in [-0.62, 0.62]:
		paint.add(Paint.block(Vector3(0.07, 0.25, 0.32), 0.016), at * Transform3D(Basis(), Vector3(x, 0.125, 0.22)), WOOD, 0.7)
	paint.add(Paint.cushion(Vector3(1.44, 0.06, 0.36), 0.010, 0.024, 4), at * Transform3D(Basis(), Vector3(0.0, 0.318, 0.22)), TEAL)
	Join.pillow(paint, at * Transform3D(Basis(Vector3.RIGHT, -0.20), Vector3(-0.50, 0.50, 0.10)), 0.32, GOLD, "cat")
	solid(Vector3(1.52, 0.34, 0.40), on_wall(3, 2.35, 0.0, 0.22))
	ground_under(Vector2(1.5, 0.38), on_wall(3, 2.35, 0.0, 0.22))
	paint.group = 3
	var node := Node3D.new()
	node.transform = on_wall(3, 2.35)
	add_child(node)
	Props.rest(node, "sit", [[Vector3(0.0, 0.345, 0.26), 180.0], [Vector3(0.45, 0.345, 0.26), 180.0]])
	Join.picture(paint, on_wall(2, -2.45, 1.45, 0.02), 0.56, 0.46, "cat", TEAL)
	Join.picture(paint, on_wall(2, 2.55, 1.52, 0.02), 0.44, 0.54, "flower", WOOD)
	perch(on_floor(11.75, 0.62, 100.0), {"work": "loaf", "also": ["wash", "sleep"]})
	perch(on_wall(3, 2.35 + 0.30, 0.345, 0.22) * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO), {"work": "sit", "also": ["loaf", "wash"]})


## What hangs from the high ceiling: a balloon with a passenger, paper planes and a lamp like the moon.
func _build_sky() -> void:
	paint.group = CEILING
	_balloon = Node3D.new()
	_balloon.position = Vector3(7.15, ground + 2.95, 0.75)
	add_child(_balloon)
	note_loose(_balloon)
	part(func(p: Paint) -> void:
		var skin := [Vector2(0.0, 0.0), Vector2(0.10, 0.0), Vector2(0.24, 0.20), Vector2(0.335, 0.44), Vector2(0.30, 0.68), Vector2(0.17, 0.84), Vector2(0.0, 0.89)]
		p.add(Paint.lathe(skin, 24), Transform3D(Basis(), Vector3(0.0, 0.22, 0.0)), CORAL)
		for k in 6:
			var line := []
			for j in range(1, 6):
				var a := k * TAU / 6.0
				line.append(Vector3(cos(a) * (skin[j].x + 0.002), 0.22 + skin[j].y, sin(a) * (skin[j].x + 0.002)))
			p.add(Paint.bar(line, [0.045, 0.10, 0.14, 0.12, 0.07], 0.012, Vector3(cos(k * TAU / 6.0), 0.15, sin(k * TAU / 6.0)), 0.004), Transform3D.IDENTITY, CREAM)
		p.add(Paint.hoop(0.337, 0.014, 26, 5), Transform3D(Basis(), Vector3(0.0, 0.66, 0.0)), GOLD)
		p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.085, 0.0), Vector2(0.105, 0.12), Vector2(0.090, 0.12), Vector2(0.075, 0.03), Vector2(0.0, 0.03)], 14), Transform3D.IDENTITY, WOOD)
		for k in 4:
			var a := k * TAU / 4.0 + 0.4
			p.add(Paint.tube([Vector3(cos(a) * 0.095, 0.11, sin(a) * 0.095), Vector3(cos(a) * 0.10, 0.24, sin(a) * 0.10)], 0.004, 4, 1), Transform3D.IDENTITY, Pal.DARK)
		Join.clay(p, "home_cat_head", Transform3D(Basis(Vector3.UP, 0.4).scaled(Vector3.ONE * 0.36), Vector3(0.0, 0.055, 0.0)), {"wood": [Color("f3e6cb"), Color("cdb491")], "mark": [Color("e2a765"), Color("ae7445")]})
		p.add(Paint.tube([Vector3(0.0, 1.10, 0.0), Vector3(0.0, 2.4, 0.0)], 0.004, 4, 1), Transform3D.IDENTITY, Pal.DARK), Transform3D.IDENTITY, _balloon)
	_planes = Node3D.new()
	_planes.position = Vector3(10.9, ground + 2.75, 3.4)
	add_child(_planes)
	note_loose(_planes)
	part(func(p: Paint) -> void:
		for k in 4:
			var a := k * TAU / 4.0
			var far := 0.62 + 0.12 * (k % 2)
			var fly := Transform3D(Basis(Vector3.UP, -a + PI) * Basis(Vector3.BACK, 0.25), Vector3(cos(a) * far, -0.16 * (k % 3), sin(a) * far))
			var skin: Array = [CREAM, Pal.CLOTH["SKY"], GOLD, CORAL][k]
			for side: float in [-1.0, 1.0]:
				p.add(Paint.plate([Vector2(0.0, 0.19), Vector2(0.0, -0.13), Vector2(side * 0.15, -0.13)], 0.008, 0.002), fly * Transform3D(Basis(Vector3.BACK, side * 0.15) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO), skin)
			p.add(Paint.plate([Vector2(0.13, 0.0), Vector2(-0.19, 0.0), Vector2(0.13, -0.075)], 0.008, 0.002), fly * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO), Paint.tone(skin, -0.1))
			p.add(Paint.tube([Vector3(cos(a) * far, -0.16 * (k % 3), sin(a) * far), Vector3(cos(a) * far * 0.9, 0.34, sin(a) * far * 0.9)], 0.003, 4, 1), Transform3D.IDENTITY, Pal.DARK)
			p.add(Paint.tube([Vector3(0.0, 0.40, 0.0), Vector3(cos(a) * far * 0.9, 0.34, sin(a) * far * 0.9)], 0.009, 5, 1), Transform3D.IDENTITY, WOOD)
		p.add(Paint.tube([Vector3(0.0, 0.40, 0.0), Vector3(0.0, 1.2, 0.0)], 0.004, 4, 1), Transform3D.IDENTITY, Pal.DARK), Transform3D.IDENTITY, _planes)
	for k in 2:
		var at: Vector3 = [Vector3(8.75, ground + 2.95, 3.6), Vector3(11.3, ground + 3.35, 0.7)][k]
		paint.add(Paint.tube([at + Vector3.UP * 0.2, at + Vector3.UP * (ceiling_at(at.x, at.z) - (at.y - ground))], 0.007, 5, 1), Transform3D.IDENTITY, Pal.DARK)
		paint.put(Paint.ball(0.24, 18, 11), at, [Color("fff0bf")])
		for j in 4:
			var a: float = [0.4, 1.9, 3.6, 5.0][j]
			paint.put(Paint.ball(0.05 + 0.012 * (j % 2), 10, 6), at + Vector3(cos(a) * 0.21, 0.08 * sin(j * 2.1), sin(a) * 0.21), [Color("f3dc98")], Vector3(0.0, 0.0, 0.0), Vector3(1.0, 1.0, 1.0))
		note_loose(lamp(at + Vector3.DOWN * 0.3, Color(1.0, 0.90, 0.70), 0.55, 5.0), CEILING)


# ------------------------------------------------------------ to buy: the house of the smallest cats

## The house itself (furniture.gd shows it in the shop too).
static func paint_dollhouse(p: Paint) -> void:
	var wide := 1.16
	var deep := 0.40
	var rose := [Color("f0a8a0"), Color("c47674")]
	var back := -deep * 0.5
	for up: float in [0.012, 0.42, 0.82]:
		p.add(Paint.block(Vector3(wide, 0.024, deep), 0.006), Transform3D(Basis(), Vector3(0.0, up, 0.0)), WOOD, 0.6)
	for x: float in [-1.0, 1.0]:
		p.add(Paint.block(Vector3(0.024, 0.82, deep), 0.006), Transform3D(Basis(), Vector3(x * (wide * 0.5 - 0.012), 0.41, 0.0)), rose)
	p.add(Paint.block(Vector3(0.018, 0.80, deep - 0.05), 0.004), Transform3D(Basis(), Vector3(0.06, 0.41, -0.02)), CREAM)
	for k in 4:
		p.add(Paint.block(Vector3(0.60 if k % 2 == 0 else 0.50, 0.385, 0.012), 0.002), Transform3D(Basis(), Vector3(-0.255 if k % 2 == 0 else 0.315, 0.218 + 0.40 * floorf(k / 2.0), back + 0.01)), [Pal.CLOTH["MINT"], [Color("f6d98a"), Color("cda75c")], Pal.CLOTH["SKY"], [Color("f3c9c0"), Color("cc9790")]][k])
	# The roof with its scales, and a chimney.
	for side: float in [-1.0, 1.0]:
		var roof := Transform3D(Basis(Vector3.BACK, -side * 0.62), Vector3(side * 0.31, 1.045, 0.0))
		p.add(Paint.block(Vector3(0.80, 0.026, deep + 0.08), 0.007), roof, TEAL)
		for k in 4:
			for j in 5:
				p.add(Paint.plate(Paint.round_edge(0.062, 10), 0.010, 0.003), roof * Transform3D(Basis(Vector3.UP, side * PI * 0.5) * Basis(Vector3.RIGHT, -PI * 0.5 - 0.10), Vector3(side * (0.30 - 0.19 * k), 0.018, -0.18 + 0.09 * j)), Paint.tone(TEAL, 0.08 * ((k + j) % 2) - 0.02))
	p.add(Paint.plate([Vector2(-0.56, 0.0), Vector2(0.56, 0.0), Vector2(0.0, 0.40)], 0.014, 0.003), Transform3D(Basis(), Vector3(0.0, 0.834, back + 0.012)), CREAM)
	p.add(Paint.block(Vector3(0.09, 0.24, 0.09), 0.010), Transform3D(Basis(), Vector3(-0.34, 1.16, -0.05)), CORAL)
	p.add(Paint.plate(Paint.heart(0.13), 0.02, 0.006), Transform3D(Basis(), Vector3(0.0, 1.25, deep * 0.5 + 0.02)), Join.VELVET)
	# Downstairs: a table that is laid, and a stove. Upstairs: a bed, and a tub.
	p.add(Paint.drum(0.075, 0.075, 0.014, 14, 0.004), Transform3D(Basis(), Vector3(-0.24, 0.115, 0.02)), WOOD)
	p.add(Paint.drum(0.012, 0.020, 0.095, 8, 0.0), Transform3D(Basis(), Vector3(-0.24, 0.024, 0.02)), WOOD)
	p.add(Paint.ball(0.022, 8, 5), Transform3D(Basis(), Vector3(-0.24, 0.140, 0.02)), Join.VELVET)
	for x: float in [-0.40, -0.08]:
		p.add(Paint.block(Vector3(0.062, 0.055, 0.062), 0.010), Transform3D(Basis(), Vector3(x, 0.052, 0.02)), GOLD)
		p.add(Paint.block(Vector3(0.014, 0.15, 0.062), 0.006), Transform3D(Basis(), Vector3(x + signf(x + 0.24) * 0.03, 0.10, 0.02)), GOLD)
	p.add(Paint.block(Vector3(0.14, 0.15, 0.12), 0.012), Transform3D(Basis(), Vector3(0.22, 0.10, -0.10)), CORAL)
	p.add(Paint.tube([Vector3(0.22, 0.17, -0.13), Vector3(0.22, 0.41, -0.13)], 0.012, 7, 1), Transform3D.IDENTITY, Pal.DARK)
	p.add(Paint.plate(Paint.round_edge(0.030, 12), 0.008, 0.002), Transform3D(Basis(), Vector3(0.22, 0.10, -0.038)), [Color("ffb350")])
	p.add(Paint.block(Vector3(0.10, 0.20, 0.10), 0.010), Transform3D(Basis(), Vector3(0.46, 0.125, -0.11)), Pal.CLOTH["SKY"])
	p.add(Paint.block(Vector3(0.26, 0.055, 0.15), 0.010), Transform3D(Basis(), Vector3(-0.36, 0.465, -0.05)), WOOD)
	p.add(Paint.cushion(Vector3(0.17, 0.040, 0.15), 0.008, 0.012, 3), Transform3D(Basis(), Vector3(-0.315, 0.505, -0.05)), Join.VELVET)
	p.add(Paint.cushion(Vector3(0.07, 0.035, 0.12), 0.008, 0.012, 3), Transform3D(Basis(), Vector3(-0.445, 0.508, -0.05)), CREAM)
	p.add(Paint.drum(0.10, 0.10, 0.008, 18, 0.002), Transform3D(Basis(), Vector3(-0.11, 0.434, 0.05)), GOLD)
	p.add(Paint.ball(0.075, 10, 6), Transform3D(Basis.from_scale(Vector3(1.25, 0.62, 0.8)), Vector3(0.34, 0.482, -0.04)), CREAM)
	for k in 4:
		p.add(Paint.ball(0.024, 7, 5), Transform3D(Basis(), Vector3(0.28 + 0.036 * k, 0.532, -0.04 + 0.012 * (k % 2))), Pal.WHITE)
	for k in 3:
		Join.picture(p, Transform3D(Basis(), Vector3([-0.24, 0.42, -0.10][k], [0.30, 0.66, 0.70][k], back + 0.022)), 0.09, 0.075, ["flower", "fish", "moon"][k], GOLD)


func _dollhouse(it: Node3D) -> void:
	part(paint_dollhouse, Transform3D.IDENTITY, it)
	_doll_lamps = Node3D.new()
	it.add_child(_doll_lamps)
	part(func(p: Paint) -> void:
		for place: Vector3 in [Vector3(-0.24, 0.375, 0.02), Vector3(0.32, 0.375, 0.0), Vector3(-0.24, 0.775, 0.0), Vector3(0.32, 0.775, 0.0)]:
			p.add(Paint.ball(0.024, 9, 6), Transform3D(Basis(), place), [Color("fff0b0")]), Transform3D.IDENTITY, _doll_lamps, false)
	lamp(Vector3(0.0, 0.45, 0.42), Color(1.0, 0.84, 0.55), 0.8, 1.2, _doll_lamps)
	for k in 3:
		var one := Node3D.new()
		one.position = [Vector3(-0.40, 0.080, 0.03), Vector3(0.06, 0.432, 0.09), Vector3(0.36, 0.024, 0.06)][k]
		it.add_child(one)
		var fur: Array = [[Color("e2a765"), Color("ae7445")], [Color("c9bfb2"), Color("938a80")], [Color("f3e6cb"), Color("cdb491")]][k]
		part(func(p: Paint) -> void:
			p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.042, 0.0), Vector2(0.036, 0.045), Vector2(0.018, 0.085), Vector2(0.0, 0.09)], 11), Transform3D.IDENTITY, [Join.VELVET, TEAL, GOLD][k])
			Join.clay(p, "home_cat_head", Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * 0.26), Vector3(0.0, 0.045, 0.0)), {"foot": fur, "wood": fur, "mark": Paint.tone(fur, -0.15)}), Transform3D.IDENTITY, one)
		_dolls.append(one)
	spot(it.transform * Transform3D(Basis(), Vector3(0.0, 0.3, 0.42)), "Leiki", _play_with_dolls, Vector2(0.55, 0.2), 1.05)


## The small cats change places, and somebody sees to the lamps.
func _play_with_dolls(_who: Node) -> void:
	if _moving.any(func(it: Dictionary) -> bool: return it["one"] in _dolls):
		return
	var places := [Vector3(-0.40, 0.080, 0.03), Vector3(0.06, 0.432, 0.09), Vector3(0.36, 0.024, 0.06), Vector3(-0.31, 0.525, -0.03), Vector3(0.34, 0.505, 0.0), Vector3(-0.08, 0.080, 0.03), Vector3(0.0, 0.834, 0.02)]
	places.shuffle()
	for k in _dolls.size():
		_toss(_dolls[k], Transform3D(Basis(Vector3.UP, randf_range(-0.5, 0.5)), places[k]), 0.16, 0.50, 0.13 * k)
		Sfx.play("pop", -11.0, 1.4 + 0.2 * k)
		await get_tree().create_timer(0.13).timeout
	_doll_lamps.visible = not _doll_lamps.visible
	Sfx.play("chime", -16.0, 1.3)


func _process(delta: float) -> void:
	_time += delta
	if _rocker != null:
		var rides: bool = _rocks != null and _rocks.in_use()
		_swing = move_toward(_swing, 0.20 if rides else 0.02, delta * (0.14 if rides else 0.05))
		_rocker.transform = on_floor(6.16, 5.08, -140.0) * Transform3D(Basis(Vector3.RIGHT, _swing * sin(_time * 4.2)), Vector3.ZERO)
	_move_things(delta)
	if _balloon != null:
		_balloon.position.y = ground + 2.95 + 0.07 * sin(_time * 0.7)
		_balloon.rotation = Vector3(0.03 * sin(_time * 0.9), _time * 0.16, 0.03 * sin(_time * 0.6 + 1.0))
	if _planes != null:
		_planes.rotation.y = _time * 0.30
	if _dancer != null:
		var plays := _note >= 0
		_lid.rotation.x = lerp_angle(_lid.rotation.x, -1.75 if plays else 0.0, minf(delta * 7.0, 1.0))
		_dancer.scale = Vector3.ONE * clampf(-_lid.rotation.x * 0.62, 0.001, 1.0)
		_dancer.rotation.y += delta * (2.6 if plays else 0.0)
		if plays:
			_next_note -= delta
			if _next_note <= 0.0:
				if _note >= TUNE.size():
					_note = -1
					Sfx.play("drawer", -16.0, 1.3)
				else:
					Sfx.play("bell", -13.0, TUNE[_note][0] * 3.0)
					_next_note += TUNE[_note][1] * 0.30
					_note += 1
