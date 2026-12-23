extends "res://scripts/farm/work.gd"
## One bed of the garden, 1.5 metres long. What grows in it is told by the little sign at its end. She sows it, it comes
## up, and it grows by itself, also while she is away or the game is off; water makes it grow a good piece at once.
## Then she pulls it up, plant by plant: tug, tug, plop. Sometimes a carrot has two legs, and goes for a little walk.
##
## `which` is its number; how far it has grown is in Game.extra["farm_beds"][which]: [how far (0 to 1), when that was].

const News := preload("res://scripts/farm/news.gd")
const Build := preload("res://scripts/build.gd")
const Clay := preload("res://scripts/clay.gd")

const KINDS := {
	"carrot": {"many": 4, "green": "prop_crop_carrot_green", "ripe": "prop_crop_carrot_ripe", "pulled": "crop_carrot_pulled", "hold": -0.02, "sow": "porkkanoita", "pick": "Vedä porkkanat"},
	"strawberry": {"many": 4, "green": "prop_crop_strawberry_green", "ripe": "prop_crop_strawberry_ripe", "pulled": "strawberry", "hold": 0.0, "sow": "mansikoita", "pick": "Poimi mansikat"},
	"pea": {"many": 4, "green": "prop_crop_pea_green", "ripe": "prop_crop_pea_ripe", "pulled": "pea", "hold": 0.0, "sow": "herneitä", "pick": "Poimi herneet"},
	"pumpkin": {"many": 2, "green": "prop_crop_pumpkin_green", "ripe": "prop_crop_pumpkin_ripe", "pulled": "pumpkin", "hold": -0.1, "sow": "kurpitsoita", "pick": "Nosta kurpitsat", "fruit": "prop_pumpkin"},
	"sunflower": {"many": 3, "green": "sunflower", "ripe": "sunflower", "pulled": "sunflower", "hold": 0.0, "sow": "auringonkukkia", "pick": "Poimi auringonkukat", "size": 0.72},
}
## Seconds until it is ripe, when nobody waters it, and how much a can of water is worth.
const GROWS := 420.0
const WATER := 0.36
const WET_FOR := 50.0
const SPROUTS := 0.03
const GREEN := 0.38
const EARTH := [Color("8a6248"), Color("5f4231")]
const EARTH_WET := [Color("5d4033"), Color("402b25")]

var kind := "carrot"
var which := 0

var _soil: MeshInstance3D
var _plants: MultiMeshInstance3D
var _fruit: MultiMeshInstance3D
var _shown := ""
var _wet := 0.0
var _size := PackedFloat32Array([1.0, 1.0, 1.0, 1.0])   # each plant's own size, which springs
var _going := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _there := [true, true, true, true]
var _look_again := 0.0
var _doing := ""
var _side := 1.0
var _walk := 0.3
var _done := 0
var _tool: Node3D
var _drops := 0.0
var _hurry := 0.0
var _funny := false
var _extra_growth := 0.0
static var _coats := {}


func _ready() -> void:
	add_to_group("interactable")
	_soil = MeshInstance3D.new()
	_soil.mesh = Clay.mesh("prop_crop_soil")
	_soil.material_override = _earth(false)
	_soil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_soil.visibility_range_end = 60.0
	add_child(_soil)
	_sign()
	_plants = _many()
	if KINDS[kind].has("fruit"):
		_fruit = _many()
		_fruit.multimesh.mesh = Clay.mesh(KINDS[kind]["fruit"])
		_fruit.material_override = Clay.paint(KINDS[kind]["fruit"])
	_refresh()


## A little board on a stake at the end of the bed, with what grows here lying on it.
func _sign() -> void:
	var it := Node3D.new()
	it.position = Vector3(0.80, 0.0, -0.16)
	it.rotation.y = -0.25
	add_child(it)
	Build.box(it, Vector3(0.035, 0.42, 0.025), Mat.pair(Pal.WOOD), Vector3(0.0, 0.17, 0.0))
	Build.box(it, Vector3(0.24, 0.20, 0.022), Mat.pair(Pal.CREAM), Vector3(0.0, 0.42, -0.02), Vector3(0.0, 0.0, 3.0))
	var model := MeshInstance3D.new()
	var what: String = "prop_" + str(KINDS[kind]["pulled"])
	model.mesh = Clay.mesh(what)
	model.material_override = Clay.paint(what)
	var box := model.mesh.get_aabb()
	var size := 0.17 / maxf(maxf(box.size.x, box.size.y), box.size.z)
	var tip := Basis(Vector3.RIGHT, -PI * 0.5) if box.size.z > box.size.y * 1.3 else Basis.IDENTITY
	model.transform = Transform3D(Basis.from_scale(Vector3(size, size, size * 0.35)) * tip, Vector3(0.0, 0.42, -0.035))
	model.position -= model.basis * box.get_center()
	it.add_child(model)
	Build.no_shadows(it)
	for one: GeometryInstance3D in it.find_children("*", "GeometryInstance3D", true, false):
		one.visibility_range_end = 26.0


