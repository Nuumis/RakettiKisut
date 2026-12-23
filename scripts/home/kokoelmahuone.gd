extends "res://scripts/home/room.gd"
## Kokoelmahuone: the gallery of all she has found, caught and won. At its end is a long aquarium where the
## fish swim that she has caught; one of each kind hangs on the wall as well.

const Props := preload("res://scripts/props.gd")
const Decor := preload("res://scripts/decor.gd")
const Items := preload("res://scripts/items.gd")
const Keepsakes := preload("res://scripts/home/goods/keepsakes.gd")
const Fishes := preload("res://scripts/fishes.gd")
const FishModels := preload("res://scripts/fish_models.gd")
const BUBBLE := preload("res://shaders/home_bubble.gdshader")
const GLASS := preload("res://shaders/home_glass.gdshader")
const Cases := preload("res://scripts/home/treasure_cases.gd")
const Treasures := preload("res://scripts/treasures.gd")

const WOOD := [Color("9a643f"), Color("6b432f")]
const PALE := [Color("c9955f"), Color("966642")]
const VELVET := [Color("a83442"), Color("742537")]
const CREAM := [Color("fbf0d2"), Color("d6c096")]
const SAND := [Color("f0d9a2"), Color("c9aa72")]

## The tank, in the frame of wall 3: half its width, its bottom, its top and its depth.
const TANK := {"half": 1.30, "low": 0.52, "top": 1.72, "deep": 0.66}
const SWIMMERS := 8
const BUBBLES := 14
## The fish on the wall: a board for each water, with so many places side by side, in rows that
## begin at this height. Every place is as big as PLACE.
const BOARDS := [[2.37, [["pond", 4], ["lake", 5], ["river", 4]]], [1.53, [["forest", 3], ["sea", 7], ["night", 3]]], [0.69, [["magic", 3], ["mars", 3], ["jungle", 3]]]]
const PLACE := Vector2(0.455, 0.350)
const BETWEEN := 0.15
## The lowest shelf for what she has to remember the planets by.
const KEEP_LOW := 1.06
## The middle of the treasure cases along wall 0.
const CASES := -1.10

var _tank: Node3D
var _swimmers: Array[Node3D] = []
var _plants: Array[Node3D] = []
var _bubbles: MultiMesh
var _light: OmniLight3D
var _lid: Node3D
var _on_wall: Array = ["nothing yet"]
var _cups := -1
var _keep: Node3D
var _kept: Array = [-1]
var _cup_shelf: Node3D
var _more_cups: Node3D
var _found: Array = ["nothing yet"]
var _cases: Cases
var _stale := false
var _throne: Node3D
var _has_crown := false
var _glints: Array[MeshInstance3D] = []
var _feed := 0.0
var _crumbs: Node3D
var _time := 0.0


func _init() -> void:
	super()
	corners = Plan.KOKOELMAHUONE
	high = 3.2
	walls_look = {"color": [Color("6f8f72"), Color("49634f")], "kind": 4, "cell": 0.3, "dado": 0.0, "ceiling": [Color("d9bd90"), Color("a78762")]}
	floor_look = {"color": [Color("a2683f"), Color("70442d")], "a": [Color("945c37"), Color("663c29")], "kind": 3, "cell": 0.14, "turned": PI * 0.25}


func furnish() -> void:
	_build_tank()
	await home.breathe()
	_build_fish_wall()
	_build_keepsakes()
	_build_cases()
	await home.breathe()
	_build_trophies()
	_build_middle()
	await _look_again()
	Game.changed.connect(_look_again)
	await home.breathe()
	await _sell()


## What else she can buy for this room (scripts/home/goods/).
func _sell() -> void:
	sample_book(on_wall(0, 0.81, 1.32), Vector3(-13.0, 1.9, -3.4), Vector3(-8.0, 1.1, -3.6))
	paint.group = STAYS
	offer("furn_knight", on_floor(-6.98, -3.80, 135.0), preload("res://scripts/home/goods/knight.gd"))
	await home.breathe()
	offer("furn_seabench", on_floor(-11.25, -2.52, 90.0), preload("res://scripts/home/goods/sea_bench.gd"))
	await home.breathe()


func caught() -> Array:
	return Items.FISH.keys().filter(func(id: String) -> bool: return int(Game.caught().get(id, 0)) > 0)


## The kinds that swim in the aquarium: those she has chosen (ui_tank.gd), or else the first eight she has caught.
func in_tank() -> Array:
	var kinds := caught()
	var chosen: Variant = Game.extra.get("tank", null)
	if chosen is Array:
		return (chosen as Array).filter(func(id: Variant) -> bool: return str(id) in kinds)
	return _swim_together(kinds)


func refill_tank() -> void:
	_let_swim(in_tank())


## What has come since the last time: fish, cups, treasures.
## (While the room is being built it takes its time; later all is done at once.)
func _look_again() -> void:
	if done and not home.space.player.indoors:
		_stale = true  # (she is outside: it is done when she comes home)
		return
	_stale = false
	var kinds := caught()
	if kinds != _on_wall:
		_on_wall = kinds
		await _hang_fish(kinds)
		refill_tank()
	var kept := Keepsakes.hers()
	if kept != _kept:
		_kept = kept
		_set_out(kept)
	var cups := int((Game.extra.get("fisher", {}) as Dictionary).get("cups", 0))
	if cups != _cups:
		_cups = cups
		_set_up_cups(cups)
	# (The village put up a statue on the day she found it: treasure/feast.gd.)
	if (Game.extra.get("statue") is Dictionary) != _has_crown:
		_crown_comes(not _has_crown)
	var found := Treasures.found()
	if found != _found:
		_found = found
		await _cases.show_found(home.breathe if not done else Callable())


# ------------------------------------------------------------ the aquarium

