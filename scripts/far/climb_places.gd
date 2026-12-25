extends "res://scripts/far/far_places.gd"
## The small places of the climbing planet: cats in cardboard boxes, one with its claws in a post, and balls of yarn to
## bounce on; and a pointer that throws a red dot on the carpet, which two cats chase, and she too.

const Springy := preload("res://scripts/springy.gd")
const RedDot := preload("res://scripts/far/red_dot.gd")

const BOXES_AT := Vector2(14.0, -8.0)
const DOT_AT := Vector2(9.0, 26.5)

var balls: Array = []
var dot: RedDot


func corners() -> Array:
	return [_boxes, _dot]


func _boxes() -> void:
	var here := corner(world.village(BOXES_AT), 3.9, world.village(Vector2(0.0, 6.0)))
	here.cat(Vector2(-1.2, 0.8), Vector2(-0.6, -4.0), {"name": "Pahvi", "coat": {"build": "round", "fur": Pal.GREY, "belly": Pal.WHITE, "bib": 1.0}, "work": "box", "also": ["sleep"], "every": Vector2(90, 180),
			"lines": ["Laatikko on juuri sopiva. En vain mahdu siihen.", "Tämä on minun laatikkoni. Tuokin on minun."]})
	here.cat(Vector2(-0.2, 1.4), Vector2(0.0, -4.0), {"coat": {"build": "kitten", "fur": Pal.GINGER, "belly": Pal.CREAM}, "work": "box", "also": ["tail"], "every": Vector2(40, 80)})
	here.cat(Vector2(-2.3, -0.3), Vector2(-3.4, 0.2), {"coat": {"build": "slim", "fur": Pal.WHITE, "belly": Pal.WHITE, "patches": [Pal.DARK, Pal.DARK, Pal.GINGER]}, "work": "claw", "also": ["wash", "stretch"], "every": Vector2(30, 60)})
	for one: Array in [[Vector2(1.5, 0.2), 1.25, Pal.ROSE], [Vector2(2.6, 1.4), 0.95, Pal.YELLOW], [Vector2(1.2, 1.9), 0.80, [Color("6fc0b2"), Color("43897f")]]]:
		var size: float = one[1]
		var ball := Springy.new()
		ball.world = world
		ball.size = Vector3(1.0, 0.86, 1.0) * size
		ball.bounce = 0.95
		ball.sound = "boing"
		ball.pitch = 1.9 - 0.6 * size
		ball.bits = one[2]
		var wool := Node3D.new()
		var yarn := Mat.pair(one[2])
		Build.sphere(wool, 0.48 * size, yarn, Vector3(0.0, 0.46 * size, 0.0), Vector3.ONE, 16)
		var thread := Mat.pair([(one[2][0] as Color).lerp(Color.WHITE, 0.25), one[2][0]])
		for turn: Vector3 in [Vector3(0, 0, 0), Vector3(24, 0, 12), Vector3(-26, 0, 8), Vector3(90, 20, 0), Vector3(80, 55, 0), Vector3(100, -18, 0), Vector3(15, 0, 80), Vector3(-10, 0, 62)]:
			Build.torus(wool, 0.462 * size, 0.502 * size, thread, Vector3(0.0, 0.46 * size, 0.0), turn)
		Build.rope(wool, [Vector3(0.35, 0.06, -0.30) * size, Vector3(0.75, 0.03, -0.45) * size, Vector3(0.95, 0.03, -0.10) * size, Vector3(1.20, 0.03, -0.25) * size], [0.026, 0.026, 0.026, 0.020], thread, 6, 4)
		Build.melt(wool)
		ball.moving.add_child(wool)
		here.stand(ball, one[0], Vector2(0.0, -4.0))
		balls.append(ball)
	here.finish()


func _dot() -> void:
	var here := corner(world.village(DOT_AT), 4.0, world.village(Vector2(0.0, 6.0)))
	dot = RedDot.new()
	dot.world = world
	here.stand(dot, Vector2(0.0, 0.4), Vector2(0.0, -4.0))
	here.put("bench", Vector2(-2.2, 2.6), Vector2(0.0, 0.0))
	here.cat(Vector2(1.0, 2.8), Vector2(0.0, 0.0), {"name": "Osoitin", "coat": {"build": "fluffy", "fur": Pal.PLUM, "belly": Pal.CREAM}, "gear": "glasses", "work": "knit", "also": ["loaf"], "every": Vector2(60, 120),
			"lines": ["Punaista pistettä ei saa kiinni. Tai ehkä sinä saat.", "Minä vain katson. Olen jo aikuinen."]})
	here.finish()
