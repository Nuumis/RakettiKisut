extends "res://scripts/world.gd"
## The climbing planet (Kiipeilyplaneetta): a soft carpet to walk on, and all
## over it giant cat trees (cat_tree.gd). Beside the landing place stands an easy
## one where she learns the ropes, five tall ones have a bell on top, and the
## tallest of all is on the far side. climb_quest.gd has the story.
##
## Between them stand small cat trees, scratching boards, boxes, balls of yarn
## and toy mice, close enough for the grappling hook to take her from one to the next.

const CatTree := preload("res://scripts/cat_tree.gd")
const Bell := preload("res://scripts/climb_bell.gd")
const ClimbQuest := preload("res://scripts/climb_quest.gd")

const LANDING_AT := Vector2(0.0, 6.0)
const LESSON_AT := Vector2(0.0, -13.0)
## Where Mestari Tassu sits when the story is over.
const TASSU_HOME := Vector2(4.2, -6.4)
## The five towers with bells, and the tallest one.
const TOWERS := [Vector2(27.0, -27.0), Vector2(-29.0, -28.0), Vector2(47.0, 17.0), Vector2(-46.0, 21.0), Vector2(6.0, 46.0)]
const GIANT_AT := Vector2(4.0, -84.0)
const GIANT_HIGH := 26.0
const SMALL_TREES := 105

const RUG := [[Color("c2b8e8"), Color("958aca")], [Color("d6c4ec"), Color("a894d2")]]
const RUNNER := [Color("fbeccb"), Color("dcc596")]

var lesson: CatTree
var towers: Array[CatTree] = []
var giant: CatTree
var bells: Array[Bell] = []
var golden: Bell

## Every cat tree, tall and small.
var trees: Array[CatTree] = []
var _clear: Array = []  # [place, how far round it nothing else may stand]


func _init() -> void:
	title = "Kiipeilyplaneetta"
	jetpack_works = false  # climbing is the whole point
	house_at = Vector2(-14.5, 4.0)
	house_faces = Vector2(0.0, 3.0)
	var horizon := Color("fff2d6")
	var high := Color("f7c6b4")
	sky = {
		"day_horizon": horizon, "day_zenith": high, "dusk_horizon": horizon, "dusk_zenith": high,
		"night_horizon": horizon, "night_zenith": high,
		"cloud_day": Color("ffffff"), "cloud_day_under": Color("f6dccb"), "cloud_dusk": Color("ffffff"), "cloud_night": Color("ffffff"),
		"sun_color": Color("fffbe6"), "star_color": Pal.LEMON, "space_edge": Color("efb9a8"),
	}
	always = 1.0
	sun_slope = deg_to_rad(56.0)
	mote_color = Color("fff3cf")
	no_landing_here = "Kiipeilypuiden sekaan ei voi laskeutua. Lennetään aukiolle!"


func _ready() -> void:
	_build_rug()
	await rest()
	_build_house()
	await rest()
	_clear = [[village(LANDING_AT), 7.0], [village(house_at), House.SIZE + 1.0], [village(LESSON_AT), 6.0], [village(TASSU_HOME), 2.5], [village(GIANT_AT), 9.0]]
	for at in TOWERS:
		_clear.append([village(at), 7.0])
	var rng := RandomNumberGenerator.new()
	rng.seed = 1212
	lesson = _put(_lesson(), village(LESSON_AT))
	var makers := [_climbing_tree, _board_canyon, _carousel_tower, _tunnel_tower, _hammock_tower]
	for i in TOWERS.size():
		var tower := _put(makers[i].call(), village(TOWERS[i]))
		towers.append(tower)
		bells.append(_hang_bell(tower, 1.0))
		await rest()
	giant = _put(_giant_tower(), village(GIANT_AT))
	await rest()
	golden = _hang_bell(giant, 1.35)
	golden.rung = true
	await _plant_small_trees(rng)
	await rest()
	_scatter_toys(rng)
	await rest()
	var tuft_spots := _spots(700, rng, 0.0, 0.5)
	await rest()
	_tufts_in(tuft_spots, Mat.cel(Color("e2d6f4"), Color("a596d4")))
	await rest()
	await _paw_rugs(rng)
	await rest()
	await _add_life()
	await rest()
	quest = add_part(ClimbQuest.new(), "ClimbQuest")
	await rest()
	await preload("res://scripts/far/far_places.gd").build(self, preload("res://scripts/far/climb_places.gd").new())
	add_part(preload("res://scripts/far/far_digs.gd").new(), "Digs")  # (there are things in the ground here too)
	await rest()
	built = true


func rocket_home() -> Vector3:
	return village(LANDING_AT)


func hello() -> String:
	return "Tervetuloa takaisin Kiipeilyplaneetalle!"


func may_land(dir: Vector3) -> bool:
	return planet.arc(dir, village(LANDING_AT)) < 8.0


func nearest_land(dir: Vector3) -> Vector3:
	return dir if may_land(dir) else rocket_home()


