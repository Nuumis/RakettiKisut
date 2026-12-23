extends "res://scripts/home/room.gd"
## Tornihuone: the room at the top of the tower, with windows all round. A telescope that shows the other planets,
## a hammock, a table with star charts, and the beginning of the slide.

const Stairs := preload("res://scripts/home/portaat.gd")
const Props := preload("res://scripts/props.gd")
const NIGHT_SKY := preload("res://shaders/home_night.gdshader")

const WOOD := [Color("b57e50"), Color("83553a")]
const PALE := [Color("d9a873"), Color("a27650")]
const NIGHT := [Color("3f4d7c"), Color("2c3760")]
const STARS := [Color("f6dc93"), Color("c9a765")]
const CREAM := [Color("fbf0d2"), Color("d6c096")]
const TEAL := [Color("66b5ab"), Color("3f8583")]
const SIGHTS := 6

var _glass: Node3D        # the tube of the telescope
var _sky: Node3D
var _ring: Node3D
var _planets: Array[Node3D] = []
var _looker: Node3D
var _mark: Node3D
var _aim := 0
var _turn := 0.0
var _let_go := false
var _looks_for := 0.0
var _was_down := true
var _globe: Node3D
var _globe_spin := 0.15
var _mobile: Node3D
var _time := 0.0


func _init() -> void:
	super()
	corners = Plan.eight(Plan.TOWER_AT, Plan.TOWER_SIZE)
	high = 3.3
	floor_hole = Stairs.stairwell()
	walls_look = {"color": [Color("52678c"), Color("394767")], "kind": 2, "figure": 6, "cell": 0.5, "a": [Color("f6dc93"), Color("c9a765")], "b": [Color("f6dc93"), Color("c9a765")],
			"dado": 0.75, "panel": [Color("a8764c"), Color("7a5036")], "ceiling": [Color("43567e"), Color("2f3b5c")]}
	floor_look = {"color": [Color("bb8557"), Color("875b3d")], "a": [Color("a97449"), Color("784f35")], "kind": 0, "cell": 0.25}
	for i in range(1, 8):
		windows.append({"wall": i, "u": 0.0, "wide": 1.75, "low": 0.8, "top": 2.35, "arch": 0.6, "deep": 0.3})


func furnish() -> void:
	_build_rail()
	_build_telescope()
	await home.breathe()
	_build_table()
	_build_above()
	await home.breathe()
	_build_planets()
	paint.group = STAYS
	var hammock := Props.make("hammock")
	hammock.transform = on_floor(6.02, -4.12, 90.0)
	add_child(hammock)
	note_loose(hammock)
	ground_under(Vector2(0.7, 2.6), on_floor(6.02, -4.12))
	# The slide begins behind the opening.
	for side: float in [-1.0, 1.0]:
		paint.group = STAYS
		paint.add(Paint.tube([Vector3(side * 0.62, 0.0, 0.0), Vector3(side * 0.62, 0.78, 0.0), Vector3(side * 0.60, 0.92, 0.10), Vector3(side * 0.60, 0.92, 0.32)], 0.026, 8, 2), on_floor(8.75, -2.16), Join.BRASS)
		paint.add(Paint.ball(0.046, 9, 6), on_floor(8.75, -2.16) * Transform3D(Basis(), Vector3(side * 0.62, 0.012, 0.0)), Join.BRASS)
	spot(on_floor(8.75, -2.20, 0.0, 0.3), "Liu'u", func(who: Node) -> void: home.rooms["leikkihuone"].slide.go(who), Vector2(0.45, 0.25), 0.85)
	perch(on_floor(7.05, -3.35, 150.0), {"work": "loaf", "also": ["wash", "sleep"]})
	await home.breathe()
	await _sell()


## What else she can buy for this room (scripts/home/goods/).
func _sell() -> void:
	sample_book(on_wall(0, 1.16, 1.12), Vector3(6.6, 5.7, -3.0), Vector3(9.4, 4.5, -6.6))
	offer("furn_lava", on_wall(1, 0.0, 0.8, -0.13), preload("res://scripts/home/goods/lava.gd"))
	await home.breathe()
	offer("furn_cactus", on_wall(7, 0.0, 0.8, -0.13), preload("res://scripts/home/goods/cactus.gd"))
	await home.breathe()
	offer("furn_nest", on_wall(4, -0.80, 0.62), preload("res://scripts/home/goods/nest.gd"))
	await home.breathe()


