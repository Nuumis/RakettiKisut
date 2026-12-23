extends "res://scripts/open_house.gd"
## The sauna on the lake: a small log cabin with a grass roof, its veranda looking over the water. She goes in, sits down on the bench
## among the cats and throws water on the stones (□): it hisses, a warm cloud fills the room and everybody says "Aaah". After three
## times her cheeks are red and she steams; then it is time to run along the jetty and jump into the lake.
## The jetty is made by lake_side.gd, which also sets `steam` and `marks`.

const Props := preload("res://scripts/props.gd")
const BusyCat := preload("res://scripts/busy_cat.gd")
const CatShape := preload("res://scripts/cat_shape.gd")
const Steam := preload("res://scripts/lake/steam.gd")
const WaterMarks := preload("res://scripts/water_marks.gd")
const Bench := preload("res://scripts/lake/sauna_bench.gd")

const FLOOR := 0.25
const BENCH := Vector3(-0.55, FLOOR, 1.60)     # the middle of the benches, at the wall
const HER := Vector3(0.28, FLOOR, 1.60)        # where she sits, in front of the same wall
const STOVE := Vector3(1.36, FLOOR, 1.08)
const RED_CHEEKS := [Color("f0705c"), Color("cf4c48")]
## How long she steams after she has come out, in seconds.
const STEAMS := 50.0

var steam: Steam
var marks: WaterMarks
## How hot she is: one more with each throw, three is hot enough.
var stands := false  # it is built
var heat := 0.0
var side: Node3D  # lake_side.gd, when it stands at the lake
var seat: Bench
var cats: Array = []

var _stones := Vector3.ZERO
var _next_puff := 0.0
var _hot_for := 0.0
var _painted := -1.0
var _aahs := 0


func _build() -> void:
	b = Building.new(9)
	b.room(4.2, 3.6, FLOOR, 2.05)
	var way := b.hole("front", -0.85, FLOOR, 1.15, 1.62)
	var out := b.hole("front", 0.95, 0.98, 0.86, 0.66)
	var small := b.hole("left", 0.1, 1.05, 0.56, 0.56)
	b.gable_roof(3.45, Building.TURF, {"along": "x", "cover": "turf", "bell": 0.08, "sag": 0.10, "curl": 0.1, "over": 0.45, "ends": 0.42, "ears": "", "verge": Building.TIMBER_PALE, "ridge": Building.TURF})
	b.foot()
	b.walls("logs", [Color("9d6a45"), Color("6b432e")])
	b.part("front")
	b.casing(b.on("front"), way, 0.12, 0.08, Pal.WHITE, false)
	b.door_leaf(b.shift(b.on("front"), float(way["x"]) - float(way["wide"]) * 0.5, FLOOR, -0.24, Vector3(0.0, 98.0, 0.0)), 1.12, 1.56, Pal.RED, 0.0, 0.0, "heart", Building.IRON)
	for it: Dictionary in [out, small]:
		b.window(it, [], Pal.WHITE, {"through": true, "down": 1, "across": 1})
	b.part("front")
	b.flower_box(b.shift(b.on("front"), 0.95, 0.92), 1.05, Building.TIMBER_PALE, [1, 0, 1])
	b.veranda("front", 0.0, 4.2, 1.55, 2.42, [Color("8d6b52"), Color("5f4639")], {"gap": 1.35, "gap_at": -0.85, "drop": 0.42, "railing": Building.TIMBER_PALE, "beams": Building.TIMBER, "lanterns": [0.45]})
	# Inside: boards on the walls, a floor, and the stove's stones on it.
	for side: String in ["front", "back", "left", "right"]:
		b.inside(side, [Color("d9ab74"), Color("b0824f")], 2.0, [Color("d2a26b"), Color("a87848")])
	b.inside_roof([Color("c9965f"), Color("a07243")])
	b.part("middle")
	b.deck(-1.95, 1.95, -1.68, 1.62, FLOOR, Building.TIMBER_PALE, 0.26)
	b.solid_walls()
	b.part("back")
	b.firewood(b.on("back", 0.75, 0.0, 0.32), 1.7, 0.85)
	b.chimney(b.place(1.36, 2.15, 1.08), 1.75, 0.5)
	_stones = STOVE + Vector3(0.0, 1.06, -0.03)
	lamps = [[Vector3(0.2, 1.7, -0.6), 2.6, Color("ffc98a")]]
	room = AABB(Vector3(-2.1, 0.0, -1.8), Vector3(4.2, 3.6, 3.6))
	porches = [AABB(Vector3(-2.2, 0.0, -3.5), Vector3(4.4, 2.6, 1.75))]
	room_camera = 3.3
	cut_room({"front": ["porch"]})
	cut_roof(["roof", "porch"])