func _build_tank() -> void:
	var at := on_wall(3, 0.0)
	var half: float = TANK["half"]
	var low: float = TANK["low"]
	var top: float = TANK["top"]
	var deep: float = TANK["deep"]
	Join.cupboard(paint, at, half * 2.0 + 0.16, low - 0.04, deep + 0.06, 4, PALE, WOOD, true, false)
	for k in 4:
		paint.add(Paint.plate([Vector2(-0.10, 0.0), Vector2(-0.02, 0.055), Vector2(0.06, 0.045), Vector2(0.10, 0.0), Vector2(0.15, 0.05), Vector2(0.15, -0.05), Vector2(0.10, 0.0), Vector2(0.06, -0.045), Vector2(-0.02, -0.055)], 0.016, 0.004), at * Transform3D(Basis(), Vector3(-1.02 + k * 0.68, 0.24, deep + 0.078)), Join.BRASS)
	# Water behind glass: light above, dark below, with rocks far away.
	var rows := []
	for j in 5:
		var t := j / 4.0
		var row := []
		for i in 9:
			row.append(at * Vector3(-half + half * 2.0 * i / 8.0, lerpf(low, top, t), 0.03))
		rows.append(row)
	for j in 4:
		var shade := lerpf(-0.10, 0.18, j / 3.0)
		paint.skin([rows[j], rows[j + 1]], Paint.tone([Color("58b0c2"), Color("3d8ba6")], shade), false, 0.0, true)
	for side: float in [-1.0, 1.0]:
		paint.add(Paint.block(Vector3(0.012, top - low, deep - 0.04), 0.002), at * Transform3D(Basis(), Vector3(side * (half - 0.01), (low + top) * 0.5, deep * 0.5)), [Color("5fb4c4"), Color("4192aa")])
	for k in 7:
		var x := -1.10 + k * 0.37
		var tall := 0.20 + 0.20 * absf(sin(k * 1.9))
		paint.add(Paint.ball(0.20, 10, 7), at * Transform3D(Basis.from_scale(Vector3(1.2, tall / 0.20, 0.25)), Vector3(x, low + 0.02, 0.07)), [Color("4a96ab"), Color("357a94")])
	paint.add(Paint.block(Vector3(half * 2.0 - 0.02, 0.06, deep - 0.05), 0.010), at * Transform3D(Basis(), Vector3(0.0, low + 0.02, deep * 0.5)), SAND)
	for k in 22:
		paint.add(Paint.ball(0.026 + 0.014 * (k % 3), 8, 5), at * Transform3D(Basis.from_scale(Vector3(1.2, 0.7, 1.0)), Vector3(-1.2 + 2.4 * fposmod(k * 0.618, 1.0), low + 0.055, 0.12 + 0.44 * fposmod(k * 0.38, 1.0))), [SAND, [Color("d8b7a0"), Color("ab8674")], [Color("b9c4c0"), Color("8a9a9a")]][k % 3])
	# A castle for the small ones, corals, and a chest that opens now and then.
	var keep := at * Transform3D(Basis(Vector3.UP, 0.25), Vector3(0.70, low + 0.04, 0.26))
	var stone := [Color("e7c6b4"), Color("b78f86")]
	for side: float in [-1.0, 1.0]:
		paint.add(Paint.drum(0.085, 0.075, 0.36, 12, 0.010), keep * Transform3D(Basis(), Vector3(side * 0.17, 0.0, 0.0)), stone)
		paint.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.10, 0.0), Vector2(0.0, 0.17)], 12), keep * Transform3D(Basis(), Vector3(side * 0.17, 0.355, 0.0)), VELVET)
		paint.add(Paint.plate(Paint.round_edge(0.028, 10), 0.010, 0.002), keep * Transform3D(Basis(), Vector3(side * 0.17, 0.24, 0.080)), Paint.tone(stone, -0.30))
	paint.add(Paint.plate([Vector2(-0.10, 0.0), Vector2(-0.075, 0.0), Vector2(-0.07, 0.10), Vector2(0.0, 0.15), Vector2(0.07, 0.10), Vector2(0.075, 0.0), Vector2(0.10, 0.0), Vector2(0.10, 0.23), Vector2(-0.10, 0.23)], 0.09, 0.012), keep, stone)
	for k in 9:
		var root := at * Vector3(-0.95 + 0.05 * (k % 3), low + 0.04, 0.24 + 0.03 * (k / 3))
		var a := k * 0.7
		paint.add(Paint.tube([root, root + at.basis * Vector3(cos(a) * 0.06, 0.12, sin(a) * 0.03), root + at.basis * Vector3(cos(a) * 0.14, 0.20 + 0.03 * (k % 3), sin(a) * 0.07)], [0.022, 0.018, 0.024], 7, 2), Transform3D.IDENTITY, [Color("f08a7a"), Color("bd5b5e")])
	var chest := at * Transform3D(Basis(Vector3.UP, -0.3), Vector3(-0.22, low + 0.045, 0.36))
	paint.add(Paint.block(Vector3(0.20, 0.10, 0.13), 0.012), chest * Transform3D(Basis(), Vector3(0.0, 0.05, 0.0)), PALE, 0.7)
	for x: float in [-0.06, 0.06]:
		paint.add(Paint.block(Vector3(0.018, 0.104, 0.136), 0.004), chest * Transform3D(Basis(), Vector3(x, 0.05, 0.0)), Join.BRASS)
	for k in 6:
		paint.add(Paint.ball(0.022, 7, 5), chest * Transform3D(Basis(), Vector3(-0.055 + 0.022 * k, 0.102, 0.02 * sin(k * 2.0))), Join.BRASS)
	# Its frame.
	for up: float in [low - 0.005, top + 0.02]:
		paint.add(Paint.block(Vector3(half * 2.0 + 0.12, 0.07, 0.06), 0.016), at * Transform3D(Basis(), Vector3(0.0, up, deep)), WOOD, 0.8)
	for side: float in [-1.0, 1.0]:
		paint.add(Paint.block(Vector3(0.07, top - low + 0.09, 0.06), 0.016), at * Transform3D(Basis(), Vector3(side * (half + 0.025), (low + top) * 0.5, deep)), WOOD, 0.8)
		paint.add(Paint.block(Vector3(0.07, top - low + 0.09, deep), 0.016), at * Transform3D(Basis(), Vector3(side * (half + 0.03), (low + top) * 0.5, deep * 0.5)), WOOD, 0.8)
		paint.add(Paint.ball(0.055, 10, 7), at * Transform3D(Basis(), Vector3(side * (half + 0.02), top + 0.10, deep - 0.02)), Join.BRASS)
	paint.add(Paint.block(Vector3(half * 2.0 + 0.14, 0.05, deep + 0.04), 0.014), at * Transform3D(Basis(), Vector3(0.0, top + 0.055, deep * 0.5)), WOOD, 0.8)
	paint.add(Paint.block(Vector3(half * 2.0 - 0.3, 0.02, 0.20), 0.006), at * Transform3D(Basis(), Vector3(0.0, top - 0.01, deep * 0.5)), [Color("fff6cc")])
	ground_under(Vector2(half * 2.0, deep), on_wall(3, 0.0, 0.0, deep * 0.5))
	paint.group = 3
	solid(Vector3(half * 2.0 + 0.2, 1.8, deep + 0.08), on_wall(3, 0.0, 0.0, deep * 0.5))
	_tank = Node3D.new()
	_tank.transform = at
	add_child(_tank)
	note_loose(_tank, 3)
	var pane := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(half * 2.0, top - low)
	pane.mesh = quad
	pane.position = Vector3(0.0, (low + top) * 0.5, deep - 0.01)
	var clear := ShaderMaterial.new()
	clear.shader = GLASS
	pane.material_override = clear
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pane.sorting_offset = 1.0
	_tank.add_child(pane)
	# Weeds that sway, in two bunches.
	for k in 3:
		var bunch := Node3D.new()
		bunch.position = Vector3([-0.62, 0.22, 1.10][k], low + 0.05, [0.18, 0.16, 0.40][k])
		_tank.add_child(bunch)
		part(func(p: Paint) -> void:
			for j in 7:
				var a := j * 2.4
				var tall := 0.34 + 0.34 * fposmod(j * 0.618 + k * 0.3, 1.0)
				var line := []
				for i in 6:
					var t := i / 5.0
					line.append(Vector3(cos(a) * 0.05 + 0.030 * sin(t * 6.0 + j), tall * t, sin(a) * 0.04))
				p.add(Paint.bar(line, [0.020, 0.036, 0.042, 0.038, 0.028, 0.006], 0.007, Vector3(sin(a), 0.0, cos(a)), 0.002), Transform3D.IDENTITY, Paint.tone([[Color("5fae6e"), Color("3c8460")], [Color("8fbf5a"), Color("5f9150")], [Color("c97aa0"), Color("95547f")]][k], 0.06 * (j % 3 - 1))), Transform3D.IDENTITY, bunch, false)
		_plants.append(bunch)
	_lid = Node3D.new()
	_lid.transform = at.affine_inverse() * chest * Transform3D(Basis(), Vector3(0.0, 0.10, -0.065))
	_tank.add_child(_lid)
	part(func(p: Paint) -> void:
		p.add(Paint.drum(0.066, 0.066, 0.20, 14, 0.010), Transform3D(Basis(Vector3.BACK, PI * 0.5).scaled_local(Vector3(0.62, 1.0, 1.0)), Vector3(0.10, 0.004, 0.065)), PALE)
		for x: float in [-0.06, 0.06]:
			p.add(Paint.drum(0.069, 0.069, 0.018, 14, 0.003), Transform3D(Basis(Vector3.BACK, PI * 0.5).scaled_local(Vector3(0.62, 1.0, 1.0)), Vector3(x + 0.009, 0.004, 0.065)), Join.BRASS), Transform3D.IDENTITY, _lid, false)
	var one := Paint.new()
	one.add(Paint.ball(1.0, 12, 8), Transform3D.IDENTITY, CREAM)
	_bubbles = MultiMesh.new()
	_bubbles.transform_format = MultiMesh.TRANSFORM_3D
	_bubbles.mesh = one.mesh()
	_bubbles.instance_count = BUBBLES
	_bubbles.custom_aabb = AABB(Vector3(-half, low, 0.0), Vector3(half * 2.0, top - low, deep))
	var air := MultiMeshInstance3D.new()
	air.multimesh = _bubbles
	air.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var soap := ShaderMaterial.new()
	soap.shader = BUBBLE
	air.material_override = soap
	_tank.add_child(air)
	_crumbs = Node3D.new()
	_crumbs.visible = false
	_tank.add_child(_crumbs)
	part(func(p: Paint) -> void:
		for k in 14:
			p.add(Paint.ball(0.009, 5, 4), Transform3D(Basis(), Vector3(-0.30 + 0.60 * fposmod(k * 0.618, 1.0), 0.16 * fposmod(k * 0.37, 1.0), 0.30 + 0.16 * fposmod(k * 0.23, 1.0))), [Color("f08a3c"), Color("bb5a2c")]), Transform3D.IDENTITY, _crumbs, false)
	_light = lamp(at * Vector3(0.0, 1.25, deep + 0.55), Color(0.55, 0.88, 1.0), 0.55, 2.8)
	note_loose(_light, 3)
	# A little net on its corner: with that she chooses who swims in it.
	var net := at * Transform3D(Basis(Vector3.BACK, 0.10), Vector3(half - 0.20, low - 0.10, deep + 0.075))
	paint.group = 3
	paint.add(Paint.tube([Vector3(0.0, 0.02, 0.0), Vector3(0.0, -0.17, 0.0)], 0.010, 7, 2), net, WOOD)
	paint.add(Paint.hoop(0.075, 0.008, 18, 6), net * Transform3D(Basis(), Vector3(0.0, -0.245, 0.0)), Join.BRASS)
	paint.add(Paint.lathe([Vector2(0.0, -0.10), Vector2(0.035, -0.085), Vector2(0.060, -0.04), Vector2(0.072, 0.0), Vector2(0.066, 0.0), Vector2(0.0, -0.012)], 16), net * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5).scaled_local(Vector3(1.0, 0.6, 1.0)), Vector3(0.0, -0.245, 0.0)), [Color("8fd0c4"), Color("5c9a97")])
	paint.add(Paint.ball(0.014, 8, 5), net * Transform3D(Basis(), Vector3(0.0, 0.03, 0.0)), Join.BRASS)
	spot(on_wall(3, half - 0.20, 0.0, deep + 0.25), func() -> String: return "[E]  Valitse kalat" if not caught().is_empty() else "", func(_who: Node) -> void:
		home.space.rig.show_from(func() -> Transform3D:
			return Transform3D(Basis(), _tank.global_transform * Vector3(-0.45, 1.45, 3.1)).looking_at(_tank.global_transform * Vector3(-0.85, 1.12, 0.0), _tank.global_basis.y.normalized()), 0.7)
		Game.page_requested.emit("res://scripts/ui_tank.gd", {"room": self}), Vector2(0.22, 0.2), 0.95)
	spot(on_wall(3, -0.25, 0.0, deep + 0.25), "Ruoki kaloja", func(_who: Node) -> void:
		if _feed <= 0.0:
			_feed = 7.0
			Sfx.play("pop", -14.0, 1.8), Vector2(0.85, 0.2), 1.05)