## A rail round the hole of the stairs.
func _build_rail() -> void:
	paint.group = STAYS
	var middle := Vector3(Plan.TOWER_AT.x, ground, Plan.TOWER_AT.y)
	var top := []
	var low := []
	for k in 25:
		var a := deg_to_rad(254.0 + k * 146.0 / 24.0)
		var foot := middle + Vector3(cos(a), 0.0, sin(a)) * 1.09
		top.append(foot + Vector3.UP * 0.62)
		low.append(foot + Vector3.UP * 0.10)
		if k % 8 == 0:
			paint.put(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.050, 0.0), Vector2(0.050, 0.09), Vector2(0.034, 0.12), Vector2(0.040, 0.36), Vector2(0.030, 0.58), Vector2(0.048, 0.61), Vector2(0.048, 0.66), Vector2(0.0, 0.68)], 10), foot, WOOD)
			paint.put(Paint.ball(0.056, 10, 7), foot + Vector3.UP * 0.725, Join.BRASS)
		else:
			paint.put(Paint.lathe([Vector2(0.0, 0.10), Vector2(0.016, 0.10), Vector2(0.026, 0.28), Vector2(0.015, 0.44), Vector2(0.018, 0.62), Vector2(0.0, 0.62)], 7), foot, PALE)
	paint.add(Paint.bar(top, 0.075, 0.045, Vector3.UP, 0.014), Transform3D.IDENTITY, WOOD, 0.8)
	paint.add(Paint.bar(low, 0.050, 0.032, Vector3.UP, 0.009), Transform3D.IDENTITY, WOOD, 0.8)
	# ...and across its beginning.
	var a := deg_to_rad(252.0)
	var way := Vector3(cos(a), 0.0, sin(a))
	var line := []
	for k in 6:
		var foot := middle + way * lerpf(1.09, 2.66, k / 5.0)
		line.append(foot + Vector3.UP * 0.62)
		paint.put(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.016, 0.0), Vector2(0.026, 0.28), Vector2(0.015, 0.44), Vector2(0.018, 0.62), Vector2(0.0, 0.62)], 7), foot, PALE)
	paint.add(Paint.bar(line, 0.075, 0.045, Vector3.UP, 0.014), Transform3D.IDENTITY, WOOD, 0.8)
	solid(Vector3(1.60, 0.70, 0.08), Transform3D(Basis(Vector3.UP, -a), middle + way * 1.88))


# ------------------------------------------------------------ the telescope