func _init() -> void:
	plot = Rect2(-2.7, -4.1, 5.4, 6.7)


func _ready() -> void:
	set_process(false)
	if side == null:
		_raise()
	else:
		side.later(_raise)


## The house itself, and then what is in it.
func _raise() -> void:
	super._ready()
	stands = true
	set_process(true)
	if side == null:
		_fill()
	else:
		side.later(_fill)


func _fill() -> void:
	_put("lake_benches", BENCH)
	_put("lake_stove", STOVE)
	var pail := _put("lake_pail", Vector3(0.74, FLOOR, 0.36))
	pail.rotation.y = 0.5
	_put("lake_whisk", Vector3(-1.30, 1.72, 1.52))
	for k in 3:
		var whisk := _put("lake_whisk", Vector3(-0.02 + 0.30 * k, 1.98, -1.93))
		whisk.rotation.y = 0.4 * k
		whisk.set_meta("side", Building.PART["porch"])  # (they hang from the roof of the veranda and go when it does)
		_go_with.append(whisk)
	var hat := _put("lake_felt_hat", Vector3(1.87, 1.50, -0.55))
	hat.rotation_degrees = Vector3(0.0, 0.0, 78.0)
	for it: Array in [["bucket:water", Vector3(-1.72, FLOOR, -2.05), 20.0], ["towel:rolled", Vector3(-1.45, FLOOR + 0.31, 0.93), 85.0], ["bench", Vector3(1.05, FLOOR, -2.14), 0.0]]:
		if it[0] == "bench":
			var out_there := Props.make("bench")
			out_there.position = b_free(it[1])
			add_child(out_there)
			if side != null:
				side.later(_cool_cat.bind(out_there))
		else:
			_put(it[0], it[1]).rotation_degrees.y = it[2]
	if side == null:
		_guests()
	else:
		side.later(_guests)


func _guests() -> void:
	# Who sits here: two on the upper bench, one asleep on the lower one.
	for who: Array in [[Vector3(-0.50, 0.62, 1.30), {"build": "fluffy", "fur": Pal.WHITE, "belly": Pal.CREAM, "ears": Pal.ROSE, "gear": "towel_rose"}, "sauna", ["sit", "wash"]],
			[Vector3(-1.32, 0.62, 1.30), {"build": "round", "fur": Pal.GINGER, "belly": Pal.CREAM, "stripes": Cast.TABBY, "gear": "felt"}, "", ["sit", "wash", "sleep"]]]:
		var place := Node3D.new()
		place.position = b_free(Vector3(0.0, FLOOR, 0.0) + who[0])
		add_child(place)
		var cat: Node3D = BusyCat.new()
		cat.world = world
		cat._how = {"seat": place, "moves": true, "coat": who[1], "also": who[3], "work": who[2], "greets": false, "solid": false}  # (kissat)
		cat.player = world.player if world != null else null
		place.add_child(cat)
		cats.append(cat)
	if world == null:
		return
	seat = Bench.new()
	seat.world = world
	seat.sauna = self
	seat.position = b_free(HER + Vector3(0.0, 0.0, -1.28))
	add_child(seat)


## A place in the house, a little crooked like all of it.
func b_free(at: Vector3) -> Vector3:
	return at


func _put(what: String, at: Vector3) -> Node3D:
	var thing := Props.make(what)
	thing.position = at
	add_child(thing)
	return thing