## Until the story is over her wings flap only once. (The jetpack never works here.)
func may_fly() -> bool:
	return quest == null or quest.solved()


## The rocket goes round the tall trees.
func push_out(at: Vector3) -> Vector3:
	for tree in [lesson, giant] + towers:
		var up: Vector3 = tree.basis.y.normalized()
		var top: float = planet.ground_radius + tree.high + 5.0
		var high := at.dot(up)
		if high < 0.0 or high > top:
			continue
		var aside := at - up * high
		var need: float = tree.wide + 4.0
		if aside.length() < need:
			var over := up * (top - high)
			var out := (aside.normalized() if aside.length() > 0.1 else planet.plaza_east) * (need - aside.length())
			return out if out.length() < over.length() else over
	return Vector3.ZERO


func may_walk(dir: Vector3) -> bool:
	for tree in trees:
		if tree.wide > 0.0 and planet.arc(dir, tree.position.normalized()) < tree.wide + 0.5:
			return false
	return super(dir)


func is_free(dir: Vector3, _from_day_plaza: float, from_path: float) -> bool:
	for entry in _clear:
		if planet.arc(dir, entry[0]) < entry[1]:
			return false
	return planet.path_distance(dir) > from_path


func _build_rug() -> void:
	planet = Planet.new()
	planet.name = "Planet"
	planet.hill_seed = 31
	planet.hill_height = 1.3
	planet.pond_radius = 0.0
	planet.flat_spots = [[planet.plaza_dir, 11.0], [village(LESSON_AT), 6.0], [village(house_at), House.SIZE + 1.0], [village(GIANT_AT), 8.0]]
	for at in TOWERS:
		planet.flat_spots.append([village(at), 6.0])
	add_child(planet)
	var hub := village(Vector2(0.0, -2.0))
	var pieces := [[village(LANDING_AT), village(LESSON_AT)], [hub, village(house_at * 0.62)]]
	var foot := village(LESSON_AT)
	for i in TOWERS.size():
		pieces.append([foot if i < 2 else hub, village(TOWERS[i])])
	pieces.append([village(TOWERS[0]), village(GIANT_AT)])
	pieces.append([village(TOWERS[1]), village(GIANT_AT)])
	planet.set_paths(pieces, [[village(LANDING_AT), 4.4], [village(LESSON_AT), 4.4], [village(GIANT_AT), 7.0]])
	var ground: ShaderMaterial = planet.ground_material
	for paint in [["grass", RUG[0]], ["clover", RUG[1]], ["path", RUNNER], ["sand", RUNNER]]:
		ground.set_shader_parameter(paint[0] + "_lit", paint[1][0])
		ground.set_shader_parameter(paint[0] + "_shade", paint[1][1])


## Stands a cat tree on the ground at `dir`, its front (+Z) toward the landing place.
func _put(tree: CatTree, dir: Vector3, turn := 0.0) -> CatTree:
	tree.finish()
	add_child(tree)
	var frame := planet.upright_basis(dir, planet.plaza_dir if planet.arc(dir, planet.plaza_dir) > 0.5 else planet.plaza_south)
	tree.transform = Transform3D(frame * Basis(Vector3.UP, PI + turn), planet.ground_point(dir))
	trees.append(tree)
	return tree


func _hang_bell(tree: CatTree, big: float) -> Bell:
	var bell := Bell.new()
	bell.big = big
	bell.position = tree.bell_at
	tree.add_child(bell)
	return bell


# ------------------------------------------------------------ the tall ones

## Round and round one post: every step is an easy jump.
func _lesson() -> CatTree:
	var t := CatTree.new()
	t.name = "Lesson"
	t.post(Vector2.ZERO, -1.5, 8.6, 0.62)
	for k in 7:
		var a := (k - 0.0) * TAU / 6.0
		var at := Vector3(sin(a) * 2.7, 1.0 + k * 1.12, cos(a) * 2.7)
		t.disc(at, 1.15, CatTree.CARPETS[k % 5])
		t.arm(Vector3(0.0, at.y - 0.5, 0.0), at - Vector3(0.0, 0.5, 0.0))
		t.step(at)
		if k % 2 == 1:
			t.coin(at)
	t.disc(Vector3(0.0, 8.95, 0.0), 2.1, CatTree.CREAM)
	t.step(Vector3(0.0, 8.95, 0.0))
	t.toy(Vector3(2.0, 8.6, 0.0), 1.3, "ball")
	t.toy(Vector3(-1.7, 8.6, -1.0), 1.0, "mouse")
	return t