## These swim in it; before she has caught any, two small ones that were always there.
func _let_swim(kinds: Array) -> void:
	for one in _swimmers:
		one.queue_free()
	_swimmers.clear()
	for k in (kinds.size() if not caught().is_empty() else 2):
		var one := Node3D.new()
		_tank.add_child(one)
		if k < kinds.size():
			# (The giants are small here, and the small ones a little bigger: all have room.)
			var fish: Node3D = FishModels.sized(kinds[k], clampf(FishModels.metres(kinds[k]) * 0.70, 0.22, 0.40))
			one.add_child(fish)
			fish.wiggle(0.9 + 0.25 * (k % 3))
		else:
			part(_small_fry.bind(k), Transform3D.IDENTITY, one, false)
		_swimmers.append(one)


## Which eight swim in the tank: from as many waters as there are, never a legend (they swim free).
func _swim_together(kinds: Array) -> Array:
	var who := []
	for round_ in 8:
		for leaf: Array in Fishes.LEAVES:
			var hers := Fishes.page(leaf[0]).filter(func(id: String) -> bool: return id in kinds and int(Fishes.FISHES[id]["rare"]) < 3)
			if round_ < hers.size() and who.size() < SWIMMERS:
				who.append(hers[hers.size() - 1 - round_])
	return who


