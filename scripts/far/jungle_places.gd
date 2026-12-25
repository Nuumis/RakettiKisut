extends "res://scripts/far/far_places.gd"
## The small places of the jungle planet: a circle with three drums of different size (cats and a monkey dance while she
## plays, with the button or by jumping on them), and a fruit stall with a hammock.

const Notes := preload("res://scripts/far/notes.gd")
const Monkey := preload("res://scripts/monkey.gd")

const DRUMS_AT := Vector2(-22.0, 7.0)
const FRUIT_AT := Vector2(-26.0, -2.6)
## Of each drum: where, how wide and high, how it sounds, the colour of its paint.
const DRUMS := [[Vector2(-0.95, 0.0), 0.40, 0.40, 0.75, Pal.RED], [Vector2(0.0, -0.25), 0.33, 0.34, 1.0, Pal.YELLOW], [Vector2(0.9, 0.0), 0.27, 0.30, 1.4, Pal.LEAF]]

var drums: Notes
var buttons: Array[Spot] = []
var dancers: Array = []
var monkey: Node3D
var _dance_left := 0.0
var _hop := 0.0


func corners() -> Array:
	return [_drums, _fruit]


func _drums() -> void:
	var here := corner(world.village(DRUMS_AT), 3.8, world.village(Vector2(-12.0, 6.5)))
	if not Sfx.has_sound("far_drum"):
		Sfx._sounds["far_drum"] = Sfx._tones([[190.0, 128.0, 0.0, 0.30, 0.50], [385.0, 250.0, 0.0, 0.10, 0.22], [900.0, 420.0, 0.0, 0.03, 0.16]])
	drums = Notes.new()
	drums.world = world
	drums.sound = func(k: int) -> void: Sfx.play("far_drum", -2.0, DRUMS[k][3])
	here.add_child(drums)
	for k in DRUMS.size():
		var one: Array = DRUMS[k]
		drums.add_pad(here.lying(one[0], Vector2(one[0].x, -4.0)), one[1], one[2], _drum(one[1], one[2], one[4]))
		var button := here.button("Rummuta", one[0], drums.play.bind(k), 1.25, 0.1)
		button.weight = 1.0
		buttons.append(button)
	for k in 2:
		dancers.append(here.cat(Vector2(-1.5 + 3.0 * k, 1.4), Vector2(0.0, -1.0), [
				{"name": "Pompula", "coat": {"build": "round", "fur": Pal.GINGER, "belly": Pal.CREAM, "gear": "flower_rose"}, "lines": ["Soita sinä, minä tanssin!", "Iso rumpu tuntuu masussa."]},
				{"coat": {"build": "slim", "fur": Pal.DARK, "belly": Pal.CREAM, "socks": Pal.CREAM}}][k].merged({"work": "", "also": ["wash"], "every": Vector2(60, 90)})))
	monkey = Monkey.new()
	monkey.coat = 1
	here.stand(monkey, Vector2(0.0, 1.7), Vector2(0.0, -2.0))
	here.put("bench:log", Vector2(-2.7, 0.2))
	here.put("bench:log", Vector2(2.7, 0.2))
	here.finish()
	drums.played.connect(func(_k: int) -> void:
		_dance_left = 3.0
		for one in dancers:
			if one.work != "dance":
				one.work = "dance"
		if _hop <= 0.0:
			_hop = 1.2
			monkey.cheer())


func _process(delta: float) -> void:
	super(delta)
	_hop -= delta
	if _dance_left > 0.0:
		_dance_left -= delta
		if _dance_left <= 0.0:
			for one in dancers:
				one.work = ""


func _drum(wide: float, high: float, paint: Array) -> Node3D:
	var node := Node3D.new()
	Build.lathe(node, [Vector3(wide, high - 0.03, 0.0), Vector3(wide * 1.10, high * 0.65, 0.0), Vector3(wide * 0.82, high * 0.2, 0.0), Vector3(wide * 0.88, 0.0, 0.0)], Mat.pair(Pal.WOOD))
	Build.cylinder(node, wide * 0.98, wide * 0.98, 0.03, Mat.pair(Pal.CREAM), Vector3(0.0, high - 0.012, 0.0), Vector3.ZERO, 18)
	Build.torus(node, wide * 0.94, wide * 1.10, Mat.pair(paint), Vector3(0.0, high - 0.04, 0.0))
	for k in 8:
		var a := TAU * k / 8.0
		Build.sphere(node, 0.035, Mat.pair(paint), Vector3(sin(a) * wide * 1.06, high * 0.52, cos(a) * wide * 1.06), Vector3(1.0, 1.5, 1.0), 6)
	Build.melt(node)
	return node


func _fruit() -> void:
	var here := corner(world.village(FRUIT_AT), 4.0, world.village(Vector2(-15.0, 3.0)))
	var stall := here.put("market_stall:fruit", Vector2(-1.4, 0.4), Vector2(-1.4, -4.0))
	here.seller(stall, {"name": "Mango", "coat": {"build": "cat", "fur": Pal.YELLOW, "belly": Pal.WHITE, "stripes": [Color("d98a3a"), Color("a8652c")]}, "gear": "apron_white",
			"work": "", "also": ["wave", "wash"], "every": Vector2(30, 60), "lines": ["Banaanit ovat tänään erityisen keltaisia.", "Apinat syövät puolet. Minä syön toisen puolen."]})
	here.put("hammock", Vector2(1.9, 1.2), Vector2(1.9, -4.0))
	here.put("crate:apples", Vector2(-3.0, 0.0))
	here.put("basket:apples", Vector2(-2.7, -0.7))
	here.put("barrel:water", Vector2(0.2, 1.4))
	here.finish()
