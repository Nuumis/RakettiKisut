extends "res://scripts/open_house.gd"
## Tähtitorni: the observatory at the edge of the night town. A white house with eight sides under a dome of green copper
## with golden ribs, and out of the dome looks a brass telescope as long as three cats. When she comes in, the shutter of
## the dome rolls open and the wheels of the telescope turn. At its eyepiece she joins stars into pictures (ui_stars.gd),
## which then stay in the sky (star_signs.gd). An owl lives on the sign beside the door and follows her with its head.
##
## Its door is toward -Z; the telescope looks out to +X, so that from the square one sees it from the side.

const Offer := preload("res://scripts/night/offer.gd")
const Signs := preload("res://scripts/night/star_signs.gd")
const Props := preload("res://scripts/props.gd")
const Clay := preload("res://scripts/clay.gd")

const FAR := 2.78
const LONG := 2.303
const FLOOR_Y := 0.24
const TOP := 2.30
const SIDE := ["front", "front", "right", "porch", "back", "up", "left", "front"]
## The dome: how wide, where it begins, how high.
const DOME := 3.12
const DOME_Y := 2.42
const DOME_UP := 2.72
## The slit: half as wide as this, in degrees, and how far the shutter rolls.
const SLIT := 12.0
const ROLL := 31.0
## The telescope: what it turns about, and how steep it looks up (degrees).
const HEART := Vector3(-0.05, 1.62, 0.0)
const STEEP := 39.0

const COPPER := [Color("5aa392"), Color("37756f")]
const COPPER_OLD := [Color("6db59b"), Color("468a7c")]
const NIGHT := [Color("4a5a8c"), Color("333f69")]
const NIGHT_DEEP := [Color("3c4676"), Color("2a3158")]
const WHITE_WALL := [Color("f4ead0"), Color("cdbf9c")]
const BRASS := [Color("e8b64f"), Color("a9742f")]
const STAR := Color("ffdf8a")

var _shutter: Node3D
var _wheels: Array[Node3D] = []
var _owl: Skeleton3D
var _owl_head := 0
var _owl_turn := 0.0
var _rolled := 0.0
var _clock := 0.0


func _build() -> void:
	b = Building.new(33)
	b.crook = Vector4(0.0, 0.0, 0.0, 0.0)
	b.damp = 0.35
	_floor()
	for k in 8:
		_face(k)
	_dome()
	_telescope()
	_inside_things()
	_outside_things()
	var reach := FAR + 0.3
	room = AABB(Vector3(-FAR, 0.0, -FAR), Vector3(FAR * 2.0, 5.2, FAR * 2.0))
	room_camera = 3.2
	for k in 8:
		var part: int = Building.PART[SIDE[k]]
		var list := [part, Building.PART["roof"]] if k != 0 else [part]
		cuts.append([_dir(k * 45.0), FAR - 0.18, list if k != 0 else [part, Building.PART["roof"]], []])
	cuts.append([Vector3.UP, TOP + 0.1, [Building.PART["roof"]], []])
	lamps = [[Vector3(0.0, 2.1, -0.4), 3.6]]
	plot = Rect2(-reach - 0.3, -reach - 0.5, reach * 2.0 + 0.6, reach * 2.0 + 0.8)
	yard = [Vector2(2.55, -3.45)]


static func _dir(turn: float) -> Vector3:
	var a := deg_to_rad(turn)
	return Vector3(sin(a), 0.0, -cos(a))


static func _turned(turn: float, out_by: float, up := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, -deg_to_rad(turn)), _dir(turn) * out_by + Vector3(0.0, up, 0.0))


# ------------------------------------------------------------ floor and walls