static func _size_of(thing: Node3D) -> float:
	return _box_of(thing).get_longest_axis_size()


static func _box_of(thing: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for it: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
		var at := Transform3D.IDENTITY
		var up: Node = it
		while up != thing and up is Node3D:
			at = (up as Node3D).transform * at
			up = up.get_parent()
		var box := at * it.get_aabb()
		out = box if first else out.merge(box)
		first = false
	return thing.transform * out


func _small_fry(p: Paint, k: int) -> void:
	var skin: Array = [[Color("ffb347"), Color("d9793a")], [Color("7fd0e0"), Color("4c9bbd")]][k % 2]
	p.add(Paint.ball(0.055, 12, 8), Transform3D(Basis.from_scale(Vector3(0.5, 0.85, 1.35)), Vector3.ZERO), skin)
	p.add(Paint.plate([Vector2(0.0, 0.0), Vector2(0.065, 0.045), Vector2(0.050, 0.0), Vector2(0.065, -0.045)], 0.010, 0.003), Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(0.0, 0.0, 0.060)), Paint.tone(skin, 0.10))
	p.add(Paint.plate([Vector2(-0.03, 0.0), Vector2(0.035, 0.0), Vector2(0.045, 0.035), Vector2(0.0, 0.030)], 0.008, 0.002), Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(0.0, 0.040, 0.0)), Paint.tone(skin, 0.10))
	for side: float in [-1.0, 1.0]:
		p.add(Paint.ball(0.009, 7, 5), Transform3D(Basis(), Vector3(side * 0.022, 0.010, -0.050)), Pal.DARK)


# ------------------------------------------------------------ the wall of fish

## Where each board hangs, in the frame of the wall: [water, middle, places in a row, rows].
func _boards() -> Array:
	var all := []
	for line: Array in BOARDS:
		var wide := -BETWEEN
		for board: Array in line[1]:
			wide += int(board[1]) * PLACE.x + BETWEEN
		var x := -wide * 0.5
		for board: Array in line[1]:
			var own := int(board[1]) * PLACE.x
			all.append([board[0], Vector3(x + own * 0.5, float(line[0]), 0.0), int(board[1]), ceili(float(Fishes.page(board[0]).size()) / int(board[1]))])
			x += own + BETWEEN
	return all


static func _place(board: Array, k: int) -> Vector3:
	var many := int(board[2])
	return (board[1] as Vector3) + Vector3((k % many - (many - 1) * 0.5) * PLACE.x, ((int(board[3]) - 1) * 0.5 - floori(float(k) / many)) * PLACE.y, 0.0)


