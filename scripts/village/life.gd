extends Node3D
## The cats who live on the square and do something there: one plays the accordion on a barrel at the café, one paints the
## fountain, one sweeps the steps of the goods shop, an old one reads, two play a game with fish on a board, three kittens
## chase each other round the fountain, Kumu minds the bell. And what happens when the bell rings.
## (Kuppi and the guests of the café are in cafe.gd, the cats who stroll about in wander_cats.gd.)

const Pal := preload("res://scripts/pal.gd")
const Props := preload("res://scripts/props.gd")
const BusyCat := preload("res://scripts/busy_cat.gd")
const Painted := preload("res://scripts/painted.gd")
const Building := preload("res://scripts/building_parts.gd")
const Errand := preload("res://scripts/village/errand.gd")
const Kittens := preload("res://scripts/village/kittens.gd")

const COCOA := [Color("7a5340"), Color("573a2d")]
const SOOT := [Color("57505f"), Color("3b3546")]

var world
var village
var cats: Array[Node3D] = []


func _ready() -> void:
	var middle := Vector2.ZERO
	var out := Props.start(world)
	# Humppa on a barrel, where the café begins: the first thing she hears.
	var barrel: Node3D = out.put("barrel", world.village(Vector2(6.7, 4.5)), world.village(Vector2(1.6, 5.4)))
	var top := _seat(barrel, Vector3(0.0, 0.63, 0.0))
	_cat("Humppa", middle, middle, {"coat": {"build": "round", "fur": Pal.GINGER, "belly": Pal.CREAM, "socks": Pal.CREAM, "bib": 0.8, "gear": "cap_leaf"},
		"work": "accordion", "also": ["wave"], "seat": top,
		"lines": ["Tämä on hidas valssi. Saa tanssia!", "Kun soitan hiljaa, lintukin kuuntelee.", "Hanurissa asuu tuuli. Minä vain päästän sen ulos."]})
	out.put("basket", world.village(Vector2(6.35, 5.25)), world.village(middle), {"turn": 20.0, "size": 0.8})

	_cat("Sivellin", Vector2(5.0, 1.9), middle, {"coat": {"build": "slim", "fur": Pal.WHITE, "belly": Pal.WHITE, "patches": [Pal.DENIM, Pal.ROSE, Pal.YELLOW], "gear": "bow_plum"},
		"work": "paint", "also": ["sit"],
		"lines": ["Maalaan suihkulähdettä. Siitä tuli kala.", "Sininen loppui. Nyt taivas on vihreä, ja se on hyvä niin.", "Jos seisot aivan paikallasi, pääset kuvaan!"]})

	_cat("Luuta", Vector2(2.75, -10.35), Vector2(1.0, -5.0), {"coat": {"build": "cat", "fur": Pal.GREY, "belly": Pal.WHITE, "stripes": [Color("857f74"), Color("625d55")], "gear": "scarf_yellow"},
		"work": "sweep", "also": ["wash", "wave"],
		"lines": ["Lakaisen lehtiä. Lehdet tulevat aina takaisin.", "Hännällä pääsee nurkkiin.", "Tavarakaupan portaat ovat kylän puhtaimmat!"]})

	# An old cat on the bench with the cats.
	var bench: Node3D = out.put("bench:cat", world.village(Vector2(-8.35, -2.9)), world.village(Vector2(0.0, -0.5)), {"rests": false})
	var seats := Props.seats_of("prop_bench_cat")
	var rest := Props.rest(bench, "sit", seats)
	rest.taken[0] = true
	var place := Node3D.new()
	place.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(float(seats[0][1]))), seats[0][0])
	bench.add_child(place)
	_cat("Pitsi", middle, middle, {"coat": {"build": "fluffy", "fur": Pal.CREAM, "belly": Pal.WHITE, "sleepy": 0.4, "gear": "glasses,scarf_rose"},
		"work": "read", "also": ["sit"], "seat": place, "tool": {"cover": Pal.PLUM},
		"lines": ["Tässä kirjassa kissa lentää kuuhun. Aika uskottavaa.", "Olen lukenut tämän sivun jo viisi kertaa. Nukahdan aina.", "Kun kello soi tornissa, tiedän että joku on kiivennyt ylös."]})

	_game(out)
	out.finish()

	# The bell-ringer, up on the balcony.
	var post := Node3D.new()
	post.transform = village.tower.balcony(238.0, 2.35)
	village.tower.add_child(post)
	var kumu := _cat("Kumu", middle, middle, {"coat": {"build": "round", "fur": SOOT, "belly": Pal.WHITE, "socks": Pal.WHITE, "bib": 0.9, "blaze": 0.7, "gear": "nightcap_leaf"},
		"work": "telescope", "also": ["wave", "sit", "loaf"], "on": post, "moves": true,
		"lines": ["Vedä narusta! Koko kylä kuulee sen.", "Täältä näkee kotisi, leikkipuiston ja myllyn.", "Minä soitan kelloa aina, kun on aika syödä. Siis usein."]})
	village.tower.rung.connect(_on_bell.bind(kumu))

	_visitors()
	_errands()
	var kittens := Kittens.new()
	kittens.world = world
	add_child(kittens)
	for kitten in kittens.cats:
		cats.append(kitten)


