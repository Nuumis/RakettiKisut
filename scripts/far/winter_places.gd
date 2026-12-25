extends "res://scripts/far/far_places.gd"
## The small places of the winter planet: a stall with warm drinks and cats round a fire, near the landing place, and a
## ring of lanterns built of snowballs which she lights one by one. Both are nice in the dark, before the Christmas lights
## are on (winter_quest.gd), and after it.

const SnowLantern := preload("res://scripts/far/snow_lantern.gd")

const STALL_AT := Vector2(11.0, 0.0)
const LANTERNS_AT := Vector2(19.5, 12.0)

var lanterns: Array = []


func corners() -> Array:
	return [_stall, _lanterns]


func _stall() -> void:
	var here := corner(world.village(STALL_AT), 4.4, world.village(Vector2.ZERO))
	var stall := here.put("market_stall", Vector2(0.0, 2.2), Vector2.ZERO, {"colors": {"one": Pal.RED, "two": Pal.WHITE, "trim": Pal.LEAF, "front": Pal.WOOD}})
	var top: Vector3 = stall.get_meta("top", Vector3(0.0, 0.62, -0.2))
	for one: Array in [["cocoa", -0.55, 0.0], ["cocoa", -0.35, 0.10], ["cocoa", -0.42, -0.12], ["cookies", 0.05, 0.0], ["teapot", 0.52, 0.02]]:
		here.on(stall, one[0], top + Vector3(one[1], 0.0, one[2]), 20.0)
	here.seller(stall, {"name": "Glögi", "coat": {"build": "round", "fur": Pal.WHITE, "belly": Pal.WHITE, "patches": [Pal.GINGER, Pal.GINGER]}, "gear": "scarf_red", "work": "",
			"also": ["wave", "wash"], "every": Vector2(25, 50), "lines": ["Kaakaota vai kaakaota? Suosittelen kaakaota.", "Lämmitä tassujasi nuotiolla."]})
	var fire := Vector2(0.0, -0.9)
	var cats := [
		here.cat(fire + Vector2(-0.46, 0.0), fire, {"name": "Pakkanen", "coat": {"build": "fluffy", "fur": Pal.DENIM, "belly": Pal.WHITE}, "work": "roast", "also": ["drink"], "every": Vector2(80, 160),
				"lines": ["Lumi narskuu niin mukavasti.", "Makkara putosi taas. No, nam."]}),
		here.cat(fire + Vector2(0.75, 0.55), fire, {"coat": {"build": "cat", "fur": Pal.GINGER, "belly": Pal.CREAM, "gear": "scarf_leaf"}, "work": "drink", "also": ["knit"]}),
		here.cat(fire + Vector2(0.75, -0.6), fire, {"coat": {"build": "kitten", "fur": Pal.CREAM, "belly": Pal.WHITE}, "work": "drink", "also": ["sit"]}),
	]
	BusyCat.group(cats, {"as": "company"})
	here.put("bench:log", Vector2(-1.9, 0.1), fire)
	here.put("lamp", Vector2(1.9, 1.7), fire)
	here.put("barrel", Vector2(-1.7, 2.3))
	here.finish()


func _lanterns() -> void:
	var here := corner(world.village(LANTERNS_AT), 4.2, world.village(Vector2(6.0, 4.0)))
	for k in 6:
		var a := deg_to_rad(-125.0 + 50.0 * k)
		var one := SnowLantern.new()
		one.world = world
		here.stand(one, Vector2(sin(a), cos(a)) * 2.3, Vector2.ZERO)
		one.lit.connect(_one_lit)
		lanterns.append(one)
	here.cat(Vector2(0.0, 0.2), Vector2(0.0, -4.0), {"name": "Tuikku", "coat": {"build": "slim", "fur": [Color("57505f"), Color("3b3546")], "belly": [Color("8f96a6"), Color("666c80")], "eyes_shine": true}, "gear": "scarf_red", "work": "", "also": ["wave"],
			"every": Vector2(25, 50), "lines": ["Rakensin lumilyhtyjä. Sytytätkö ne?", "Nyt pimeä ei tunnu yhtään pimeältä."]})
	here.finish()


## When all of them burn, she and the cat are glad.
func _one_lit() -> void:
	if not lanterns.all(func(one: Node3D) -> bool: return one.burns):
		return
	Sfx.play("chime", -5.0)
	for one: Node3D in lanterns:
		Puffs.stars(self, one.to_global(Vector3(0.0, 0.5, 0.0)), one.global_basis.y.normalized())
	world.player.girl.celebrate()
