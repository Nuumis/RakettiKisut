extends Node3D
## The houses in a loose ring round the village, each with something of its own: a kitchen garden, washing on a line,
## bees, an apple tree with a ladder. Whoever knocks on a door gets to see who lives there.
##
## village.gd makes this part and sets `village`. What a house is like is in HOMES. The houses are built one by one in the
## first moments of the game, so that it starts quickly; everything else is there at once.

const Pal := preload("res://scripts/pal.gd")
const Props := preload("res://scripts/props.gd")
const Nature := preload("res://scripts/nature.gd")
const CottageHouse := preload("res://scripts/village/cottage_house.gd")
const Cast := preload("res://scripts/cat_cast.gd")
const WalkingCat := preload("res://scripts/walking_cat.gd")

const SKY := [Color("b9d0cd"), Color("8aa7ab")]
const ROSE_WALL := [Color("f2b8a8"), Color("cb8a83")]
const BLUE := [Color("7fa8bd"), Color("557a95")]
const BROWN_ROOF := [Color("8d6b52"), Color("5f4639")]
const SLATE := [Color("7d7a92"), Color("565570")]
const TILE := [Color("b5563f"), Color("7f3a35")]

## at, toward: village metres. Everything in the garden is measured from the middle of the house: x to the side (more is to the left of who
## looks at the front), z to the back (the front wall is at about -1.7).
##   things   [thing of the props kit, x, z, turn in degrees (0: it looks the same way as the house), {how}]
##   plants   [plant of the nature kit, x, z, size]
##   fence    [kind, its corners, its gates]; "hedge" is one of bushes
##   lines    what the one who lives there says when somebody knocks; gift: what one gets now and then
const HOMES := [
	{"kind": "bay", "at": Vector2(10.6, 15.0), "toward": Vector2(5.8, 8.0), "who": "Kuppi", "coat": {}, "lines": []},
	{"kind": "log", "at": Vector2(-7.8, 15.6), "toward": Vector2(-2.0, 7.0), "who": "Taimi", "colors": {"door": Pal.LEAF, "shutters": Pal.LEAF},
		"coat": {"build": "round", "fur": Pal.CREAM, "belly": Pal.WHITE, "patches": [Pal.GINGER, Pal.GINGER, Pal.GREY], "gear": "leaf"},
		"lines": ["Kaalit kasvavat paremmin, kun niille laulaa.", "Myllärin kissa ostaa kaiken, mitä pellolta nousee.", "Ota porkkana! Pupu niityllä ilahtuu siitä."], "gift": "carrot",
		"things": [["row:cabbage", -2.75, -2.3, 90.0], ["row:carrot", -3.6, -2.3, 90.0], ["wheelbarrow", -3.0, 0.3, 130.0], ["scarecrow", -3.7, -0.5, 12.0], ["watering_can", 1.9, -2.9, 40.0], ["flower_pot:2", 2.3, -2.2, 0.0], ["bean_poles", -3.6, 1.6, 0.0]],
		"plants": [["sunflower", 2.6, -1.4, 1.0], ["sunflower", 3.0, -0.8, 1.1], ["sunflower", 2.7, -0.2, 0.95], ["currant", 3.2, 1.2, 1.0]],
		"fence": ["woven", [Vector2(-2.1, -3.8), Vector2(-4.3, -3.8), Vector2(-4.3, 0.6)], []]},
	{"kind": "tall", "at": Vector2(-21.2, 9.8), "toward": Vector2(-12.0, 6.0), "who": "Vaahto", "colors": {"roof": TILE},
		"coat": {"build": "fluffy", "fur": Pal.WHITE, "belly": Pal.WHITE, "ears": Pal.GREY, "tail_tip": Pal.GREY, "gear": "bow_rose"},
		"lines": ["Tuuli kuivaa pyykin. Kuuntele, miten lakanat lepattavat!", "Leikkipuistossa on märkä liukumäki. Siksi pesen joka päivä.", "Yksi sukka on taas kateissa. Ehkä harakka vei sen!"], "gift": "cookie",
		"things": [["line_post", 2.6, -2.8, 0.0], ["line_post", 5.6, -2.0, 0.0], ["wash_basket", 3.4, -3.1, 20.0], ["barrel:water", 1.75, -1.75, 0.0], ["flower_pot:1", -1.7, -1.9, 0.0], ["bench", -2.3, -2.9, -30.0]],
		"plants": [["birch", -3.8, 1.6, 0.8], ["lilac", 3.4, 1.4, 1.0], ["rose_bush", -2.2, -0.2, 1.0]]},
	{"kind": "round", "at": Vector2(-20.6, -10.9), "toward": Vector2(-17.6, -4.6), "who": "Surina", "colors": {"door": Pal.YELLOW},
		"coat": {"build": "round", "fur": [Color("f2c14e"), Color("c9923a")], "belly": Pal.CREAM, "stripes": [Color("6b432d"), Color("4c2e20")], "gear": "collar_yellow"},
		"lines": ["Mehiläiset ovat kilttejä, kun kävelee hiljaa.", "Hunaja on kesää purkissa.", "Niityn kukista tulee paras hunaja."], "gift": "honey",
		"things": [["beehives", 3.4, -1.8, -25.0], ["beehive:straw", 4.6, -0.6, -40.0], ["honey", 0.0, 0.0, 0.0], ["flower_pot:3", 1.3, -2.3, 0.0], ["watering_can", -1.4, -2.4, 100.0]],
		"plants": [["sunflower", -2.4, -1.6, 1.0], ["sunflower", -2.9, -1.1, 1.15], ["sunflower", -3.3, -0.5, 0.9], ["lupin", 2.2, -2.7, 1.1], ["lupin", 2.7, -3.0, 1.0], ["linden", -3.6, 2.4, 0.62]],
		"fence": ["picket", [Vector2(3.6, 1.6), Vector2(5.4, -0.4), Vector2(4.6, -3.4), Vector2(0.0, -4.3), Vector2(-4.4, -3.4)], [Vector2(0.0, -4.3)]]},
	{"kind": "gable", "at": Vector2(-13.8, -24.2), "toward": Vector2(-12.6, -17.0), "who": "Omppu",
		"coat": {"build": "cat", "fur": Pal.GINGER, "belly": Pal.WHITE, "stripes": [Color("c06a3a"), Color("98502c")], "gear": "scarf_leaf"},
		"lines": ["Ravista puuta, niin omena putoaa!", "Kaivossa asuu kaiku. Sano sille miau!", "Kuusimetsässä on lampi, jonka vesi on aivan musta."], "gift": "apple",
		"things": [["well", -3.4, -2.6, 20.0], ["basket:apples", 3.0, -2.7, 0.0], ["crate:apples", 3.7, -2.2, 30.0], ["ladder", 4.25, -1.35, 60.0, {"tilt": Vector3(-14.0, 0.0, 0.0)}], ["mailbox", 1.75, -4.1, 0.0]],
		"plants": [["apple", 4.3, -0.6, 1.0], ["apple", -4.0, 1.2, 0.9], ["currant", 2.4, 1.6, 1.0]],
		"fence": ["rail", [Vector2(5.6, -0.6), Vector2(5.2, -4.4), Vector2(0.62, -4.7), Vector2(-5.0, -4.4), Vector2(-5.4, -0.6)], [Vector2(0.62, -4.7)]]},
	{"kind": "round", "at": Vector2(-0.6, -26.6), "toward": Vector2(6.0, -27.4), "who": "Sammal", "colors": {"roof": TILE, "door": Pal.LEAF},
		"coat": {"build": "fluffy", "fur": [Color("7a5340"), Color("573a2d")], "belly": Pal.CREAM, "gear": "scarf_red"},
		"lines": ["Metsässä kannattaa kulkea hiljaa. Silloin näkee ketun.", "Sienet nousevat yöllä, kun kukaan ei katso.", "Taikametsässä on aina ilta. Siellä kukatkin loistavat."], "gift": "raspberry",
		"things": [["chopping_block", 3.1, -2.2, 10.0], ["gnome_cat", -2.0, -2.9, 0.0], ["bench:log", 2.6, -3.7, 200.0], ["basket:berries", 1.9, -3.0, 0.0], ["lantern", 0.0, 0.0, 0.0]],
		"plants": [["young_spruce", 3.8, 1.4, 1.0], ["spruce", -3.8, 2.6, 0.6], ["fern", -2.5, -1.8, 1.0], ["fern", -2.9, -1.2, 1.1], ["toadstool", -2.4, -3.2, 1.6], ["toadstool", -2.8, -2.6, 1.2], ["stump", -3.6, -2.6, 0.9], ["firewood", 2.6, -0.4, 0.9]]},
	{"kind": "bay", "at": Vector2(13.4, -28.0), "toward": Vector2(14.6, -21.0), "who": "Ruusunen", "colors": {"walls": ROSE_WALL, "roof": SLATE, "shutters": Pal.LEAF, "door": Pal.LEAF},
		"coat": {"build": "slim", "fur": Pal.WHITE, "belly": Pal.WHITE, "patches": [Pal.GINGER, Pal.DARK, Pal.GINGER], "gear": "flower_rose"},
		"lines": ["Haista ruusua! Se tuoksuu samalta kuin eilen, vain paremmalta.", "Puistossa ui ankkoja. Ne tykkäävät leivästä.", "Joka kissalla pitäisi olla yksi oma kukka."], "gift": "strawberry",
		"things": [["rose_arch", 0.98, -4.5, 0.0], ["bird_bath", -3.0, -3.0, 0.0], ["bench:cat", 3.6, -2.7, 40.0], ["watering_can", 2.2, -2.2, 160.0], ["sundial", -3.7, -0.6, 0.0]],
		"plants": [["rose_bush", 2.2, -4.0, 1.0], ["rose_bush", -0.4, -4.0, 0.95], ["rose_bush", -1.6, -4.2, 1.1], ["rose_bush", 3.4, -4.1, 1.05], ["lilac", 3.6, 0.8, 1.0], ["apple_blossom", -3.9, 1.8, 0.9]]},
	{"kind": "tall", "at": Vector2(22.6, -14.0), "toward": Vector2(19.6, -6.0), "who": "Tähti", "colors": {"walls": SKY, "roof": SLATE, "door": Pal.YELLOW},
		"coat": {"build": "cat", "fur": [Color("57505f"), Color("3b3546")], "belly": Pal.WHITE, "socks": Pal.WHITE, "gear": "glasses"},
		"lines": ["Yöpuolella on aina pimeää. Siellä näkee kaikki tähdet.", "Laskin eilen tähtiä. Nukahdin kohdassa sata.", "Kellotornista näkee melkein koko planeetan."], "gift": "star_cookie",
		"things": [["telescope", 3.0, -2.6, -20.0], ["wind_spinner", -2.7, -3.0, 0.0], ["stool", 2.6, -1.8, 0.0], ["flower_pot:4", -0.5, -1.9, 0.0], ["globe", 0.0, 0.0, 0.0]],
		"plants": [["pine", -4.0, 1.4, 0.7], ["juniper", 3.4, 0.6, 1.0], ["boulder_flat", -3.0, -1.2, 0.8]],
		"fence": ["stone", [Vector2(4.4, -0.6), Vector2(4.2, -4.0), Vector2(1.5, -4.4)], []]},
	{"kind": "gable", "at": Vector2(23.4, -0.4), "toward": Vector2(19.0, -5.6), "who": "Kampela", "colors": {"walls": BLUE, "roof": TILE, "shutters": Pal.YELLOW, "door": Pal.YELLOW},
		"coat": {"build": "round", "fur": Pal.GREY, "belly": Pal.WHITE, "stripes": [Color("857f74"), Color("625d55")], "gear": "sailor"},
		"lines": ["Järvellä asuu hauki, joka on pitempi kuin sinä!", "Verkot pitää kuivata. Ja saappaat. Ja häntä.", "Kun vesi on tyyni, kalat kuulevat ajatuksesi."], "gift": "sandwich",
		"things": [["net_rack", 3.4, -2.6, -35.0], ["fish_trap", 2.4, -3.2, 20.0], ["life_ring:post", -1.6, -3.9, 0.0], ["bucket:water", 1.5, -2.4, 0.0], ["oars", -2.0, -1.75, 180.0], ["crate:bottles", -2.9, -2.1, 10.0]],
		"plants": [["willow", -4.0, 1.4, 0.7], ["reeds", 4.0, 2.2, 0.8]]},
]