func _floor() -> void:
	b.part("middle")
	var turn := Basis(Vector3.UP, deg_to_rad(22.5))
	b.both(Painted.lathe([Vector2(FAR * 1.13, -0.5), Vector2(FAR * 1.105, FLOOR_Y - 0.03), Vector2(FAR * 1.105, FLOOR_Y - 0.03), Vector2(0.0, FLOOR_Y - 0.03)], 8), Transform3D(turn, Vector3.ZERO), Building.MORTAR)
	for k in 4:
		b.solid(_turned(k * 45.0, 0.0), Vector3(LONG, 0.8, FAR * 2.0 + 0.2), Vector3(0.0, FLOOR_Y - 0.4, 0.0), "floor")
	for k in 8:
		var at := _turned(k * 45.0, FAR)
		b.stones(Building.shift(at, 0.0, 0.0, 0.17), -LONG * 0.5 - 0.10, LONG * 0.5 + 0.10, -0.36, FLOOR_Y - 0.06, 0.34)
		var h := LONG * 0.5 + 0.06
		b.out.add(Painted.block(Vector3(h * 2.0, 0.09, 0.36), 0.02), Building.shift(at, 0.0, FLOOR_Y - 0.040, 0.02), Building.TIMBER, 0.8)
	# Boards, and on them a round carpet: the night with a big star of two golds and small stars round it.
	var tones := Painted.tones(Building.TIMBER_PALE, 0.07)
	var rows := 19
	for i in rows:
		var x := -FAR + (i + 0.5) * FAR * 2.0 / rows
		var far := minf(FAR - 0.10, FAR * 1.414 - absf(x) - 0.17)
		b.inner.add(Painted.block(Vector3(FAR * 2.0 / rows - 0.012, 0.04, far * 2.0), 0.008), Transform3D(Basis.IDENTITY, Vector3(x, FLOOR_Y - 0.02, 0.0)), tones[(i * 7) % 4], 0.9)
	for ring: Array in [[1.72, 0.006, BRASS], [1.62, 0.010, NIGHT], [1.30, 0.013, NIGHT_DEEP]]:
		b.inner.add(Painted.lathe([Vector2(ring[0], 0.0), Vector2(float(ring[0]) - 0.01, ring[1]), Vector2(0.0, ring[1])], 30), Transform3D(Basis.IDENTITY, Vector3(0.0, FLOOR_Y, 0.0)), ring[2])
	for i in 16:
		var a := TAU * i / 16.0
		var long := 1.16 if i % 4 == 0 else (0.82 if i % 2 == 0 else 0.0)
		if long > 0.0:
			for s: float in [-1.0, 1.0]:
				var ray := [Vector2(0.0, 0.0), Vector2(s * 0.17, 0.30), Vector2(0.0, long)]
				b.inner.add(Painted.plate(ray if s > 0.0 else [ray[0], ray[2], ray[1]], 0.004, 0.001), Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, FLOOR_Y + 0.016, 0.0)), BRASS if s > 0.0 else [Color("fbdc8c"), Color("cda258")])
		else:
			_star(b.inner, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(sin(a) * 1.45, FLOOR_Y + 0.013, cos(a) * 1.45)), 0.075, [Color("fbdc8c"), Color("cda258")], 0.004)


static func _star(to: Painted, at: Transform3D, size: float, colors: Array, thick := 0.03) -> void:
	var line := []
	for i in 10:
		line.append(Vector2.from_angle(PI * 0.5 + i * PI / 5.0) * size * (1.0 if i % 2 == 0 else 0.5))
	to.add(Painted.plate(line, thick, minf(0.01, thick * 0.3)), at, colors)