## A board in the colours of each water. Every fish has its place there: a hollow until it comes.
func _build_fish_wall() -> void:
	paint.group = 2
	var at := on_wall(2, 0.0, 0.0, 0.0)
	home._fish_wall = Node3D.new()
	home._fish_wall.transform = at
	add_child(home._fish_wall)
	note_loose(home._fish_wall, 2)
	for board: Array in _boards():
		var size := Vector2(int(board[2]) * PLACE.x, int(board[3]) * PLACE.y)
		var middle: Vector3 = board[1]
		var colors := [Color(String(Fishes.WATER_PAINT[board[0]][0])), Color(String(Fishes.WATER_PAINT[board[0]][1]))]
		paint.add(Paint.plate(Paint.round_rect(size.x + 0.09, size.y + 0.09, 0.07, 4), 0.036, 0.012), at * Transform3D(Basis(), middle + Vector3(0.0, 0.0, 0.019)), WOOD, 0.8)
		paint.add(Paint.plate(Paint.round_rect(size.x + 0.02, size.y + 0.02, 0.045, 4), 0.008, 0.002), at * Transform3D(Basis(), middle + Vector3(0.0, 0.0, 0.039)), colors)
		for side: float in [-1.0, 1.0]:
			paint.add(Paint.ball(0.016, 8, 5), at * Transform3D(Basis(), middle + Vector3(side * (size.x * 0.5 + 0.027), size.y * 0.5 + 0.027, 0.038)), Join.BRASS)
		var ids: Array = Fishes.page(board[0])
		for k in ids.size():
			var legend := int(Fishes.FISHES[ids[k]]["rare"]) == 3
			var place := at * Transform3D(Basis(), _place(board, k))
			if legend:
				paint.add(Paint.plate(Paint.round_rect(PLACE.x - 0.020, PLACE.y - 0.020, 0.055, 4), 0.012, 0.004), place * Transform3D(Basis(), Vector3(0.0, 0.0, 0.046)), Join.BRASS)
			paint.add(Paint.plate(Paint.round_rect(PLACE.x - 0.045, PLACE.y - 0.045, 0.045, 4), 0.006, 0.002), place * Transform3D(Basis(), Vector3(0.0, 0.0, 0.053 if legend else 0.044)), Paint.tone(colors, 0.16))
	# Little lamps over the uppermost row.
	for k in 4:
		var x := (k - 1.5) * 1.60
		paint.add(Paint.tube([at * Vector3(x, 2.88, 0.0), at * Vector3(x, 2.96, 0.14), at * Vector3(x, 2.92, 0.26)], 0.012, 6, 3), Transform3D.IDENTITY, Join.BRASS)
		paint.add(Paint.lathe([Vector2(0.0, 0.05), Vector2(0.030, 0.05), Vector2(0.075, -0.03), Vector2(0.060, -0.03), Vector2(0.0, 0.03)], 12), at * Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(x, 2.89, 0.27)), Join.BRASS)
		paint.add(Paint.ball(0.036, 9, 6), at * Transform3D(Basis(), Vector3(x, 2.865, 0.26)), [Color("fff0b8")])
	for x: float in [-1.6, 1.6]:
		note_loose(lamp(at * Vector3(x, 2.35, 0.75), Color(1.0, 0.86, 0.62), 0.5, 2.8), 2)


## The fish she has caught hang on their places; of the others there is only a shape.
func _hang_fish(kinds: Array) -> void:
	for child in home._fish_wall.get_children():
		child.queue_free()
	for board: Array in _boards():
		if not done:
			await home.breathe()
		var hollow := Color(String(Fishes.WATER_PAINT[board[0]][0])).lerp(Color(String(Fishes.WATER_PAINT[board[0]][1])), 0.75)
		var ids: Array = Fishes.page(board[0])
		for k in ids.size():
			var got: bool = ids[k] in kinds
			var fish := FishModels.portrait(ids[k], PLACE - Vector2(0.085, 0.085), "" if got else "shape")
			fish.position = _place(board, k) + Vector3(0.0, 0.0, 0.115 if got else 0.060)
			if got:
				fish.set_meta("plaque", true)
			else:
				# As flat as a drawing.
				fish.scale.z = 0.02
				var skin: MeshInstance3D = (fish.get_child(0) as Node3D).get("skin")
				skin.material_override = skin.material_override.duplicate()
				FishModels.tint(skin.material_override, hollow)
			home._fish_wall.add_child(fish)


# ------------------------------------------------------------ what she has to remember the planets by

## Three shelves over the steps of the winners, with a small foot for each planet (goods/keepsakes.gd).
func _build_keepsakes() -> void:
	paint.group = 0
	for k in 3:
		Join.shelf(paint, on_wall(0, 1.95, KEEP_LOW + 0.45 * k), 1.56, 0.25, WOOD)
	for k in Keepsakes.STORIES.size():
		paint.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.125, 0.0), Vector2(0.120, 0.020), Vector2(0.108, 0.028), Vector2(0.0, 0.028)], 20), _keepsake_place(k), PALE, 0.6)
	_keep = Node3D.new()
	add_child(_keep)
	note_loose(_keep, 0)


func _keepsake_place(k: int) -> Transform3D:
	return on_wall(0, 1.95 + (k % 4 - 1.5) * 0.375, KEEP_LOW + 0.016 + 0.45 * (k / 4), 0.135)


func _set_out(which: Array) -> void:
	for child in _keep.get_children():
		child.queue_free()
	if which.is_empty():
		return
	part(func(p: Paint) -> void:
		for k: int in which:
			p.group = 0
			p.take(Keepsakes.paint.bind(k), _keepsake_place(k) * Transform3D(Basis(Vector3.UP, 0.35 if k in [1, 2, 3, 4, 5] else 0.0), Vector3(0.0, 0.028, 0.0))), Transform3D.IDENTITY, _keep)


# ------------------------------------------------------------ treasures and cups

## Five cases side by side, one for each family (treasure_cases.gd).
func _build_cases() -> void:
	paint.group = 0
	var at := on_wall(0, CASES)
	Cases.build(paint, at)
	_cases = Cases.new()
	_cases.room = self
	_cases.transform = at
	add_child(_cases)
	note_loose(_cases, 0)
	ground_under(Vector2(Cases.WIDE, 0.38), on_wall(0, CASES, 0.0, 0.19))
	paint.group = 0
	solid(Vector3(Cases.WIDE + 0.08, 2.5, 0.40), on_wall(0, CASES, 0.0, 0.20))
	note_loose(lamp(at * Vector3(-0.75, 2.05, 1.0), Color(1.0, 0.88, 0.66), 0.5, 2.5), 0)
	note_loose(lamp(at * Vector3(0.75, 2.05, 1.0), Color(1.0, 0.88, 0.66), 0.5, 2.5), 0)
	for family: String in Cases.ORDER:
		spot(on_wall(0, CASES + Cases.middle_of(family), 0.0, 0.62), "[E]  Katso aarteita", func(who: Node) -> void: _look_at_treasures(who, family), Vector2(0.30, 0.22), 0.8)