## Behind each house, seen from the roads and from her own garden: written as `things` above (180: its front away from the house).
const BEHIND := {
	"Kuppi": [["milk_churn", -1.15, 2.25, 180.0], ["milk_churn", -0.75, 2.45, 150.0], ["crate:bottles", -0.1, 2.3, 170.0], ["bench", 1.2, 2.35, 180.0]],
	"Taimi": [["tool_rack", -0.6, 2.15, 180.0], ["compost", 2.9, 2.0, 200.0], ["barrel:water", 1.3, 2.2, 180.0]],
	"Vaahto": [["bench:log", -0.4, 2.35, 180.0], ["wash_basket", 0.95, 2.4, 160.0], ["bucket:water", 1.35, 2.75, 0.0]],
	"Surina": [["bench", 0.0, 2.75, 180.0], ["beehive:straw", 1.7, 2.7, 150.0], ["flower_pot:2", -1.15, 2.6, 0.0]],
	"Omppu": [["cat_house", -1.3, 2.75, 175.0], ["barrel", 0.7, 2.3, 180.0], ["crate:apples", 1.35, 2.4, 160.0]],
	"Sammal": [["bench:log", 0.1, 2.65, 180.0], ["basket:berries", 1.2, 2.6, 0.0], ["birdhouse:post", -2.2, 2.9, 180.0]],
	"Ruusunen": [["pots", -0.3, 2.3, 180.0], ["wheelbarrow:flowers", 1.4, 2.7, 120.0]],
	"Tähti": [["bench", 0.0, 2.4, 180.0], ["flower_pot:1", 1.1, 2.35, 0.0], ["birdhouse:post", -2.4, 2.7, 180.0]],
	"Kampela": [["buoys", 0.95, 2.2, 180.0], ["crate", -0.9, 2.3, 170.0], ["life_ring", -0.85, 2.75, 180.0]]}

