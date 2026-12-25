extends "res://scripts/far/far_places.gd"
## The small places of the sakura planet: a tea corner on cushions with wind chimes, and a stand of paper lanterns. She
## lets one go, and it rises slowly into the twilight; a few can be up at a time.

const TEA_AT := Vector2(-6.4, 8.6)
const LANTERNS_AT := Vector2(-12.0, 14.6)
const MOST_UP := 6
const PAPERS := [Color("ffd9a0"), Color("ffc0c8"), Color("fff0c8"), Color("ffcfa8")]

var lanterns: Spot
## Those in the air: [node, seconds, where it began, which way it drifts].
var up: Array = []
var _rest := 0.0


func corners() -> Array:
	return [_tea, _lanterns]


func _tea() -> void:
	var here := corner(world.village(TEA_AT), 3.0, world.village(Vector2.ZERO))
	var table := Node3D.new()
	var wood := Mat.pair([Color("8a4b3c"), Color("5d2f2a")])
	Build.box(table, Vector3(1.0, 0.05, 0.7), wood, Vector3(0.0, 0.235, 0.0))
	for x: float in [-0.42, 0.42]:
		for z: float in [-0.28, 0.28]:
			Build.box(table, Vector3(0.07, 0.22, 0.07), wood, Vector3(x, 0.11, z))
	Build.melt(table)
	table.set_meta("top", Vector3(0.0, 0.26, 0.0))
	here.model(table, Vector2(0.0, 0.2), Vector2(0.0, -3.0), 0.5)
	here.on(table, "tea", Vector2(0.0, 0.0), 0.0)
	var pink := {"one": Pal.ROSE, "two": Pal.WHITE}
	here.put("cushion", Vector2(0.0, -0.72), Vector2(0.0, 0.2), {"colors": pink})
	var cats := []
	for one: Array in [[Vector2(-0.95, 0.2), {"name": "Kirsi", "coat": {"build": "slim", "fur": Pal.WHITE, "belly": Pal.WHITE, "ears": Pal.PINK, "gear": "bow_rose"}, "work": "drink", "also": ["fiddle"], "lines": ["Tee maistuu keväältä.", "Istu tyynylle. Tuuli soittaa meille."]}],
			[Vector2(0.95, 0.2), {"coat": {"build": "fluffy", "fur": Pal.CREAM, "belly": Pal.WHITE, "mask": Pal.WOOD, "ears": Pal.WOOD}, "work": "drink", "also": ["knit", "loaf"]}],
			[Vector2(0.1, 0.98), {"coat": {"build": "round", "fur": Pal.PINK, "belly": Pal.WHITE}, "work": "drink", "also": ["read"]}]]:
		one[1]["every"] = Vector2(40, 90)
		cats.append(here.cat(one[0], Vector2(0.0, 0.2), one[1]))
	BusyCat.group(cats, {"as": "company"})
	for k in 2:
		here.put("pole", Vector2(-1.75 + 3.5 * k, 1.5))
	here.lights(Vector2(-1.75, 1.5), Vector2(1.75, 1.5), 0.35)
	# The chimes hang from the poles, where she can run under them.
	for k in 2:
		here.stand(Props.make("wind_chimes"), Vector2(-1.75 + 3.5 * k + 0.24 * (1 - 2 * k), 1.42))
		(here.get_child(-1) as Node3D).position += here.middle * 2.25
	here.put("flower_pot:4", Vector2(-2.2, 0.4))
	here.finish()