## One of the eight walls: 0 has the door, some have a round window, all have a band of stars under the dome.
func _face(k: int) -> void:
	b.room(LONG, 0.2, FLOOR_Y, TOP, _turned(k * 45.0, FAR - 0.1))
	b.only_part = Building.PART[SIDE[k]]
	var way := {}
	var light := {}
	if k == 0:
		way = b.hole("front", 0.0, FLOOR_Y, 1.62, 1.74, 0.8)
	elif k in [1, 3, 5, 7]:
		light = b.hole("front", 0.0, 0.92, 0.84, 0.84, 1.0, 1.0)
	b.walls("clap", WHITE_WALL, Building.CORNER, ["front"])
	b.inside("front", NIGHT, 0.95, Building.TIMBER_PALE, 0.18)
	if k == 0:
		b.reveal(b.on("front"), way, 0.24, Building.TIMBER)
		b.stone_arch(b.on("front"), way, 0.22, Building.STONE, 0.16)
	elif not light.is_empty():
		b.window(light, [], Building.CORNER, {})
	b.solid_walls(0.2, 0.8, ["front"])
	b.part("front")
	# The frieze under the dome, blue with golden stars, and the ledge the dome rolls on.
	b.out.add(Painted.block(Vector3(LONG + 0.12, 0.26, 0.10), 0.012), b.on("front", 0.0, TOP - 0.10, 0.03), NIGHT)
	for i in 5:
		_star(b.out, b.on("front", (i - 2) * 0.44, TOP - 0.10, 0.085), 0.075 if i % 2 == 0 else 0.05, [STAR], 0.02)
	b.out.add(Painted.bar([Vector3(-LONG * 0.5 - 0.09, TOP + 0.09, -0.06), Vector3(LONG * 0.5 + 0.09, TOP + 0.09, -0.06)], 0.12, 0.34, Vector3.FORWARD, 0.03), b.on("front"), Building.CORNER)
	# The corner post to the right of it.
	var post := _turned(k * 45.0 + 22.5, (FAR + 0.05) / cos(deg_to_rad(22.5)))
	b.out.add(Painted.bar([Vector3(0.0, 0.12, 0.0), Vector3(0.0, TOP + 0.04, 0.0)], 0.20, 0.16, Vector3.FORWARD, 0.03), post, Building.CORNER)
	b.only_part = -1


# ------------------------------------------------------------ the dome

static func _dome_at(turn: float, v: float, more := 0.0) -> Vector3:
	var a := deg_to_rad(v * 90.0)
	return _dir(turn) * (DOME + more) * cos(a) + Vector3(0.0, DOME_Y + (DOME_UP + more) * sin(a), 0.0)


## A piece of it from one turn to another (degrees, less to more), from `low` to `top` of its height.
func _shell(to: Painted, from: float, till: float, low: float, top: float, more: float, colors: Array, inward := false) -> void:
	var rows := []
	for j in 9:
		var row := []
		for i in 4:
			row.append(_dome_at(lerpf(till, from, i / 3.0), lerpf(low, top, j / 8.0), more))
		rows.append(row)
	to.add(Painted.sheet(rows, false, inward), Transform3D.IDENTITY, colors, 0.25)