## Made when the house is (set by village.gd).
var world
var village

var _to_build := []
var _frames: Array[Node3D] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 31
	var out := Props.start(world)
	for home: Dictionary in HOMES:
		var dir: Vector3 = world.village(home["at"])
		var frame := Node3D.new()
		world.stand(frame, dir, world.village(home["toward"]))
		frame.add_to_group("keep_clear")
		frame.set_meta("radius", 5.0)
		world.note_thing(dir, 2.9)
		_to_build.append([home, frame])
		_frames.append(frame)
		_garden(home, frame, out)
	out.finish()


## A place in the garden of a house, as a direction from the planet's middle.
func _spot(frame: Node3D, x: float, z: float) -> Vector3:
	var to: Transform3D = (world as Node3D).global_transform.affine_inverse() * frame.global_transform
	return (to * Vector3(x, 0.0, z)).normalized()


func _garden(home: Dictionary, frame: Node3D, out: RefCounted) -> void:
	_put_things(home.get("things", []), frame, out)
	for plant: Array in home.get("plants", []):
		Nature.put(village.plants, plant[0], _spot(frame, plant[1], plant[2]), _rng, {"size": plant[3]})
	# The last of the way to the door: stones in the grass.
	for z: float in [-3.1, -3.9, -4.75, -5.6]:
		Nature.put(village.plants, "step_stone", _spot(frame, float(DOORS[home["kind"]]) + _rng.randf_range(-0.12, 0.12), z), _rng, {"size": _rng.randf_range(0.85, 1.05)})
	if home.has("fence"):
		var dirs := []
		for p: Vector2 in home["fence"][1]:
			dirs.append(_spot(frame, p.x, p.y))
		var gates := []
		for p: Vector2 in home["fence"][2]:
			gates.append(_spot(frame, p.x, p.y))
		Props.fence(world, home["fence"][0], dirs, gates)
	if home["who"] == "Vaahto":
		var a := _spot(frame, 2.6, -2.8)
		var b := _spot(frame, 5.6, -2.0)
		world.add_child(Props.washing(world.planet.ground_point(a) + a * 1.42, world.planet.ground_point(b) + b * 1.42, 0.2))
	Nature.drift(world, village.plants, _spot(frame, -1.6, -2.6), 1.2, {"daisy": 2, "marigold": 1, "tulip": 1}, _rng, 3.0, 0.3)