## A cat who cools off on the veranda.
func _cool_cat(on: Node3D) -> void:
	if world == null:
		return
	var place := Node3D.new()
	place.position = Vector3(0.32, 0.40, -0.02)
	on.add_child(place)
	BusyCat.place(world, Vector3.ZERO, Vector3.ZERO, {"seat": place, "coat": {"build": "cat", "fur": Pal.GREY, "belly": Pal.WHITE, "socks": Pal.WHITE, "bib": 0.8, "gear": "towel"},
			"work": "drink", "also": ["sit", "wave"], "tool": {"mug": Pal.RED}, "lines": ["Löylyn jälkeen järveen. Molskis!", "Kolme kauhallista, niin posket punoittavat."]})


## A wet towel or a felt hat on a cat's head.
func _on_head(body: Node3D, what: String) -> void:
	var holder := BoneAttachment3D.new()
	body._bones.add_child(holder)
	holder.bone_idx = CatShape.Bone.HEAD
	var it := Props.make(what)
	it.position = Vector3(0.0, 0.088, 0.0)
	if what == "lake_felt_hat":
		it.scale = Vector3.ONE * 0.56
		it.position.y = 0.050
	holder.add_child(it)


# ------------------------------------------------------------ water on the stones

## The water has hit the stones.
func hiss(from: Vector3) -> void:
	var at := to_global(_stones)
	var up := global_basis.y.normalized()
	if marks != null:
		for k in 9:
			marks.drop(from, (at - from) * randf_range(1.6, 2.4) + up * randf_range(1.0, 1.9), randf_range(0.018, 0.032), 0.45)
	await get_tree().create_timer(0.30).timeout
	if not is_inside_tree():
		return
	heat = minf(heat + 1.0, 4.0)
	Sfx.play("sizzle", -1.0, 0.8)
	Sfx.play("whoosh", -9.0, 0.55)
	steam.cloud(at, up, 1.0 + 0.25 * minf(heat, 3.0))
	await get_tree().create_timer(0.9).timeout
	if not is_inside_tree():
		return
	var cat: Node3D = cats[_aahs % cats.size()]
	_aahs += 1
	cat.say("Aaah!")
	Sfx.play("meow", -11.0, 0.72)


func _near(delta: float, _at: Vector3) -> void:
	_warm(delta)


## She is hot: red cheeks, and steam goes after her until she is in the lake or has cooled down.
func _warm(delta: float) -> void:
	var girl: Node3D = world.player.girl
	var bathing: bool = seat != null and seat.is_ridden()
	if not bathing:
		heat = maxf(heat - delta * (3.0 / STEAMS), 0.0)
	if heat > 2.2 and world.player.swimming:
		# Tshhh!
		var here: Vector3 = world.player.global_position
		var up := here.normalized()
		steam.cloud(here + up * 0.5, up, 1.2)
		Sfx.play("sizzle", 0.0, 0.7)
		marks.splash(up * world.planet.water_level, 1.4)
		girl.delight()
		heat = 0.9
	_next_puff -= delta
	if heat > 2.2 and _next_puff <= 0.0:
		_next_puff = randf_range(0.10, 0.26) if world.player.velocity.length() > 1.0 else randf_range(0.35, 0.7)
		var up := girl.global_basis.y.normalized()
		var side := girl.global_basis.x * randf_range(-0.2, 0.2)
		steam.puff(girl.global_position + up * randf_range(0.55, 1.15) + side, up * 1.3 + side, randf_range(0.10, 0.19), randf_range(0.9, 1.6), 0.6)
	var red := smoothstep(0.5, 2.8, heat)
	if absf(red - _painted) > 0.01 and girl._face != null:
		_painted = red
		var skin: Array = Look.SKINS[girl.look["skin"]]["blush"]
		for k in 2:
			girl._face.set_shader_parameter(["blush_lit", "blush_shade"][k], (skin[k] as Color).lerp(RED_CHEEKS[k], red * 0.85))


const Look := preload("res://scripts/look.gd")


## Asked every frame by lake_side.gd too, because she steams further away than a house is awake.
func follow(delta: float) -> void:
	if heat > 0.0 and to_local(world.player.global_position).length() > NEAR:
		_warm(delta)