func _build_telescope() -> void:
	paint.group = STAYS
	var out := deg_to_rad(225.0)
	var way := Vector3(cos(out), 0.0, sin(out))
	var foot := Transform3D(Basis.looking_at(way, Vector3.UP), Vector3(Plan.TOWER_AT.x, ground, Plan.TOWER_AT.y) + way * 1.95)
	for k in 3:
		var a := PI * 0.5 + k * TAU / 3.0
		paint.add(Paint.bar([Vector3(cos(a) * 0.30, 0.0, sin(a) * 0.30), Vector3(cos(a) * 0.05, 0.66, sin(a) * 0.05)], [0.050, 0.040], 0.034, Vector3(cos(a), 0.2, sin(a)), 0.009), foot, WOOD, 0.7)
		paint.add(Paint.ball(0.032, 8, 5), foot * Transform3D(Basis(), Vector3(cos(a) * 0.30, 0.022, sin(a) * 0.30)), Join.BRASS)
	paint.add(Paint.lathe([Vector2(0.0, 0.60), Vector2(0.085, 0.60), Vector2(0.085, 0.66), Vector2(0.040, 0.70), Vector2(0.034, 0.80), Vector2(0.0, 0.80)], 14), foot, Join.BRASS)
	_glass = Node3D.new()
	_glass.transform = foot * Transform3D(Basis(Vector3.RIGHT, 0.36), Vector3(0.0, 0.86, 0.0))
	add_child(_glass)
	note_loose(_glass)
	part(func(p: Paint) -> void:
		var along := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO)
		p.add(Paint.lathe([Vector2(0.0, -0.62), Vector2(0.036, -0.62), Vector2(0.044, -0.60), Vector2(0.044, -0.50), Vector2(0.060, -0.46), Vector2(0.060, -0.10), Vector2(0.082, -0.06), Vector2(0.082, 0.44), Vector2(0.108, 0.48), Vector2(0.116, 0.62), Vector2(0.098, 0.62), Vector2(0.086, 0.50), Vector2(0.0, 0.50)], 20), along, [Color("3e6f86"), Color("2a4d66")])
		for z: float in [-0.60, -0.46, -0.08, 0.47, 0.61]:
			p.add(Paint.hoop([0.044, 0.062, 0.084, 0.108, 0.108][[-0.60, -0.46, -0.08, 0.47, 0.61].find(z)], 0.011, 22, 6), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.0, -z)), Join.BRASS)
		for k in 4:
			p.add(Paint.plate(Paint.star(5, 0.038, 0.017), 0.008, 0.002), Transform3D(Basis(Vector3.BACK, k * PI * 0.5 + 0.8) * Basis(Vector3.RIGHT, -PI * 0.5), Basis(Vector3.BACK, k * PI * 0.5 + 0.8) * Vector3(0.0, 0.083, -0.18)), STARS)
		p.add(Paint.tube([Vector3(0.07, 0.05, 0.30), Vector3(0.10, 0.10, 0.20), Vector3(0.10, 0.10, -0.10)], 0.018, 8, 2), Transform3D.IDENTITY, Join.BRASS), Transform3D.IDENTITY, _glass)
	ground_under(Vector2(0.7, 0.7), foot)
	paint.group = STAYS
	solid_round(0.22, 0.9, foot.origin)
	# A box to stand on.
	var box := foot * Transform3D(Basis(Vector3.UP, 0.12), Vector3(0.0, 0.0, 0.70))
	paint.add(Paint.block(Vector3(0.44, 0.10, 0.36), 0.016), box * Transform3D(Basis(), Vector3(0.0, 0.05, 0.0)), PALE, 0.9)
	paint.add(Paint.plate(Paint.star(5, 0.12, 0.055), 0.010, 0.003), box * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.103, 0.0)), STARS)
	spot(foot * Transform3D(Basis(), Vector3(0.0, 0.5, 0.45)), func() -> String: return "" if _looker != null else "Katso", _look_out, Vector2(0.3, 0.3), 0.95)


## The planets she sees: small ones round a dark sky far over the house, drawn only while she looks.
func _build_planets() -> void:
	paint.group = STAYS
	_sky = Node3D.new()
	_sky.position = Vector3(Plan.TOWER_AT.x, ground + 60.0, Plan.TOWER_AT.y)
	_sky.visible = false
	add_child(_sky)
	var ball := SphereMesh.new()
	ball.radius = 16.0
	ball.height = 32.0
	var far := MeshInstance3D.new()
	far.mesh = ball
	far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var night := ShaderMaterial.new()
	night.shader = NIGHT_SKY
	far.material_override = night
	_sky.add_child(far)
	for k in SIGHTS:
		var a := k * TAU / SIGHTS
		var one := Node3D.new()
		one.position = Vector3(sin(a), 0.0, -cos(a)) * 6.0
		one.rotation = Vector3(0.35, 0.0, 0.18)
		_sky.add_child(one)
		var turns := Node3D.new()
		one.add_child(turns)
		part(_paint_planet.bind(k), Transform3D.IDENTITY, turns, false)
		_planets.append(turns)
	_ring = Node3D.new()
	_sky.add_child(_ring)
	part(func(p: Paint) -> void:
		for line: Array in [[0.262, 0.030, Join.BRASS], [0.295, 0.044, WOOD]]:
			p.add(Paint.hoop(line[0], line[1] * 0.5, 48, 6), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), line[2])
		var rows := [[], []]
		for k in 49:
			var a := k * TAU / 48.0
			rows[0].append(Vector3(cos(a) * 0.30, sin(a) * 0.30, 0.004))
			rows[1].append(Vector3(cos(a) * 1.4, sin(a) * 1.4, 0.004))
		p.skin(rows, [Color("1b1420"), Color("171019")], false, 0.0, true), Transform3D(Basis(), Vector3(0.0, 0.0, -0.5)), _ring, false)