func _earth(wet: bool) -> Material:
	if not _coats.has(wet):
		_coats[wet] = Clay.paint("prop_crop_soil", {"soil": EARTH_WET, "soil2": EARTH} if wet else {})
	return _coats[wet]


func _many() -> MultiMeshInstance3D:
	var it := MultiMeshInstance3D.new()
	it.multimesh = MultiMesh.new()
	it.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	it.visibility_range_end = 48.0
	it.custom_aabb = AABB(Vector3(-0.9, -0.1, -0.4), Vector3(1.8, 1.8, 0.8))
	add_child(it)
	return it


# ------------------------------------------------------------ growing

func _state() -> Array:
	var all: Array = Game.extra.get("farm_beds", [])
	while all.size() <= which:
		# The first time: some of them are on their way already.
		all.append([[0.0, 0.62, 0.0, 1.0, 0.45, 0.0, 1.0, 0.0][all.size() % 8], _now()])
	Game.extra["farm_beds"] = all
	return all[which]


func _now() -> float:
	return Time.get_unix_time_from_system()


func grown() -> float:
	var it := _state()
	var from := float(it[0])
	if from <= 0.0:
		return 0.0
	return clampf(from + maxf(0.0, _now() - float(it[1])) / GROWS, 0.0, 1.0)


func set_grown(how_far: float) -> void:
	var it := _state()
	it[0] = clampf(how_far, 0.0, 1.0)
	it[1] = _now()
	Game.save_game()


func _spot(i: int) -> Vector3:
	var many: int = KINDS[kind]["many"]
	var x: float = lerpf(-0.555, 0.555, i / float(many - 1)) if many > 2 else (-0.36 if i == 0 else 0.36)
	return Vector3(x, 0.075, 0.0)


## Shows it as it is now.
func _refresh() -> void:
	var g := grown()
	var it: Dictionary = KINDS[kind]
	var form := "" if g <= 0.0 else ("sprout" if g < GREEN else ("green" if g < 1.0 else "ripe"))
	if form != _shown:
		_shown = form
		if form != "":
			var model: String = "prop_crop_sprout" if form == "sprout" else it[form]
			_plants.multimesh.instance_count = 0
			_plants.multimesh.mesh = Clay.mesh(model)
			_plants.multimesh.instance_count = int(it["many"])
			_plants.material_override = Clay.paint(model)
		_plants.visible = form != ""
		if _fruit != null:
			_fruit.multimesh.instance_count = int(it["many"])
			_fruit.visible = form == "ripe"
	if form == "":
		return
	var size := 1.0
	match form:
		"sprout": size = lerpf(0.35, 1.5, inverse_lerp(0.0, GREEN, maxf(g, SPROUTS)))
		"green": size = lerpf(0.55, 1.0, inverse_lerp(GREEN, 1.0, g))
	if form != "sprout":
		size *= float(it.get("size", 1.0))
	for i in int(it["many"]):
		var turn := Basis(Vector3.UP, i * 2.1 + which)
		if kind == "pumpkin" and form == "ripe":
			turn = Basis(Vector3.UP, PI * i)
		elif kind == "sunflower" and form != "sprout":
			turn = Basis(Vector3.UP, 0.3 * (i - 1))
		var s := size * _size[i] * (0.94 + 0.12 * fposmod(i * 0.618 + which * 0.37, 1.0))
		# When it springs up it is thin first, and then round.
		var frame := turn * Basis.from_scale(Vector3(s * lerpf(1.0, 2.0 - _size[i], 0.4), s, s * lerpf(1.0, 2.0 - _size[i], 0.4)))
		_plants.multimesh.set_instance_transform(i, Transform3D(frame if _there[i] or kind == "strawberry" or kind == "pea" else Basis.from_scale(Vector3.ONE * 0.001), _spot(i)))
		if _fruit != null and form == "ripe":
			_fruit.multimesh.set_instance_transform(i, Transform3D(turn * Basis.from_scale(Vector3.ONE * (0.92 * _size[i] if _there[i] else 0.001)), _spot(i)))