func _seat(on: Node3D, at: Vector3, turn := 0.0) -> Node3D:
	var it := Node3D.new()
	it.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), at)
	on.add_child(it)
	return it


func _cat(called: String, at: Vector2, toward: Vector2, how: Dictionary) -> Node3D:
	how["name"] = called
	var seated := how.has("seat") or how.has("on")
	var it: Node3D = BusyCat.place(world, Vector3.ZERO if seated else world.village(at), Vector3.ZERO if seated else world.village(toward), how)
	cats.append(it)
	return it


## Shakki and Matti at their little table under the linden. The pieces are fish and mice of wood.
func _game(out: RefCounted) -> void:
	var at := Vector2(-4.7, 8.5)
	var dir: Vector3 = world.village(at)
	var side := Vector2(-4.7, 8.5).normalized().orthogonal()
	var table: Node3D = out.put("cafe_table", dir, world.village(Vector2.ZERO), {"colors": {}})
	var seat: Array = Props.seats_of("prop_stool")[0]
	var pair := []
	for s: float in [-1.0, 1.0]:
		var stool: Node3D = out.put("stool", world.village(at + side * 0.62 * s), dir, {"rests": false})
		pair.append(_cat("Shakki" if s < 0.0 else "Matti", at, at, {
			"coat": {"build": "slim", "fur": SOOT, "belly": Pal.CREAM, "tail_tip": Pal.CREAM, "gear": "bowtie_yellow"} if s < 0.0 else {"build": "fluffy", "fur": Pal.WHITE, "belly": Pal.CREAM, "ears": COCOA, "gear": "bowtie_red"},
			"work": "", "also": ["sit", "drink"], "seat": _seat(stool, seat[0], float(seat[1])), "greets": s < 0.0,
			"lines": ["Tämä on kalashakkia. Kala saa hypätä, hiiri ei.", "Olen miettinyt siirtoa eilisestä asti."] if s < 0.0 else ["Shakki voittaa aina. Paitsi silloin, kun minä voitan.", "Shh! Nyt hän miettii. Tai nukkuu."]}))
	BusyCat.group(pair, {"as": "company"})
	var board := Painted.new()
	board.with_plain()
	board.put(Painted.block(Vector3(0.36, 0.024, 0.36), 0.008), Vector3(0.0, 0.012, 0.0), Building.TIMBER)
	for i in 6:
		for j in 6:
			board.put(Painted.block(Vector3(0.05, 0.004, 0.05), 0.0), Vector3(-0.13 + i * 0.052, 0.026, -0.13 + j * 0.052), Building.CORNER if (i + j) % 2 == 0 else Pal.LEAF)
	for piece: Array in [[0, 1, 0], [2, 0, 0], [3, 2, 0], [5, 1, 0], [1, 3, 1], [2, 5, 1], [4, 4, 1], [5, 5, 1]]:
		var spot := Vector3(-0.13 + piece[0] * 0.052, 0.028, -0.13 + piece[1] * 0.052)
		var color: Array = Pal.RED if piece[2] == 0 else Pal.DENIM
		board.put(Painted.lathe([Vector2(0.0, 0.0), Vector2(0.018, 0.0), Vector2(0.018, 0.008), Vector2(0.009, 0.016), Vector2(0.015, 0.032), Vector2(0.009, 0.046), Vector2(0.0, 0.05)], 7), spot, color)
		for s: float in [-1.0, 1.0]:
			board.put(Painted.lathe([Vector2(0.006, 0.0), Vector2(0.0, 0.014)], 4), spot + Vector3(0.008 * s, 0.045, 0.0), color)
	for shown in board.shown_all():
		table.add_child(shown)
		shown.position = table.get_meta("top", Vector3(0.0, 0.52, 0.0))