func _dome() -> void:
	b.part("roof")
	b.out.add(Painted.lathe([Vector2(DOME + 0.02, DOME_Y - 0.10), Vector2(DOME + 0.09, DOME_Y - 0.05), Vector2(DOME + 0.09, DOME_Y + 0.05), Vector2(DOME - 0.02, DOME_Y + 0.09)], 32), Transform3D.IDENTITY, BRASS)
	b.out.add(Painted.lathe([Vector2(DOME + 0.02, DOME_Y - 0.10), Vector2(DOME - 0.45, DOME_Y - 0.10)], 32), Transform3D.IDENTITY, Building.TIMBER)
	var pieces := []
	var from := 90.0 + SLIT
	var each := (360.0 - SLIT * 2.0) / 12.0
	for i in 12:
		pieces.append([from + each * i, from + each * (i + 1)])
	for i in 12:
		var p: Array = pieces[i]
		_shell(b.out, p[0], p[1], 0.0, 1.0, 0.0, [COPPER, COPPER_OLD, Painted.tone(COPPER, -0.05)][(i * 5) % 3])
		_shell(b.inner, p[0], p[1], 0.0, 1.0, -0.07, [NIGHT_DEEP, NIGHT][i % 2], true)
		b.caster.add(Painted.sheet([[_dome_at(p[1], 0.0), _dome_at(p[0], 0.0)], [_dome_at(p[1], 0.5), _dome_at(p[0], 0.5)], [_dome_at(p[1], 1.0), _dome_at(p[0], 1.0)]]), Transform3D.IDENTITY, COPPER)
		var rib := []
		for j in 8:
			rib.append(_dome_at(p[0], j / 7.0 * 0.97, 0.015))
		b.out.add(Painted.tube(rib, [0.045, 0.043, 0.041, 0.038, 0.034, 0.030, 0.026, 0.022], 5, 1), Transform3D.IDENTITY, BRASS)
	# The slit goes from its foot to four fifths of the way up; above and beside it the dome is whole.
	_shell(b.out, 90.0 - SLIT, 90.0 + SLIT, 0.80, 1.0, 0.0, COPPER)
	_shell(b.inner, 90.0 - SLIT, 90.0 + SLIT, 0.80, 1.0, -0.07, NIGHT, true)
	var rim := []
	for j in 8:
		rim.append(_dome_at(90.0 - SLIT, j / 7.0 * 0.80, 0.015))
	b.out.add(Painted.tube(rim, 0.043, 5, 1), Transform3D.IDENTITY, BRASS)
	# Stars on the inside of the dome, and a moon.
	for i in 26:
		var turn := fposmod(i * 137.5 + 120.0, 360.0)
		if absf(turn - 90.0) < SLIT + 6.0:
			continue
		var v := 0.10 + 0.70 * fposmod(i * 0.618, 1.0)
		var p := _dome_at(turn, v, -0.10)
		var way := (Vector3(0.0, 1.2, 0.0) - p).normalized()
		_star(b.inner, Transform3D(Basis.looking_at(way, Vector3.UP), p), 0.07 + 0.05 * (i % 3), [STAR], 0.02)
	# On its top a golden ball and a moon that turns with the wind.
	var top := Vector3(0.0, DOME_Y + DOME_UP, 0.0)
	b.out.add(Painted.lathe([Vector2(0.34, -0.05), Vector2(0.26, 0.05), Vector2(0.12, 0.10), Vector2(0.06, 0.20), Vector2(0.12, 0.27), Vector2(0.12, 0.35), Vector2(0.05, 0.43), Vector2(0.02, 0.75), Vector2(0.0, 0.76)], 12), Transform3D(Basis.IDENTITY, top), BRASS)
	var moon := []
	for i in 9:
		moon.append(Vector2.from_angle(deg_to_rad(40.0 + 280.0 * i / 8.0)) * 0.24)
	for i in range(7, 0, -1):
		moon.append(Vector2(0.075, 0.0) + Vector2.from_angle(deg_to_rad(52.0 + 256.0 * i / 8.0)) * 0.165)
	b.out.add(Painted.plate(moon, 0.05, 0.012), Transform3D(Basis(Vector3.UP, 0.5), top + Vector3(0.0, 0.98, 0.0)), [Color("ffe9a0")])
	# The shutter: it rolls aside when somebody is here.
	var wood := Painted.new()
	_shell(wood, 90.0 - SLIT - 2.0, 90.0 + SLIT + 2.0, -0.01, 0.84, 0.075, COPPER_OLD)
	_shell(wood, 90.0 - SLIT - 2.0, 90.0 + SLIT + 2.0, -0.01, 0.84, 0.045, COPPER, true)
	for t: float in [90.0 - SLIT - 2.0, 90.0, 90.0 + SLIT + 2.0]:
		var line := []
		for j in 8:
			line.append(_dome_at(t, j / 7.0 * 0.84, 0.085))
		wood.add(Painted.tube(line, 0.040, 5, 1), Transform3D.IDENTITY, BRASS)
	_shutter = Node3D.new()
	_shutter.add_child(wood.shown(false))
	b.extra(_shutter)


# ------------------------------------------------------------ the telescope

