extends Node3D
## The camp under the tall pines: three tents, one of them to crawl into, a kitchen under a sail, a totem pole of cats, washing on a line,
## and in the middle the campfire with logs to sit on. Riuku plays the guitar when she sits down, Naava tells a story.
## Everything is measured from the fire, metres east and south: at(east, south). The road comes from the north-west, the lake is in the west.

const Pal := preload("res://scripts/pal.gd")
const Props := preload("res://scripts/props.gd")
const Clay := preload("res://scripts/clay.gd")
const Nature := preload("res://scripts/nature.gd")
const BusyCat := preload("res://scripts/busy_cat.gd")
const Cast := preload("res://scripts/cat_cast.gd")
const CampFire := preload("res://scripts/lake/camp_fire.gd")
const Roast := preload("res://scripts/lake/roast.gd")
const TentRest := preload("res://scripts/lake/tent_rest.gd")
const Kettle := preload("res://scripts/lake/kettle.gd")
const Story := preload("res://scripts/lake/story.gd")

const TENT := Vector2(4.5, -2.7)
const KETTLE := Vector2(-1.75, -3.35)

var world
var steam: Node3D
var side: Node3D  # lake_side.gd
var fire: CampFire
var tent: Node3D
var riuku: Node3D
var naava: Node3D
var story: Story
var benches: Array = []
var cats: Array = []   # all who sit by the fire


func at(east: float, south: float) -> Vector3:
	return world.around(world.CAMP_AT, Vector2(east, south))


func build(plants: Node3D, rng: RandomNumberGenerator) -> void:
	for open: Array in [[0.0, 0.0, 5.2], [-3.6, -3.4, 2.6], [3.6, 3.0, 3.0]]:
		world.mown.append([at(open[0], open[1]), open[2]])
		world.note_thing(at(open[0], open[1]), open[2] * 0.8)
	_fire_ring()
	_tents()
	_kitchen()
	var set_out := Props.start(world)
	set_out.put("lake_totem", at(-2.5, -5.3), at(-6.0, -6.5))
	# Cocoa keeps warm on a small fire of its own.
	var embers := set_out.put("kettle_tripod", at(KETTLE.x, KETTLE.y), at(0.0, 0.0))
	set_out.put("fire_ring", at(KETTLE.x, KETTLE.y), at(0.0, 0.0), {"size": 0.72, "solid": false})
	var kettle := Kettle.new()
	kettle.steam = steam
	add_child(kettle)
	kettle.global_transform = embers.global_transform
	set_out.put("clothes_line", at(1.2, -6.1), at(0.6, 0.0))
	set_out.put("chopping_block", at(-3.6, 4.3), at(0.0, 0.0))
	set_out.put("backpack", at(3.45, -3.75), at(0.0, 0.0), {"solid": false})
	set_out.put("backpack", at(4.05, 2.75), at(0.0, 0.0))
	set_out.put("sleeping_bag:rolled", at(4.35, 2.45), at(0.0, 3.0))
	set_out.finish()
	for it: Array in [["pine", 2.9, -6.9, 1.12, "pine"], ["pine", 7.2, -0.6, 1.2, "pine"], ["pine", 6.5, 5.0, 1.05, "pine"], ["pine", 0.4, 6.9, 1.15, "pine_crooked"], ["pine", -6.6, -2.7, 1.1, "pine"], ["pine", 6.9, -4.7, 1.0, "pine_crooked"]]:
		Nature.put(plants, it[0], at(it[1], it[2]), rng, {"size": it[3], "shape": it[4]})
	for it: Array in [["fern", 6.3, -1.6, 1.0], ["fern", 5.7, 3.9, 0.9], ["juniper", -0.6, -7.2, 1.0], ["boulder_split", 7.4, 2.2, 0.8], ["fern", 1.3, 6.4, 0.9], ["stone", -4.4, 4.9, 1.2]]:
		Nature.put(plants, it[0], at(it[1], it[2]), rng, {"size": it[3]})


func _fire_ring() -> void:
	fire = CampFire.new()
	fire.steam = steam
	world.stand(fire, at(0.0, 0.0), at(0.0, 5.0))
	world.horizon.watch(fire, at(0.0, 0.0), 0.8, 1.4)
	# Three logs round it; the side the road comes from stays open.
	for turn: float in [80.0, 350.0, 170.0]:
		var place := Vector2.from_angle(deg_to_rad(turn)) * 1.92
		var log_ := Props.make("bench:log")
		world.stand(log_, at(place.x, place.y), at(0.0, 0.0))
		world.horizon.watch(log_, at(place.x, place.y), 0.9, 0.5)
		var old: Node = log_.get_node("Rest")
		var seats: Array = old.seats
		log_.remove_child(old)
		old.free()
		var rest := Roast.new()
		rest.name = "Rest"
		rest.seats = seats
		rest.fire = fire
		rest.steam = steam
		log_.add_child(rest)
		rest.sat.connect(_sat)
		rest.ready_now.connect(_done)
		benches.append(rest)
	side.later(_people)