func _process(delta: float) -> void:
	super._process(delta)
	var near: bool = world.player.global_position.distance_squared_to(global_position) < 900.0
	if not near:
		return
	_look_again -= delta
	if _wet > 0.0:
		_wet -= delta
		if _wet <= 0.0:
			_soil.material_override = _earth(false)
	var moves := false
	for i in 4:
		if absf(_size[i] - 1.0) > 0.002 or absf(_going[i]) > 0.02:
			_going[i] += ((1.0 - _size[i]) * 170.0 - _going[i] * 9.0) * delta
			_size[i] += _going[i] * delta
			moves = true
	if moves or _look_again <= 0.0 or _extra_growth > 0.0:
		_look_again = 0.7
		if _extra_growth > 0.0:
			var some := minf(_extra_growth, delta * 0.4)
			_extra_growth -= some
			var it := _state()
			it[0] = minf(1.0, grown() + some)
			it[1] = _now()
		var before := _shown
		_refresh()
		if before != _shown and before != "" and _shown != "":
			# It has come into its next form: up it pops.
			for i in 4:
				_size[i] = 0.55
				_going[i] = 5.0 + randf() * 3.0
			Sfx.play("pop", -9.0, randf_range(1.1, 1.3))


# ------------------------------------------------------------ the button

func reach_distance(from: Vector3) -> float:
	if busy:
		return -1.0
	var at := to_local(from)
	var away := Vector3(maxf(0.0, absf(at.x) - 0.7), at.y, maxf(0.0, absf(at.z) - 0.1)).length()
	if away > 0.95 or (grown() > 0.0 and grown() < 1.0 and (_wet > 0.0 or _extra_growth > 0.0)):
		return INF
	return away


func prompt() -> String:
	if busy:
		return ""
	var g := grown()
	if g <= 0.0:
		return "[E]  Kylvä " + str(KINDS[kind]["sow"])
	return "[E]  " + str(KINDS[kind]["pick"]) if g >= 1.0 else "[E]  Kastele"


func interact(_who: Node) -> void:
	if busy:
		_hurry = 1.0
		return
	var g := grown()
	_doing = "sow" if g <= 0.0 else ("pick" if g >= 1.0 else "water")
	begin()
	_side = signf(seat.position.z) if absf(seat.position.z) > 0.02 else 1.0
	_done = 0
	_hurry = 0.0
	_funny = kind == "carrot" and _doing == "pick" and randf() < 0.3
	_walk = walk_time(_stand(0).origin) + 0.08
	Sfx.play("blip", -14.0)
	show_round(func() -> Array: return [Vector3(seat.position.x * 0.7, 0.1, 0.0), (180.0 if _side < 0.0 else 0.0) + 28.0 * _side * (1.0 if which % 2 == 0 else -1.0), 2.15, 0.72, Vector3(0.0, 0.36, 0.0)], 1.0)


## Where she stands before plant `i`.
func _stand(i: int) -> Transform3D:
	return Transform3D(Basis.looking_at(Vector3(0.0, 0.0, -_side), Vector3.UP), Vector3(_spot(mini(i, int(KINDS[kind]["many"]) - 1)).x, 0.0, _side * 0.43))


func _act(delta: float) -> void:
	_hurry = maxf(0.0, _hurry - delta)
	if time < _walk:
		walk_to(_stand(0), time / _walk, delta)
		return
	match _doing:
		"sow": _sow(delta, time - _walk)
		"water": _water(delta, time - _walk)
		"pick": _pick(delta, time - _walk)


## Four seeds, one in each hollow, a pat on the earth for each.
func _sow(delta: float, t: float) -> void:
	const EACH := 0.52
	var i := mini(int(t / EACH), 3)
	var k := t / EACH - i
	var many: int = KINDS[kind]["many"]
	var x := lerpf(-0.555, 0.555, i / 3.0) * signf(-_stand(0).origin.x if many > 1 else 1.0) * -1.0
	var was := seat.position
	seat.position = seat.position.lerp(Vector3(clampf(x, -0.5, 0.5), 0.0, _side * 0.43), 1.0 - exp(-9.0 * delta))
	crouch(0.8, 0.55)
	if absf(seat.position.x - was.x) > 0.02:
		body.up_goal = -0.10
	var down := sin(clampf((k - 0.25) / 0.6, 0.0, 1.0) * PI)
	hold(1.0, Vector3(seat.position.x + 0.04, 0.24 - 0.13 * down, _side * 0.06))
	if i >= _done and k > 0.5:
		_done = i + 1
		Sfx.play("plop", -10.0, 1.0 + 0.12 * i)
		puff(Vector3(x, 0.1, 0.0), EARTH, 4, 0.12, 0.35)
	if t > EACH * 4.0 + 0.15:
		set_grown(SPROUTS)
		for n in 4:
			_size[n] = 0.05
			_going[n] = 2.0
		_there = [true, true, true, true]
		_refresh()
		_look_again = 0.0
		_leave()