## Three posts with platforms between them, a hammock and a little house.
func _climbing_tree() -> CatTree:
	var t := CatTree.new()
	t.post(Vector2(-2.3, -1.0), -1.5, 11.0, 0.5)
	t.post(Vector2(2.3, -1.0), -1.5, 14.0, 0.5)
	t.post(Vector2(0.0, 2.7), -1.5, 7.5, 0.5)
	t.disc(Vector3(0.0, 1.3, 4.1), 1.3, CatTree.ROSE)
	t.disc(Vector3(-2.8, 2.8, 2.2), 1.25, CatTree.TEAL)
	t.arm(Vector3(0.0, 2.3, 2.7), Vector3(-2.8, 2.3, 2.2))
	t.slab(Vector3(-2.3, 4.3, -1.0), Vector2(2.9, 2.9), CatTree.MUSTARD)
	t.disc(Vector3(0.0, 5.8, -2.7), 1.25, CatTree.CREAM)
	t.arm(Vector3(-2.3, 5.3, -1.0), Vector3(0.0, 5.3, -2.7))
	t.hammock(Vector3(3.0, 6.7, -2.9), 1.3, CatTree.PLUM)
	t.arm(Vector3(2.3, 6.5, -1.0), Vector3(3.0, 6.5, -2.0))
	t.disc(Vector3(2.5, 9.3, 1.4), 1.3, CatTree.TEAL)
	t.arm(Vector3(2.3, 8.8, -1.0), Vector3(2.5, 8.8, 1.4))
	t.disc(Vector3(0.0, 7.85, 2.7), 1.75, CatTree.CREAM)
	t.cubby(Vector3(0.0, 7.85, 2.7), Vector3(2.3, 2.0, 2.2), CatTree.ROSE, PI)
	t.disc(Vector3(-2.3, 11.35, -1.0), 1.45, CatTree.MUSTARD)
	t.disc(Vector3(-0.6, 12.8, -3.1), 1.15, CatTree.ROSE)
	t.arm(Vector3(2.3, 12.3, -1.0), Vector3(-0.6, 12.3, -3.1))
	t.slab(Vector3(2.3, 14.35, -1.0), Vector2(3.3, 3.3), CatTree.TEAL)
	t.bell(Vector3(2.6, 14.35, -1.0))
	for entry in [[Vector3(0.0, 1.3, 4.1), "jump"], [Vector3(-2.8, 2.8, 2.2), "jump"], [Vector3(-2.3, 4.3, 0.0), "jump"], [Vector3(0.0, 5.8, -2.7), "jump"], [Vector3(3.0, 6.7, -2.9), "jump"],
			[Vector3(2.5, 9.3, 1.4), "bounce"], [Vector3(0.0, 9.85, 2.7), "jump"], [Vector3(-2.3, 11.35, 0.0), "jump"], [Vector3(-0.6, 12.8, -3.1), "jump"], [Vector3(1.5, 14.35, -1.9), "jump"]]:
		t.step(entry[0], entry[1])
	for at in [Vector3(-2.8, 2.8, 2.2), Vector3(0.0, 5.8, -2.7), Vector3(0.0, 7.95, 2.7), Vector3(-2.9, 11.35, -1.0)]:
		t.coin(at)
	t.toy(Vector3(2.5, 8.9, 2.2), 1.5, "feathers")
	t.toy(Vector3(-2.8, 2.4, 3.0), 1.0, "mouse")
	return t


## Two scratching boards face to face: she kicks off one and the other.
func _board_canyon() -> CatTree:
	var t := CatTree.new()
	t.board(Vector3(0.0, -1.2, -1.9), Vector2(4.4, 14.05), 0.0, CatTree.PLUM)
	t.board(Vector3(0.0, -1.2, 1.9), Vector2(4.4, 14.05), 0.0, CatTree.TEAL)
	t.slab(Vector3(3.3, 1.4, 0.0), Vector2(1.8, 2.8), CatTree.CREAM)
	t.slab(Vector3(1.1, 3.3, -0.95), Vector2(2.1, 1.4), CatTree.ROSE)
	t.slab(Vector3(-1.1, 6.7, 0.95), Vector2(2.1, 1.4), CatTree.MUSTARD)
	t.slab(Vector3(1.1, 10.05, -0.95), Vector2(2.1, 1.4), CatTree.ROSE)
	t.slab(Vector3(1.2, 11.65, 0.95), Vector2(1.9, 1.4), CatTree.TEAL)
	t.slab(Vector3(-1.1, 13.2, 0.0), Vector2(2.4, 5.0), CatTree.CREAM)
	t.bell(Vector3(-1.1, 13.2, 0.0))
	for entry in [[Vector3(3.3, 1.4, 0.0), "jump"], [Vector3(1.1, 3.3, -0.95), "jump"], [Vector3(-1.1, 6.7, 0.95), "kick"], [Vector3(1.1, 10.05, -0.95), "kick"], [Vector3(1.2, 11.65, 0.95), "jump"], [Vector3(-0.6, 13.2, 1.2), "jump"]]:
		t.step(entry[0], entry[1])
	# Pegs on the outsides, for those who like jumping better.
	for side: float in [-1.0, 1.0]:
		for k in 6:
			t.slab(Vector3(1.2 if k % 2 == 1 else -1.2, 1.4 + k * 2.1, 2.75 * side), Vector2(1.9, 1.3), CatTree.CARPETS[(k + int(side) + 1) % 5])
	for at in [Vector3(1.1, 3.3, -0.95), Vector3(-1.1, 6.7, 0.95), Vector3(1.1, 10.05, -0.95), Vector3(-1.2, 9.8, -2.75)]:
		t.coin(at)
	t.toy(Vector3(-2.1, 12.85, 1.0), 1.6, "ball")
	return t