static func _on_ball(turn: float, up: float, r: float) -> Transform3D:
	var y := Vector3(cos(turn) * cos(up), sin(up), sin(turn) * cos(up))
	var x := Vector3(-sin(turn), 0.0, cos(turn))
	return Transform3D(Basis(x, y, x.cross(y)), y * r)


func _paint_planet(p: Paint, which: int) -> void:
	var r := 1.35
	var colors: Array = [[Color("7fb56a"), Color("4f8a5c")], [Color("dd8157"), Color("a5533f")], [Color("6fb9d6"), Color("4684ad")], [Color("f4f3f2"), Color("bccbdd")], [Color("a98cc4"), Color("76609b")], [Color("f3c98a"), Color("cb8e62")]][which]
	p.add(Paint.ball(r, 30, 18), Transform3D.IDENTITY, colors)
	for k in 16:
		var a := k * 2.4
		var up := asin(clampf((k + 0.5) / 8.0 - 1.0, -0.95, 0.95))
		var at := _on_ball(a, up, r)
		match which:
			0:
				if k % 4 == 0:
					p.add(Paint.ball(0.30, 14, 6), at * Transform3D(Basis.from_scale(Vector3(1.3, 0.10, 1.0)), Vector3.ZERO), [Color("7cc4e0"), Color("5093bb")])
				elif k % 4 == 1:
					p.add(Paint.block(Vector3(0.22, 0.18, 0.20), 0.02), at * Transform3D(Basis(), Vector3(0.0, 0.08, 0.0)), CREAM)
					for side: float in [-1.0, 1.0]:
						p.add(Paint.block(Vector3(0.20, 0.028, 0.27), 0.008), at * Transform3D(Basis(Vector3.BACK, -side * 0.75), Vector3(side * 0.068, 0.225, 0.0)), Join.VELVET)
				else:
					p.add(Paint.drum(0.022, 0.030, 0.10, 7), at, WOOD)
					p.add(Paint.ball(0.10 + 0.02 * (k % 3), 10, 7), at * Transform3D(Basis(), Vector3(0.0, 0.17, 0.0)), [Color("5f9c58"), Color("3b724b")])
			1:
				if k % 3 == 0:
					p.add(Paint.hoop(0.16 + 0.03 * (k % 4), 0.038, 18, 6), at * Transform3D(Basis.from_scale(Vector3(1.0, 0.55, 1.0)), Vector3.ZERO), Paint.tone(colors, 0.07))
					p.add(Paint.ball(0.15 + 0.03 * (k % 4), 12, 5), at * Transform3D(Basis.from_scale(Vector3(1.0, 0.09, 1.0)), Vector3.ZERO), Paint.tone(colors, -0.14))
				elif k % 5 == 1:
					p.add(Paint.ball(0.15, 14, 9), at, [Color("bfe3e6"), Color("88b6c4")])
					p.add(Paint.hoop(0.152, 0.022, 18, 5), at * Transform3D(Basis(), Vector3(0.0, 0.02, 0.0)), CREAM)
				elif k % 5 == 3:
					p.add(Paint.tube([Vector3.ZERO, Vector3(0.0, 0.30, 0.0)], 0.010, 5, 1), at, CREAM)
					p.add(Paint.plate([Vector2(0.0, 0.18), Vector2(0.15, 0.235), Vector2(0.0, 0.29)], 0.014, 0.004), at, TEAL)
				else:
					p.add(Paint.ball(0.09, 7, 5), at * Transform3D(Basis.from_scale(Vector3(1.1, 0.7, 0.9)), Vector3.ZERO), Paint.tone(colors, -0.08))
			2:
				if k % 4 == 1:
					p.add(Paint.ball(0.20, 14, 6), at * Transform3D(Basis.from_scale(Vector3(1.0, 0.24, 1.0)), Vector3.ZERO), STARS)
					p.add(Paint.tube([Vector3.ZERO, Vector3(0.03, 0.14, 0.0), Vector3(0.07, 0.25, 0.0)], [0.022, 0.018, 0.016], 6, 2), at, WOOD)
					for j in 5:
						var b := j * TAU / 5.0
						p.add(Paint.bar([Vector3(0.07, 0.25, 0.0), Vector3(0.07 + cos(b) * 0.09, 0.275, sin(b) * 0.09), Vector3(0.07 + cos(b) * 0.16, 0.225, sin(b) * 0.16)], [0.02, 0.055, 0.01], 0.012, Vector3.UP, 0.004), at, Pal.LEAF)
				elif k % 4 == 3:
					p.add(Paint.bar([Vector3(-0.13, 0.07, 0.0), Vector3(-0.07, 0.03, 0.0), Vector3(0.07, 0.03, 0.0), Vector3(0.14, 0.08, 0.0)], [0.03, 0.09, 0.09, 0.02], 0.055, Vector3.UP, 0.010), at, Join.VELVET)
					p.add(Paint.plate([Vector2(0.0, 0.07), Vector2(0.11, 0.09), Vector2(0.0, 0.28)], 0.012, 0.003), at, CREAM)
				else:
					p.add(Paint.hoop(0.12 + 0.02 * (k % 3), 0.012, 18, 4), at * Transform3D(Basis(), Vector3(0.0, 0.004, 0.0)), [Color("d9f0f4"), Color("a6d2e0")])
			3:
				if k % 5 == 2:
					for j in 3:
						p.add(Paint.ball(0.085 - 0.018 * j, 10, 7), at * Transform3D(Basis(), Vector3(0.0, 0.065 + 0.115 * j, 0.0)), Pal.WHITE)
					p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.014, 0.0), Vector2(0.0, 0.07)], 6), at * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.30, -0.045)), Pal.GINGER)
				elif k % 5 == 4:
					p.add(Paint.ball(0.26, 14, 6), at * Transform3D(Basis.from_scale(Vector3(1.2, 0.08, 0.9)), Vector3.ZERO), [Color("bfe2ee"), Color("90bed4")])
				else:
					for j in 3:
						p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.115 - 0.026 * j, 0.0), Vector2(0.0, 0.15)], 9), at * Transform3D(Basis(), Vector3(0.0, 0.04 + 0.085 * j, 0.0)), [[Color("4d8a74"), Color("33635c")], Pal.WHITE, [Color("4d8a74"), Color("33635c")]][j])
			4:
				var size := 0.8 + 0.5 * fposmod(k * 0.618, 1.0)
				p.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.045, 0.0), Vector2(0.034, 0.14), Vector2(0.0, 0.14)], 9), at * Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3.ZERO), CREAM)
				p.add(Paint.lathe([Vector2(0.0, 0.12), Vector2(0.13, 0.12), Vector2(0.135, 0.145), Vector2(0.10, 0.215), Vector2(0.045, 0.250), Vector2(0.0, 0.255)], 14), at * Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3.ZERO), [Join.VELVET, STARS, TEAL][k % 3])
				for j in 4:
					var b := j * TAU / 4.0 + k
					p.add(Paint.ball(0.020, 7, 4), at * Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3(cos(b) * 0.085, 0.215, sin(b) * 0.085) * size), CREAM)
			5:
				p.add(Paint.ball(0.24 + 0.05 * (k % 3), 14, 5), at * Transform3D(Basis.from_scale(Vector3(1.5, 0.05, 0.6)), Vector3.ZERO), Paint.tone(colors, 0.08 if k % 2 == 0 else -0.08))
	if which == 5:
		for k in 3:
			p.add(Paint.hoop(1.85 + 0.20 * k, 0.085 - 0.012 * k, 56, 6), Transform3D(Basis.from_euler(Vector3(0.30, 0.0, 0.12)).scaled_local(Vector3(1.0, 0.16, 1.0)), Vector3.ZERO), [STARS, [Color("f0a8a0"), Color("c47674")], TEAL][k])


