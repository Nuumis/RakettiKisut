extends RefCounted
## The forty treasures of the treasure maps, in five families of eight: what they are called, what
## is told of them, and their models.
##
##     const Treasures := preload("res://scripts/treasures.gd")
##     Treasures.model("king_cup") -> Node3D      stands on y = 0, faces -Z, 0.2 to 0.3 m high
##     Treasures.has("king_cup")                  has she found it?
##     Treasures.found() -> Array                 the names of those she has, in the order of the book
##     Treasures.family_of("king_cup")            "king"
##
## They are kept in Game.extra["treasures"] = {id: how many}. They stand at home on their shelf
## (area koti), and in the book of the maps (ui_map.gd).

const Clay := preload("res://scripts/clay.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const GLASS := preload("res://shaders/treasure_glass.gdshader")
const FarFinds := preload("res://scripts/far/far_finds.gd")

const FAMILIES := {
	"king": {"name": "Kissakuninkaan aarteet", "colors": [Color("da2c38"), Color("a31f33")]},
	"space": {"name": "Avaruuden ihmeet", "colors": [Color("8f7fc0"), Color("5f5294")]},
	"toys": {"name": "Vanhat lelut", "colors": [Color("f2a23c"), Color("c87a28")]},
	"sea": {"name": "Meren helmet", "colors": [Color("5fb0be"), Color("3a8196")]},
	"forest": {"name": "Metsän salat", "colors": [Color("6fa765"), Color("487d50")]},
}

## id: [family, name, what is told of it, how rare it is (0 common, 1, 2)]
const LIST := {
	"king_cup": ["king", "Kuninkaan maitokuppi", "Kuningas joi tästä maitoa. Viikset olivat aina valkoiset.", 0],
	"king_comb": ["king", "Kultainen viiksikampa", "Jokainen viiksi kammattiin erikseen. Siihen meni koko aamu.", 0],
	"king_ring": ["king", "Neljän varpaan sormus", "Varpaat olivat aina samaa mieltä.", 1],
	"king_sceptre": ["king", "Rapsutusvaltikka", "Kuningas hallitsi valtakuntaa ja kutisevaa selkäänsä.", 0],
	"king_bell": ["king", "Hovin ruokakello", "Yksi kilaus: ruoka. Kaksi kilausta: lisää ruokaa.", 0],
	"king_cushion": ["king", "Valtaistuimen tyyny", "Keskellä on kuoppa. Se on kuninkaan muotoinen.", 1],
	"king_crown": ["king", "Pikkuprinssin kruunu", "Se putosi aina korvien väliin.", 1],
	"king_king": ["king", "Kultainen kuningas", "Patsas on vähän laihempi kuin kuningas oli.", 2],
	"space_star_jar": ["space", "Tähdenlento purkissa", "Pidä kansi kiinni. Se haluaa yhä lentää.", 2],
	"space_planet": ["space", "Taskuplaneetta", "Siellä asuu joku hyvin pieni. Vilkuta!", 1],
	"space_moon": ["space", "Kuun murunen", "Tuoksuu juustolta. Kissat tiesivät sen aina.", 0],
	"space_comet": ["space", "Pyrstötähden pyrstö", "Tähti on jo kasvattanut uuden.", 0],
	"space_sock": ["space", "Avaruusolion sukka", "Varpaita on seitsemän. Toinen sukka on yhä hukassa.", 0],
	"space_teapot": ["space", "Painoton teekannu", "Tee kaatuu ylöspäin. Juo se katossa.", 0],
	"space_egg": ["space", "Robottilinnun muna", "Se tikittää. Ehkä sieltä kuoriutuu herätyskello.", 1],
	"space_black_hole": ["space", "Musta aukko rasiassa", "Tänne katoavat kaikki parittomat sukat.", 1],
	"toys_horse": ["toys", "Keinuhevonen Kopo", "Se on laukannut sata vuotta samassa paikassa.", 1],
	"toys_robot": ["toys", "Peltirobotti", "Kun avainta vääntää, se tanssii. Vähän vinoon.", 1],
	"toys_top": ["toys", "Laulava hyrrä", "Se hyrisee kuin tyytyväinen kissa.", 0],
	"toys_teddy": ["toys", "Silmää iskevä nalle", "Nalle iski silmää, ja silmä jäi kiinni.", 2],
	"toys_jack": ["toys", "Yllätysrasia", "Kaikki tietävät, mitä sieltä tulee. Silti säikähtää.", 0],
	"toys_duck": ["toys", "Vetoankka", "Se seurasi kapteenia yli seitsemän meren.", 0],
	"toys_engine": ["toys", "Puinen veturi", "Kulkee vain, jos sanoo itse tsuku tsuku.", 0],
	"toys_sock_cat": ["toys", "Sukkakissa", "Ommeltu sukasta, jonka pari katosi mustaan aukkoon.", 1],
	"sea_shell": ["sea", "Helmi simpukassa", "Simpukka nukkuu suu auki.", 0],
	"sea_bottle_ship": ["sea", "Laiva pullossa", "Kukaan ei tiedä, miten miehistö pääsi ulos.", 2],
	"sea_starfish": ["sea", "Vilkuttava meritähti", "Se vilkuttaa viidellä kädellä yhtä aikaa.", 0],
	"sea_conch": ["sea", "Kohiseva kotilo", "Pane se korvalle. Meri kertoo vitsin.", 0],
	"sea_seahorse": ["sea", "Kultainen merihevonen", "Voitti laukkakisat. Muut olivat etanoita.", 1],
	"sea_anchor": ["sea", "Pikkuruinen ankkuri", "Sillä pysyi paikallaan jopa kumiankka.", 0],
	"sea_mirror": ["sea", "Vedenneidon peili", "Siinä näkyy aina vähän kuplia.", 1],
	"sea_octo_cup": ["sea", "Mustekalan teekuppi", "Kahdeksan korvaa, ettei yksikään lonkero jää ilman.", 1],
	"forest_acorn": ["forest", "Kultainen tammenterho", "Orava etsii tätä yhä. Ei kerrota sille.", 1],
	"forest_glasses": ["forest", "Pöllön silmälasit", "Näillä näkee pimeässä. Valossa ei näe mitään.", 0],
	"forest_lantern": ["forest", "Keijun lyhty", "Valo syttyy, kun kukaan ei katso.", 2],
	"forest_hedgehog": ["forest", "Käpysiili", "Käpy, joka halusi siiliksi. Onnistui hyvin.", 0],
	"forest_mushroom": ["forest", "Sienimökki", "Vuokralla: yksi huone. Sopii etanalle.", 0],
	"forest_amber": ["forest", "Muurahainen meripihkassa", "Muurahainen pysähtyi miettimään. Se miettii yhä.", 0],
	"forest_flute": ["forest", "Vanhan tammen huilu", "Se osaa yhden sävelen. Se on hyvä sävel.", 1],
	"forest_snail_clock": ["forest", "Etanan taskukello", "Se jätättää viikon. Etana on silti ajoissa.", 1],
}

## The great treasure at the end of all the maps (feast.gd): it is not on the shelf with the others.
const GREAT := ["king", "Kissakuninkaan suuri kruunu", "Kun kruunu löytyy, koko kylä juhlii!", 2]


## The names of all, or of one family.
static func ids(family := "") -> Array:
	return LIST.keys().filter(func(id: String) -> bool: return family == "" or LIST[id][0] == family)


static func family_of(id: String) -> String:
	return LIST[id][0]


## How many of it she has.
static func count(id: String) -> int:
	var has_them: Variant = Game.extra.get("treasures")
	if has_them is Dictionary and typeof(has_them.get(id)) in [TYPE_INT, TYPE_FLOAT]:
		return int(has_them[id])
	return 0


static func has(id: String) -> bool:
	return count(id) > 0


## Those she has, in the order of the book.
static func found(family := "") -> Array:
	return ids(family).filter(func(id: String) -> bool: return has(id))


static func is_full(family: String) -> bool:
	return found(family).size() == ids(family).size()


## Writes down that she has found one.
static func take(id: String) -> void:
	var all: Variant = Game.extra.get("treasures")
	if not all is Dictionary:
		all = {}
	all[id] = count(id) + 1
	Game.extra["treasures"] = all


## What lies in the next chest: something she does not have yet, the common ones first; the family
## she has begun best is a little more likely, so that one is full before too long. When she has
## all forty, anything.
static func next(rng: RandomNumberGenerator) -> String:
	var many := found().size()
	var list := []
	var chances := PackedFloat32Array()
	for id: String in LIST:
		if has(id):
			continue
		var rare: int = LIST[id][3]
		if many < [0, 3, 8][rare]:
			continue
		list.append(id)
		chances.append([1.0, 0.55, 0.3][rare] * (1.0 + 0.35 * found(LIST[id][0]).size()))
	if list.is_empty():
		list = LIST.keys().filter(func(id: String) -> bool: return not has(id))
		if list.is_empty():
			return LIST.keys()[rng.randi() % LIST.size()]
		return list[rng.randi() % list.size()]
	return list[rng.rand_weighted(chances)]


# ------------------------------------------------------------ their models

## One of them to look at: it stands on y = 0 and faces -Z.
static func model(id: String) -> Node3D:
	if FarFinds.has(id):  # (what the other planets have in the ground)
		return FarFinds.model(id)
	var node := Node3D.new()
	if id == "great":
		Clay.still(node, "find_crown", {}, Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 1.5)
		return node
	Clay.still(node, "find_" + id.substr(id.find("_") + 1))
	match id:
		"space_star_jar":
			_glass(node, [Vector2(0.0, 0.010), Vector2(0.064, 0.012), Vector2(0.072, 0.030), Vector2(0.074, 0.120), Vector2(0.066, 0.152), Vector2(0.052, 0.172)])
			var star := Build.plate(node, Build.star(5, 0.043, 0.021), 0.018, Mat.glow(Color("ffe27a")), Vector3(0.004, 0.092, 0.0), Vector3(0.0, 0.0, 12.0), 0.005)
			star.name = "Star"
			for k in 5:
				Build.sphere(node, 0.0045, Mat.glow(Color("fff3c4")), Vector3(sin(k * 2.1) * 0.040, 0.040 + 0.022 * k, cos(k * 2.9) * 0.034), Vector3.ONE, 5)
		"sea_bottle_ship":
			var bottle := _glass(node, [Vector2(0.0, -0.105), Vector2(0.050, -0.102), Vector2(0.060, -0.085), Vector2(0.061, 0.040), Vector2(0.050, 0.075), Vector2(0.022, 0.098), Vector2(0.019, 0.140)])
			bottle.position = Vector3(0.0, 0.102, 0.0)
			bottle.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
			# (It is long, and is looked at from the side.)
			var side := Node3D.new()
			side.rotation_degrees.y = 90.0
			for part in node.get_children():
				part.reparent(side, false)
			node.add_child(side)
		"forest_lantern":
			_glass(node, [Vector2(0.034, 0.034), Vector2(0.044, 0.070), Vector2(0.044, 0.110), Vector2(0.030, 0.150)])
			Build.lathe(node, [Vector3(0.0, 0.122, 0.0), Vector3(0.012, 0.098, 0.0), Vector3(0.022, 0.068, 0.0), Vector3(0.018, 0.050, 0.0), Vector3(0.0, 0.036, 0.0)], Mat.glow(Color("ffd86b")))
	return node


## The same, as the collection room at home asks for it (home/kokoelmahuone.gd).
static func make(id: String) -> Node3D:
	return model(id)


static func _glass(node: Node3D, profile: Array) -> MeshInstance3D:
	var paint := ShaderMaterial.new()
	paint.shader = GLASS
	var turned := profile.map(func(at: Vector2) -> Vector3: return Vector3(at.x, at.y, 0.0))
	turned.reverse()  # (Build wants it from the top down)
	var glass := Build.lathe(node, turned, paint)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return glass


## All of them in rows, for a picture (studio.gd).
static func sample(family := "") -> Dictionary:
	var all := {}
	for id: String in ids(family if FAMILIES.has(family) else ""):
		all[id] = model(id)
	return all