func _telescope() -> void:
	b.part("middle")
	var up := deg_to_rad(STEEP)
	# (Y of this frame is the way it looks.)
	var way := Vector3(cos(up), sin(up), 0.0)
	var tube := Transform3D(Basis(Vector3(sin(up), -cos(up), 0.0), way, Vector3(0.0, 0.0, 1.0)), HEART)
	var it: Painted = b.inner
	it.add(Painted.lathe([Vector2(0.0, -1.02), Vector2(0.075, -1.02), Vector2(0.095, -0.99), Vector2(0.095, -0.93), Vector2(0.062, -0.90), Vector2(0.062, -0.66), Vector2(0.10, -0.64)], 14), tube, [Color("5b352c"), Color("3d2420")])
	it.add(Painted.lathe([Vector2(0.10, -0.64), Vector2(0.135, -0.62), Vector2(0.135, -0.20), Vector2(0.205, -0.10), Vector2(0.205, 1.20)], 18), tube, BRASS)
	it.add(Painted.lathe([Vector2(0.205, 1.20), Vector2(0.285, 1.30), Vector2(0.285, 4.12), Vector2(0.335, 4.20)], 20), tube, Pal.RED)
	it.add(Painted.lathe([Vector2(0.335, 4.20), Vector2(0.355, 4.26), Vector2(0.355, 4.48), Vector2(0.30, 4.50), Vector2(0.29, 4.38)], 20), tube, BRASS)
	it.add(Painted.lathe([Vector2(0.295, 4.39), Vector2(0.20, 4.43), Vector2(0.0, 4.44)], 20), tube, [Color("a8d8e8")])
	for y: float in [-0.60, -0.23, 0.30, 0.98, 1.36, 2.30, 3.25, 4.06]:
		var r := 0.142 if y < -0.2 else (0.215 if y < 1.2 else 0.296)
		it.add(Painted.lathe([Vector2(r - 0.01, y - 0.045), Vector2(r + 0.018, y - 0.035), Vector2(r + 0.018, y + 0.035), Vector2(r - 0.01, y + 0.045)], 20), tube, BRASS if y > 1.2 or y < -0.2 else [Color("fbdc8c"), Color("c99a45")])
	# Stars painted on the red.
	for i in 7:
		var a := i * 2.2
		var side := Basis(Vector3.UP, a)
		_star(it, tube * Transform3D(side, side * Vector3(0.0, 0.0, -0.286) + Vector3(0.0, 1.62 + i * 0.29, 0.0)), 0.085, [STAR], 0.012)
	# A small finder on its back.
	var small := tube * Transform3D(Basis.IDENTITY, Vector3(-0.30, 0.35, 0.0))
	it.add(Painted.lathe([Vector2(0.0, -0.40), Vector2(0.04, -0.40), Vector2(0.04, -0.30), Vector2(0.055, -0.27), Vector2(0.055, 0.38), Vector2(0.075, 0.42), Vector2(0.075, 0.52), Vector2(0.0, 0.52)], 10), small, BRASS)
	for y: float in [-0.12, 0.24]:
		it.add(Painted.block(Vector3(0.14, 0.05, 0.06), 0.01), tube * Transform3D(Basis.IDENTITY, Vector3(-0.20, 0.35 + y, 0.0)), Building.IRON)
	# What carries it: a turned column on three lion's feet, and a fork.
	var at := Transform3D(Basis.IDENTITY, Vector3(HEART.x, FLOOR_Y, HEART.z))
	it.add(Painted.lathe([Vector2(0.34, 0.03), Vector2(0.34, 0.09), Vector2(0.24, 0.14), Vector2(0.16, 0.24), Vector2(0.125, 0.40), Vector2(0.16, 0.50), Vector2(0.115, 0.60), Vector2(0.105, 0.86), Vector2(0.17, 0.92), Vector2(0.17, 0.98), Vector2(0.0, 0.99)], 16), at, Building.TIMBER, 0.7)
	for i in 3:
		var a := TAU * i / 3.0 + 0.5
		it.add(Painted.tube([Vector3(cos(a) * 0.12, 0.30, sin(a) * 0.12), Vector3(cos(a) * 0.38, 0.22, sin(a) * 0.38), Vector3(cos(a) * 0.54, 0.05, sin(a) * 0.54), Vector3(cos(a) * 0.64, 0.05, sin(a) * 0.64)], [0.05, 0.045, 0.045, 0.055], 7, 2), at, Building.TIMBER)
	for s: float in [-1.0, 1.0]:
		it.add(Painted.bar([Vector3(0.0, 0.94, s * 0.05), Vector3(0.0, 1.02, s * 0.26), Vector3(0.0, 1.30, s * 0.29), Vector3(0.0, 1.50, s * 0.27)], 0.13, 0.06, Vector3.RIGHT, 0.014), at, Building.IRON)
		it.add(Painted.lathe([Vector2(0.09, 0.0), Vector2(0.09, 0.03), Vector2(0.05, 0.06), Vector2(0.0, 0.065)], 12), at * Transform3D(Basis(Vector3.RIGHT, s * PI * 0.5), Vector3(0.0, HEART.y - FLOOR_Y, s * 0.28)), BRASS)
	b.solid_post(at, 0.30, 1.2, "thing")
	b.solid_post(Transform3D(Basis.IDENTITY, Vector3(1.75, FLOOR_Y, 0.0)), 0.2, 0.05, "thing")
	# Two wheels with teeth that turn when the dome opens.
	for wheel: Array in [[Vector3(HEART.x, 1.62, -0.42), 0.34, 16], [Vector3(HEART.x + 0.10, 1.13, -0.42), 0.165, 8]]:
		var wood := Painted.new()
		var r: float = wheel[1]
		var teeth: int = wheel[2]
		var line := []
		for i in teeth * 4:
			line.append(Vector2.from_angle(TAU * (i + 0.5) / (teeth * 4)) * (r if i % 4 < 2 else r - 0.045))
		wood.add(Painted.plate(line, 0.035, 0.006), Transform3D.IDENTITY, BRASS)
		wood.add(Painted.lathe([Vector2(r * 0.66, 0.018), Vector2(r * 0.62, 0.026), Vector2(0.0, 0.026)], 18), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO), [Color("fbdc8c"), Color("c99a45")])
		for i in 5:
			var p := Vector2.from_angle(TAU * i / 5.0) * r * 0.40
			wood.add(Painted.lathe([Vector2(r * 0.13, 0.026), Vector2(r * 0.12, 0.030), Vector2(0.0, 0.030)], 9), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(p.x, p.y, 0.0)), [Color("7a4a2c"), Color("55321f")])
		var pivot := Node3D.new()
		pivot.position = wheel[0]
		pivot.add_child(wood.shown(false))
		_wheels.append(pivot)
		b.extra(pivot)
	# She stands on a small box to look into it.
	var box := Vector3(HEART.x - 1.28, FLOOR_Y, 0.0)
	it.add(Painted.block(Vector3(0.52, 0.055, 0.56), 0.014), Transform3D(Basis.IDENTITY, box + Vector3(0.0, 0.055, 0.0)), Building.TIMBER_PALE, 0.9)
	for s: float in [-1.0, 1.0]:
		it.add(Painted.block(Vector3(0.46, 0.05, 0.06), 0.01), Transform3D(Basis.IDENTITY, box + Vector3(0.0, 0.02, s * 0.20)), Building.TIMBER)
	var eye := Offer.new("[E]  Katso tähtiä", 0.75, _look)
	eye.position = Vector3(HEART.x - 1.15, 0.75, 0.0)
	b.extra(eye)


