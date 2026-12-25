extends "res://scripts/far/far_places.gd"
## The small places of the mushroom planet: a ring of eight low caps that sing (each has a note of its own, she only
## has to walk or jump on them, and a cat dances to it), a bench by the lake where somebody paints, and a camp on the
## night side with stories.

const Notes := preload("res://scripts/far/notes.gd")

const SINGERS_AT := Vector2(-15.0, 33.0)
const LAKE_AT := Vector2(-41.0, 1.0)
const CAMP_AT := Vector2(15.0, -10.0)    # on the night side
const CAPS := [Color("e8527a"), Color("f0843c"), Color("f2c94c"), Color("8fd16a"), Color("4fc3b0"), Color("5aa2e0"), Color("8f7fe0"), Color("e07fc8")]

var notes: Notes
var dancer: Node3D
var _dance_left := 0.0


func corners() -> Array:
	return [_singers, _lake, _camp]


func _singers() -> void:
	var here := corner(world.village(SINGERS_AT), 4.6, world.village(Vector2.ZERO))
	notes = Notes.new()
	notes.world = world
	notes.sound = func(k: int) -> void: Sfx.paws("mushroom", -4.0, Notes.pitch(k))
	here.add_child(notes)
	for k in 8:
		# A ring that is open toward the one who comes.
		var a := deg_to_rad(-140.0 + 280.0 * k / 7.0)
		var place := Vector2(sin(a), cos(a)) * 2.35
		notes.add_pad(here.lying(place), 0.46, 0.20, _cap(CAPS[k]))
	dancer = here.cat(Vector2(0.0, 0.2), Vector2(0.0, -4.0), {"name": "Do-Re-Mi", "coat": {"build": "round", "fur": Pal.PLUM, "belly": Pal.CREAM, "gear": "bow_rose"},
			"work": "", "also": ["wash"], "every": Vector2(60, 90), "lines": ["Astu lakin päälle. Se laulaa!", "Hypi, niin minä tanssin!"]})
	here.put("bench:log", Vector2(-1.5, 3.7))
	here.put("flower_pot:2", Vector2(1.3, 3.8))
	here.finish()
	notes.played.connect(func(_k: int) -> void:
		_dance_left = 3.5
		if dancer.work != "dance":
			dancer.work = "dance")


func _process(delta: float) -> void:
	super(delta)
	if _dance_left > 0.0:
		_dance_left -= delta
		if _dance_left <= 0.0:
			dancer.work = ""


func _cap(color: Color) -> Node3D:
	var node := Node3D.new()
	Build.cylinder(node, 0.20, 0.26, 0.12, Mat.pair(Pal.CREAM), Vector3(0.0, 0.05, 0.0), Vector3.ZERO, 12)
	Build.lathe(node, [Vector3(0.0, 0.215, 0.0), Vector3(0.24, 0.200, 0.0), Vector3(0.42, 0.150, 0.0), Vector3(0.50, 0.080, 0.0), Vector3(0.44, 0.050, 0.0), Vector3(0.0, 0.070, 0.0)], Mat.pair([color, color.lerp(Color("5a3f8c"), 0.42)]))
	for spot: Array in [[Vector3(0.10, 0.205, -0.14), 0.060], [Vector3(-0.22, 0.188, 0.02), 0.050], [Vector3(0.16, 0.190, 0.18), 0.045], [Vector3(-0.08, 0.180, -0.30), 0.042], [Vector3(0.36, 0.150, -0.02), 0.036]]:
		Build.sphere(node, spot[1], Mat.glow(color.lerp(Color("fffbe2"), 0.72)), spot[0], Vector3(1.0, 0.32, 1.0), 8)
	Build.melt(node)
	return node


func _lake() -> void:
	var here := corner(world.village(LAKE_AT), 3.4, world.village(Vector2(-34.0, 16.0)))
	here.cat(Vector2(-0.4, 0.2), Vector2(-0.4, -3.0), {"name": "Pensseli", "coat": {"build": "slim", "fur": Pal.WHITE, "belly": Pal.WHITE, "patches": [Pal.GINGER, Pal.DARK, Pal.GINGER]}, "gear": "scarf_red",
			"work": "paint", "also": ["sit"], "every": Vector2(60, 120), "lines": ["Maalaan järveä. Se ei pysy paikallaan.", "Sinusta tulisi hieno taulu."]})
	here.put("bench", Vector2(1.6, 0.9), Vector2(1.6, -3.0))
	here.put("picnic_basket:open", Vector2(2.6, 0.5))
	here.put("flower_bucket", Vector2(-1.7, 0.9))
	here.put("easel", Vector2(-2.4, -0.2), Vector2(0.0, -2.0), {"turn": 180})
	here.finish()


func _camp() -> void:
	var here := corner(world.night(CAMP_AT), 4.4, world.night(Vector2(8.0, 6.0)))
	here.put("tent:open", Vector2(-2.4, 1.6), Vector2(0.0, -1.0), {"colors": {}})
	here.put("tent:tipi", Vector2(2.6, 1.9))
	here.put("bench:log", Vector2(-1.9, -1.2))
	here.put("backpack", Vector2(1.5, 2.3))
	here.put("lamp", Vector2(3.0, -1.3))
	var teller := here.cat(Vector2(0.0, 1.3), Vector2(0.0, -2.0), {"name": "Satu", "coat": {"build": "fluffy", "fur": Pal.CREAM, "belly": Pal.WHITE, "bib": 1.0}, "gear": "glasses", "work": "read", "also": ["drink"],
			"every": Vector2(60, 120), "lines": ["Olipa kerran sieni, joka osasi lentää...", "Istu tukille, niin luen lisää."]})
	var kits := []
	for k in 2:
		kits.append(here.cat(Vector2(-0.5 + 1.0 * k, 0.05), Vector2(0.0, 1.3), {"coat": {"build": "kitten", "fur": [Pal.GINGER, Pal.GREY][k], "belly": Pal.WHITE, "socks": Pal.WHITE}, "work": ""}))
	kits.append(here.cat(Vector2(1.7, -0.5), Vector2(0.0, -0.5), {"coat": {"build": "cat", "fur": Pal.DENIM, "belly": Pal.WHITE}, "work": "roast", "also": ["drink"], "every": Vector2(40, 80)}))
	BusyCat.group([teller] + kits, {"as": "story"})
	here.finish()