func _look_out(who: Node) -> void:
	if _looker != null or who.riding:
		return
	if _mark == null:
		_mark = Node3D.new()
		_mark.top_level = true
		add_child(_mark)
	who.face_toward(-(global_transform * _glass.transform).basis.z)
	_mark.global_transform = who.global_transform.orthonormalized()
	_looker = who
	_looks_for = 0.0
	_was_down = true
	_let_go = false
	who.board(_mark)
	who.girl.pose_as(func(t: float, _girl: Node3D) -> Dictionary:
		return {"pose": [0.0, 0.0, 0.0, 0.0, 1.25, 1.25, 0.05, 0.05, 0.9, 0.9, 0.0, 0.10], "up": 0.0, "turn": Vector3.ZERO, "head": Vector3(-0.12, 0.03 * sin(t), 0.12), "eyes": 0.0}, 0.3)
	Sfx.play("drawer", -14.0, 1.7)
	await get_tree().create_timer(0.55).timeout
	home.blink(func() -> void:
		_sky.visible = true
		_turn = _aim * TAU / SIGHTS
		home.space.rig.show_from(_eye, 0.02))


func _eye() -> Transform3D:
	var frame: Transform3D = global_transform * _sky.transform * Transform3D(Basis.from_euler(Vector3(0.012 * sin(_time * 0.8), -_turn + 0.012 * sin(_time * 0.55), 0.0)), Vector3.ZERO)
	_ring.global_transform = frame
	return frame