func _look(_who: Node) -> void:
	Game.page_requested.emit("res://scripts/ui_stars.gd", {})


# ------------------------------------------------------------ what is in it

func _inside_things() -> void:
	# On the walls hang drawings of the sky: three of the pictures, white on blue.
	for hang: Array in [[2, "cat"], [6, "crown"], [4, "fish"]]:
		b.part(SIDE[hang[0]])
		var at := _turned(float(hang[0]) * 45.0, FAR - 0.23, 1.50)
		at = Transform3D(at.basis * Basis(Vector3.UP, PI), at.origin)
		b.inner.add(Painted.block(Vector3(0.98, 0.86, 0.02), 0.006), at, Building.CORNER)
		b.inner.add(Painted.block(Vector3(0.90, 0.78, 0.02), 0.004), Building.shift(at, 0.0, 0.0, 0.006), NIGHT_DEEP)
		for s: float in [-1.0, 1.0]:
			b.inner.add(Painted.tube([Vector3(-0.53, s * 0.44, 0.0), Vector3(0.53, s * 0.44, 0.0)], 0.022, 6, 1), at, Building.TIMBER)
		var it: Dictionary = Signs.SIGNS[hang[1]]
		var way: Array = it["way"]
		for i in way.size() - 1:
			var p: Vector2 = it["stars"][way[i]] * 0.32
			var q: Vector2 = it["stars"][way[i + 1]] * 0.32
			b.inner.add(Painted.tube([Vector3(-p.x, p.y, -0.018), Vector3(-q.x, q.y, -0.018)], 0.005, 3, 1), at, [Color("fff0c0")])
			_star(b.inner, at * Transform3D(Basis.IDENTITY, Vector3(-p.x, p.y, -0.022)), 0.036, [STAR], 0.008)
	# A long low shelf with books along the back, and what an astronomer needs on it.
	b.part("back")
	var back := _turned(180.0, FAR - 0.42)
	back = Transform3D(back.basis * Basis(Vector3.UP, PI), back.origin)
	for y: float in [0.05, 0.40, 0.75]:
		b.inner.add(Painted.block(Vector3(1.86, 0.045, 0.32), 0.010), Building.shift(back, 0.0, FLOOR_Y + y, 0.0), Building.TIMBER_PALE, 0.9)
	for x: float in [-0.93, 0.0, 0.93]:
		b.inner.add(Painted.block(Vector3(0.05, 0.78, 0.32), 0.010), Building.shift(back, x, FLOOR_Y + 0.39, 0.0), Building.TIMBER, 0.9)
	b.solid(Building.shift(back, 0.0, FLOOR_Y + 0.4, 0.0), Vector3(1.9, 0.8, 0.34), Vector3.ZERO, "thing")
	var paints := [Pal.RED, Pal.DENIM, Pal.YELLOW, Pal.LEAF, Pal.PLUM, Pal.ROSE, Building.CORNER]
	var x := -0.86
	var i := 0
	while x < 0.84:
		var w := 0.045 + 0.022 * ((i * 5) % 3)
		if absf(x) > 0.05 and i % 9 != 7:
			var h := 0.22 + 0.028 * ((i * 7) % 4)
			b.fine.add(Painted.block(Vector3(w, h, 0.20), 0.008), Building.shift(back, x + w * 0.5, FLOOR_Y + 0.073 + h * 0.5 + (0.35 if i % 2 == 0 else 0.0), 0.02), paints[(i * 3) % 7])
			b.fine.add(Painted.block(Vector3(w + 0.004, 0.02, 0.204), 0.003), Building.shift(back, x + w * 0.5, FLOOR_Y + 0.073 + h * 0.74 + (0.35 if i % 2 == 0 else 0.0), 0.02), BRASS)
		x += w * 0.62 + 0.012
		i += 1
	for thing: Array in [["globe", Vector3(-0.62, 0.775, 0.0), 0.62], ["candle", Vector3(0.0, 0.775, 0.0), 1.0]]:
		if thing[0] == "globe":
			var globe: Node3D = Props.make("globe", {}, {"solid": false})
			globe.transform = Building.shift(back, (thing[1] as Vector3).x, FLOOR_Y + (thing[1] as Vector3).y, 0.0) * Transform3D(Basis.from_scale(Vector3.ONE * float(thing[2])), Vector3.ZERO)
			b.extra(globe)
	b.lantern(back * Vector3(0.68, FLOOR_Y + 0.775 + 0.45, 0.0), 1.05, Building.GILT, b.inner)
	# A stool with a cushion, rolled maps in a basket.
	b.part("middle")
	for k in 5:
		var a := k * 1.25
		var at := Transform3D(Basis(Vector3.RIGHT, 0.14 * cos(a)) * Basis(Vector3.BACK, 0.14 * sin(a)), Vector3(1.55 + 0.07 * cos(a), FLOOR_Y + 0.28, 1.45 + 0.07 * sin(a)))
		b.inner.add(Painted.lathe([Vector2(0.0, -0.26), Vector2(0.035, -0.26), Vector2(0.035, 0.30 + 0.05 * (k % 2)), Vector2(0.0, 0.30 + 0.05 * (k % 2))], 8), at, Building.CORNER)
		b.inner.add(Painted.lathe([Vector2(0.039, 0.10), Vector2(0.039, 0.14)], 8), at, [Pal.RED, Pal.DENIM, Pal.YELLOW][k % 3])
	b.inner.add(Painted.lathe([Vector2(0.15, 0.0), Vector2(0.19, 0.12), Vector2(0.18, 0.26), Vector2(0.195, 0.28), Vector2(0.17, 0.29), Vector2(0.14, 0.05)], 13), Transform3D(Basis.IDENTITY, Vector3(1.55, FLOOR_Y, 1.45)), Building.LOG_END, 0.8)
	a_cat(Vector3(-1.45, FLOOR_Y, 1.35), 150.0, {"build": "fluffy", "fur": Pal.GREY, "belly": Pal.WHITE, "bib": 1.0, "gear": "glasses,scarf_red"}, "sit")


