extends Node3D
## Kapteeni Kajuutta: an old sea cat with a hat and with the hook of a coat hanger, who sits on his empty
## chest beside his ship. He gives her the first map and his own spade, and a new map whenever the
## last treasure is dug up. How the ship came to lie in the grass he tells differently every time.

const StoryCat := preload("res://scripts/story_cat.gd")
const WalkingCat := preload("res://scripts/walking_cat.gd")
const Cast := preload("res://scripts/cat_cast.gd")
const Maps := preload("res://scripts/treasure/maps.gd")
const Treasures := preload("res://scripts/treasures.gd")
const Tools := preload("res://scripts/treasure/tools.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")

const CALLED := "Kapteeni Kajuutta"

const FIRST := ["Ahoi! Minä olen Kapteeni Kajuutta.", "Minulla on aarrekartta, mutta tassuni ovat jo vanhat.", "Lähde sinä! Punaisen rastin kohdalla on aarre.", "Tässä on vielä lapioni. Onnea matkaan!"]
const AGAIN := [["Sinä löysit sen! Hurraa!", "Arkustani löytyi toinenkin kartta."], ["Mikä aarteenetsijä!", "Tämän kartan piilotin kerran saappaaseen."], ["Ahoi, aarteenetsijä!", "Papukaija toi minulle tämän kartan."],
		["Taas yksi aarre! Merellä puhutaan sinusta jo.", "Ota tämä kartta."], ["Hieno löytö!", "Tämä kartta oli eväslaatikkoni pohjalla."], ["Hurraa! Lapioni on hyvissä käsissä.", "Tässä on uusi kartta."]]
## Once, with the first map of each sort.
const SORTS := {
	"marks": ["Tässä kartassa ei ole polkua.", "Katso kuvia. Niiden vieressä on rasti!"],
	"views": ["Tässä kartassa on kolme kuvaa.", "Etsi ne järjestyksessä. Viimeisen vieressä on aarre!"],
	"torn": ["Voi, tämä kartta on revennyt!", "Toinen puoli lensi tuulen mukana."],
	"steps": ["Tässä kartassa lasketaan askelia.", "Aloita isosta kuvasta!"],
	"night": ["Tämä kartta loistaa pimeässä.", "Aarre on yöpuolella!"],
}
## When she has found GREAT_AFTER treasures he has the last piece of his own old map.
const GREAT_AFTER := 20
const GREAT := ["Nyt se löytyi! Vanhan karttani viimeinen pala!", "Etsin sitä kolmekymmentä vuotta. Se oli hattuni alla.", "Se vie Kissakuninkaan suuren aarteen luo.", "Aarre on sinun. Sinä olet paras aarteenetsijä!"]
## When she asks him with a map in her pocket he helps: the cross is near this landmark (treasure/landmarks.gd).
const NEAR := {
	"goods": "Tavarakaupan", "kiosk": "Kioskin", "clothes": "Vaatekaupan", "fishing": "Kalakaupan", "furniture": "Huonekalukaupan", "station": "Aseman",
	"home": "Kotisi", "playground": "Leikkipuiston", "ship": "Laivani", "bandstand": "Soittolavan", "maze": "Pensassokkelon", "statue": "Puiston patsaan",
	"oak": "Ison tammen", "haystack": "Heinäkasan", "barn": "Punaisen navetan", "farmhouse": "Maatalon", "windmill": "Tuulimyllyn",
	"balloon": "Kuumailmapallon", "lighthouse": "Majakan", "sauna": "Saunan", "jetty": "Laiturin", "tents": "Telttojen", "campfire": "Leirinuotion",
	"goal": "Jalkapallomaalin", "treehouse": "Puumajan", "boulder": "Ison kiven", "stones": "Laulavien kivien", "owl": "Pöllön", "fountain": "Suihkulähteen",
	"tower": "Kellotornin", "night_fire": "Yökylän nuotion", "night_kiosk": "Kuukioskin", "night_station": "Yökylän aseman", "night_observatory": "Tähtitornin",
	"night_frogs": "Sammakkolammen",
}
## A family of eight is full: he gives the great thing that belongs to it (wonders.gd).
const WONDER := {
	"king": ["Kaikki kahdeksan Kissakuninkaan aarretta!", "Sitten tämäkin kuuluu sinulle. Katso!"],
	"space": ["Kaikki kahdeksan Avaruuden ihmettä!", "Minulla on tähti, joka tahtoo muuttaa luoksesi."],
	"toys": ["Kaikki kahdeksan vanhaa lelua!", "Yksi kaveri on odottanut sinua kauan. Hän on aika iso!"],
	"sea": ["Kaikki kahdeksan Meren helmeä!", "Sitten saat laivani kellon. Se on yhä täynnä merta!"],
	"forest": ["Kaikki kahdeksan Metsän salaa!", "Sitten saat keijujen oman lyhdyn. Herätä se!"],
}
const HINT := "%s lähellä on punainen rasti."
const FLAG := "Etsi sieltä pientä punaista lippua!"
const ISLET := ["Suuri aarre on järven saaressa.", "Sinne voi uida tai soutaa!"]
const HALF := "Kartastasi puuttuu pala. Se on heiluvan lipun luona."
const TALES := [
	["Kysyt, miksi laivani on nurmikolla?", "Jättiläisvalas aivasti. Lensin tänne asti!"],
	["Kerran täällä oli meri.", "Sitten joku veti tulpan irti."],
	["Seurasin tähtiä koko yön.", "Aamulla huomasin, että ne olivat tulikärpäsiä."],
	["Laivani on allerginen vedelle.", "Se aivasteli koko matkan!"],
	["Ohitin myrskyn, kaksi valasta ja jäätelökioskin.", "Kioskille käännyin takaisin. Siinä se virhe oli."],
	["Tämä on oikeastaan lentävä laiva.", "Se vain lepää. Se on levännyt yksitoista vuotta."],
	["Voitin laivani korttipelissä mursulta.", "Mursu ei kertonut, että se pelkää merta."],
	["Koukkuni? Hai vei tassuni... melkein.", "Se on vaateripustin. Älä kerro kenellekään!"],
	["Ostin kartan, jossa meri oli vihreä.", "Se olikin nurmikko."],
	["Kapteeni ei koskaan eksy.", "Joskus satama vain on väärässä paikassa."],
]