func _look_at_treasures(_who: Node, family: String) -> void:
	Game.page_requested.emit("res://scripts/ui_cases.gd", {"room": self, "cases": _cases, "family": family})


## The cups of the fishing contests, on steps like those of the winners.
func _build_trophies() -> void:
	paint.group = 0
	var at := on_wall(0, 1.95)
	for k in 3:
		var tall: float = [0.34, 0.50, 0.24][k]
		paint.add(Paint.block(Vector3(0.52, tall, 0.46), 0.018), at * Transform3D(Basis(), Vector3((k - 1) * 0.53, tall * 0.5, 0.26)), [PALE, CREAM, PALE][k], 0.5)
		paint.add(Paint.letters(["2", "1", "3"][k], 0.17, 0.014), at * Transform3D(Basis(), Vector3((k - 1) * 0.53, tall * 0.5, 0.496)), VELVET)
	# The later ones stand in a row over the aquarium, where one sees them from the door.
	paint.group = 3
	Join.shelf(paint, on_wall(3, 0.0, 2.20), 2.90, 0.24, WOOD)
	paint.group = 0
	_cup_shelf = Node3D.new()
	_cup_shelf.transform = at
	add_child(_cup_shelf)
	note_loose(_cup_shelf, 0)
	_more_cups = Node3D.new()
	_more_cups.transform = on_wall(3, 0.0, 2.218, 0.125)
	add_child(_more_cups)
	note_loose(_more_cups, 3)
	ground_under(Vector2(1.6, 0.46), on_wall(0, 1.95, 0.0, 0.26))
	paint.group = 0
	solid(Vector3(1.60, 0.52, 0.48), on_wall(0, 1.95, 0.0, 0.26))


func _set_up_cups(count: int) -> void:
	for child in _cup_shelf.get_children():
		child.queue_free()
	for child in _more_cups.get_children():
		child.queue_free()
	if count <= 0:
		return
	_cups_on(_cup_shelf, 0, 0, mini(count, 3))
	if count > 3:
		_cups_on(_more_cups, 3, 3, mini(count, 12))


func _cups_on(shelf: Node3D, wall: int, first: int, end: int) -> void:
	part(func(p: Paint) -> void:
		p.group = wall
		for k in range(first, end):
			var at := Transform3D(Basis(), Vector3([0.0, -0.53, 0.53][k], [0.50, 0.34, 0.24][k], 0.26)) if k < 3 else Transform3D(Basis.from_scale(Vector3.ONE * (0.92 if k % 2 == 1 else 0.76)), Vector3(ceilf((k - 3) * 0.5) * 0.31 * (1.0 if k % 2 == 1 else -1.0), 0.0, 0.0))
			var metal: Array = [Join.BRASS, [Color("d9dee2"), Color("9aa5b1")], [Color("d9935f"), Color("a3633f")]][k % 3]
			p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.085, 0.0), Vector2(0.080, 0.035), Vector2(0.030, 0.055), Vector2(0.022, 0.12), Vector2(0.060, 0.155), Vector2(0.112, 0.22), Vector2(0.125, 0.32), Vector2(0.112, 0.32), Vector2(0.09, 0.23), Vector2(0.0, 0.19)], 18), at, metal)
			for side: float in [-1.0, 1.0]:
				p.add(Paint.tube([Vector3(side * 0.115, 0.29, 0.0), Vector3(side * 0.175, 0.275, 0.0), Vector3(side * 0.165, 0.20, 0.0), Vector3(side * 0.085, 0.175, 0.0)], 0.012, 6, 3), at, metal)
			p.add(Paint.plate(Paint.star(5, 0.046, 0.021), 0.012, 0.003), at * Transform3D(Basis(), Vector3(0.0, 0.245, 0.116)), VELVET), Transform3D.IDENTITY, shelf, false)


# ------------------------------------------------------------ the middle