func _outside_things() -> void:
	# One steps up on two broad stones.
	b.part("middle")
	b.steps(_turned(0.0, FAR + 0.08), FLOOR_Y - 0.02, 1.9)
	# Beside the door a post with a sign: a star and a telescope, and on top of it the owl.
	b.part("middle")
	var at := Transform3D(Basis(Vector3.UP, 0.12), Vector3(2.55, Building.ground(2.55, 3.45), -3.45))
	b.out.add(Painted.tube([Vector3(0.0, -0.3, 0.0), Vector3(0.015, 0.8, 0.0), Vector3(0.0, 1.62, 0.0)], [0.07, 0.058, 0.055], 7, 2), at, Building.TIMBER, 0.8)
	b.out.add(Painted.tube([Vector3(-0.30, 1.60, 0.0), Vector3(0.0, 1.625, 0.0), Vector3(0.30, 1.60, 0.0)], 0.040, 6, 2), at, Building.TIMBER)
	b.out.add(Painted.plate([Vector2(-0.42, -0.17), Vector2(0.36, -0.18), Vector2(0.52, 0.0), Vector2(0.36, 0.18), Vector2(-0.42, 0.17)], 0.05, 0.012), Building.shift(at, -0.05, 1.12, 0.07), NIGHT, 0.7)
	_star(b.out, Building.shift(at, -0.28, 1.12, 0.105), 0.10, [STAR], 0.02)
	_star(b.out, Building.shift(at, -0.08, 1.16, 0.105), 0.06, [STAR], 0.02)
	b.out.add(Painted.tube([Vector3(0.05, 1.06, -0.105), Vector3(0.22, 1.15, -0.105)], [0.028, 0.040], 7, 1), at, BRASS)
	b.solid_post(at, 0.12, 1.6, "thing")
	_owl = Clay.body("night_owl")
	_owl.transform = at * Transform3D(Basis(Vector3.UP, -0.15) * Basis.from_scale(Vector3.ONE * 1.15), Vector3(0.0, 1.645, 0.03))
	_owl_head = _owl.find_bone("head")
	b.extra(_owl)