func _stop_looking() -> void:
	var who := _looker
	_looks_for = -100.0
	home.blink(func() -> void:
		_sky.visible = false
		home.space.rig.stop_showing(0.02)
		_looker = null
		if is_instance_valid(who) and who.riding and who._seat == _mark:
			who.girl.pose_as(Callable(), 0.3)
			who.launch(Vector3.ZERO))


func _follow_telescope(delta: float) -> void:
	_looks_for += delta
	_turn += angle_difference(_turn, _aim * TAU / SIGHTS) * (1.0 - exp(-delta * 4.0))
	for k in _planets.size():
		_planets[k].rotation.y += delta * (0.12 + 0.02 * k)
	if _looks_for < 1.0 or Game.input_blocked():
		return
	var stick := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if absf(stick.x) < 0.3:
		_let_go = true
	elif _let_go and absf(stick.x) > 0.6:
		_let_go = false
		_aim = posmod(_aim + (1 if stick.x > 0.0 else -1), SIGHTS)
		Sfx.play("drawer", -18.0, 2.3)
	var down := Input.is_action_pressed("interact") or Input.is_action_pressed("jump")
	if down and not _was_down:
		_stop_looking()
	_was_down = down


# ------------------------------------------------------------ the rest

## A table under a big chart of the stars, with a globe one can turn.
func _build_table() -> void:
	paint.group = 0
	var at := on_wall(0, 0.68)
	paint.add(Paint.block(Vector3(0.98, 0.045, 0.50), 0.015), at * Transform3D(Basis(), Vector3(0.0, 0.505, 0.27)), PALE, 0.9)
	for side: float in [-1.0, 1.0]:
		for z: float in [0.08, 0.46]:
			paint.add(Paint.bar([Vector3(side * 0.44, 0.0, z), Vector3(side * 0.42, 0.485, z)], [0.032, 0.046], 0.038, Vector3.BACK, 0.010), at, WOOD, 0.6)
	var top := at * Transform3D(Basis(), Vector3(0.0, 0.529, 0.0))
	_chart(top * Transform3D(Basis(Vector3.UP, 0.12) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(-0.16, 0.004, 0.30)), Vector2(0.46, 0.32), 3)
	for k in 3:
		paint.add(Paint.drum(0.024, 0.024, 0.34, 9, 0.006), top * Transform3D(Basis(Vector3.UP, 0.15 * k) * Basis(Vector3.BACK, PI * 0.5), Vector3(0.10, 0.026 + 0.034 * (k / 2), 0.085 + 0.05 * (k % 2))), [CREAM, Pal.CLOTH["SKY"], CREAM][k])
	_chart(on_wall(0, 0.68, 1.42, 0.02), Vector2(0.92, 0.80), 5)
	ground_under(Vector2(0.98, 0.5), on_wall(0, 0.68, 0.0, 0.27))
	paint.group = 0
	solid(Vector3(1.0, 0.55, 0.52), on_wall(0, 0.68, 0.0, 0.27))
	var stand := top * Transform3D(Basis(), Vector3(0.31, 0.0, 0.27))
	paint.add(Paint.lathe([Vector2(0.0, 0.0), Vector2(0.085, 0.0), Vector2(0.075, 0.022), Vector2(0.018, 0.035), Vector2(0.018, 0.07), Vector2(0.0, 0.07)], 14), stand, WOOD)
	var bow := []
	for k in 13:
		var a := -PI * 0.5 + 0.35 + k * PI / 12.0
		bow.append(Vector3(cos(a) * 0.138, 0.205 + sin(a) * 0.138, 0.0))
	paint.add(Paint.tube(bow, 0.009, 6, 1), stand, Join.BRASS)
	_globe = Node3D.new()
	_globe.transform = stand * Transform3D(Basis(Vector3.BACK, -0.35), Vector3(0.0, 0.205, 0.0))
	add_child(_globe)
	note_loose(_globe)
	var turns := Node3D.new()
	_globe.add_child(turns)
	part(func(p: Paint) -> void:
		p.add(Paint.ball(0.118, 20, 12), Transform3D.IDENTITY, [Color("7cc4e0"), Color("5093bb")])
		for k in 9:
			p.add(Paint.ball(0.045 + 0.016 * (k % 3), 9, 5), _on_ball(k * 2.4, asin((k + 0.5) / 4.5 - 1.0) * 0.8, 0.108) * Transform3D(Basis(Vector3.UP, k * 1.0).scaled_local(Vector3(1.2, 0.35, 0.9)), Vector3.ZERO), [Pal.LEAF, STARS, Pal.LEAF, Pal.WHITE][k % 4]), Transform3D.IDENTITY, turns)
	spot(on_wall(0, 0.68, 0.6, 0.45), "Pyöräytä", func(_who: Node) -> void:
		_globe_spin = minf(_globe_spin + 7.0, 16.0)
		Sfx.play("whirl", -16.0, 1.5), Vector2(0.4, 0.2), 0.95)
	paint.pour(Props.make("lantern"), on_wall(0, 1.02, 0.529, 0.12))


