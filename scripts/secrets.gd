extends Node3D
## Small things hidden about a planet for her to find: a gnome behind a tree, a
## mouse's front door, a bottle with a letter in it. A tiny glint gives each one
## away when she is near. □ makes it do something. The first time she also gets
## a few coins, and a big bunch of them when she has found all on one planet.
##
## A planet makes this, calls hide() for each thing and adds it with
## world.gd's add_part(). What has been found is remembered in
## Game.extra["secrets"], as "planet:thing".

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Planet := preload("res://scripts/planet.gd")
const Critter := preload("res://scripts/critter.gd")

const COINS := 3
const COINS_FOR_ALL := 20
const REACH := 1.7
## The glint shows within this many metres.
const GLINT := 14.0

## What each thing says when she finds it. A name board is not needed: the
## first line is all she reads. [the words on the button, the message, the sound]
const THINGS := {
	"gnome": ["Moikkaa", "Tonttu! Se vilkuttaa sinulle.", "chirp"],
	"mouse": ["Koputa", "Kop kop! Pikkuinen hiiri kurkistaa ovesta.", "blip"],
	"chest": ["Avaa", "Aarrearkku! Sisällä kimaltelee.", "coin"],
	"bottle": ["Lue", "Pullopostia: ”Hei löytäjä! Terveisin merirosvokissa.”", "plop"],
	"music_box": ["Soita", "Vanha soittorasia soittaa pienen sävelen.", "chime"],
	"frog_king": ["Tervehdi", "Kurnau! Sammakko, jolla on kruunu!", "plop"],
	"snail_post": ["Avaa", "Etanan postilaatikko. Kirje on ollut matkalla vuoden!", "blip"],
	"crystal": ["Kosketa", "Kristalli soi, kun siihen koskee.", "chime"],
	"shroom_house": ["Koputa", "Pienenpieni sienitalo. Ikkunaan syttyi valo!", "sparkle"],
	"star_jar": ["Kurkista", "Purkillinen pikkuisia tähtiä!", "sparkle"],
	"robot": ["Herätä", "Piip puup! Pieni robotti heräsi.", "bite"],
	"telescope": ["Katso", "Kaukoputki! Näet kaukana hohtavan metsän.", "open"],
	"mitten": ["Nosta", "Joku on hukannut lapasen. Se on lämmin!", "blip"],
	"snow_globe": ["Ravista", "Lumisadepallo! Sisällä sataa lunta.", "chime"],
	"meteorite": ["Kosketa", "Pieni tähdenlento. Se on vielä vähän lämmin.", "sizzle"],
	"shell": ["Avaa", "Simpukka! Sisällä on helmi.", "sparkle"],
	"sand_castle": ["Katso", "Jonkun hieno hiekkalinna. Ravut asuvat siinä!", "chirp"],
	"parrot": ["Juttele", "”Laiva ohoi! Laiva ohoi!” sanoo papukaija.", "chirp"],
	"anchor": ["Kosketa", "Vanha ankkuri. Kenen laivasta se on?", "land"],
	"lucky_cat": ["Moikkaa", "Onnenkissa heiluttaa sinulle tassua!", "meow"],
	"wind_chime": ["Helistä", "Kilin kilin! Tuulikello soi.", "chime"],
	"paper_crane": ["Kosketa", "Paperikurki! Se räpyttää siipiään.", "chirp"],
	"teapot": ["Kurkista", "Teepannu höyryää. Kukahan sen keitti?", "sizzle"],
	"daruma": ["Tönäise", "Se keinuu, muttei kaadu!", "plop"],
	"yarn": ["Tönäise", "Valtava lankakerä! Joku kissa on leikkinyt sillä.", "plop"],
	"paw_flag": ["Katso", "Lippu, jossa on tassun kuva. Kissat ovat käyneet täällä!", "chirp"],
	"old_probe": ["Herätä", "Piip... piip... Vanha luotain vilkuttaa sinulle!", "bite"],
	"helmet": ["Kurkista", "Avaruuskypärä! Sisällä nukkuu pikkuinen hiiri.", "blip"],
	"paw_stone": ["Kosketa", "Kivessä on ikivanha kissan tassunjälki!", "chime"],
	"drum": ["Rummuta", "Rum-pum-pum! Viidakkorumpu kaikuu kauas.", "drum"],
	"gold_banana": ["Nosta", "Kultainen banaani! Mikähän apina sen piilotti?", "sparkle"],
	"explorer_hat": ["Kurkista", "Tutkimusmatkailijan hattu! Alla asuu sammakko.", "plop"],
	"carved_cat": ["Kosketa", "Ikivanha kissapatsas. Sen silmät syttyivät!", "chime"],
	"coconut": ["Koputa", "Kop kop! Kookospähkinä, jolla on hassu naama.", "blip"],
	"sundial": ["Katso", "Aurinkokello! Se näyttää, että on leikkiaika.", "chime"],
	"bee_house": ["Koputa", "Bzzz! Pörriäinen kurkistaa pesästään.", "blip"],
	"watering_can": ["Kurkista", "Vanha kastelukannu. Sammakko kylpee siinä!", "plop"],
	"chess_cat": ["Kosketa", "Shakkinappula, jolla on viikset!", "blip"],
	"giant_carrot": ["Vedä", "Valtava porkkana! Se ei irtoa millään.", "plop"],
	"tiny_snowman": ["Moikkaa", "Pikkuinen lumiukko vilkuttaa sinulle!", "chirp"],
	"ice_fish": ["Katso", "Kala jääpalan sisällä! Se iski silmää.", "plop"],
	"gingerbread": ["Koputa", "Piparkakkutalo! Se tuoksuu joululta.", "sparkle"],
	"nutcracker": ["Moikkaa", "Pähkinänsärkijä nostaa kätensä tervehdykseen!", "bite"],
	"sleigh_bell": ["Helistä", "Kilin kulin! Pukin reen tiuku.", "chime"],
	"toy_brick": ["Kosketa", "Jättiläisen rakennuspalikka! Kuka sen pudotti?", "plop"],
	"cube_egg": ["Koputa", "Nelikulmainen muna! Sisältä kuuluu: piip.", "chirp"],
	"toolbox": ["Avaa", "Työkalupakki! Sisällä on pikkuinen vasara.", "open"],
	"puzzle_cube": ["Pyöritä", "Värikäs pulmakuutio! Saatko sen valmiiksi?", "blip"],
	"cube_snail": ["Moikkaa", "Kuutioetana! Sen kuorikin on kuutio.", "chirp"],
	"golden_claw": ["Kosketa", "Kultainen kynsi! Joku mestari on raapinut täällä.", "chime"],
	"cat_scroll": ["Lue", "Vanha kirjakäärö: ”Ninja nukkuu kaksikymmentä tuntia.”", "open"],
	"nap_box": ["Kurkista", "Laatikko! Sisällä nukkuu kissanpentu.", "meow"],
	"wind_up_mouse": ["Vedä", "Vetohiiri! Surr, surr, se tärisee.", "blip"],
	"tiny_ninja": ["Moikkaa", "Pikkuinen ninja! Hups, se luuli olevansa näkymätön.", "chirp"],
}

## Set by the planet before this is added to it.
var world
## The planet's number, 1 being the first.
var number := 1

var _plan: Array = []
var _hidden: Array[Dictionary] = []  # {id, node, glint}
var _nearest := -1
var _time := 0.0


## Hides one thing. Without a place it goes behind some tree far from the middle.
func hide_thing(id: String, dir := Vector3.ZERO) -> void:
	_plan.append([id, dir])


func _ready() -> void:
	add_to_group("interactable")
	var rng := RandomNumberGenerator.new()
	rng.seed = 909 + number
	for entry in _plan:
		var dir: Vector3 = entry[1]
		if dir == Vector3.ZERO:
			dir = _hiding_place(rng)
		if dir == Vector3.ZERO:
			continue
		var node := _model(entry[0])
		Build.bake(node)
		Build.no_shadows(node)
		world.scatter(node, dir, rng.randf() * TAU)
		var glint := _make_glint()
		node.add_child(glint)
		_hidden.append({"id": entry[0], "node": node, "glint": glint, "busy": 0.0})


## A spot right behind a tree, away from the other hidden things.
func _hiding_place(rng: RandomNumberGenerator) -> Vector3:
	var planet: Planet = world.planet
	for attempt in 200:
		if world._trees.is_empty():
			break
		var tree: Vector3 = world._trees[rng.randi() % world._trees.size()]
		if planet.arc(tree, planet.plaza_dir) < 14.0:
			continue
		var east := tree.cross(Vector3(0.31, 0.2, 0.93)).normalized()
		var bearing := rng.randf() * TAU
		var spot := planet.offset_dir(tree, east, tree.cross(east).normalized(), Vector2(cos(bearing), sin(bearing)) * 1.5)
		if not world.may_walk(spot):
			continue
		var alone := true
		for other in _hidden:
			if planet.arc(spot, (other["node"] as Node3D).global_position.normalized()) < 22.0:
				alone = false
		if alone:
			return spot
	return Vector3.ZERO


static func found() -> Array:
	var list = Game.extra.get("secrets", [])
	return list if typeof(list) == TYPE_ARRAY else []