# ------------------------------------------------------------ what moves

func _near(delta: float, at: Vector3) -> void:
	_clock += delta
	var goal := 1.0 if inside or Vector2(at.x, at.z).length() < 4.6 else 0.0
	if goal != _rolled:
		if (_rolled == 0.0 and goal == 1.0) or (_rolled == 1.0 and goal == 0.0):
			Sfx.play("rail_clack", -13.0, 0.55)
		_rolled = move_toward(_rolled, goal, delta * 0.42)
		var s := smoothstep(0.0, 1.0, _rolled)
		_shutter.rotation.y = -deg_to_rad(ROLL) * s
		_wheels[0].rotation.z = s * 4.0
		_wheels[1].rotation.z = -s * 8.2
	# The owl looks at her, quickly and then not at all for a while, as owls do.
	if is_instance_valid(_owl):
		var to := _owl.transform.affine_inverse() * at
		var wish := clampf(atan2(-to.x, -to.z), -2.6, 2.6) if at.distance_to(_owl.position) < 9.0 else 0.9 * signf(sin(_clock * 0.4))
		if absf(wish - _owl_turn) > 0.35 or fposmod(_clock, 2.4) < 0.3:
			_owl_turn = lerpf(_owl_turn, wish, 1.0 - exp(-9.0 * delta))
		_owl.set_bone_pose_rotation(_owl_head, Quaternion(Vector3.UP, _owl_turn) * Quaternion(Vector3.BACK, 0.16 * sin(_clock * 0.7)))