## Cats who have come to a shop: they stand at the places the shops tell of (open_house.gd, cat_places).
func _visitors() -> void:
	for it: Array in [
			["kiosk", "lollipop", {"coat": {"build": "kitten", "fur": Pal.GREY, "belly": Pal.WHITE, "socks": Pal.WHITE, "bib": 1.0, "gear": "bow_yellow"}, "work": "bubbles", "also": ["sit"], "every": Vector2(50, 90), "lines": ["Minä vain haistelen.", "Yksi karkki päivässä. Mutta päivä on pitkä!"]}],
			["furniture", "terrace", {"coat": {"build": "cat", "fur": COCOA, "belly": Pal.CREAM, "gear": "collar_yellow"}, "work": "loaf", "also": ["wash", "sit"], "lines": ["Kokeilen lattiaa. Se on hyvä lattia."]}],
			["fishing", "boat", {"coat": {"build": "round", "fur": Pal.DENIM, "belly": Pal.WHITE, "gear": "cap_yellow"}, "work": "wave", "also": ["sit", "loaf"], "lines": ["Tämä vene ei vuoda. Paitsi vedessä."]}],
			["clothes", "window", {"coat": {"build": "slim", "fur": Pal.GINGER, "belly": Pal.WHITE, "socks": Pal.WHITE, "gear": "bow_red"}, "work": "sit", "also": ["wash"], "lines": ["Katso tuota hattua! Olisin siinä hieno."]}]]:
		var shop: Node3D = world.shops.get(it[0])
		if shop == null or not ("cat_places" in shop) or not (shop.cat_places as Dictionary).has(it[1]):
			continue
		var on := Node3D.new()
		add_child(on)
		on.global_transform = shop.global_transform * (shop.cat_places[it[1]] as Transform3D)
		var how: Dictionary = it[2]
		how["on"] = on
		how["greets"] = false
		cats.append(BusyCat.place(world, Vector3.ZERO, Vector3.ZERO, how))


## Two who are on their feet: one brings a basket from shop to shop, one waters the flowers.
func _errands() -> void:
	for it: Array in [
			["Vanttu", "basket", {"coat": {"build": "cat", "fur": Pal.CREAM, "belly": Pal.WHITE, "ears": SOOT, "socks": SOOT, "tail_tip": SOOT, "gear": "scarf_red"},
				"lines": ["Vien leipää kalakauppaan ja kalan kioskille. Vai oliko se toisin päin?", "Tämä kori ei ole raskas. Paitsi mäessä.", "Kaikki tavarat pääsevät perille, kun kävelee rauhassa."]}],
			["Pisara", "water", {"coat": {"build": "slim", "fur": Pal.GREY, "belly": Pal.WHITE, "bib": 1.0, "gear": "bow_yellow"},
				"lines": ["Kukat juovat aamulla, päivällä ja illalla.", "Tulppaani sanoi kiitos. Aivan hiljaa.", "Haen vettä suihkulähteestä. Se ei lopu koskaan."]}]]:
		var how: Dictionary = it[2]
		how["work"] = ""
		how["also"] = ["sit"]
		how["solid"] = false
		how["moves"] = true
		var errand := Errand.new()
		errand.world = world
		errand.what = it[1]
		errand.cat = _cat(it[0], Errand.WAYS[it[1]][0][0], Errand.WAYS[it[1]][0][1], how)
		add_child(errand)


# ------------------------------------------------------------ the bell

## Every cat looks up at the tower, one after another, and waves; the birds take wing. (Kumu is proud.)
func _on_bell(kumu: Node3D) -> void:
	kumu.body.glad()
	var bell: Vector3 = village.tower._bell.global_position
	var from: Vector3 = world.player.global_position
	for one in cats:
		if one == kumu or not is_instance_valid(one) or not one.is_visible_in_tree() or one.global_position.distance_to(from) > 60.0:
			continue
		var late := 0.25 + one.global_position.distance_to(bell) * 0.035 + randf() * 0.3
		get_tree().create_timer(late).timeout.connect(func() -> void:
			if is_instance_valid(one) and one.has_method("look_at_place"):
				one.look_at_place(bell, 3.0)
				one.greet())
	var life: Node = world.wildlife
	if life == null:
		return
	for b in life.beasts:
		if b.kind == "bird" and b.awake and b.flight < 0.0 and b.body.global_position.distance_to(bell) < 40.0:
			get_tree().create_timer(randf() * 0.5).timeout.connect(func() -> void:
				if b.flight < 0.0:
					life._take_wing(b))