func _build_middle() -> void:
	paint.group = STAYS
	Join.runner(paint, on_floor(-9.75, -2.52, 90.0), 1.30, 5.2, VELVET, Join.BRASS)
	for k in 5:
		paint.add(Paint.plate(Paint.star(4, 0.22, 0.10), 0.010, 0.002), on_floor(-11.75 + k * 1.0, -2.52, 45.0) * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.030, 0.0)), Join.GOLD_CLOTH)
	# A round seat of velvet, as in old museums.
	var at := on_floor(-9.95, -2.52)
	paint.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.46, 0.0), Vector2(0.47, 0.15), Vector2(0.0, 0.15)], 24), at, WOOD)
	paint.add(Paint.lathe([Vector2(0.0, 0.15), Vector2(0.49, 0.15), Vector2(0.525, 0.20), Vector2(0.51, 0.27), Vector2(0.44, 0.298), Vector2(0.0, 0.30)], 26), at, VELVET)
	# (Low, so that nothing stands between the camera and her when she looks at the fish.)
	paint.add(Paint.lathe([Vector2(0.0, 0.29), Vector2(0.235, 0.29), Vector2(0.205, 0.40), Vector2(0.155, 0.52), Vector2(0.135, 0.545), Vector2(0.0, 0.555)], 22), at, VELVET)
	_build_throne(at)
	for k in 8:
		var a := (k + 0.5) * TAU / 8.0
		paint.add(Paint.ball(0.013, 7, 5), at * Transform3D(Basis(), Vector3(cos(a) * 0.186, 0.45, sin(a) * 0.186)), Join.BRASS)
	for k in 12:
		var a := k * TAU / 12.0
		paint.add(Paint.ball(0.017, 7, 5), at * Transform3D(Basis(), Vector3(cos(a) * 0.522, 0.215, sin(a) * 0.522)), Join.BRASS)
	solid_round(0.44, 0.28, at.origin)
	solid_round(0.17, 0.60, at.origin)
	ground_under(Vector2(1.0, 1.0), at)
	var node := Node3D.new()
	node.transform = at
	add_child(node)
	var seats := []
	for k in 4:
		var a := k * PI * 0.5
		seats.append([Vector3(-sin(a) * 0.36, 0.302, -cos(a) * 0.36), rad_to_deg(a)])
	Props.rest(node, "sit", seats)
	# A lectern by the door with the book of fishes on it.
	paint.group = 2
	var desk := on_wall(2, -2.82, 0.0, 0.42) * Transform3D(Basis(Vector3.UP, 0.35), Vector3.ZERO)
	paint.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.19, 0.0), Vector2(0.17, 0.05), Vector2(0.045, 0.09), Vector2(0.038, 0.52), Vector2(0.075, 0.60), Vector2(0.0, 0.62)], 14), desk, WOOD)
	var slope := desk * Transform3D(Basis(Vector3.RIGHT, 0.55), Vector3(0.0, 0.65, 0.0))
	paint.add(Paint.block(Vector3(0.54, 0.035, 0.38), 0.012), slope, WOOD, 0.8)
	for side: float in [-1.0, 1.0]:
		paint.add(Paint.cushion(Vector3(0.225, 0.036, 0.30), 0.012, 0.008, 3), slope * Transform3D(Basis(Vector3.BACK, side * 0.08), Vector3(side * 0.112, 0.038, -0.01)), Pal.WHITE)
		for k in 3:
			paint.add(Paint.block(Vector3(0.13, 0.004, 0.012), 0.001), slope * Transform3D(Basis(Vector3.BACK, side * 0.08), Vector3(side * 0.112, 0.063, 0.045 + 0.035 * k)), Paint.tone(CREAM, -0.3))
	Join.picture(paint, slope * Transform3D(Basis(Vector3.BACK, 0.08) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.112, 0.062, -0.075)), 0.14, 0.09, "fish", Pal.WHITE)
	paint.add(Paint.bar([slope * Vector3(0.02, 0.058, -0.16), slope * Vector3(0.02, 0.060, 0.10), slope * Vector3(0.03, 0.02, 0.21), slope * Vector3(0.03, -0.08, 0.22)], 0.022, 0.005, slope.basis.y, 0.001), Transform3D.IDENTITY, Join.VELVET)
	solid_round(0.18, 0.7, desk.origin)
	ground_under(Vector2(0.36, 0.36), desk)
	spot(desk * Transform3D(Basis(), Vector3(0.0, 0.5, 0.25)), "Kalakirja", func(_who: Node) -> void:
		var hud := get_tree().root.find_child("Hud", true, false)
		if hud != null:
			hud.open_book(), Vector2(0.25, 0.25), 0.95)
	# Over the door: her rocket, and flags.
	Join.picture(paint, on_wall(1, 1.28, 1.55, 0.02), 0.42, 0.52, "rocket", Join.BRASS)
	Join.picture(paint, on_wall(1, -1.28, 1.55, 0.02), 0.42, 0.52, "moon", Join.BRASS)
	paint.group = CEILING
	for k in 2:
		var hang := Vector3(-8.35 - 3.2 * k, ground + 2.55, -2.52)
		paint.add(Paint.tube([hang + Vector3.UP * 0.08, hang + Vector3.UP * 0.65], 0.010, 6, 1), Transform3D.IDENTITY, Join.BRASS)
		paint.put(Paint.hoop(0.24, 0.014, 26, 6), hang, Join.BRASS)
		for j in 6:
			var a := j * TAU / 6.0
			paint.add(Paint.tube([hang + Vector3.UP * 0.10, hang + Vector3(cos(a) * 0.12, 0.10, sin(a) * 0.12), hang + Vector3(cos(a) * 0.24, 0.0, sin(a) * 0.24)], 0.008, 5, 2), Transform3D.IDENTITY, Join.BRASS)
			paint.put(Paint.ball(0.042, 9, 6), hang + Vector3(cos(a) * 0.24, 0.05, sin(a) * 0.24), [Color("fff0b8")])
		note_loose(lamp(hang + Vector3.DOWN * 0.15, Color(1.0, 0.88, 0.66), 0.5, 3.6), CEILING)
	perch(on_floor(-12.15, -2.95, 75.0), {"work": "sit", "also": ["loaf", "wash"]})


func come(on: bool) -> void:
	super(on)
	if on and _stale:
		_look_again()


## On the top of the seat, in the middle of it all, is a cushion of the king's own colour. It waits for the great crown.
func _build_throne(at: Transform3D) -> void:
	paint.add(Paint.lathe([Vector2(0.0, 0.54), Vector2(0.15, 0.54), Vector2(0.165, 0.555), Vector2(0.158, 0.572), Vector2(0.0, 0.575)], 22), at, Join.BRASS)
	_throne = Node3D.new()
	# (Its front, +Z, is toward the door.)
	_throne.transform = at * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.0, 0.575, 0.0))
	add_child(_throne)
	spot(Transform3D(_throne.basis, at.origin) * Transform3D(Basis(), Vector3(0.0, 0.0, 0.80)), func() -> String: return "[E]  Katso kruunua" if _has_crown else "", func(_who: Node) -> void:
		Game.page_requested.emit("res://scripts/ui_cases.gd", {"room": self, "crown": _throne}), Vector2(0.30, 0.34), 0.9)
	_crown_comes(false)