func _water(delta: float, t: float) -> void:
	if _tool == null:
		_tool = Node3D.new()
		var can := Props.make("watering_can", {}, {"solid": false})
		can.scale = Vector3.ONE * 0.62
		can.position = Vector3(0.0, -0.20, 0.0)
		_tool.add_child(can)
		add_child(_tool)
	# She carries it along the bed, with both hands, and tips it.
	var k := smoothstep(0.0, 1.0, clampf((t - 0.25) / 1.7, 0.0, 1.0))
	var x := lerpf(_stand(0).origin.x, -_stand(0).origin.x, k)
	var was := seat.position
	seat.position = Vector3(x, 0.0, _side * 0.5)
	step_along(was, _stand(0).basis, 1.0, delta)
	seat.basis = _stand(0).basis
	body.goal[Puppet.LEAN] = -0.12
	body.head_goal = Vector3(-0.35, 0.0, 0.0)
	var tips := smoothstep(0.1, 0.35, t) * (1.0 - smoothstep(1.95, 2.2, t))
	var at := before_her(0.50, 0.23)
	_tool.transform = Transform3D(seat.basis * Basis(Vector3.RIGHT, -0.62 * tips), at)
	hands(at + Vector3(0.0, 0.0, 0.0), 0.035)
	_drops -= delta
	if tips > 0.7 and _drops <= 0.0:
		_drops = 0.035
		var from := before_her(0.44, 0.40)
		var to := Vector3(from.x + randf_range(-0.10, 0.10), 0.06, randf_range(-0.12, 0.12))
		Puffs._fly(world, global_transform * from, global_transform * to, randf_range(0.014, 0.024), Mat.pair(Pal.WATER_DEEP if randf() < 0.3 else [Color("a9dcd9"), Color("6fb0b6")]), 0.22)
		if randf() < 0.3:
			Sfx.play("milk", -20.0, randf_range(1.3, 1.7))
	if _done == 0 and t > 0.9:
		_done = 1
		_wet = WET_FOR
		_soil.material_override = _earth(true)
	if _done == 1 and t > 1.25:
		_done = 2
		_extra_growth = WATER
	if t > 2.3:
		_leave()


## Plant by plant: she takes hold, tugs, leans back, and out it pops.
func _pick(delta: float, t: float) -> void:
	var it: Dictionary = KINDS[kind]
	var many: int = it["many"]
	var each := 1.18 if kind in ["carrot", "pumpkin"] else 0.86
	if _hurry > 0.0:
		time += delta * 0.8
	var i := mini(int(t / each), many)
	if i >= many:
		var after := t - each * many
		body.want([0.0, 0.0, 0.03, 0.03, 2.2, 2.2, 0.5, 0.5, 0.3, 0.3, 0.05, 0.08])
		body.laugh = true
		body.head_goal = Vector3(0.15, 0.0, 0.0)
		if after > (2.6 if _funny else 0.55):
			set_grown(0.0)
			_there = [true, true, true, true]
			_refresh()
			_leave()
		return
	var k := t / each - i
	var place := _stand(i)
	var was := seat.position
	seat.position = seat.position.lerp(place.origin, 1.0 - exp(-11.0 * delta))
	if seat.position.distance_to(place.origin) > 0.12:
		step_along(was, place.basis, 1.0, delta)
		return
	var spot := _spot(i)
	var tug := 0.0
	if kind in ["carrot", "pumpkin"]:
		tug = sin(clampf((k - 0.28) / 0.13, 0.0, 1.0) * PI) * 0.5 + sin(clampf((k - 0.43) / 0.15, 0.0, 1.0) * PI) * 0.8
	var top := spot + Vector3(0.0, 0.10 if kind != "sunflower" else 0.75, 0.0)
	if k < 0.62:
		crouch(0.62 if kind != "sunflower" else 0.0, 0.5 - tug * 0.55 if kind != "sunflower" else 0.1)
		hands(top + Vector3(0.0, tug * 0.05, _side * 0.02), 0.045 if kind != "pumpkin" else 0.12)
		_size[i] = 1.0 + tug * 0.13
		_look_again = 0.0
		if tug > 0.3 and _drops <= 0.0:
			_drops = 0.12
			Sfx.play("tug", -12.0, randf_range(0.9, 1.1) + k * 0.4)
		_drops -= delta
	else:
		if i >= _done:
			_done = i + 1
			_there[i] = false
			_look_again = 0.0
			_out_it_comes(i, spot)
		body.want([0.1, 0.1, 0.1, 0.1, 2.5, 2.5, 0.25, 0.25, 0.3, 0.3, 0.05, 0.22 * (1.0 - k)])
		body.up_goal = 0.03
		body.head_goal = Vector3(0.35, 0.0, 0.0)
		body.laugh = true