## Platforms that go round and round a post, every floor the other way.
func _carousel_tower() -> CatTree:
	var t := CatTree.new()
	t.post(Vector2.ZERO, -1.5, 11.4, 0.7)
	for k in 5:
		t.carousel(1.4 + k * 2.1, 3.1, 3, 1.2, 0.28 * (1.0 if k % 2 == 0 else -1.0), CatTree.CARPETS[k])
		t.step(Vector3(0.0, 1.4 + k * 2.1, 3.1), "ride")
	t.disc(Vector3(0.0, 11.7, 0.0), 2.05, CatTree.CREAM)
	t.bell(Vector3(0.0, 11.7, 0.0))
	t.step(Vector3(0.0, 11.7, 1.6), "ride")
	for k in 3:
		t.toy(Vector3(sin(k * TAU / 3.0) * 1.8, 11.3, cos(k * TAU / 3.0) * 1.8), 1.1, ["mouse", "feathers", "ball"][k])
	for k in 4:
		t.coin(Vector3(0.0, 1.5 + k * 2.1, 4.4 * (1.0 if k % 2 == 0 else -1.0)))
	return t


## Up through tunnels, from corner to corner.
func _tunnel_tower() -> CatTree:
	var t := CatTree.new()
	var corners := [Vector2(-2.6, 2.6), Vector2(2.6, 2.6), Vector2(2.6, -2.6), Vector2(-2.6, -2.6)]
	for c: Vector2 in corners:
		t.post(c * 1.42, -1.5, 13.4, 0.36)
	t.post(Vector2.ZERO, -1.5, 14.2, 0.5)
	for k in 8:
		var c: Vector2 = corners[k % 4]
		var y := 1.2 + k * 1.7
		var at := Vector3(c.x, y, c.y)
		t.disc(at, 1.35, CatTree.CARPETS[k % 5])
		t.step(at, "jump" if k % 2 == 0 else "walk")
		if k % 2 == 0:
			t.coin(at)
		if k == 7:
			break
		var next: Vector2 = corners[(k + 1) % 4]
		var way := (next - c).normalized()
		var from := Vector3(c.x + way.x * 1.0, y, c.y + way.y * 1.0)
		var to := Vector3(next.x - way.x * 1.0, y + 1.7, next.y - way.y * 1.0)
		if k % 2 == 0:
			t.tunnel(from, to, CatTree.CARPETS[(k / 2 + 1) % 5], 0.95)
		else:
			var middle := (from + to) * 0.5
			t.disc(middle, 0.85, CatTree.CREAM)
			t.step(middle)
	t.disc(Vector3(0.0, 14.5, 0.0), 2.0, CatTree.MUSTARD)
	t.bell(Vector3(0.0, 14.5, 0.0))
	t.step(Vector3(-1.0, 14.5, -1.0))
	t.toy(Vector3(1.6, 14.1, 0.6), 1.4, "feathers")
	return t


## From hammock to hammock: hold ✕ and bounce.
func _hammock_tower() -> CatTree:
	var t := CatTree.new()
	t.post(Vector2.ZERO, -1.5, 13.6, 0.6)
	var list := [[Vector3(0.0, 0.9, 3.1), true], [Vector3(2.7, 3.5, 1.6), false], [Vector3(3.1, 4.1, -1.5), true], [Vector3(0.4, 7.0, -3.2), false], [Vector3(-2.7, 7.6, -1.8), true],
			[Vector3(-2.8, 10.4, 1.6), false], [Vector3(0.0, 11.0, 3.2), true]]
	for k in list.size():
		var at: Vector3 = list[k][0]
		if list[k][1]:
			t.hammock(at, 1.35, CatTree.CARPETS[k % 5])
		else:
			t.disc(at, 1.25, CatTree.CARPETS[k % 5])
			t.coin(at)
		t.arm(Vector3(0.0, at.y - 0.45, 0.0), at - Vector3(0.0, 0.45, 0.0) - Vector3(at.x, 0.0, at.z).normalized() * (1.0 if list[k][1] else 0.0))
		t.step(at, "bounce" if k % 2 == 1 else "jump")
	t.disc(Vector3(0.0, 13.95, 0.0), 2.1, CatTree.ROSE)
	t.bell(Vector3(0.0, 13.95, 0.0))
	t.step(Vector3(0.0, 13.95, 1.2), "bounce")
	t.toy(Vector3(1.6, 13.5, -0.8), 1.5, "mouse")
	t.toy(Vector3(2.7, 3.1, 2.4), 1.0, "ball")
	return t