func _crown_comes(on: bool) -> void:
	_has_crown = on
	_glints.clear()
	for child in _throne.get_children():
		child.queue_free()
		child.name = "Gone"
	var plum := [Color("7d4f8f"), Color("563467")]
	part(func(p: Paint) -> void:
		p.group = STAYS
		p.add(Paint.cushion(Vector3(0.36, 0.085, 0.36), 0.030, 0.030, 6), Transform3D(Basis(Vector3.UP, PI * 0.25), Vector3(0.0, 0.040, 0.0)), plum)
		for k in 4:
			# A tassel at each corner.
			var way := Vector3(sin(k * PI * 0.5), 0.0, cos(k * PI * 0.5))
			var from := way * 0.235 + Vector3.UP * 0.040
			p.add(Paint.ball(0.017, 8, 6), Transform3D(Basis(), from), Join.BRASS)
			p.add(Paint.lathe([Vector2(0.0, -0.075), Vector2(0.021, -0.070), Vector2(0.012, -0.012), Vector2(0.0, 0.0)], 8), Transform3D(Basis(way.cross(Vector3.UP), -0.22), from + way * 0.010 - Vector3.UP * 0.010), Join.GOLD_CLOTH)
		if not on:
			# A ring pressed into the velvet: something round has its place here.
			p.add(Paint.hoop(0.100, 0.010, 26, 5), Transform3D(Basis.from_scale(Vector3(1.0, 0.35, 1.0)), Vector3(0.0, 0.0905, 0.0)), Paint.tone(plum, -0.24))
			p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.090, 0.0), Vector2(0.0, 0.0015)], 22), Transform3D(Basis(), Vector3(0.0, 0.0895, 0.0)), Paint.tone(plum, -0.12)), Transform3D.IDENTITY, _throne)
	if not on:
		return
	var crown := Node3D.new()
	crown.name = "Crown"
	# (Of its own: it is seen nearer here than anywhere else.)
	var model := Node3D.new()
	Clay.still(model, "home_great_crown")
	var box := _box_of(model)
	var much := 0.33 / maxf(box.size.x, box.size.z)
	crown.position = Vector3(0.0, 0.078 + box.size.y * much * 0.5, 0.0)
	model.transform = Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * much), Vector3(0.0, -box.get_center().y * much, 0.0))
	crown.add_child(model)
	crown.set_meta("home", crown.transform)
	_throne.add_child(crown)
	for it: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		it.layers = 1 << layer_bit()
	# Little stars that twinkle round it.
	for k in 5:
		var glint := part(func(p: Paint) -> void:
			p.group = STAYS
			p.add(Paint.plate(Paint.star(4, 0.030, 0.007), 0.003, 0.001), Transform3D.IDENTITY, [Color("fff3b8")]), Transform3D.IDENTITY, _throne, false)
		glint.position = Vector3(0.23 * cos(k * 2.4), 0.13 + 0.05 * (k * 2 % 5), 0.23 * sin(k * 2.4))
		_glints.append(glint)


func _process(delta: float) -> void:
	_time += delta
	for k in _glints.size():
		var t := fposmod(_time * 0.42 + k * 0.618, 1.0)
		var camera: Vector3 = home.space.rig.camera.global_position
		_glints[k].visible = t < 0.42
		_glints[k].global_basis = Basis.looking_at(_glints[k].global_position - camera, home.up()) * Basis(Vector3.BACK, t * 2.0) * Basis.from_scale(Vector3.ONE * maxf(sin(clampf(t / 0.42, 0.0, 1.0) * PI), 0.01))
	if _tank == null or _bubbles == null:
		return
	var low: float = TANK["low"]
	var top: float = TANK["top"]
	_feed = maxf(_feed - delta, 0.0)
	var eats := smoothstep(0.0, 1.0, _feed) * (1.0 - smoothstep(5.6, 6.6, _feed))
	_crumbs.visible = _feed > 0.0
	_crumbs.position.y = lerpf(low + 0.25, top - 0.12, _feed / 7.0)
	_crumbs.scale = Vector3.ONE * clampf(_feed * 0.6, 0.01, 1.0)
	for k in _swimmers.size():
		var one := _swimmers[k]
		var lane := (k + 0.5) / _swimmers.size()
		var a := (1.0 if k % 2 == 0 else -1.0) * _time * (0.30 + 0.05 * (k % 3)) + k * 2.1
		var wide := 0.98 - 0.12 * (k % 3)
		var free := Vector3(cos(a) * wide, low + 0.26 + (top - low - 0.46) * lane + 0.04 * sin(_time * 0.8 + k), 0.34 + sin(a) * 0.15)
		# (They come together where there is something to eat.)
		var b := _time * 1.5 + k * TAU / _swimmers.size()
		var there := Vector3(cos(b) * 0.36, _crumbs.position.y + 0.02 + 0.05 * sin(b * 1.7), 0.34 + sin(b) * 0.13)
		var to := free.lerp(there, eats)
		var way := to - one.position
		if way.length() > 0.0005 and delta > 0.0:
			var soft := Basis.looking_at(Vector3(way.x, way.y * 0.4, way.z), Vector3.UP).get_rotation_quaternion() if Vector2(way.x, way.z).length() > 0.0002 else one.quaternion
			one.quaternion = one.quaternion.slerp(soft, 1.0 - exp(-delta * 5.0))
			if not one.get_child(0).has_method("wiggle"):
				(one.get_child(0) as Node3D).rotation.y = 0.16 * sin(_time * (7.0 + k % 3) + k)
		one.position = one.position.lerp(to, 1.0 - exp(-delta * 6.0)) if one.position != Vector3.ZERO else to
	for k in _plants.size():
		_plants[k].rotation = Vector3(0.05 * sin(_time * 0.9 + k), 0.0, 0.08 * sin(_time * 0.7 + k * 2.0))
	var opens := smoothstep(0.55, 0.95, sin(_time * 0.55))
	_lid.rotation.x = -0.85 * opens
	_light.light_energy = 0.55 + 0.06 * sin(_time * 1.3) + 0.04 * sin(_time * 2.9)
	for k in BUBBLES:
		var from_chest := k >= 6
		var t := fposmod(_time * (0.16 + 0.04 * (k % 4)) + k * 0.37, 1.0)
		var size := (0.010 + 0.009 * fposmod(k * 0.73, 1.0)) * (1.0 if not from_chest or opens > 0.3 else 0.0)
		var from := Vector3(-0.22, low + 0.18, 0.34) if from_chest else Vector3(1.05, low + 0.08, 0.24)
		_bubbles.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * maxf(size, 0.0001)), from + Vector3(0.05 * sin(_time * 1.9 + k * 2.0), (top - from.y - 0.05) * t, 0.04 * sin(k * 3.0))))