## A dark sheet with stars on it, and lines from star to star that make a cat.
func _chart(at: Transform3D, size: Vector2, sheet: int) -> void:
	paint.add(Paint.block(Vector3(size.x + 0.05, size.y + 0.05, 0.010), 0.003), at, CREAM)
	paint.add(Paint.block(Vector3(size.x, size.y, 0.012), 0.003), at * Transform3D(Basis(), Vector3(0.0, 0.0, 0.003)), NIGHT)
	var cat := [Vector2(-0.22, 0.02), Vector2(-0.24, 0.24), Vector2(-0.11, 0.15), Vector2(0.07, 0.15), Vector2(0.20, 0.24), Vector2(0.18, 0.02), Vector2(0.06, -0.12), Vector2(-0.10, -0.12), Vector2(-0.22, 0.02)]
	var line := []
	for p: Vector2 in cat:
		line.append(at * Vector3(p.x * size.y * 1.35, p.y * size.y * 1.35, 0.012))
		paint.add(Paint.plate(Paint.star(5, 0.032 * size.y / 0.8 + 0.006, 0.014 * size.y / 0.8 + 0.003), 0.006, 0.001), at * Transform3D(Basis(), Vector3(p.x * size.y * 1.35, p.y * size.y * 1.35, 0.013)), STARS)
	paint.add(Paint.tube(line, 0.003, 4, 1), Transform3D.IDENTITY, STARS)
	var rng := RandomNumberGenerator.new()
	rng.seed = sheet
	for k in 16:
		var q := Vector2(rng.randf_range(-0.46, 0.46) * size.x, rng.randf_range(-0.44, 0.44) * size.y)
		paint.add(Paint.plate(Paint.round_edge(0.008 * size.y / 0.8 + 0.002, 7), 0.005, 0.001), at * Transform3D(Basis(), Vector3(q.x, q.y, 0.011)), CREAM)