## The tallest of them all. The platforms are too far apart to jump: here she needs the hook.
func _giant_tower() -> CatTree:
	var t := CatTree.new()
	t.name = "Giant"
	t.post(Vector2.ZERO, -2.0, GIANT_HIGH - 0.4, 1.25)
	for k in 6:
		var a := k * TAU * 0.28
		var out := Vector3(sin(a), 0.0, cos(a))
		var at := out * 4.0 + Vector3(0.0, 1.9 + k * 4.1, 0.0)
		if k % 2 == 0:
			t.slab(at, Vector2(3.4, 3.4), CatTree.CARPETS[k % 5], a)
		else:
			t.disc(at, 1.8, CatTree.CARPETS[k % 5])
		t.arm(Vector3(0.0, at.y - 0.5, 0.0), at - Vector3(0.0, 0.5, 0.0))
		t.step(at, "jump" if k == 0 else "hook")
		t.coin(at + out * 0.9)
		if k in [1, 3, 4]:
			# A ring to swing by, half way to the next.
			var b := (k + 0.5) * TAU * 0.28
			t.ring(Vector3(sin(b) * 6.4, at.y + 2.6, cos(b) * 6.4))
		if k in [1, 4]:
			t.toy(at - Vector3(0.0, 0.4, 0.0) + out * 1.2, 1.4, "mouse" if k == 1 else "feathers")
	var top := Vector3(0.0, GIANT_HIGH, 0.0)
	t.disc(top, 3.6, CatTree.CREAM)
	t.step(top + Vector3(sin(5 * TAU * 0.28), 0.0, cos(5 * TAU * 0.28)) * 2.9, "hook")
	# A round bed for the master.
	t.disc(top + Vector3(0.0, 0.3, -1.9), 1.0, CatTree.ROSE)
	t.bell(top + Vector3(0.0, 0.0, 0.4))
	return t


# ------------------------------------------------------------ small ones