var world: Node3D
var hunt: Node3D
var cat: Node3D
var _looked := 0.0


func _ready() -> void:
	var chest: Node3D = Tools.chest({})
	add_child(chest)
	chest.rotation_degrees.y = 180.0
	cat = StoryCat.new()
	cat.cat_name = CALLED
	cat.player = world.player
	cat.talk = _talk
	cat.name_height = 0.92
	cat.position = Vector3(0.0, _top(chest), 0.0)
	cat.scale = Vector3.ONE * 1.12
	add_child(cat)
	cat._model.hold(_hook(), cat._model.RIGHT)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var round_ := CylinderShape3D.new()
	round_.radius = 0.40
	round_.height = 1.0
	shape.shape = round_
	shape.position.y = 0.5
	body.add_child(shape)
	add_child(body)
	_keep_mark()
	hunt.found.connect(func(_id: String) -> void: _keep_mark())


func _top(chest: Node3D) -> float:
	var high := 0.0
	for part: Node in chest.find_children("*", "MeshInstance3D", true, false):
		var box: AABB = (part as MeshInstance3D).get_aabb()
		var at := part as Node3D
		var where := Transform3D.IDENTITY
		while at != chest:
			where = at.transform * where
			at = at.get_parent()
		high = maxf(high, (where * box).end.y)
	return high - 0.035