func _build_above() -> void:
	paint.group = STAYS
	var middle := on_floor(Plan.TOWER_AT.x - 0.55, Plan.TOWER_AT.y + 0.25)
	# A rug like the rose of a compass.
	Join.round_rug(paint, middle, [[0.98, STARS, 18], [0.88, NIGHT], [0.84, NIGHT]])
	for k in 8:
		var long := 0.74 if k % 2 == 0 else 0.46
		paint.add(Paint.plate([Vector2(0.0, long), Vector2(-0.10, 0.10), Vector2(0.10, 0.10)], 0.012, 0.003), middle * Transform3D(Basis(Vector3.UP, k * PI / 4.0) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.034 + 0.002 * (k % 2), 0.0)), CREAM if k % 2 == 0 else TEAL)
	paint.add(Paint.plate(Paint.round_edge(0.15, 20), 0.014, 0.004), middle * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.040, 0.0)), Join.VELVET)
	for i in range(1, 8):
		paint.group = i
		Join.valance(paint, on_wall(i, 0.0, 2.47, 0.10), 1.92, 0.19, 7, STARS if i % 2 == 0 else CREAM, NIGHT)
		# Cushions on two of the sills.
		if i in [3, 5]:
			Join.pillow(paint, on_wall(i, 0.45, 0.98, -0.10) * Transform3D(Basis(Vector3.RIGHT, -0.18), Vector3.ZERO), 0.30, [Join.VELVET, TEAL][i % 2], "star")
	# Stars over all, some on the ceiling and some on strings.
	paint.group = CEILING
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for k in 46:
		var a := k * 2.39996
		var r := 2.6 * sqrt((k + 0.5) / 46.0)
		var big := rng.randf_range(0.035, 0.085)
		paint.add(Paint.plate(Paint.star(5, big, big * 0.45), 0.010, 0.002), Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.BACK, rng.randf() * TAU), Vector3(Plan.TOWER_AT.x + cos(a) * r, ground + high - 0.016, Plan.TOWER_AT.y + sin(a) * r)), [Color("ffeeb0")])
	_mobile = Node3D.new()
	_mobile.position = Vector3(Plan.TOWER_AT.x, ground + 2.55, Plan.TOWER_AT.y)
	add_child(_mobile)
	note_loose(_mobile)
	part(func(p: Paint) -> void:
		var crescent := []
		for k in 15:
			var a := -PI * 0.5 + k * PI / 14.0
			crescent.append(Vector2(cos(a), sin(a)) * 0.30)
		for k in range(13, 0, -1):
			var a := -PI * 0.5 + k * PI / 14.0
			crescent.append(Vector2(cos(a) * 0.12, sin(a) * 0.30))
		p.add(Paint.plate(crescent, 0.07, 0.022), Transform3D(Basis(Vector3.BACK, 0.4), Vector3(-0.12, 0.0, 0.0)), [Color("ffe9a6")])
		p.add(Paint.tube([Vector3(0.0, 0.26, 0.0), Vector3(0.0, 0.75, 0.0)], 0.006, 4, 1), Transform3D.IDENTITY, Join.BRASS)
		for k in 7:
			var a := k * TAU / 7.0
			var place := Vector3(cos(a) * (0.62 + 0.22 * (k % 2)), -0.10 + 0.13 * (k % 3), sin(a) * (0.62 + 0.22 * (k % 2)))
			p.add(Paint.plate(Paint.star(5, 0.085, 0.040), 0.026, 0.009), Transform3D(Basis(Vector3.UP, -a), place), STARS)
			p.add(Paint.tube([place + Vector3.UP * 0.07, Vector3(place.x, 0.75, place.z)], 0.0025, 4, 1), Transform3D.IDENTITY, Join.BRASS), Transform3D.IDENTITY, _mobile, false)
	note_loose(lamp(_mobile.position + Vector3.DOWN * 0.25, Color(1.0, 0.88, 0.64), 0.7, 5.0), CEILING)


func _process(delta: float) -> void:
	_time += delta
	if _mobile != null:
		_mobile.rotation.y = 0.5 * sin(_time * 0.22)
	if _globe != null:
		_globe_spin = lerpf(_globe_spin, 0.15, 1.0 - exp(-delta * 0.7))
		(_globe.get_child(0) as Node3D).rotation.y += delta * _globe_spin
	if _looker != null and _sky != null:
		_follow_telescope(delta)