## How many of this planet's hidden things she has found, and how many there are.
func score() -> Vector2i:
	var have := 0
	for thing in _hidden:
		if found().has("%d:%s" % [number, thing["id"]]):
			have += 1
	return Vector2i(have, _hidden.size())


# ------------------------------------------------------------ finding one

func reach_distance(from: Vector3) -> float:
	_nearest = -1
	var best := REACH
	for i in _hidden.size():
		var distance := from.distance_to((_hidden[i]["node"] as Node3D).global_position)
		if distance < best:
			best = distance
			_nearest = i
	return best if _nearest >= 0 else INF


func prompt() -> String:
	return "[E]  " + String(THINGS[_hidden[_nearest]["id"]][0]) if _nearest >= 0 else ""


func interact(_who: Node) -> void:
	reach_distance(world.player.global_position)
	if _nearest < 0:
		return
	var thing := _hidden[_nearest]
	var id: String = thing["id"]
	var words: Array = THINGS[id]
	Sfx.play(words[2], -2.0)
	_act(thing)
	var key := "%d:%s" % [number, id]
	var list := found().duplicate()
	if list.has(key):
		Game.toast.emit(words[1])
		return
	list.append(key)
	Game.extra["secrets"] = list
	Game.coins += COINS
	var now := score()
	if now.x >= now.y:
		Game.coins += COINS_FOR_ALL
		Sfx.play("catch")
	Game.changed.emit()
	Game.save_game()
	Game.toast.emit("%s  (%d/%d)" % [words[1], now.x, now.y])
	if now.x >= now.y:
		await get_tree().create_timer(3.0).timeout
		Game.toast.emit("Löysit kaikki tämän planeetan piilot! Sait %d kolikkoa." % COINS_FOR_ALL)


## What it does: a lid or a door opens, an arm waves, or it just hops.
func _act(thing: Dictionary) -> void:
	if thing["busy"] > _time:
		return
	thing["busy"] = _time + 2.6
	var node: Node3D = thing["node"]
	var lid := node.find_child("Lid", true, false) as Node3D
	var arm := node.find_child("Wave", true, false) as Node3D
	var surprise := node.find_child("Surprise", true, false) as Node3D
	var t := create_tween()
	if lid != null:
		var open: Vector3 = lid.get_meta("open")
		t.tween_property(lid, "rotation_degrees", open, 0.35).set_trans(Tween.TRANS_BACK)
		if surprise != null:
			surprise.visible = true
			t.parallel().tween_property(surprise, "scale", Vector3.ONE, 0.4).from(Vector3.ONE * 0.1).set_delay(0.15)
		t.tween_interval(1.4)
		t.tween_property(lid, "rotation_degrees", Vector3.ZERO, 0.4)
	elif arm != null:
		for k in 3:
			t.tween_property(arm, "rotation_degrees:z", 38.0, 0.2)
			t.tween_property(arm, "rotation_degrees:z", -14.0, 0.2)
		t.tween_property(arm, "rotation_degrees:z", 0.0, 0.2)
	else:
		if surprise != null:
			surprise.visible = true  # (the mouse that was asleep, the lamp that comes on)
			surprise.scale = Vector3.ONE
		var up: Vector3 = world.planet.up_at(node.global_position)
		var rest := node.position
		t.tween_property(node, "position", rest + up * 0.22, 0.16).set_ease(Tween.EASE_OUT)
		t.tween_property(node, "position", rest, 0.2).set_ease(Tween.EASE_IN)
		for k in 3:
			t.tween_property(node, "rotation", node.rotation + Vector3(0.0, 0.0, 0.16), 0.1)
			t.tween_property(node, "rotation", node.rotation - Vector3(0.0, 0.0, 0.16), 0.1)
		t.tween_property(node, "rotation", node.rotation, 0.1)
	_sparkle(node)


func _sparkle(node: Node3D) -> void:
	var up: Vector3 = world.planet.up_at(node.global_position)
	var gold := Mat.glow(Pal.GOLD.lerp(Color.WHITE, 0.4))
	for k in 8:
		var a := k * TAU / 8.0
		var star := Build.sphere(self, 0.035, gold, Vector3.ZERO, Vector3.ONE, 5)
		star.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		star.global_position = node.global_position + up * 0.35
		var out := node.global_basis.x.normalized() * cos(a) + node.global_basis.z.normalized() * sin(a)
		var fly := star.create_tween()
		fly.tween_property(star, "global_position", star.global_position + out * 0.7 + up * 0.6, 0.6).set_ease(Tween.EASE_OUT)
		fly.parallel().tween_property(star, "scale", Vector3.ONE * 0.05, 0.6)
		fly.tween_callback(star.queue_free)


func _make_glint() -> MeshInstance3D:
	var glint := Critter.halo(self, Color("fff2b0"), Vector3(0.0, 0.5, 0.0), 0.5)
	remove_child(glint)
	glint.material_override.set_shader_parameter("strength", 0.8)
	glint.visible = false
	return glint


func _process(delta: float) -> void:
	_time += delta
	if Engine.get_process_frames() % 6 != 0:
		return
	var girl: Vector3 = world.player.global_position
	var list := found()
	for i in _hidden.size():
		var thing := _hidden[i]
		var near := girl.distance_to((thing["node"] as Node3D).global_position) < GLINT
		# It twinkles: on for a moment, then off for a while.
		(thing["glint"] as Node3D).visible = near and fposmod(_time + i * 0.7, 1.6) < 0.5 and not list.has("%d:%s" % [number, thing["id"]])


# ------------------------------------------------------------ what they look like

func _lid(parent: Node3D, at: Vector3, open: Vector3) -> Node3D:
	var lid := Build.pivot(parent, at)
	lid.name = "Lid"
	lid.set_meta("open", open)
	return lid


func _surprise(parent: Node3D, at: Vector3) -> Node3D:
	var s := Build.pivot(parent, at)
	s.name = "Surprise"
	s.visible = false
	return s