func _put_things(things: Array, frame: Node3D, out: RefCounted) -> void:
	for thing: Array in things:
		if thing[1] == 0.0 and thing[2] == 0.0:
			continue
		var how: Dictionary = (thing[4] as Dictionary).duplicate() if thing.size() > 4 else {}
		how["turn"] = thing[3]
		out.put(thing[0], _spot(frame, thing[1], thing[2]), _spot(frame, thing[1], thing[2] - 5.0), how)


## Where the door is in each kind of house: metres to the side.
const DOORS := {"gable": 0.62, "round": 0.0, "tall": 0.5, "log": 0.55, "bay": 0.98}


func _process(_delta: float) -> void:
	if _to_build.is_empty():
		set_process(false)
		# The last thing: what stands behind the houses.
		var out := Props.start(world)
		for i in HOMES.size():
			_put_things(BEHIND.get(HOMES[i]["who"], []), _frames[i], out)
		out.finish()
		return
	var next: Array = _to_build.pop_front()
	_build(next[0], next[1])


func _build(home: Dictionary, frame: Node3D) -> void:
	var b := CottageHouse.new(hash(home["who"]))
	b.seen_from(4.0)
	b.call("_cottage_" + String(home["kind"]), home.get("colors", {}))
	var house: Node3D = b.finish()
	house.name = "House"
	frame.add_child(house)
	var hinge := Node3D.new()
	hinge.transform = b.leaf_at
	hinge.position = b.crooked(hinge.position)
	house.add_child(hinge)
	var leaf: MeshInstance3D = b.leaf.shown(false)
	hinge.add_child(leaf)
	if not (home["lines"] as Array).is_empty():
		var door := Door.new()
		door.home = home
		door.leaf = leaf
		door.wide = b.leaf_wide
		door.world = world
		hinge.add_child(door)
	world.horizon.watch(frame, world.village(home["at"]), 3.6, 6.2, true)