## The hook of a coat hanger in a cuff.
static func _hook() -> Node3D:
	var hook := Node3D.new()
	var steel := Mat.pair([Color("e6ebee"), Color("9aa6b4")])
	Build.cylinder(hook, 0.026, 0.021, 0.044, Mat.pair([Color("8f5f7e"), Color("623c58")]), Vector3(0.0, 0.0, 0.0), Vector3.ZERO, 12)
	Build.torus(hook, 0.018, 0.028, Mat.pair([Color("f0c75e"), Color("c4953a")]), Vector3(0.0, 0.020, 0.0))
	var line := [Vector3(0.0, 0.02, 0.0), Vector3(0.0, 0.055, 0.0)]
	for k in 8:
		var a := -PI * 0.5 + k * PI * 1.28 / 7.0
		line.append(Vector3(cos(a) * 0.036, 0.094 + sin(a) * 0.036, 0.0))
	Build.rope(hook, line, [0.0075, 0.0075, 0.0075, 0.0075, 0.0075, 0.0075, 0.0075, 0.007, 0.0065, 0.004], steel, 7, 3)
	Build.bake(hook, true)
	return hook


func _process(delta: float) -> void:
	_looked -= delta
	if _looked < 0.0:
		_looked = 1.0
		_keep_mark()


## He has something for her: a "!" over his hat.
func _keep_mark() -> void:
	cat.set_mark("!" if Maps.all().is_empty() or hunt.wonders.waiting() != "" else "")


func _state() -> Dictionary:
	var said: Variant = Game.extra.get("captain")
	if not said is Dictionary:
		said = {}
		Game.extra["captain"] = said
	return said


func _talk() -> void:
	var hud := get_tree().root.find_child("Hud", true, false)
	if hud == null:
		return
	var full: String = hunt.wonders.waiting()
	if full != "" and hunt.digging == null and hunt.wonders.giving == "":
		cat.set_mark("")
		hud.say(CALLED, WONDER[full], func() -> void: hunt.wonders.give(full))
		return
	if not Maps.all().is_empty() or hunt.digging != null:
		hud.say(CALLED, _hint() if hunt.digging == null else _tale())
		return
	if hunt.digs() >= GREAT_AFTER and hunt.great() == 0:
		if not hunt.give_great().is_empty():
			cat.set_mark("")
			_say_and_show(hud, GREAT)
			return
	var map: Dictionary = hunt.give_map()
	if map.is_empty():
		hud.say(CALLED, _tale())
		return
	var lines := []
	var state := _state()
	if hunt.digs() == 0:
		lines = FIRST.duplicate()
	else:
		var turn := _number(state, "maps")
		state["maps"] = turn + 1
		lines = AGAIN[turn % AGAIN.size()].duplicate()
	var sort: String = map["kind"]
	if SORTS.has(sort) and not state.has(sort):
		state[sort] = true
		lines.append_array(SORTS[sort])
	cat.set_mark("")
	Game.save_game()
	_say_and_show(hud, lines)


## When he has said it all she sees the map at once.
func _say_and_show(hud: Node, lines: Array) -> void:
	hud.say(CALLED, lines, func() -> void:
		world.player.girl.react("laugh")
		# (The talk box needs a moment to go away.)
		await get_tree().create_timer(0.35).timeout
		if not Game.ui_open:
			hunt.look_at_maps())


static func _number(state: Dictionary, what: String) -> int:
	var many: Variant = state.get(what, 0)
	return maxi(0, int(many)) if typeof(many) in [TYPE_INT, TYPE_FLOAT] else 0


## By turns: where the cross on her newest map is, in words, and one of his tales.
func _hint() -> Array:
	var state := _state()
	var map: Dictionary = Maps.all()[-1]
	var number := int(map.get("number", 0))
	if _number(state, "hinted") == number:
		state["hinted"] = 0
		return _tale()
	state["hinted"] = number
	if hunt._is_half(map):
		return [HALF]
	if map.get("kind") == "great":
		return ISLET
	if not NEAR.has(map.get("mark")):
		return _tale()
	return [HINT % NEAR[map["mark"]], FLAG]


## The next of his tales: all of them once before the first one comes again.
func _tale() -> Array:
	var state := _state()
	var turn := _number(state, "tale")
	state["tale"] = turn + 1
	return TALES[turn % TALES.size()]


## For the studio: he alone.
static func sample() -> Node3D:
	var node := Node3D.new()
	var cat_ := WalkingCat.new()
	Cast.dress(cat_, Cast.named(CALLED))
	node.add_child(cat_)
	cat_.set("sitting", true)
	cat_.ready.connect(func() -> void: cat_.hold(_hook(), cat_.RIGHT))
	return node
