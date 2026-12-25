extends "res://scripts/far/far_places.gd"
## The small places of the ringed planet: a heap of snow out of which she builds a snowman in four presses (it waves, and
## later there is a new heap), and a camp where cats roast sausages and drink cocoa.

const Snowman := preload("res://scripts/far/snowman.gd")

const SNOWMAN_AT := Vector2(3.0, -19.0)
const CAMP_AT := Vector2(18.0, 3.0)

var snowman: Snowman


func corners() -> Array:
	return [_snowman, _camp]


func _snowman() -> void:
	var here := corner(world.village(SNOWMAN_AT), 3.6, world.village(Vector2.ZERO))
	# Snow lies round it.
	for one: Array in [[Vector2.ZERO, 1.5], [Vector2(1.3, 0.6), 0.9], [Vector2(-1.2, 0.8), 1.0], [Vector2(0.3, 1.5), 0.9]]:
		var drift := Node3D.new()
		Build.sphere(drift, 1.0, Mat.pair([Color("fbf7ec"), Color("c9d0e2")]), Vector3(0.0, -0.03, 0.0), Vector3(one[1], 0.10, one[1]), 14)
		here.model(drift, one[0], Vector2(0.0, -4.0), 0.0)
	snowman = Snowman.new()
	snowman.world = world
	here.stand(snowman, Vector2(0.0, 0.1), Vector2(0.0, -4.0))
	here.cat(Vector2(1.9, -0.5), Vector2(0.0, -0.3), {"name": "Pallero", "coat": {"build": "kitten", "fur": Pal.GREY, "belly": Pal.WHITE, "socks": Pal.WHITE}, "gear": "scarf_red",
			"work": "throw", "thing": "ball", "tool": {"ball": Pal.WHITE, "ball2": Pal.WHITE}, "also": ["sit", "cheer"], "lines": ["Tehdään lumiukko! Pyöritä sinä.", "Lumiukot tykkäävät hatuista."]})
	here.put("bench", Vector2(-2.3, 0.4), Vector2(0.0, -0.4))
	here.finish()


func _camp() -> void:
	var here := corner(world.village(CAMP_AT), 3.8, world.village(Vector2.ZERO))
	var fire := Vector2(0.0, 0.1)
	var cats := [
		here.cat(Vector2(0.0, 0.56), fire, {"name": "Makkonen", "coat": {"build": "round", "fur": Pal.GINGER, "belly": Pal.CREAM}, "gear": "scarf_red", "work": "roast", "every": Vector2(80, 160),
				"also": ["drink"], "lines": ["Makkara on valmis, kun se on musta. Vai oliko se ruskea?", "Tule lämmittelemään!"]}),
		here.cat(Vector2(-1.0, 0.0), fire, {"coat": {"build": "fluffy", "fur": Pal.WHITE, "belly": Pal.WHITE}, "work": "drink", "also": ["wave", "loaf"]}),
		here.cat(Vector2(1.0, 0.0), fire, {"coat": {"build": "cat", "fur": Pal.DENIM, "belly": Pal.WHITE, "socks": Pal.WHITE}, "work": "drink", "also": ["knit"]}),
	]
	BusyCat.group(cats, {"as": "company"})
	here.put("bench:log", Vector2(-2.0, 1.5), fire)
	here.put("bench:log", Vector2(2.0, 1.5), fire)
	here.put("chopping_block", Vector2(2.7, -0.5), fire)
	here.put("tent:tipi", Vector2(0.0, 2.7), fire, {"colors": {}})
	here.put("lantern", Vector2(-2.9, 0.4), fire, {"lift": 0.31})
	here.finish()