## Somebody lives here: a knock, and the door opens. (She stands before it; the cat comes out onto the step.)
class Door extends Node3D:
	var home: Dictionary
	var leaf: Node3D
	var wide := 0.8
	var world
	var _cat: WalkingCat
	var _open := false
	var _busy := false
	var _last := -1
	var _way: Tween

	func _ready() -> void:
		add_to_group("interactable")
		set_process(false)

	func _step(forward: float) -> Vector3:
		return Vector3(wide * 0.5, -0.02, -forward)

	func reach_distance(from: Vector3) -> float:
		if _busy:
			return INF
		return from.distance_to(to_global(_step(0.5))) + 0.2

	func prompt() -> String:
		return "[E]  Juttele" if _open else "[E]  Koputa"

	func interact(_who: Node) -> void:
		if _open:
			_talk()
			return
		_busy = true
		for k in 3:
			get_tree().create_timer(0.17 * k).timeout.connect(func() -> void: Sfx.play("wood", -3.0, 0.62 + 0.03 * (k % 2)))
		await get_tree().create_timer(0.85).timeout
		if _cat == null:
			_cat = WalkingCat.new()
			Cast.dress(_cat, home["coat"])
			add_child(_cat)
		_cat.visible = true
		_cat.position = _step(-0.25)
		_cat.rotation = Vector3.ZERO
		Sfx.play("creak", -9.0, 1.15)
		_swing(1.75, 0.55)
		_cat.pace = 0.7
		var walk := create_tween()
		walk.tween_interval(0.25)
		walk.tween_property(_cat, "position", _step(0.16), 0.6)
		await walk.finished
		_cat.pace = 0.0
		_open = true
		_talk()

	func _swing(to: float, seconds: float) -> void:
		if _way != null:
			_way.kill()
		_way = create_tween()
		_way.tween_property(leaf, "rotation:y", to, seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	func _talk() -> void:
		_busy = true
		var lines: Array = home["lines"]
		var met: Dictionary = Game.extra.get("knocks", {})
		var times := int(met.get(home["who"], 0))
		var i := lines.size() - 1 if times % 4 == 1 else (_last + 1) % lines.size()
		if home["who"] in ["Taimi"] and times % 4 != 1 and i == lines.size() - 1:
			i = 0
		_last = i
		met[home["who"]] = times + 1
		Game.extra["knocks"] = met
		_cat.greet()
		Sfx.play("meow", -4.0, 0.95 + 0.05 * (hash(home["who"]) % 5))
		var hud := get_tree().root.find_child("Hud", true, false)
		if hud == null:
			_talked(false)
			return
		hud.say(home["who"], [lines[i]], _talked.bind(times % 4 == 1))

	func _talked(gives: bool) -> void:
		_busy = false
		if gives:
			_give()
		set_process(true)

	## Something good from the kitchen: it hops from the cat to her.
	func _give() -> void:
		var id: String = home["gift"]
		var thing: Node3D = (load("res://scripts/village/cafe.gd") as GDScript).make_food(id)
		Game.add(id)
		Game.save_game()
		Sfx.play("sparkle", -4.0)
		if thing == null:
			return
		get_tree().root.add_child(thing)
		var from := _cat.global_position + global_basis.y * 0.45
		var player: Node3D = world.player
		var up := global_basis.y.normalized()
		thing.global_transform = Transform3D(global_basis.orthonormalized(), from)
		var fly := thing.create_tween()
		fly.tween_method(func(k: float) -> void:
			thing.global_position = from.lerp(player.global_position + up * 0.55, k) + up * sin(k * PI) * 0.7
			thing.rotate(up, 0.12), 0.0, 1.0, 0.7)
		fly.tween_property(thing, "scale", Vector3.ONE * 0.05, 0.15)
		fly.tween_callback(thing.queue_free)

	## It goes in again when she has gone.
	func _process(_delta: float) -> void:
		if _busy or not _open or world.player.global_position.distance_to(global_position) < 3.4:
			return
		_open = false
		_busy = true
		set_process(false)
		_cat.pace = -0.6
		var back := create_tween()
		back.tween_property(_cat, "position", _step(-0.3), 0.6)
		back.tween_callback(func() -> void:
			_cat.pace = 0.0
			_cat.visible = false
			_swing(0.0, 0.5)
			Sfx.play("wood", -12.0, 0.5)
			_busy = false)