func _lanterns() -> void:
	var here := corner(world.village(LANTERNS_AT), 2.6, world.village(Vector2.ZERO))
	var stand := Node3D.new()
	var wood := Mat.pair([Color("8a4b3c"), Color("5d2f2a")])
	Build.box(stand, Vector3(1.3, 0.06, 0.55), wood, Vector3(0.0, 0.42, 0.0))
	Build.box(stand, Vector3(0.10, 0.42, 0.45), wood, Vector3(-0.5, 0.21, 0.0))
	Build.box(stand, Vector3(0.10, 0.42, 0.45), wood, Vector3(0.5, 0.21, 0.0))
	Build.melt(stand)
	here.model(stand, Vector2(0.0, 0.3), Vector2(0.0, -3.0), 0.6)
	for k in 3:
		var one := _lantern(PAPERS[k])
		one.scale = Vector3.ONE * 0.72
		here.stand(one, Vector2(-0.4 + 0.4 * k, 0.3), Vector2(0.0, -3.0))
		one.position += here.middle * 0.45
	lanterns = here.button("Päästä lyhty", Vector2(0.0, -0.1), release, 1.5)
	lanterns.may = func() -> bool: return _rest <= 0.0 and up.size() < MOST_UP
	here.cat(Vector2(1.5, 0.2), Vector2(0.4, -2.0), {"name": "Lyyti", "coat": {"build": "cat", "fur": Pal.GREY, "belly": Pal.WHITE, "stripes": [Color("857f74"), Color("625d55")]}, "gear": "scarf_red", "work": "lantern", "also": ["sit"],
			"every": Vector2(50, 100), "lines": ["Päästä lyhty lentoon ja toivo jotakin.", "Ne lentävät tähtien luo."]})
	here.put("bench", Vector2(-1.7, 0.7), Vector2(0.0, -1.6))
	here.finish()


func _lantern(paper: Color) -> Node3D:
	var node := Node3D.new()
	Build.lathe(node, [Vector3(0.0, 0.40, 0.0), Vector3(0.10, 0.385, 0.0), Vector3(0.165, 0.27, 0.0), Vector3(0.150, 0.10, 0.0), Vector3(0.105, 0.03, 0.0)], Mat.glow(paper))
	for h: Array in [[0.03, 0.100, 0.118], [0.20, 0.158, 0.170]]:
		Build.torus(node, h[1], h[2], Mat.pair([Color("c65a52"), Color("8e3a3f")]), Vector3(0.0, h[0], 0.0))
	Build.sphere(node, 0.045, Mat.glow(Color("fff8dc")), Vector3(0.0, 0.05, 0.0), Vector3.ONE, 8)
	Build.no_shadows(node)
	Build.melt(node)
	return node


## One lantern rises.
func release() -> void:
	if up.size() >= MOST_UP:
		return
	_rest = 1.0
	var one := _lantern(PAPERS[randi() % PAPERS.size()])
	add_child(one)
	one.global_position = lanterns.global_position + lanterns.global_position.normalized() * 0.6
	var way: Vector3 = world.planet.plaza_east.rotated(lanterns.global_position.normalized(), randf() * TAU)
	up.append([one, 0.0, one.position, way])
	Sfx.play("sparkle", -10.0, 0.8)
	world.player.girl.react("laugh")


func _process(delta: float) -> void:
	super(delta)
	_rest = maxf(0.0, _rest - delta)
	for k in range(up.size() - 1, -1, -1):
		var one: Array = up[k]
		one[1] += delta
		var t: float = one[1]
		var away: Vector3 = (one[2] as Vector3).normalized()
		var node: Node3D = one[0]
		node.position = one[2] + away * (0.75 * t + 0.25 * sin(t * 0.5)) + (one[3] as Vector3) * (0.012 * t * t + 0.25 * sin(t * 0.7))
		node.basis = world.planet.upright_basis(away, world.planet.plaza_dir if world.planet.arc(away, world.planet.plaza_dir) > 1.0 else world.planet.plaza_south) * Basis(Vector3.FORWARD, 0.10 * sin(t * 1.1))
		node.scale = Vector3.ONE * (smoothstep(0.0, 0.6, t) * 0.9 + 0.1) * smoothstep(48.0, 42.0, t)
		if t > 47.5:
			node.queue_free()
			up.remove_at(k)
