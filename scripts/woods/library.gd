extends Node3D
## The smallest library in the world, inside a hollow birch: shelves full of books, a lantern, and a cat who knows
## three tales by heart. She chooses one by its picture and it is read to her.
## Its door is toward -Z.

const Nature := preload("res://scripts/nature.gd")
const Painted := preload("res://scripts/painted.gd")
const Props := preload("res://scripts/props.gd")
const BusyCat := preload("res://scripts/busy_cat.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Pal := preload("res://scripts/pal.gd")

const READER := "Kirjastokissa"
const TALES := [
	["furn_moonlamp", "Kuu, joka nukahti", [
		"Kerran kuu oli niin väsynyt, että se nukahti kesken yön.",
		"Taivaalla tuli pimeää, eikä yksikään siili löytänyt kotiin.",
		"Silloin pieni kissa kiipesi korkeimpaan koivuun ja alkoi laulaa.",
		"Se lauloi hiljaa, sillä kuuta ei saa säikäyttää.",
		"Kuu avasi toisen silmänsä, hymyili ja syttyi taas.",
		"Siitä lähtien kuu on joka yö kuunnellut, laulaako joku sille."]],
	["boots_red", "Saapas, joka halusi merelle", [
		"Olipa kerran punainen saapas, joka oli hukannut parinsa.",
		"Yksin ei voi kävellä, ajatteli saapas. Mutta purjehtia voi!",
		"Se hyppäsi puroon, ja sammakko tuli sille kapteeniksi.",
		"He purjehtivat lammen yli, kolmen sillan ali ja järvelle asti.",
		"Rannalla seisoi toinen punainen saapas ja vilkutti.",
		"Nyt ne kävelevät yhdessä, ja sammakko saa aina kyydin."]],
	["blueberry", "Karhu ja viimeinen mustikka", [
		"Karhunpentu löysi syksyn viimeisen mustikan.",
		"Se aikoi syödä sen heti, mutta pensaan alla istui surullinen hiiri.",
		"Karhu puolitti mustikan. Puolikas on aika pieni, kun on karhu.",
		"Hiiri kiitti ja kutsui karhun kylään. Ovesta mahtui vain karhun nenä.",
		"Keväällä hiiri toi karhulle korillisen mustikoita.",
		"Siitä tuli hyvä ystävyys ja kaksi sinistä nenää."]]]

var world
var _cat: Node3D
var _busy := false


func _ready() -> void:
	add_to_group("interactable")
	add_child(Nature.shape("woods_library"))
	_walls()
	_shelves()
	var lamp := Props.make("lantern")
	lamp.position = Vector3(0.52, 0.03, -0.30)
	lamp.scale = Vector3.ONE * 0.8
	add_child(lamp)
	var spot := Node3D.new()
	spot.position = Vector3(-0.10, 0.04, -0.12)
	add_child(spot)
	_cat = BusyCat.place(world, Vector3.ZERO, Vector3.ZERO, {"coat": "Sammal", "gear": "glasses", "on": spot, "work": "read", "also": ["wash"], "pet": false, "moves": true, "solid": false})


func _walls() -> void:
	var body := StaticBody3D.new()
	body.collision_mask = 0
	for k in 9:
		var a := deg_to_rad(-90.0 + 52.0 + k * (360.0 - 104.0) / 8.0)
		var part := CollisionShape3D.new()
		part.shape = BoxShape3D.new()
		part.shape.size = Vector3(0.2, 3.2, 0.66)
		part.position = Vector3(cos(a), 0.0, sin(a)) * 0.94 + Vector3.UP * 1.5
		part.rotation.y = -a
		body.add_child(part)
	add_child(body)


## Three curved boards round the back wall, and books of every colour, some of them leaning.
func _shelves() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var paint := Painted.new()
	var wood := [Color("a97950"), Color("795036")]
	var covers := [Pal.RED, Pal.LEAF, [Color("4f78b8"), Color("35528c")], [Color("eebc4d"), Color("bb8432")], [Color("8a62a8"), Color("5f4180")], [Color("e88a5a"), Color("b45c3c")], [Color("6fb8b0"), Color("468a88")]]
	for row in 3:
		var y := 0.52 + row * 0.40
		var line: Array[Vector3] = []
		for k in 9:
			var a := deg_to_rad(12.0 + k * 156.0 / 8.0)
			line.append(Vector3(cos(a) * 0.68, y, sin(a) * 0.68))
		paint.add(Painted.bar(line, 0.17, 0.028, Vector3.UP, 0.006), Transform3D.IDENTITY, wood, 0.5)
		var at := 14.0
		while at < 164.0:
			var thick := rng.randf_range(0.032, 0.062)
			var high := rng.randf_range(0.19, 0.29)
			if rng.randf() < 0.12:
				at += 9.0
				continue
			var a := deg_to_rad(at)
			var o := Vector3(cos(a), 0.0, sin(a))
			var frame := Basis(Vector3.UP, PI * 0.5 - a) * Basis(Vector3.BACK, 0.22 if rng.randf() < 0.14 else 0.0)
			var cover: Array = covers[rng.randi() % covers.size()]
			paint.add(Painted.block(Vector3(thick, high, 0.14), 0.006), Transform3D(frame, o * 0.68 + Vector3.UP * (y + 0.014 + high * 0.5)), cover, 0.2)
			if rng.randf() < 0.6:
				paint.add(Painted.block(Vector3(thick + 0.004, 0.018, 0.142), 0.002), Transform3D(frame, o * 0.679 + Vector3.UP * (y + 0.014 + high * 0.78)), [Color("f7e3b0"), Color("c9a870")])
			at += rad_to_deg(thick / 0.62) + 0.5
	# a pile by the door
	for k in 4:
		paint.add(Painted.block(Vector3(0.24 - 0.02 * k, 0.05, 0.17), 0.008), Transform3D(Basis(Vector3.UP, 0.5 + k * 0.45), Vector3(-0.98, 0.03 + 0.052 * k, -1.02)), covers[(k * 3 + 1) % covers.size()], 0.2)
	add_child(paint.shown())


func reach_distance(from: Vector3) -> float:
	var at := to_local(from)
	return Vector2(at.x, at.z + 0.95).length() if not _busy and at.z < -0.3 and at.distance_to(Vector3(0.0, 0.0, -0.95)) < 1.7 else INF


func prompt() -> String:
	return "[E]  Kuuntele satu"


func interact(_who: Node) -> void:
	_cat.greet()
	Game.page_requested.emit("res://scripts/woods/choose.gd", {"sign": "Satuhylly", "does": "Kuuntele", "wide": 900.0,
			"list": TALES.map(func(tale: Array) -> Array: return [tale[0], tale[1]]), "done": _read})


func _read(which: int) -> bool:
	var hud: Node = get_tree().root.find_child("Hud", true, false)
	hud.close_window()
	Sfx.play("page", -6.0)
	_busy = true
	(func() -> void: hud.say(READER, TALES[which][2], _read_out)).call_deferred()
	return true


func _read_out() -> void:
	_busy = false
	_cat.body.wiggle()
	Sfx.play("page", -8.0, 0.8)
	Puffs.stars(self, to_global(Vector3(0.0, 1.1, -0.9)), global_basis.y)
