extends "res://scripts/far/far_places.gd"
## The small places of Mars: a camp of stargazers, a toy rocket that she can launch (it comes down again under a
## parachute, on the spot where it stood) and two jellies to bounce on.

const Springy := preload("res://scripts/springy.gd")
const ToyRocket := preload("res://scripts/far/toy_rocket.gd")

const CAMP_AT := Vector2(14.0, 14.0)
const ROCKET_AT := Vector2(-3.0, 23.0)
const JELLY_AT := Vector2(6.0, 25.5)
const MINT := {"build": "round", "fur": [Color("9fdc8c"), Color("69ab66")], "belly": [Color("e4f6c6"), Color("b9d59a")], "feelers": true}
const LILAC := {"build": "slim", "fur": [Color("c0a4e6"), Color("8f74bd")], "belly": [Color("efe2fb"), Color("c6b2de")], "feelers": true}

var rocket: ToyRocket
var jellies: Array = []


func corners() -> Array:
	return [_camp, _launch, _jellies]


func _camp() -> void:
	var here := corner(world.village(CAMP_AT), 3.8, world.village(Vector2.ZERO))
	here.cat(Vector2(-0.6, 0.0), Vector2(-1.5, -4.0), {"name": "Komeetta", "coat": LILAC, "work": "telescope", "also": ["wave"], "every": Vector2(70, 140), "lines": ["Näin juuri sinun kotisi! Siellä oli ikkuna auki.", "Laskin tähdet. Niitä on monta."]})
	here.put("blanket", Vector2(1.3, 0.5), Vector2(0.0, -4.0), {"colors": {}})
	here.cat(Vector2(1.6, -0.9), Vector2(0.4, -3.0), {"coat": MINT, "work": "drink", "also": ["loaf", "read"]})
	here.put("tent:tipi", Vector2(2.4, 2.3))
	here.put("telescope", Vector2(-2.3, 1.0), Vector2(-3.0, -4.0))
	here.put("backpack", Vector2(0.2, 1.8))
	here.put("thermos", Vector2(0.7, 1.4))
	here.finish()


func _launch() -> void:
	var here := corner(world.village(ROCKET_AT), 3.4, world.village(Vector2.ZERO))
	rocket = ToyRocket.new()
	rocket.world = world
	here.stand(rocket, Vector2.ZERO, Vector2(0.0, -4.0))
	here.cat(Vector2(1.9, 0.9), Vector2(0.0, 0.0), {"name": "Vipu", "coat": MINT.merged({"build": "kitten"}, true), "gear": "cap_red", "work": "cheer", "also": ["sit", "wave"], "every": Vector2(15, 30),
			"lines": ["Se lentää kuuhun asti! Melkein.", "Laukaise uudestaan! Laukaise uudestaan!"]})
	here.put("crate", Vector2(-1.8, 0.9))
	here.put("flagpole:long", Vector2(-2.4, 0.2))
	here.put("bench", Vector2(0.2, 2.4))
	here.finish()


func _jellies() -> void:
	var here := corner(world.village(JELLY_AT), 3.0, world.village(Vector2.ZERO))
	for one: Array in [[Vector2(-0.9, 0.1), 1.0, [Color("9fe6a0"), Color("5fae7c")]], [Vector2(1.2, 0.5), 0.78, [Color("f2a5d8"), Color("b96fae")]]]:
		var jelly := Springy.new()
		var size: float = one[1]
		jelly.world = world
		jelly.size = Vector3(1.7, 0.72, 1.7) * size
		jelly.bounce = 1.0
		jelly.still = 4.5
		jelly.sound = "boing"
		jelly.pitch = 1.0 + 0.5 * (1.0 - size)
		jelly.bits = one[2]
		Build.lathe(jelly.moving, [Vector3(0.0, 0.74, 0.0), Vector3(0.45, 0.72, 0.0), Vector3(0.74, 0.58, 0.05), Vector3(0.90, 0.30, 0.08), Vector3(0.98, 0.06, 0.12), Vector3(0.92, 0.0, 0.12)], Mat.pair(one[2]), Vector3.ZERO, Vector3.ZERO, 9)
		for spot: Vector3 in [Vector3(-0.42, 0.66, -0.38), Vector3(-0.55, 0.60, -0.24)]:
			Build.sphere(jelly.moving, 0.07, Mat.glow(Color("fffdf0")), spot, Vector3(1.4, 0.6, 1.0), 8)
		for child: Node3D in jelly.moving.get_children():
			child.position *= size
			child.scale *= size
		here.stand(jelly, one[0], Vector2(0.0, -4.0))
		jellies.append(jelly)
	here.cat(Vector2(0.3, -1.6), Vector2(0.0, 1.0), {"coat": LILAC.merged({"build": "kitten"}, true), "work": "cheer", "also": ["sit", "tail"], "every": Vector2(15, 40)})
	here.finish()