func _small_tree(rng: RandomNumberGenerator, kind: int) -> CatTree:
	var t := CatTree.new()
	var colors := CatTree.CARPETS.duplicate()
	for i in range(colors.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap = colors[i]
		colors[i] = colors[j]
		colors[j] = swap
	match kind:
		0:
			# One post with platforms round it.
			var floors := rng.randi_range(2, 5)
			var tall := 1.0 + floors * 1.5
			t.post(Vector2.ZERO, -1.2, tall, 0.42)
			for k in floors:
				var a := k * 2.2
				var at := Vector3(sin(a) * 1.75, 1.0 + k * 1.5, cos(a) * 1.75)
				t.disc(at, rng.randf_range(1.0, 1.25), colors[k % 5])
				t.arm(Vector3(0.0, at.y - 0.48, 0.0), at - Vector3(0.0, 0.48, 0.0))
				if k == floors - 1:
					t.toy(at - Vector3(0.0, 0.4, 0.0) + Vector3(sin(a), 0.0, cos(a)) * 0.7, 1.1, ["ball", "mouse", "feathers"][rng.randi() % 3])
			t.disc(Vector3(0.0, tall + 0.3, 0.0), 1.2, colors[floors % 5])
			if rng.randf() < 0.5:
				t.coin(Vector3(0.0, tall + 0.3, 0.0))
		1:
			# A little house on legs with a lookout on its roof.
			for x: float in [-1.0, 1.0]:
				for z: float in [-1.0, 1.0]:
					t.post(Vector2(x * 1.15, z * 1.15), -1.2, 1.5, 0.24)
			t.slab(Vector3(0.0, 1.8, 0.0), Vector2(3.4, 3.4), colors[0])
			t.cubby(Vector3(0.0, 1.8, 0.2), Vector3(2.5, 2.1, 2.3), colors[1])
			t.ramp(Vector3(0.0, -0.2, -5.2), Vector3(0.0, 1.8, -1.7), 1.2, colors[2])
			t.post(Vector2(1.9, 1.9), -1.2, 5.0, 0.34)
			t.disc(Vector3(1.9, 5.3, 1.9), 1.15, colors[3])
			t.coin(Vector3(0.0, 1.9, 0.3))
		2:
			# Two posts with a bridge between them, and a hammock under it.
			var gap := rng.randf_range(2.8, 3.6)
			for side: float in [-1.0, 1.0]:
				t.post(Vector2(gap * side, 0.0), -1.4, 4.2, 0.42)
				t.disc(Vector3(gap * side, 4.5, 0.0), 1.3, colors[0])
				t.disc(Vector3((gap + 0.7) * side, 1.5 + 0.7 * (side + 1.0), 1.3), 1.0, colors[1])
			t.bridge(Vector3(-gap + 1.1, 4.5, 0.0), Vector3(gap - 1.1, 4.5, 0.0), colors[2])
			t.hammock(Vector3(0.0, 0.9, 0.0), 1.4, colors[3], 1.1)
			t.coin(Vector3(0.0, 4.3, 0.0))
		3:
			# A scratching board with a foot, and a step on each side.
			t.slab(Vector3(0.0, 0.3, 0.0), Vector2(3.8, 2.6), colors[0])
			t.board(Vector3(0.0, 0.2, 0.0), Vector2(3.0, rng.randf_range(4.2, 5.6)), 0.0, colors[1])
			t.slab(Vector3(0.8, 1.9, -0.8), Vector2(1.5, 1.2), colors[2])
			t.slab(Vector3(-0.8, 3.1, 0.8), Vector2(1.5, 1.2), colors[3])
		4:
			# A tunnel on the ground with a seat on top.
			t.tunnel(Vector3(0.0, 0.1, -2.4), Vector3(0.0, 0.1, 2.4), colors[0], 1.0)
			t.disc(Vector3(0.0, 2.62, 0.0), 1.25, colors[1])
			t.post(Vector2(1.8, 0.0), -1.2, 4.0, 0.34)
			t.disc(Vector3(1.8, 4.3, 0.0), 1.1, colors[2])
			t.coin(Vector3(0.0, 0.2, 0.0))
		_:
			# A tall scratching post with a ball on top: something for the hook.
			var tall := rng.randf_range(5.0, 8.5)
			t.post(Vector2.ZERO, -1.2, tall, 0.55)
			t.slab(Vector3(0.0, 0.3, 0.0), Vector2(2.8, 2.8), colors[0])
			t.disc(Vector3(0.0, tall + 0.3, 0.0), 1.35, colors[1])
			if rng.randf() < 0.7:
				t.coin(Vector3(0.0, tall + 0.3, 0.0))
	return t


## Small cat trees everywhere, so that there is always one within reach of the hook.
func _plant_small_trees(rng: RandomNumberGenerator) -> void:
	var count := 0
	for attempt in 6000:
		if count >= SMALL_TREES:
			break
		var dir := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
		if not is_free(dir, 0.0, 2.6):
			continue
		var near := false
		for tree in trees:
			if planet.arc(dir, tree.position.normalized()) < 7.4:
				near = true
				break
		if near:
			continue
		_put(_small_tree(rng, count % 6), dir, rng.randf() * TAU)
		count += 1
		if count % 4 == 0:
			await rest()
	# And one more beside every tree that stands alone.
	for tree in trees.duplicate():
		var dir: Vector3 = tree.position.normalized()
		if _nearest_tree(dir, tree) < 15.0:
			continue
		var side := dir.cross(Vector3(0.31, 0.2, 0.93)).normalized()
		for attempt in 60:
			var a := rng.randf() * TAU
			var spot := planet.offset_dir(dir, side, dir.cross(side), Vector2(cos(a), sin(a)) * rng.randf_range(9.0, 15.0))
			if is_free(spot, 0.0, 2.2) and _nearest_tree(spot, null) > 7.5:
				_put(_small_tree(rng, 5 if attempt % 2 == 0 else 0), spot, rng.randf() * TAU)
				break


func _nearest_tree(dir: Vector3, but: CatTree) -> float:
	var best := INF
	for tree in trees:
		if tree != but:
			best = minf(best, planet.arc(dir, tree.position.normalized()))
	return best


# ------------------------------------------------------------ toys on the floor

func _scatter_toys(rng: RandomNumberGenerator) -> void:
	var placed := []
	for k in 45:
		for attempt in 60:
			var dir := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
			if not is_free(dir, 0.0, 2.2) or not may_walk(dir):
				continue
			var near := false
			for other in placed:
				near = near or planet.arc(dir, other) < 6.0
			for tree in trees:
				near = near or planet.arc(dir, tree.position.normalized()) < tree.wide + 2.2
			if near:
				continue
			var node: Node3D = [_yarn_ball, _toy_mouse, _box, _feather_wand, _food_bowl][k % 5].call(rng)
			Build.melt(node)
			scatter(node, dir, rng.randf() * TAU, rng.randf_range(0.85, 1.25))
			_things.append(dir)
			_trees.append(dir)
			placed.append(dir)
			break


func _yarn_ball(rng: RandomNumberGenerator) -> Node3D:
	var b := Node3D.new()
	var r := rng.randf_range(0.9, 1.7)
	var paint: Array = CatTree.CARPETS[rng.randi() % 4]
	var dark := Mat.cel((paint[0] as Color).lerp(paint[1], 0.5), paint[1])
	Build.sphere(b, r, Mat.pair(paint), Vector3(0.0, r * 0.92, 0.0), Vector3.ONE, 22)
	for k in 7:
		Build.torus(b, r * 0.985, r * 1.035, dark, Vector3(0.0, r * 0.92, 0.0), Vector3(k * 47.0, k * 71.0, k * 33.0))
	Build.rope(b, [Vector3(r * 0.5, 0.12, r * 0.6), Vector3(r * 1.1, 0.07, r * 1.1), Vector3(r * 1.5, 0.07, r * 0.6), Vector3(r * 2.2, 0.06, r * 1.0)], [0.06, 0.06, 0.06, 0.05], Mat.pair(paint), 6)
	_solid_ball(b, r, Vector3(0.0, r * 0.92, 0.0))
	return b


func _solid_ball(parent: Node3D, r: float, at: Vector3) -> void:
	var body := StaticBody3D.new()
	var node := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = r
	node.shape = ball
	node.position = at
	body.add_child(node)
	parent.add_child(body)


func _toy_mouse(rng: RandomNumberGenerator) -> Node3D:
	var m := Node3D.new()
	var paint: Array = [[Color("c3c6d6"), Color("8f94ac")], CatTree.TEAL, CatTree.ROSE][rng.randi() % 3]
	var fur := Mat.pair(paint)
	var pink := Mat.cel(Color("ffb9c0"), Color("e08a98"))
	Build.sphere(m, 0.95, fur, Vector3(0.0, 0.75, 0.15), Vector3(0.85, 0.86, 1.35), 20)
	Build.sphere(m, 0.5, fur, Vector3(0.0, 0.62, -0.95), Vector3(0.95, 0.85, 1.1), 16)
	Build.sphere(m, 0.12, pink, Vector3(0.0, 0.6, -1.5), Vector3.ONE, 10)
	for side: float in [-1.0, 1.0]:
		Build.sphere(m, 0.36, fur, Vector3(0.42 * side, 1.35, -0.6), Vector3(1.0, 1.0, 0.3), 14)
		Build.sphere(m, 0.25, pink, Vector3(0.42 * side, 1.35, -0.69), Vector3(1.0, 1.0, 0.2), 12)
		Build.sphere(m, 0.08, Mat.glow(Pal.COFFEE), Vector3(0.24 * side, 0.82, -1.3), Vector3(1.0, 1.2, 0.8), 8)
	Build.rope(m, [Vector3(0.0, 0.4, 1.35), Vector3(0.2, 0.12, 1.9), Vector3(-0.2, 0.1, 2.5), Vector3(0.3, 0.12, 3.0)], [0.08, 0.07, 0.06, 0.04], pink, 7)
	# The key of a wind-up toy.
	Build.cylinder(m, 0.05, 0.05, 0.4, Mat.pair(Pal.YELLOW), Vector3(0.0, 1.65, 0.3), Vector3.ZERO, 8)
	for side: float in [-1.0, 1.0]:
		Build.torus(m, 0.08, 0.16, Mat.pair(Pal.YELLOW), Vector3(0.14 * side, 1.92, 0.3), Vector3(90.0, 0.0, 0.0))
	_solid_ball(m, 0.82, Vector3(0.0, 0.78, 0.3))
	_solid_ball(m, 0.5, Vector3(0.0, 0.62, -0.9))
	return m


## A cardboard box, with its flaps open. Every cat's favourite.
func _box(rng: RandomNumberGenerator) -> Node3D:
	var b := Node3D.new()
	var card := Mat.pair(CatTree.BOX)
	var inside := Mat.cel(Color("c08f58"), Color("94673a"))
	var w := rng.randf_range(2.0, 2.8)
	var h := rng.randf_range(0.95, 1.5)
	for k in 4:
		var side := Build.pivot(b, Vector3.ZERO, Vector3(0.0, k * 90.0, 0.0))
		Build.box(side, Vector3(w, h, 0.1), card, Vector3(0.0, h * 0.5 - 0.1, w * 0.5))
		Build.box(side, Vector3(w - 0.1, 0.05, 0.75), card, Vector3(0.0, h - 0.22, w * 0.5 + 0.38), Vector3(22.0 + k * 9.0, 0.0, 0.0))
	Build.box(b, Vector3(w, 0.1, w), inside, Vector3(0.0, 0.04, 0.0))
	Build.sphere(b, 0.16, Mat.pair(Pal.RED), Vector3(0.0, h * 0.5 - 0.15, w * 0.5 + 0.05), Vector3(1.0, 0.8, 0.2), 10)
	for k in 3:
		Build.sphere(b, 0.07, Mat.pair(Pal.RED), Vector3((k - 1) * 0.17, h * 0.5 + 0.08, w * 0.5 + 0.05), Vector3(1.0, 1.0, 0.3), 8)
	for k in 4:
		var a := k * PI * 0.5
		var long := Vector3(w, h, 0.12) if k % 2 == 0 else Vector3(0.12, h, w)
		Decor.solid_box(b, long, Vector3(sin(a) * w * 0.5, h * 0.5 - 0.1, cos(a) * w * 0.5))
	return b


## A wand with feathers on a string, stuck in the rug.
func _feather_wand(rng: RandomNumberGenerator) -> Node3D:
	var w := Node3D.new()
	var tall := rng.randf_range(4.5, 6.5)
	Build.rope(w, [Vector3(0.0, -0.5, 0.0), Vector3(0.1, tall * 0.5, 0.0), Vector3(0.7, tall * 0.85, 0.0), Vector3(1.7, tall, 0.0)], [0.14, 0.11, 0.08, 0.05], Mat.pair(CatTree.WOOD), 8, 4)
	var end := Vector3(1.75, tall - 1.5, 0.0)
	Build.cylinder(w, 0.02, 0.02, 1.5, Mat.pair(CatTree.CREAM), end + Vector3(0.0, 0.75, 0.0), Vector3.ZERO, 5)
	for k in 6:
		var feather := Build.pivot(w, end, Vector3(26.0, k * 60.0, 0.0))
		Build.sphere(feather, 0.6, Mat.pair(CatTree.CARPETS[k % 4]), Vector3(0.0, -0.5, 0.0), Vector3(0.28, 1.0, 0.1), 10)
	Decor.solid_cylinder(w, 0.2, 2.5)
	return w


## A bowl of crunchy fish, as wide as she is tall.
func _food_bowl(rng: RandomNumberGenerator) -> Node3D:
	var b := Node3D.new()
	var paint: Array = [Pal.DENIM, Pal.RED, CatTree.TEAL][rng.randi() % 3]
	Build.lathe(b, [Vector3(0.95, 0.42, 0.0), Vector3(1.05, 0.5, 0.0), Vector3(1.16, 0.46, 0.0), Vector3(1.4, -0.05, 0.0)], Mat.pair(paint), Vector3.ZERO, Vector3.ZERO, 26)
	Build.cylinder(b, 0.97, 0.97, 0.06, Mat.pair(CatTree.BOX), Vector3(0.0, 0.42, 0.0), Vector3.ZERO, 22)
	for k in 14:
		var a := k * 2.4
		var r := 0.82 * sqrt((k + 0.5) / 14.0)
		Build.sphere(b, 0.13, Mat.pair(CatTree.MUSTARD if k % 3 else CatTree.BOX), Vector3(sin(a) * r, 0.5, cos(a) * r), Vector3(1.4, 0.7, 0.9), 8)
	Decor.solid_cylinder(b, 1.15, 0.8)
	return b


## Big paw prints woven into the rug.
func _paw_rugs(rng: RandomNumberGenerator) -> void:
	var pad := SphereMesh.new()
	pad.radius = 0.5
	pad.height = 0.06
	pad.radial_segments = 14
	pad.rings = 4
	var toe := SphereMesh.new()
	toe.radius = 0.2
	toe.height = 0.05
	toe.radial_segments = 10
	toe.rings = 4
	var pads := []
	var toes := []
	for spot in _spots(60, rng, 0.0, 1.8):
		if not may_walk(spot[0]):
			continue
		pads.append([spot[0], 1.0, spot[2]])
		var frame := planet.upright_basis(spot[0], planet.plaza_dir).rotated(spot[0], spot[2])
		for k in 4:
			var a := (k - 1.5) * 0.52
			var dir: Vector3 = (planet.ground_point(spot[0]) + frame * Vector3(sin(a) * 0.78, 0.0, -cos(a) * 0.78)).normalized()
			toes.append([dir, 1.0, spot[2]])
	_carpet(pad, Mat.cel(Color("f3e7fb"), Color("c3b3e2")), pads, 0.01)
	await rest()
	_carpet(toe, Mat.cel(Color("f3e7fb"), Color("c3b3e2")), toes, 0.01)
	await rest()


func _add_life() -> void:
	for entry in [["Kipa", Vector2(12.5, 9.0), {"fur": Pal.GINGER, "belly": Pal.WHITE, "socks": Pal.WHITE}, ["Pidä ✕ pohjassa, niin hyppäät korkeammalle.", "Riippumatto pomppii! Kokeile."]],
			["Raapa", Vector2(-34.0, -18.0), {"fur": Pal.GREY, "stripes": Pal.COFFEE_PAIR}, ["Hyppää seinästä seinään! Kolme kertaa saa potkaista.", "Raapiminen on ihanaa."]],
			["Uninen", Vector2(17.0, -40.0), {"fur": Pal.CREAM}, ["Haaav... Jättitornin sänky on pehmein.", "Koukku tarttuu myös kultaisiin renkaisiin."]]]:
		add_cat(entry[0], village(entry[1]), entry[2], entry[3])
	var life := Wildlife.new()
	life.add_herd("bird", 5, [0, 1], village(Vector2(6.0, 12.0)), 5.0)
	life.add_herd("bird", 4, [1, 0], village(Vector2(-20.0, -14.0)), 6.0)
	life.add_herd("rabbit", 3, [1, 1, 0], village(Vector2(14.0, 14.0)), 4.0)
	wildlife = add_part(life, "Wildlife")
	await rest()
	var hidden := Secrets.new()
	hidden.number = 11
	for id in ["golden_claw", "cat_scroll", "nap_box", "wind_up_mouse", "tiny_ninja"]:
		hidden.hide_thing(id)
	secrets = add_part(hidden, "Secrets")
	await rest()