func _out_it_comes(i: int, spot: Vector3) -> void:
	var it: Dictionary = KINDS[kind]
	Sfx.play("plop", -4.0, 0.9 + 0.1 * i)
	puff(spot + Vector3(0.0, 0.04, 0.0), EARTH, 7, 0.24, 0.5)
	var legs := _funny and i == int(it["many"]) - 1
	var thing: Node3D = Node3D.new()
	var model := MeshInstance3D.new()
	var what: String = "prop_" + ("crop_carrot_funny" if legs else str(it["pulled"]))
	model.mesh = Clay.mesh(what)
	model.material_override = Clay.paint(what)
	thing.add_child(model)
	thing.position = spot
	thing.basis = _stand(i).basis * Basis(Vector3.UP, PI)
	add_child(thing)
	Game.add(kind)
	News.helped("garden")
	if legs:
		_walk_off(thing)
		return
	if kind == "strawberry":
		model.scale = Vector3.ONE * 1.3
	var up := before_her(1.02, 0.05)
	fly(thing, up, 0.35, 0.38, func() -> void:
		fly(thing, before_her(0.45, 0.02), 0.12, 0.22, func() -> void:
			thing.queue_free()
			Sfx.play("pop", -14.0, 1.3)))


## The one with two legs: it lands on its feet, looks about, hops along the bed and up into her arms.
func _walk_off(thing: Node3D) -> void:
	var x := thing.position.x
	var way := -signf(x) if absf(x) > 0.05 else 1.0
	Sfx.play("squeak" if Sfx.has_sound("squeak") else "blip", -9.0, 1.3)
	var z := -_side * 0.30
	var hops := [Vector3(x, 0.02, z), Vector3(x + way * 0.22, 0.02, z), Vector3(x + way * 0.44, 0.02, z), Vector3(x + way * 0.6, 0.02, z)]
	thing.basis = Basis.looking_at(Vector3(0.0, 0.0, -_side), Vector3.UP)
	var go := [Callable()]
	var n := [0]
	go[0] = func() -> void:
		if not is_instance_valid(thing):
			return
		if n[0] < hops.size():
			if n[0] > 0:
				Sfx.play("blip", -12.0, 1.4 + 0.15 * n[0])
			var last: bool = n[0] == hops.size() - 1
			thing.basis = Basis.looking_at(Vector3(way * 0.7, 0.0, -_side * 0.7) if not last else Vector3(0.0, 0.0, _side), Vector3.UP)
			n[0] += 1
			fly(thing, hops[n[0] - 1], 0.34 if n[0] == 1 else 0.14, 0.42 if n[0] == 1 else 0.3, go[0])
		else:
			fly(thing, before_her(0.55, 0.06) if busy else thing.position + Vector3(0.0, 0.3, 0.0), 0.4, 0.45, func() -> void:
				Sfx.play("pop", -9.0, 1.2)
				thing.queue_free(), 1.0)
	go[0].call()


func _leave() -> void:
	let_go(global_basis * Vector3(0.0, 0.0, _side * 0.25))


func _stopped() -> void:
	if is_instance_valid(_tool):
		_tool.queue_free()
	_tool = null
	body.up_goal = 0.0
	if _doing == "pick" and _done > 0 and grown() >= 1.0 and _there.has(false):
		# Taken away in the middle: what is pulled is pulled.
		_there = [true, true, true, true]
		set_grown(0.0)
		_refresh()