func _model(id: String) -> Node3D:
	var m := Node3D.new()
	var wood := Mat.pair(Pal.WOOD)
	var dark := Mat.pair(Pal.DARK)
	var cream := Mat.pair(Pal.CREAM)
	var red := Mat.pair(Pal.RED)
	var white := Mat.pair(Pal.WHITE)
	var gold := Mat.cel(Color("f0c75e"), Color("c4953a"))
	var eye := Mat.glow(Pal.COFFEE)
	match id:
		"toy_brick":
			var yellow := Mat.pair(Pal.YELLOW)
			Build.box(m, Vector3(0.62, 0.3, 0.34), yellow, Vector3(0.0, 0.15, 0.0))
			for k in 8:
				Build.cylinder(m, 0.052, 0.052, 0.07, yellow, Vector3((k % 4 - 1.5) * 0.15, 0.33, 0.08 if k < 4 else -0.08), Vector3.ZERO, 10)
		"cube_egg":
			Build.box(m, Vector3(0.3, 0.36, 0.3), cream, Vector3(0.0, 0.18, 0.0), Vector3(0.0, 20.0, 0.0))
			for k in 5:
				Build.box(m, Vector3(0.07, 0.07, 0.02), Mat.pair(Pal.ROSE), Vector3(0.0, 0.18, 0.0) + Basis(Vector3.UP, deg_to_rad(20.0)) * Vector3((k % 3 - 1) * 0.09, (k / 2 - 1) * 0.11, -0.152), Vector3(0.0, 20.0, 0.0))
			for k in 9:
				var a := k * TAU / 9.0
				Critter.stick(m, Vector3(sin(a) * 0.34, 0.03, cos(a) * 0.34), Vector3(sin(a + 0.9) * 0.3, 0.09, cos(a + 0.9) * 0.3), 0.022, 0.018, wood)
		"toolbox":
			Build.box(m, Vector3(0.5, 0.22, 0.26), red, Vector3(0.0, 0.11, 0.0))
			var lid := _lid(m, Vector3(0.0, 0.22, 0.13), Vector3(95.0, 0.0, 0.0))
			Build.box(lid, Vector3(0.5, 0.07, 0.26), red, Vector3(0.0, 0.035, -0.13))
			Build.torus(lid, 0.05, 0.08, dark, Vector3(0.0, 0.07, -0.13), Vector3(90.0, 0.0, 0.0))
			var tool := _surprise(m, Vector3(0.0, 0.24, 0.0))
			Build.cylinder(tool, 0.015, 0.015, 0.24, wood, Vector3(0.0, 0.07, 0.0), Vector3(0.0, 0.0, 24.0), 6)
			Build.box(tool, Vector3(0.14, 0.06, 0.06), Mat.pair(Pal.DENIM), Vector3(-0.05, 0.19, 0.0), Vector3(0.0, 0.0, 24.0))
		"puzzle_cube":
			var inks := [red, Mat.pair(Pal.YELLOW), Mat.pair(Pal.LEAF), Mat.pair(Pal.DENIM), white, Mat.pair(Pal.ROSE)]
			var tilt := Build.pivot(m, Vector3(0.0, 0.22, 0.0), Vector3(0.0, 28.0, 0.0))
			Build.box(tilt, Vector3(0.4, 0.4, 0.4), dark)
			for side in 5:
				var face := Build.pivot(tilt, Vector3.ZERO, Vector3(0.0, side * 90.0, 0.0) if side < 4 else Vector3(90.0, 0.0, 0.0))
				for k in 9:
					Build.box(face, Vector3(0.112, 0.112, 0.02), inks[(k * 5 + side * 7 + k / 3) % 6], Vector3((k % 3 - 1) * 0.127, (k / 3 - 1) * 0.127, -0.2))
		"cube_snail":
			Build.box(m, Vector3(0.16, 0.12, 0.5), Mat.pair(Pal.LEAF), Vector3(0.0, 0.06, 0.0))
			Build.box(m, Vector3(0.15, 0.2, 0.14), Mat.pair(Pal.LEAF), Vector3(0.0, 0.14, -0.22))
			Build.box(m, Vector3(0.24, 0.32, 0.32), Mat.pair(Pal.ROSE), Vector3(0.0, 0.28, 0.07))
			Build.box(m, Vector3(0.25, 0.16, 0.16), Mat.pair(Pal.PLUM), Vector3(0.0, 0.28, 0.07))
			for side: float in [-1.0, 1.0]:
				Build.box(m, Vector3(0.025, 0.12, 0.025), Mat.pair(Pal.LEAF), Vector3(0.045 * side, 0.3, -0.25))
				Build.box(m, Vector3(0.045, 0.045, 0.045), eye, Vector3(0.045 * side, 0.37, -0.25))
		"golden_claw":
			Build.box(m, Vector3(0.34, 0.1, 0.34), wood, Vector3(0.0, 0.05, 0.0))
			Build.rope(m, [Vector3(0.0, 0.08, 0.08), Vector3(0.0, 0.3, 0.1), Vector3(0.0, 0.48, -0.02), Vector3(0.0, 0.5, -0.2)], [0.09, 0.08, 0.05, 0.0], gold, 10, 4)
		"cat_scroll":
			Build.cylinder(m, 0.05, 0.05, 0.4, cream, Vector3(0.0, 0.06, -0.12), Vector3(0.0, 0.0, 90.0), 10)
			Build.cylinder(m, 0.05, 0.05, 0.4, cream, Vector3(0.0, 0.06, 0.14), Vector3(0.0, 0.0, 90.0), 10)
			Build.box(m, Vector3(0.34, 0.012, 0.26), cream, Vector3(0.0, 0.025, 0.01))
			Build.sphere(m, 0.04, red, Vector3(0.0, 0.034, 0.03), Vector3(1.0, 0.2, 0.8), 8)
			for k in 3:
				Build.sphere(m, 0.018, red, Vector3((k - 1) * 0.04, 0.034, -0.02), Vector3(1.0, 0.3, 1.0), 6)
		"nap_box":
			var card := Mat.cel(Color("dcaa6c"), Color("ad7b46"))
			for k in 4:
				var side := Build.pivot(m, Vector3.ZERO, Vector3(0.0, k * 90.0, 0.0))
				Build.box(side, Vector3(0.5, 0.26, 0.03), card, Vector3(0.0, 0.13, 0.25))
				Build.box(side, Vector3(0.48, 0.02, 0.16), card, Vector3(0.0, 0.24, 0.32), Vector3(30.0, 0.0, 0.0))
			var ginger := Mat.pair(Pal.GINGER)
			Build.sphere(m, 0.17, ginger, Vector3(0.02, 0.12, 0.05), Vector3(1.15, 0.7, 0.9), 12)
			Build.sphere(m, 0.1, ginger, Vector3(-0.07, 0.17, -0.09), Vector3(1.0, 0.85, 1.0), 10)
			for side: float in [-1.0, 1.0]:
				Build.cylinder(m, 0.0, 0.04, 0.08, ginger, Vector3(-0.07 + 0.055 * side, 0.27, -0.08), Vector3(0.0, 0.0, -16.0 * side), 6)
				Build.box(m, Vector3(0.035, 0.008, 0.01), eye, Vector3(-0.07 + 0.04 * side, 0.18, -0.185))
		"wind_up_mouse":
			var fur := Mat.pair(Pal.GREY)
			Build.sphere(m, 0.16, fur, Vector3(0.0, 0.13, 0.02), Vector3(0.85, 0.8, 1.35), 12)
			Build.sphere(m, 0.022, Mat.pair(Pal.PINK), Vector3(0.0, 0.12, -0.2), Vector3.ONE, 6)
			for side: float in [-1.0, 1.0]:
				Build.sphere(m, 0.055, Mat.pair(Pal.PINK), Vector3(0.08 * side, 0.25, -0.08), Vector3(1.0, 1.0, 0.3), 8)
				Build.sphere(m, 0.014, eye, Vector3(0.045 * side, 0.16, -0.17), Vector3.ONE, 5)
				Build.torus(m, 0.02, 0.04, gold, Vector3(0.035 * side, 0.37, 0.06), Vector3(90.0, 0.0, 0.0))
			Build.cylinder(m, 0.01, 0.01, 0.12, gold, Vector3(0.0, 0.3, 0.06), Vector3.ZERO, 5)
			Build.rope(m, [Vector3(0.0, 0.08, 0.2), Vector3(0.06, 0.03, 0.34), Vector3(-0.04, 0.03, 0.46)], [0.014, 0.012, 0.008], Mat.pair(Pal.PINK), 5)
		"tiny_ninja":
			var night := Mat.pair(Pal.NIGHT)
			Build.cylinder(m, 0.07, 0.11, 0.2, night, Vector3(0.0, 0.1, 0.0), Vector3.ZERO, 10)
			Build.sphere(m, 0.1, night, Vector3(0.0, 0.27, 0.0), Vector3.ONE, 12)
			Build.box(m, Vector3(0.15, 0.05, 0.05), Mat.pair(Pal.SKIN), Vector3(0.0, 0.285, -0.075))
			Build.torus(m, 0.07, 0.112, red, Vector3(0.0, 0.33, 0.0), Vector3.ZERO, Vector3(1.0, 0.5, 1.0))
			for side: float in [-1.0, 1.0]:
				Build.cylinder(m, 0.0, 0.035, 0.08, night, Vector3(0.055 * side, 0.385, 0.0), Vector3(0.0, 0.0, -16.0 * side), 6)
				Build.sphere(m, 0.014, eye, Vector3(0.035 * side, 0.29, -0.1), Vector3.ONE, 5)
			Build.rope(m, [Vector3(0.0, 0.33, 0.1), Vector3(0.05, 0.31, 0.2), Vector3(0.03, 0.27, 0.3)], [0.016, 0.02, 0.014], red, 5, 3, 0.4)
			var arm := Build.pivot(m, Vector3(0.08, 0.16, 0.0))
			arm.name = "Wave"
			Build.capsule(arm, 0.024, 0.14, night, Vector3(0.05, 0.045, 0.0), Vector3(0.0, 0.0, -50.0))
		"gnome":
			Build.cylinder(m, 0.09, 0.16, 0.26, Mat.pair(Pal.GREY), Vector3(0.0, 0.13, 0.0), Vector3.ZERO, 10)
			Build.sphere(m, 0.1, Mat.pair(Pal.SKIN), Vector3(0.0, 0.32, 0.0), Vector3.ONE, 10)
			Build.cylinder(m, 0.0, 0.12, 0.32, red, Vector3(0.0, 0.52, 0.01), Vector3(6.0, 0.0, 0.0), 10)
			Build.cylinder(m, 0.085, 0.0, 0.2, white, Vector3(0.0, 0.22, -0.07), Vector3(-8.0, 0.0, 0.0), 8)
			Build.sphere(m, 0.028, Mat.pair(Pal.PINK), Vector3(0.0, 0.32, -0.1), Vector3.ONE, 7)
			for side: float in [-1.0, 1.0]:
				Build.sphere(m, 0.013, eye, Vector3(0.04 * side, 0.35, -0.088), Vector3.ONE, 5)
			var arm := Build.pivot(m, Vector3(0.11, 0.22, 0.0))
			arm.name = "Wave"
			Build.capsule(arm, 0.03, 0.17, Mat.pair(Pal.GREY), Vector3(0.06, 0.05, 0.0), Vector3(0.0, 0.0, -50.0))
			Build.sphere(arm, 0.034, Mat.pair(Pal.SKIN), Vector3(0.13, 0.11, 0.0), Vector3.ONE, 6)
		"mouse":
			# A tree stump with a round little door.
			Build.cylinder(m, 0.3, 0.36, 0.42, wood, Vector3(0.0, 0.2, 0.0), Vector3.ZERO, 12)
			Build.cylinder(m, 0.27, 0.27, 0.02, cream, Vector3(0.0, 0.42, 0.0), Vector3.ZERO, 12)
			Build.cylinder(m, 0.12, 0.12, 0.03, dark, Vector3(0.0, 0.16, -0.325), Vector3(90.0, 0.0, 0.0), 12)
			var door := _lid(m, Vector3(-0.1, 0.16, -0.345), Vector3(0.0, 105.0, 0.0))
			Build.cylinder(door, 0.1, 0.1, 0.025, red, Vector3(0.1, 0.0, 0.0), Vector3(90.0, 0.0, 0.0), 12)
			Build.sphere(door, 0.012, gold, Vector3(0.17, 0.0, -0.02), Vector3.ONE, 5)
			var mouse := _surprise(m, Vector3(0.0, 0.1, -0.35))
			Build.sphere(mouse, 0.05, Mat.pair(Pal.GREY), Vector3(0.0, 0.03, 0.0), Vector3.ONE, 8)
			for side: float in [-1.0, 1.0]:
				Build.sphere(mouse, 0.028, Mat.pair(Pal.PINK), Vector3(0.042 * side, 0.085, 0.01), Vector3(1.0, 1.0, 0.4), 7)
				Build.sphere(mouse, 0.009, eye, Vector3(0.02 * side, 0.045, -0.045), Vector3.ONE, 5)
			Build.sphere(mouse, 0.01, Mat.pair(Pal.ROSE), Vector3(0.0, 0.025, -0.054), Vector3.ONE, 5)
		"chest":
			Build.box(m, Vector3(0.5, 0.26, 0.34), wood, Vector3(0.0, 0.12, 0.0))
			for x: float in [-0.17, 0.17]:
				Build.box(m, Vector3(0.05, 0.27, 0.355), gold, Vector3(x, 0.12, 0.0))
			var lid := _lid(m, Vector3(0.0, 0.25, 0.17), Vector3(80.0, 0.0, 0.0))
			Build.cylinder(lid, 0.17, 0.17, 0.5, wood, Vector3(0.0, 0.0, -0.17), Vector3(0.0, 0.0, 90.0), 12)
			Build.box(lid, Vector3(0.09, 0.1, 0.03), gold, Vector3(0.0, 0.01, -0.35))
			var loot := _surprise(m, Vector3(0.0, 0.27, 0.0))
			for k in 7:
				Build.cylinder(loot, 0.05, 0.05, 0.015, Mat.glow(Pal.GOLD), Vector3(sin(k * 2.1) * 0.14, 0.01 * k, cos(k * 1.7) * 0.07), Vector3(20.0 * sin(k), 0.0, 15.0), 8)
		"bottle":
			Build.cylinder(m, 0.075, 0.075, 0.24, Mat.cel(Color("7fc4a8"), Color("4f9780")), Vector3(0.0, 0.07, 0.0), Vector3(76.0, 0.0, 0.0), 10)
			Build.cylinder(m, 0.028, 0.05, 0.1, Mat.cel(Color("7fc4a8"), Color("4f9780")), Vector3(0.0, 0.11, -0.16), Vector3(-76.0, 0.0, 0.0), 8)
			Build.cylinder(m, 0.026, 0.026, 0.05, wood, Vector3(0.0, 0.13, -0.22), Vector3(-76.0, 0.0, 0.0), 7)
			Build.cylinder(m, 0.035, 0.035, 0.2, cream, Vector3(0.03, 0.135, 0.02), Vector3(76.0, 12.0, 0.0), 7)
		"music_box":
			Build.box(m, Vector3(0.36, 0.18, 0.26), Mat.pair(Pal.PLUM), Vector3(0.0, 0.1, 0.0))
			Build.box(m, Vector3(0.38, 0.03, 0.28), gold, Vector3(0.0, 0.18, 0.0))
			var lid := _lid(m, Vector3(0.0, 0.195, 0.13), Vector3(95.0, 0.0, 0.0))
			Build.box(lid, Vector3(0.36, 0.05, 0.26), Mat.pair(Pal.PLUM), Vector3(0.0, 0.025, -0.13))
			var dancer := _surprise(m, Vector3(0.0, 0.2, 0.0))
			Build.cylinder(dancer, 0.01, 0.07, 0.08, Mat.pair(Pal.ROSE), Vector3(0.0, 0.07, 0.0), Vector3.ZERO, 9)
			Build.sphere(dancer, 0.03, Mat.pair(Pal.SKIN), Vector3(0.0, 0.14, 0.0), Vector3.ONE, 7)
		"frog_king":
			var frog := Critter.new()
			frog.species = "frog"
			frog.scale = Vector3.ONE * 1.5
			m.add_child(frog)
			for k in 5:
				var a := k * TAU / 5.0
				Build.cylinder(m, 0.0, 0.02, 0.07, gold, Vector3(cos(a) * 0.05, 0.29, 0.01 + sin(a) * 0.05), Vector3.ZERO, 4)
			Build.cylinder(m, 0.06, 0.055, 0.035, gold, Vector3(0.0, 0.25, 0.01), Vector3.ZERO, 10)
		"snail_post":
			Build.cylinder(m, 0.03, 0.035, 0.5, wood, Vector3(0.0, 0.22, 0.0), Vector3.ZERO, 7)
			Build.box(m, Vector3(0.24, 0.16, 0.34), red, Vector3(0.0, 0.52, 0.0))
			Build.cylinder(m, 0.12, 0.12, 0.34, red, Vector3(0.0, 0.6, 0.0), Vector3(90.0, 0.0, 0.0), 12)
			Build.box(m, Vector3(0.02, 0.14, 0.04), gold, Vector3(0.135, 0.64, 0.05))
			var lid := _lid(m, Vector3(0.0, 0.46, -0.175), Vector3(100.0, 0.0, 0.0))
			Build.box(lid, Vector3(0.22, 0.2, 0.02), Mat.pair(Pal.ROSE), Vector3(0.0, 0.1, 0.0))
			var letter := _surprise(m, Vector3(0.0, 0.56, -0.2))
			Build.box(letter, Vector3(0.16, 0.015, 0.14), white)
			Build.sphere(letter, 0.02, red, Vector3(0.0, 0.01, 0.0), Vector3(1.0, 0.5, 1.0), 6)
		"crystal":
			for k in 5:
				var a := k * TAU / 5.0
				var tall := 0.5 if k == 0 else 0.28
				var at := Vector3.ZERO if k == 0 else Vector3(cos(a) * 0.14, 0.0, sin(a) * 0.14)
				var lean := Vector3.ZERO if k == 0 else Vector3(sin(a) * 22.0, 0.0, -cos(a) * 22.0)
				Build.cylinder(m, 0.06, 0.05, tall, Mat.glow([Color("8fe4ea"), Color("bda0ee"), Color("ffc2e0")][k % 3]), at + Vector3(0.0, tall * 0.45, 0.0), lean, 6)
				Build.cylinder(m, 0.0, 0.06, 0.1, Mat.glow(Color("eafcff")), at + Basis.from_euler(lean * PI / 180.0) * Vector3(0.0, tall * 0.5 + 0.05, 0.0) + Vector3(0.0, tall * 0.45, 0.0), lean, 6)
		"shroom_house":
			Build.cylinder(m, 0.16, 0.22, 0.34, cream, Vector3(0.0, 0.16, 0.0), Vector3.ZERO, 12)
			Build.sphere(m, 0.34, red, Vector3(0.0, 0.34, 0.0), Vector3(1.0, 0.62, 1.0), 14)
			for k in 6:
				var a := k * TAU / 6.0
				Build.sphere(m, 0.05, white, Vector3(cos(a) * 0.25, 0.46, sin(a) * 0.25), Vector3(1.0, 0.5, 1.0), 7)
			Build.box(m, Vector3(0.09, 0.16, 0.03), wood, Vector3(0.05, 0.09, -0.2))
			var shutter := _lid(m, Vector3(-0.1, 0.2, -0.2), Vector3(0.0, 110.0, 0.0))
			Build.box(shutter, Vector3(0.07, 0.07, 0.02), wood, Vector3(0.035, 0.0, 0.0))
			var light := _surprise(m, Vector3(-0.065, 0.2, -0.19))
			Build.box(light, Vector3(0.06, 0.06, 0.02), Mat.glow(Color("ffe07a")))
		"star_jar":
			Build.cylinder(m, 0.12, 0.12, 0.28, Mat.cel(Color("24506a"), Color("17384e")), Vector3(0.0, 0.14, 0.0), Vector3.ZERO, 12)
			Build.cylinder(m, 0.1, 0.1, 0.05, wood, Vector3(0.0, 0.3, 0.0), Vector3.ZERO, 10)
			for k in 12:
				var a := k * 2.4
				Build.sphere(m, 0.018, Mat.glow(Color("fff0a8")), Vector3(cos(a) * 0.12, 0.04 + k * 0.019, sin(a) * 0.12), Vector3.ONE, 5)
		"robot":
			var steel := Mat.pair(Pal.GREY)
			Build.box(m, Vector3(0.26, 0.24, 0.2), steel, Vector3(0.0, 0.2, 0.0))
			Build.box(m, Vector3(0.2, 0.15, 0.17), steel, Vector3(0.0, 0.41, 0.0))
			for side: float in [-1.0, 1.0]:
				Build.sphere(m, 0.03, Mat.glow(Color("8fe4ea")), Vector3(0.05 * side, 0.42, -0.085), Vector3.ONE, 7)
				Build.box(m, Vector3(0.07, 0.09, 0.12), dark, Vector3(0.075 * side, 0.04, 0.0))
			Build.cylinder(m, 0.008, 0.008, 0.1, dark, Vector3(0.0, 0.53, 0.0), Vector3.ZERO, 4)
			Build.sphere(m, 0.022, red, Vector3(0.0, 0.59, 0.0), Vector3.ONE, 6)
			Build.capsule(m, 0.025, 0.18, steel, Vector3(-0.16, 0.2, 0.0))
			var arm := Build.pivot(m, Vector3(0.14, 0.26, 0.0))
			arm.name = "Wave"
			Build.capsule(arm, 0.025, 0.2, steel, Vector3(0.07, 0.06, 0.0), Vector3(0.0, 0.0, -50.0))
		"telescope":
			for k in 3:
				var a := k * TAU / 3.0
				Critter.stick(m, Vector3(cos(a) * 0.22, 0.0, sin(a) * 0.22), Vector3(0.0, 0.5, 0.0), 0.02, 0.018, wood)
			Build.cylinder(m, 0.07, 0.05, 0.5, gold, Vector3(0.0, 0.62, -0.05), Vector3(-55.0, 0.0, 0.0), 10)
			Build.cylinder(m, 0.085, 0.085, 0.05, dark, Vector3(0.0, 0.765, -0.255), Vector3(-55.0, 0.0, 0.0), 10)
		"mitten":
			Build.sphere(m, 0.12, red, Vector3(0.0, 0.07, -0.06), Vector3(0.85, 0.5, 1.2), 10)
			Build.sphere(m, 0.05, red, Vector3(0.12, 0.06, -0.02), Vector3(1.2, 0.7, 0.8), 7)
			Build.cylinder(m, 0.1, 0.1, 0.08, white, Vector3(0.0, 0.07, 0.11), Vector3(90.0, 0.0, 0.0), 10)
		"snow_globe":
			Build.cylinder(m, 0.15, 0.18, 0.1, wood, Vector3(0.0, 0.05, 0.0), Vector3.ZERO, 12)
			Build.sphere(m, 0.17, Mat.cel(Color("cfe8f2"), Color("a3c6d8")), Vector3(0.0, 0.23, 0.0), Vector3.ONE, 14)
			for k in 14:
				var up := -0.7 + k * 0.12
				var out := sqrt(maxf(0.0, 1.0 - up * up))
				Build.sphere(m, 0.014, Mat.glow(Color.WHITE), Vector3(cos(k * 2.4) * out * 0.17, 0.23 + up * 0.17, sin(k * 2.4) * out * 0.17), Vector3.ONE, 5)
		"meteorite":
			Build.sphere(m, 0.2, dark, Vector3(0.0, 0.1, 0.0), Vector3(1.1, 0.8, 0.95), 7)
			for k in 5:
				Build.sphere(m, 0.05, Mat.glow(Color("ff9a5a")), Vector3(sin(k * 1.9) * 0.16, 0.12 + 0.03 * (k % 3), cos(k * 1.9) * 0.14), Vector3.ONE, 6)
		"shell":
			var shell := Mat.cel(Color("f6b9a8"), Color("d58c80"))
			Build.sphere(m, 0.22, shell, Vector3(0.0, 0.05, 0.0), Vector3(1.1, 0.35, 0.9), 12)
			var lid := _lid(m, Vector3(0.0, 0.09, 0.18), Vector3(55.0, 0.0, 0.0))
			Build.sphere(lid, 0.22, shell, Vector3(0.0, 0.02, -0.18), Vector3(1.1, 0.35, 0.9), 12)
			for k in 5:
				Build.box(lid, Vector3(0.02, 0.02, 0.34), Mat.pair(Pal.WHITE), Vector3(-0.14 + k * 0.07, 0.085 - absf(k - 2) * 0.012, -0.18), Vector3(0.0, (k - 2) * -9.0, 0.0))
			Build.sphere(_surprise(m, Vector3(0.0, 0.15, 0.0)), 0.06, Mat.glow(Color("fff6ea")), Vector3.ZERO, Vector3.ONE, 10)
		"sand_castle":
			var sand := Mat.pair(Pal.SAND)
			Build.box(m, Vector3(0.5, 0.2, 0.5), sand, Vector3(0.0, 0.08, 0.0))
			for x: float in [-0.24, 0.24]:
				for z: float in [-0.24, 0.24]:
					Build.cylinder(m, 0.08, 0.1, 0.34, sand, Vector3(x, 0.15, z), Vector3.ZERO, 8)
					Build.cylinder(m, 0.0, 0.1, 0.12, Mat.pair(Pal.ROSE), Vector3(x, 0.38, z), Vector3.ZERO, 8)
			Build.cylinder(m, 0.1, 0.13, 0.46, sand, Vector3(0.0, 0.2, 0.0), Vector3.ZERO, 9)
			Build.cylinder(m, 0.008, 0.008, 0.2, dark, Vector3(0.0, 0.52, 0.0), Vector3.ZERO, 4)
			Build.box(m, Vector3(0.12, 0.07, 0.01), red, Vector3(0.06, 0.58, 0.0))
		"parrot":
			Build.cylinder(m, 0.035, 0.045, 0.62, wood, Vector3(0.0, 0.28, 0.0), Vector3.ZERO, 7)
			Build.box(m, Vector3(0.36, 0.04, 0.04), wood, Vector3(0.0, 0.58, 0.0))
			Build.sphere(m, 0.1, red, Vector3(0.0, 0.72, 0.0), Vector3(0.85, 1.25, 0.9), 10)
			Build.sphere(m, 0.075, red, Vector3(0.0, 0.88, -0.02), Vector3.ONE, 10)
			Build.box(m, Vector3(0.07, 0.24, 0.02), Mat.pair(Pal.DENIM), Vector3(0.0, 0.52, 0.08), Vector3(14.0, 0.0, 0.0))
			Build.cylinder(m, 0.0, 0.034, 0.08, Mat.pair(Pal.YELLOW), Vector3(0.0, 0.86, -0.1), Vector3(-110.0, 0.0, 0.0), 6)
			for side: float in [-1.0, 1.0]:
				Build.sphere(m, 0.028, white, Vector3(0.052 * side, 0.9, -0.05), Vector3.ONE, 6)
				Build.sphere(m, 0.014, eye, Vector3(0.07 * side, 0.9, -0.066), Vector3.ONE, 5)
			Build.sphere(m, 0.07, Mat.pair(Pal.LEAF), Vector3(-0.085, 0.72, 0.02), Vector3(0.4, 1.3, 0.9), 7)
			var wing := Build.pivot(m, Vector3(0.08, 0.78, 0.02))
			wing.name = "Wave"
			Build.sphere(wing, 0.07, Mat.pair(Pal.LEAF), Vector3(0.015, -0.06, 0.0), Vector3(0.4, 1.3, 0.9), 7)
		"anchor":
			var iron := Mat.pair(Pal.GREY)
			Build.box(m, Vector3(0.08, 0.8, 0.07), iron, Vector3(0.0, 0.42, 0.0), Vector3(0.0, 0.0, 12.0))
			Build.box(m, Vector3(0.44, 0.07, 0.07), wood, Vector3(-0.06, 0.68, 0.0), Vector3(0.0, 0.0, 12.0))
			Build.torus(m, 0.05, 0.085, iron, Vector3(-0.1, 0.86, 0.0), Vector3(90.0, 0.0, 0.0))
			for side: float in [-1.0, 1.0]:
				Critter.stick(m, Vector3(0.08, 0.06, 0.0), Vector3(0.08 + 0.3 * side, 0.24, 0.0), 0.045, 0.02, iron)
		"lucky_cat":
			Build.sphere(m, 0.17, white, Vector3(0.0, 0.16, 0.0), Vector3(1.0, 1.0, 0.9), 12)
			Build.sphere(m, 0.15, white, Vector3(0.0, 0.4, -0.01), Vector3(1.1, 0.95, 1.0), 12)
			Build.torus(m, 0.1, 0.14, red, Vector3(0.0, 0.285, 0.0))
			Build.sphere(m, 0.035, gold, Vector3(0.0, 0.26, -0.14), Vector3.ONE, 7)
			for side: float in [-1.0, 1.0]:
				Build.cylinder(m, 0.0, 0.05, 0.1, Mat.pair(Pal.PINK), Vector3(0.09 * side, 0.54, 0.0), Vector3(0.0, 0.0, -14.0 * side), 6)
				Build.box(m, Vector3(0.05, 0.012, 0.01), eye, Vector3(0.06 * side, 0.43, -0.15), Vector3(0.0, 0.0, 14.0 * side))
			Build.sphere(m, 0.016, Mat.pair(Pal.ROSE), Vector3(0.0, 0.395, -0.155), Vector3.ONE, 5)
			var arm := Build.pivot(m, Vector3(0.14, 0.26, -0.02))
			arm.name = "Wave"
			Build.capsule(arm, 0.045, 0.26, white, Vector3(0.05, 0.11, 0.0), Vector3(0.0, 0.0, -16.0))
		"drum":
			Build.cylinder(m, 0.2, 0.14, 0.42, red, Vector3(0.0, 0.2, 0.0), Vector3.ZERO, 12)
			Build.cylinder(m, 0.205, 0.205, 0.05, wood, Vector3(0.0, 0.4, 0.0), Vector3.ZERO, 12)
			Build.cylinder(m, 0.185, 0.185, 0.03, cream, Vector3(0.0, 0.42, 0.0), Vector3.ZERO, 12)
			Build.cylinder(m, 0.15, 0.15, 0.04, wood, Vector3(0.0, 0.02, 0.0), Vector3.ZERO, 12)
			for k in 8:
				var a := k * TAU / 8.0
				Critter.stick(m, Vector3(cos(a) * 0.2, 0.38, sin(a) * 0.2), Vector3(cos(a + 0.4) * 0.148, 0.04, sin(a + 0.4) * 0.148), 0.009, 0.009, Mat.pair(Pal.YELLOW))
		"gold_banana":
			Build.cylinder(m, 0.16, 0.2, 0.14, Mat.pair(Pal.GREY), Vector3(0.0, 0.06, 0.0), Vector3.ZERO, 8)
			for k in 9:
				var a := lerpf(-1.15, 1.15, k / 8.0)
				Build.sphere(m, 0.055 * (1.0 - 0.45 * absf(a) / 1.15), Mat.glow(Color("ffd95a")), Vector3(sin(a) * 0.2, 0.42 - cos(a) * 0.2, 0.0), Vector3(1.0, 1.15, 1.0), 8)
			Build.cylinder(m, 0.014, 0.018, 0.06, dark, Vector3(0.2, 0.37, 0.0), Vector3(0.0, 0.0, -20.0), 6)
		"explorer_hat":
			var hat := _lid(m, Vector3(0.0, 0.03, 0.26), Vector3(62.0, 0.0, 0.0))
			Build.cylinder(hat, 0.27, 0.29, 0.03, Mat.pair(Pal.SAND), Vector3(0.0, 0.0, -0.26), Vector3.ZERO, 16)
			Build.sphere(hat, 0.185, Mat.pair(Pal.SAND), Vector3(0.0, 0.0, -0.26), Vector3(1.0, 0.95, 1.0), 14)
			Build.cylinder(hat, 0.186, 0.189, 0.045, dark, Vector3(0.0, 0.035, -0.26), Vector3.ZERO, 14)
			var frog := _surprise(m, Vector3.ZERO)
			Build.sphere(frog, 0.09, Mat.pair(Pal.GRASS), Vector3(0.0, 0.05, 0.0), Vector3(1.1, 0.8, 1.1), 10)
			for side: float in [-1.0, 1.0]:
				Build.sphere(frog, 0.032, Mat.pair(Pal.GRASS), Vector3(0.045 * side, 0.12, -0.04), Vector3.ONE, 7)
				Build.sphere(frog, 0.014, eye, Vector3(0.047 * side, 0.127, -0.066), Vector3.ONE, 5)
		"carved_cat":
			var stone := Mat.cel(Color("8f9a88"), Color("667262"))
			Build.box(m, Vector3(0.42, 0.16, 0.42), stone, Vector3(0.0, 0.05, 0.0))
			Build.cylinder(m, 0.12, 0.17, 0.36, stone, Vector3(0.0, 0.3, 0.0), Vector3.ZERO, 8)
			Build.sphere(m, 0.16, stone, Vector3(0.0, 0.56, -0.01), Vector3(1.1, 0.9, 1.0), 10)
			for side: float in [-1.0, 1.0]:
				Build.cylinder(m, 0.0, 0.06, 0.14, stone, Vector3(0.1 * side, 0.71, 0.0), Vector3(0.0, 0.0, -12.0 * side), 4)
				Build.sphere(m, 0.05, stone, Vector3(0.08 * side, 0.15, -0.16), Vector3(0.9, 0.7, 1.2), 7)
				Build.sphere(m, 0.03, dark, Vector3(0.062 * side, 0.585, -0.145), Vector3(1.0, 1.2, 0.5), 7)
			Build.sphere(m, 0.1, Mat.pair(Pal.LEAF), Vector3(-0.08, 0.46, 0.09), Vector3(1.2, 0.5, 1.0), 7)
			var lights := _surprise(m, Vector3(0.0, 0.585, -0.152))
			for side: float in [-1.0, 1.0]:
				Build.sphere(lights, 0.032, Mat.glow(Color("9ffbe0")), Vector3(0.062 * side, 0.0, 0.0), Vector3(1.0, 1.2, 0.5), 7)
		"sundial":
			var stone := Mat.pair(Pal.ROCK)
			Build.cylinder(m, 0.1, 0.17, 0.5, stone, Vector3(0.0, 0.22, 0.0), Vector3.ZERO, 10)
			Build.cylinder(m, 0.28, 0.24, 0.07, stone, Vector3(0.0, 0.5, 0.0), Vector3.ZERO, 18)
			Build.cylinder(m, 0.24, 0.24, 0.02, cream, Vector3(0.0, 0.54, 0.0), Vector3.ZERO, 18)
			for k in 8:
				var a := k * TAU / 8.0
				Build.sphere(m, 0.018, dark, Vector3(cos(a) * 0.19, 0.552, sin(a) * 0.19), Vector3(1.0, 0.4, 1.0), 6)
			Build.box(m, Vector3(0.015, 0.16, 0.2), gold, Vector3(0.0, 0.6, 0.02), Vector3(32.0, 0.0, 0.0))
		"bee_house":
			Build.cylinder(m, 0.035, 0.045, 0.5, wood, Vector3(0.0, 0.2, 0.0), Vector3.ZERO, 7)
			for k in 4:
				Build.sphere(m, 0.2 - absf(k - 1.2) * 0.035, Mat.pair(Pal.YELLOW), Vector3(0.0, 0.5 + k * 0.1, 0.0), Vector3(1.0, 0.42, 1.0), 14)
			Build.sphere(m, 0.05, eye, Vector3(0.0, 0.52, -0.18), Vector3(1.0, 1.0, 0.4), 9)
			var bee := _surprise(m, Vector3(0.0, 0.52, -0.23))
			Build.sphere(bee, 0.045, Mat.pair(Pal.YELLOW), Vector3.ZERO, Vector3(0.9, 0.9, 1.2), 8)
			Build.torus(bee, 0.03, 0.048, dark, Vector3.ZERO, Vector3(90.0, 0.0, 0.0))
			for side: float in [-1.0, 1.0]:
				Build.sphere(bee, 0.035, white, Vector3(0.035 * side, 0.045, 0.01), Vector3(1.0, 0.4, 0.8), 7)
				Build.sphere(bee, 0.008, eye, Vector3(0.018 * side, 0.015, -0.05), Vector3.ONE, 5)
		"watering_can":
			var tin := Mat.pair(Pal.DENIM)
			Build.cylinder(m, 0.16, 0.19, 0.3, tin, Vector3(0.0, 0.14, 0.0), Vector3.ZERO, 14)
			Critter.stick(m, Vector3(0.15, 0.08, 0.0), Vector3(0.42, 0.34, 0.0), 0.04, 0.025, tin)
			Build.cylinder(m, 0.07, 0.03, 0.06, tin, Vector3(0.44, 0.36, 0.0), Vector3(0.0, 0.0, -46.0), 10)
			Build.torus(m, 0.11, 0.14, tin, Vector3(-0.18, 0.2, 0.0), Vector3(90.0, 0.0, 0.0))
			var bather := _surprise(m, Vector3(0.0, 0.3, 0.0))
			Build.sphere(bather, 0.09, Mat.pair(Pal.GRASS), Vector3.ZERO, Vector3(1.1, 0.8, 1.1), 10)
			for side: float in [-1.0, 1.0]:
				Build.sphere(bather, 0.032, Mat.pair(Pal.GRASS), Vector3(0.045 * side, 0.07, -0.04), Vector3.ONE, 7)
				Build.sphere(bather, 0.014, eye, Vector3(0.047 * side, 0.077, -0.066), Vector3.ONE, 5)
		"chess_cat":
			Build.cylinder(m, 0.17, 0.2, 0.08, dark, Vector3(0.0, 0.03, 0.0), Vector3.ZERO, 16)
			Build.lathe(m, [Vector3(0.06, 0.4, 0.0), Vector3(0.075, 0.3, 0.0), Vector3(0.14, 0.1, 0.0), Vector3(0.15, 0.06, 0.0)], dark)
			Build.torus(m, 0.05, 0.1, dark, Vector3(0.0, 0.39, 0.0))
			Build.sphere(m, 0.14, dark, Vector3(0.0, 0.53, 0.0), Vector3(1.1, 0.95, 1.0), 14)
			for side: float in [-1.0, 1.0]:
				Build.cylinder(m, 0.0, 0.05, 0.12, dark, Vector3(0.085 * side, 0.67, 0.0), Vector3(0.0, 0.0, -14.0 * side), 6)
				for k in 2:
					Critter.stick(m, Vector3(0.05 * side, 0.5 - k * 0.025, -0.13), Vector3(0.22 * side, 0.53 - k * 0.06, -0.15), 0.006, 0.004, white)
		"giant_carrot":
			Build.sphere(m, 0.34, Mat.pair(Pal.WOOD), Vector3(0.0, 0.0, 0.0), Vector3(1.0, 0.35, 1.0), 12)
			Build.lathe(m, [Vector3(0.0, 0.46, 0.0), Vector3(0.12, 0.44, 0.0), Vector3(0.19, 0.36, 0.0), Vector3(0.2, 0.2, 0.0), Vector3(0.17, 0.02, 0.0)], Mat.pair(Pal.GINGER))
			for k in 7:
				var a := k * TAU / 7.0
				Build.rope(m, [Vector3(0.0, 0.42, 0.0), Vector3(cos(a) * 0.1, 0.66, sin(a) * 0.1), Vector3(cos(a) * 0.24, 0.8 + 0.05 * (k % 2), sin(a) * 0.24)], [0.025, 0.035, 0.012], Mat.pair(Pal.LEAF), 6)
		"tiny_snowman":
			Build.sphere(m, 0.17, white, Vector3(0.0, 0.14, 0.0), Vector3(1.0, 0.95, 1.0), 12)
			Build.sphere(m, 0.12, white, Vector3(0.0, 0.36, 0.0), Vector3.ONE, 12)
			Build.sphere(m, 0.09, white, Vector3(0.0, 0.53, 0.0), Vector3.ONE, 12)
			Build.cylinder(m, 0.0, 0.015, 0.08, Mat.pair(Pal.GINGER), Vector3(0.0, 0.53, -0.12), Vector3(-90.0, 0.0, 0.0), 6)
			Build.torus(m, 0.06, 0.1, red, Vector3(0.0, 0.455, 0.0))
			Build.cylinder(m, 0.06, 0.07, 0.1, dark, Vector3(0.0, 0.65, 0.0), Vector3.ZERO, 12)
			Build.cylinder(m, 0.11, 0.11, 0.015, dark, Vector3(0.0, 0.6, 0.0), Vector3.ZERO, 12)
			for side: float in [-1.0, 1.0]:
				Build.sphere(m, 0.011, eye, Vector3(0.032 * side, 0.555, -0.083), Vector3.ONE, 5)
			Critter.stick(m, Vector3(-0.1, 0.38, 0.0), Vector3(-0.25, 0.46, 0.0), 0.012, 0.008, wood)
			var arm := Build.pivot(m, Vector3(0.1, 0.38, 0.0))
			arm.name = "Wave"
			Critter.stick(arm, Vector3.ZERO, Vector3(0.15, 0.1, 0.0), 0.012, 0.008, wood)
		"ice_fish":
			var ice := Mat.cel(Color("bfe6f7"), Color("8fc3e2"))
			Build.box(m, Vector3(0.46, 0.1, 0.3), ice, Vector3(0.0, 0.03, 0.0))
			Build.box(m, Vector3(0.46, 0.34, 0.05), ice, Vector3(0.0, 0.22, 0.13))
			for x: float in [-0.21, 0.21]:
				Build.box(m, Vector3(0.05, 0.34, 0.3), ice, Vector3(x, 0.22, 0.0))
			Build.box(m, Vector3(0.46, 0.05, 0.3), ice, Vector3(0.0, 0.4, 0.0))
			Build.sphere(m, 0.1, Mat.pair(Pal.GINGER), Vector3(-0.02, 0.23, -0.02), Vector3(1.25, 0.85, 0.6), 12)
			Build.cylinder(m, 0.0, 0.07, 0.1, Mat.pair(Pal.GINGER), Vector3(0.13, 0.23, -0.02), Vector3(0.0, 0.0, 90.0), 5)
			Build.sphere(m, 0.016, eye, Vector3(-0.085, 0.25, -0.07), Vector3.ONE, 6)
		"gingerbread":
			var ginger := Mat.pair(Pal.GINGER)
			Build.box(m, Vector3(0.42, 0.32, 0.36), ginger, Vector3(0.0, 0.14, 0.0))
			for side: float in [-1.0, 1.0]:
				Build.box(m, Vector3(0.32, 0.04, 0.46), ginger, Vector3(0.125 * side, 0.39, 0.0), Vector3(0.0, 0.0, -42.0 * side))
				for k in 4:
					Build.sphere(m, 0.03, [red, Mat.pair(Pal.GRASS), Mat.pair(Pal.YELLOW), Mat.pair(Pal.ROSE)][k], Vector3(0.14 * side, 0.41, -0.17 + k * 0.115), Vector3.ONE, 7)
			Build.sphere(m, 0.025, white, Vector3(0.0, 0.47, -0.22), Vector3.ONE, 7)
			for k in 7:
				Build.sphere(m, 0.022, white, Vector3(-0.21 + k * 0.07, 0.29 + 0.15 * (1.0 - absf(k - 3) / 3.0), -0.2), Vector3.ONE, 6)
			var door := _lid(m, Vector3(-0.055, 0.1, -0.185), Vector3(0.0, 105.0, 0.0))
			Build.box(door, Vector3(0.11, 0.18, 0.02), white, Vector3(0.055, 0.0, 0.0))
			Build.box(_surprise(m, Vector3(0.0, 0.1, -0.183)), Vector3(0.1, 0.17, 0.01), Mat.glow(Color("ffe07a")))
		"nutcracker":
			for side: float in [-1.0, 1.0]:
				Build.box(m, Vector3(0.07, 0.2, 0.09), dark, Vector3(0.05 * side, 0.1, 0.0))
				Build.sphere(m, 0.013, eye, Vector3(0.035 * side, 0.58, -0.085), Vector3.ONE, 5)
			Build.cylinder(m, 0.1, 0.12, 0.26, red, Vector3(0.0, 0.33, 0.0), Vector3.ZERO, 12)
			Build.box(m, Vector3(0.02, 0.24, 0.01), gold, Vector3(0.0, 0.33, -0.115))
			Build.cylinder(m, 0.09, 0.09, 0.16, Mat.pair(Pal.SKIN), Vector3(0.0, 0.54, 0.0), Vector3.ZERO, 12)
			Build.box(m, Vector3(0.09, 0.05, 0.03), white, Vector3(0.0, 0.5, -0.085))
			Build.cylinder(m, 0.1, 0.095, 0.16, dark, Vector3(0.0, 0.7, 0.0), Vector3.ZERO, 12)
			Build.box(m, Vector3(0.06, 0.06, 0.02), gold, Vector3(0.0, 0.69, -0.1), Vector3(0.0, 0.0, 45.0))
			Build.capsule(m, 0.03, 0.24, red, Vector3(-0.14, 0.34, 0.0), Vector3(0.0, 0.0, -8.0))
			var arm := Build.pivot(m, Vector3(0.11, 0.44, 0.0))
			arm.name = "Wave"
			Build.capsule(arm, 0.03, 0.22, red, Vector3(0.08, 0.05, 0.0), Vector3(0.0, 0.0, -55.0))
		"sleigh_bell":
			Build.sphere(m, 0.17, gold, Vector3(0.0, 0.17, 0.0), Vector3.ONE, 16)
			Build.torus(m, 0.16, 0.185, Mat.glow(Color("ffe9a0")), Vector3(0.0, 0.17, 0.0))
			Build.box(m, Vector3(0.16, 0.025, 0.02), eye, Vector3(0.0, 0.08, -0.14))
			Build.torus(m, 0.03, 0.055, gold, Vector3(0.0, 0.37, 0.0), Vector3(90.0, 0.0, 0.0))
			for side: float in [-1.0, 1.0]:
				Build.sphere(m, 0.06, red, Vector3(0.08 * side, 0.36, -0.02), Vector3(1.2, 0.8, 0.5), 9)
		"coconut":
			Build.sphere(m, 0.19, wood, Vector3(0.0, 0.17, 0.0), Vector3(1.0, 0.95, 1.0), 12)
			for side: float in [-1.0, 1.0]:
				Build.sphere(m, 0.03, eye, Vector3(0.062 * side, 0.21, -0.17), Vector3(0.9, 1.2, 0.5), 7)
			Build.sphere(m, 0.04, eye, Vector3(0.0, 0.12, -0.172), Vector3(1.2, 0.8, 0.4), 8)
			Build.sphere(m, 0.02, Mat.pair(Pal.ROSE), Vector3(0.0, 0.105, -0.186), Vector3(1.2, 0.7, 0.4), 6)
			for k in 4:
				Build.cylinder(m, 0.0, 0.03, 0.13, dark, Vector3((k - 1.5) * 0.035, 0.38, 0.0), Vector3(0.0, 0.0, (1.5 - k) * 16.0), 5)
		"wind_chime":
			Critter.stick(m, Vector3.ZERO, Vector3(0.0, 0.9, 0.0), 0.03, 0.025, dark)
			Critter.stick(m, Vector3(0.0, 0.88, 0.0), Vector3(0.0, 0.94, -0.3), 0.022, 0.018, dark)
			var bell := Build.pivot(m, Vector3(0.0, 0.92, -0.28))
			bell.name = "Wave"
			Build.sphere(bell, 0.1, Mat.cel(Color("f7c6d8"), Color("d895b0")), Vector3(0.0, -0.13, 0.0), Vector3(1.0, 0.8, 1.0), 12)
			Build.cylinder(bell, 0.006, 0.006, 0.3, dark, Vector3(0.0, -0.28, 0.0), Vector3.ZERO, 4)
			Build.box(bell, Vector3(0.07, 0.18, 0.006), white, Vector3(0.0, -0.46, 0.0))
		"paper_crane":
			var paper := Mat.pair(Pal.WHITE)
			Build.cylinder(m, 0.0, 0.1, 0.2, paper, Vector3(0.0, 0.14, 0.0), Vector3.ZERO, 4)
			Critter.stick(m, Vector3(0.0, 0.1, 0.0), Vector3(0.0, 0.34, -0.2), 0.04, 0.012, paper)
			Critter.stick(m, Vector3(0.0, 0.34, -0.2), Vector3(0.0, 0.3, -0.27), 0.018, 0.004, Mat.pair(Pal.ROSE))
			Critter.stick(m, Vector3(0.0, 0.1, 0.0), Vector3(0.0, 0.34, 0.2), 0.04, 0.004, paper)
			Build.box(m, Vector3(0.26, 0.012, 0.16), paper, Vector3(-0.14, 0.2, 0.0), Vector3(0.0, 0.0, -24.0))
			var wing := Build.pivot(m, Vector3(0.02, 0.16, 0.0), Vector3.ZERO)
			wing.name = "Wave"
			Build.box(wing, Vector3(0.26, 0.012, 0.16), paper, Vector3(0.12, 0.045, 0.0), Vector3(0.0, 0.0, 24.0))
		"teapot":
			var iron := Mat.cel(Color("5a4650"), Color("3a2c34"))
			Build.box(m, Vector3(0.5, 0.06, 0.36), wood, Vector3(0.0, 0.14, 0.0))
			for x: float in [-0.2, 0.2]:
				Build.box(m, Vector3(0.05, 0.14, 0.3), wood, Vector3(x, 0.07, 0.0))
			Build.sphere(m, 0.12, iron, Vector3(-0.06, 0.26, 0.0), Vector3(1.0, 0.8, 1.0), 12)
			Critter.stick(m, Vector3(0.03, 0.25, 0.0), Vector3(0.13, 0.33, 0.0), 0.03, 0.015, iron)
			Build.cylinder(m, 0.045, 0.032, 0.07, Mat.pair(Pal.PINK), Vector3(0.18, 0.2, 0.06), Vector3.ZERO, 9)
			var lid := _lid(m, Vector3(-0.06, 0.345, 0.06), Vector3(70.0, 0.0, 0.0))
			Build.cylinder(lid, 0.02, 0.07, 0.03, iron, Vector3(0.0, 0.01, -0.06), Vector3.ZERO, 9)
			Build.sphere(lid, 0.018, gold, Vector3(0.0, 0.035, -0.06), Vector3.ONE, 5)
			var steam := _surprise(m, Vector3(-0.06, 0.45, 0.0))
			for k in 3:
				Build.sphere(steam, 0.05 - k * 0.01, white, Vector3(sin(k * 2.0) * 0.04, k * 0.09, 0.0), Vector3.ONE, 7)
		"daruma":
			Build.sphere(m, 0.2, Mat.cel(Color("e2557a"), Color("b23a5c")), Vector3(0.0, 0.19, 0.0), Vector3(1.0, 1.05, 1.0), 14)
			Build.sphere(m, 0.14, Mat.pair(Pal.WHITE), Vector3(0.0, 0.23, -0.085), Vector3(1.0, 0.85, 0.85), 12)
			for side: float in [-1.0, 1.0]:
				Build.sphere(m, 0.03, eye, Vector3(0.055 * side, 0.25, -0.195), Vector3(1.0, 1.0, 0.5), 8)
				Build.box(m, Vector3(0.07, 0.018, 0.01), eye, Vector3(0.06 * side, 0.305, -0.18), Vector3(0.0, 0.0, 12.0 * side))
			Build.box(m, Vector3(0.05, 0.012, 0.01), red, Vector3(0.0, 0.185, -0.205))
		"yarn":
			# A ball of yarn with rounds of it lying every way, and a loose end.
			var yarn := Mat.cel(Color("c08be0"), Color("8f5fb2"))
			Build.sphere(m, 0.3, yarn, Vector3(0.0, 0.28, 0.0), Vector3.ONE, 14)
			for k in 9:
				Build.torus(m, 0.27, 0.315, Mat.cel(Color("d3a8ee"), Color("a377c4")) if k % 2 == 0 else yarn, Vector3(0.0, 0.28, 0.0),
						Vector3(k * 47.0, k * 71.0, k * 29.0))
			for k in 6:
				var a := k * 0.7
				Critter.stick(m, Vector3(0.25 + k * 0.1, 0.03, sin(a) * 0.12), Vector3(0.35 + k * 0.1, 0.03, sin(a + 0.7) * 0.12), 0.018, 0.018, yarn)
		"paw_flag":
			Critter.stick(m, Vector3(0.0, -0.1, 0.0), Vector3(0.0, 1.25, 0.0), 0.025, 0.02, Mat.pair(Pal.GREY))
			Build.sphere(m, 0.04, gold, Vector3(0.0, 1.27, 0.0), Vector3.ONE, 7)
			var flag := Build.pivot(m, Vector3(0.0, 1.0, 0.0))
			flag.name = "Wave"
			Build.box(flag, Vector3(0.6, 0.4, 0.015), Mat.cel(Color("8fdcb4"), Color("5fae8a")), Vector3(0.32, 0.0, 0.0))
			for side: float in [-1.0, 1.0]:
				Build.sphere(flag, 0.07, white, Vector3(0.32, -0.05, 0.008 * side), Vector3(1.15, 0.9, 0.2), 8)
				for k in 3:
					Build.sphere(flag, 0.034, white, Vector3(0.24 + k * 0.08, 0.06 + (0.025 if k == 1 else 0.0), 0.008 * side), Vector3(1.0, 1.15, 0.3), 6)
		"old_probe":
			Build.box(m, Vector3(0.5, 0.2, 0.36), cream, Vector3(0.0, 0.34, 0.0), Vector3(0.0, 0.0, 7.0))
			Build.box(m, Vector3(0.9, 0.025, 0.3), Mat.cel(Color("4a6c98"), Color("33496b")), Vector3(0.0, 0.47, 0.0), Vector3(0.0, 0.0, 7.0))
			for x: float in [-0.2, 0.2]:
				for z: float in [-0.2, 0.2]:
					Build.cylinder(m, 0.1, 0.1, 0.07, dark, Vector3(x, 0.1, z), Vector3(90.0, 0.0, 0.0), 10)
			Critter.stick(m, Vector3(0.18, 0.45, -0.08), Vector3(0.18, 0.75, -0.08), 0.025, 0.02, Mat.pair(Pal.GREY))
			Build.box(m, Vector3(0.16, 0.1, 0.1), white, Vector3(0.18, 0.79, -0.1))
			Build.sphere(m, 0.032, eye, Vector3(0.18, 0.79, -0.155), Vector3(1.0, 1.0, 0.5), 8)
			var lamp := _surprise(m, Vector3(-0.18, 0.55, 0.0))
			Build.sphere(lamp, 0.05, Mat.glow(Color("9ff5b8")), Vector3.ZERO, Vector3.ONE, 8)
		"helmet":
			Build.sphere(m, 0.26, white, Vector3(0.0, 0.24, 0.0), Vector3.ONE, 14)
			Build.sphere(m, 0.2, Mat.cel(Color("4a4a66"), Color("35354d")), Vector3(0.0, 0.25, -0.09), Vector3(1.05, 0.85, 1.0), 12)
			Build.torus(m, 0.17, 0.23, gold, Vector3(0.0, 0.03, 0.0))
			Build.box(m, Vector3(0.06, 0.05, 0.3), red, Vector3(0.0, 0.5, 0.03))
			var sleeper := _surprise(m, Vector3(0.0, 0.2, -0.28))
			Build.sphere(sleeper, 0.07, Mat.pair(Pal.GREY), Vector3.ZERO, Vector3(1.3, 0.85, 1.0), 8)
			for side: float in [-1.0, 1.0]:
				Build.sphere(sleeper, 0.03, Mat.pair(Pal.PINK), Vector3(0.05 * side + 0.03, 0.06, 0.0), Vector3(1.0, 1.0, 0.4), 7)
		"paw_stone":
			Build.sphere(m, 0.42, Mat.cel(Color("d98a63"), Color("a05c42")), Vector3(0.0, 0.1, 0.0), Vector3(1.0, 0.6, 0.8), 9)
			var dent := Mat.cel(Color("8b4a3a"), Color("5f3030"))
			var flat := Build.pivot(m, Vector3(0.0, 0.335, -0.06), Vector3(-12.0, 0.0, 0.0))
			Build.sphere(flat, 0.1, dent, Vector3(0.0, 0.0, 0.05), Vector3(1.15, 0.2, 0.9), 9)
			for k in 4:
				Build.sphere(flat, 0.042, dent, Vector3(-0.12 + k * 0.08, -0.006, -0.06 - (0.03 if k in [1, 2] else 0.0)), Vector3(1.0, 0.3, 1.2), 7)
	return m