func _people() -> void:
	riuku = _sits(1, 1, {"name": "Riuku", "coat": {"build": "slim", "fur": Cast.SOOT, "belly": Pal.WHITE, "socks": Pal.WHITE, "tail_tip": Pal.WHITE, "bib": 0.9, "blaze": 0.8}, "gear": "scarf_red", "work": "",
			"also": ["guitar", "sit"], "every": Vector2(30, 60), "lines": ["Istu nuotiolle, niin minä soitan.", "Yksi kieli on vähän vinossa. Niin olen minäkin.", "Hiljaa soittaen kalatkin kuuntelevat."]})
	naava = _sits(2, 1, {"coat": {"build": "fluffy", "fur": Pal.GREY, "belly": Pal.WHITE, "stripes": Cast.TABBY_GREY}, "gear": "scarf_yellow,cap_denim", "work": "drink", "also": ["sit"], "pet": false, "tool": {"mug": Pal.DENIM}})
	var one := _sits(2, 0, {"coat": {"build": "kitten", "fur": Pal.GINGER, "belly": Pal.CREAM, "stripes": Cast.TABBY}, "gear": "scarf_yellow", "work": "", "also": ["sit", "wash"]})
	var two := _sits(1, 2, {"coat": {"build": "kitten", "fur": Pal.WHITE, "belly": Pal.WHITE, "patches": [Pal.GINGER, Cast.SOOT, Pal.GINGER]}, "gear": "scarf_yellow", "work": "", "also": ["sit", "wave"]})
	story = Story.new()
	story.world = world
	story.naava = naava
	story.kittens = [one, two]
	naava.add_child(story)


func _sits(bench: int, seat: int, how: Dictionary) -> Node3D:
	var rest: Roast = benches[bench]
	rest.taken[seat] = true
	var place := Node3D.new()
	place.position = rest.seats[seat][0]
	place.rotation_degrees.y = rest.seats[seat][1]
	rest.get_parent().add_child(place)
	how["seat"] = place
	var cat: Node3D = BusyCat.place(world, Vector3.ZERO, Vector3.ZERO, how)
	cats.append(cat)
	return cat


## She has sat down by the fire: now he plays.
func _sat(_seat: int) -> void:
	if riuku != null and riuku.work != "guitar":
		riuku.work = "guitar"
	if riuku != null:
		riuku._until = maxf(riuku._until, 40.0)  # (he does not stop just as she has sat down)


## A sausage has come off the fire.
func _done(how: String) -> void:
	if how == "pale":
		return
	for k in cats.size():
		var cat: Node3D = cats[k]
		if how == "black":
			await get_tree().create_timer(0.16 + 0.1 * k).timeout
			if k != 2:
				cat.say(["Hihihi!", "Hahaa!", "", "Hih!"][k], 1.6)
			Sfx.play("meow", -12.0, randf_range(1.25, 1.6))
		elif k == 2:
			cat.say("Oi, kultainen!", 1.8)
			Sfx.play("meow", -10.0, 1.4)


func _tents() -> void:
	tent = Props.make("lake_tent")
	world.stand(tent, at(TENT.x, TENT.y), at(0.0, 0.0))
	world.horizon.watch(tent, at(TENT.x, TENT.y), 1.7, 1.9)
	world.note_thing(at(TENT.x, TENT.y), 1.8)
	# All of it is solid, a prism: she comes in by the button.
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var prism := ConvexPolygonShape3D.new()
	var points := PackedVector3Array()
	for z: float in [-1.22, 1.25]:
		points.append_array([Vector3(-1.22, -0.2, z), Vector3(1.22, -0.2, z), Vector3(0.06, 1.62, z), Vector3(-0.06, 1.62, z)])
	prism.points = points
	shape.shape = prism
	body.add_child(shape)
	tent.add_child(body)
	var rest := TentRest.new()
	rest.name = "Rest"
	rest.seats = [[Clay.mark("prop_lake_tent", "lie"), 0.0]]
	tent.add_child(rest)
	side.later(_in_the_tent)
	var set_out := Props.start(world)
	set_out.put("tent:tipi", at(5.4, 1.5), at(0.0, 0.0), {"size": 1.25})
	set_out.put("tent", at(3.3, 4.7), at(0.0, 0.0), {"size": 1.15})
	set_out.finish()


func _in_the_tent() -> void:
	var lamp := Props.make("lantern", {}, {"solid": false, "lit": "on"})
	lamp.scale = Vector3.ONE * 0.8
	lamp.position = Vector3(-0.82, 0.02, -0.60)
	tent.add_child(lamp)
	var comic := Props.make("lake_comic")
	comic.position = Vector3(-0.52, 0.02, -0.05)
	comic.rotation_degrees.y = 35.0
	tent.add_child(comic)
	var nest := Node3D.new()
	nest.position = Vector3(-0.62, 0.02, 0.55)
	tent.add_child(nest)
	BusyCat.place(world, Vector3.ZERO, Vector3.ZERO, {"on": nest, "coat": {"build": "kitten", "fur": Pal.CREAM, "belly": Pal.WHITE, "ears": Cast.COCOA, "mask": Cast.COCOA, "tail_tip": Cast.COCOA, "sleepy": 1.0},
			"work": "", "also": ["sleep"], "pet": false, "greets": false, "solid": false, "moves": true}).body.rest = "sleep"


func _kitchen() -> void:
	var kitchen := Props.make("lake_kitchen")
	world.stand(kitchen, at(-4.7, 1.0), at(0.0, 0.0))
	world.horizon.watch(kitchen, at(-4.7, 1.0), 1.4, 2.1)
	world.note_thing(at(-4.7, 1.0), 1.5)
	world.note_thing(at(-3.5, 2.9), 0.5)
	side.later(_cook)


func _cook() -> void:
	BusyCat.place(world, at(-3.5, 2.9), at(-1.0, 1.8), {"name": "Kattila", "coat": {"build": "round", "fur": Pal.WHITE, "belly": Pal.CREAM, "patches": [Cast.COCOA, Pal.GINGER]}, "gear": "bowtie_leaf",
			"work": "stir", "also": ["sit", "wash"], "lines": ["Hernekeittoa. Ja ripaus havunneulasia.", "Leirillä kaikki maistuu paremmalta.", "Kuka tiskaa? Se arvotaan aina."]})
