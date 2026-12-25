extends "res://scripts/far/far_places.gd"
## The small places of the forest planet: a fire with mushrooms on a stick, a jetty on the forest lake where somebody
## reads, and a tent under the trees of the far side with stories in the dark.

const FIRE_AT := Vector2(11.4, 3.2)
const LAKE_AT := Vector2(-15.0, 12.0)
const CAMP_AT := Vector2(3.0, 18.4)    # on the night side


func corners() -> Array:
	return [_fire, _jetty, _camp]


func _fire() -> void:
	var here := corner(world.village(FIRE_AT), 3.8, world.village(Vector2.ZERO))
	here.cat(Vector2(0.6, 0.9), Vector2(0.0, -3.0), {"name": "Kanerva", "coat": {"build": "fluffy", "fur": Pal.GINGER, "belly": Pal.WHITE, "bib": 1.0}, "gear": "scarf_leaf", "work": "roast", "also": ["drink"],
			"every": Vector2(50, 100), "lines": ["Täällä on aina syksy. Lehdet rapisevat!", "Kuusen alla kasvaa sieniä. Katso, miten keltaisia!"]})
	here.put("bench:log", Vector2(-2.0, 0.4), Vector2(0.4, 0.0))
	here.put("bench:log", Vector2(2.7, 0.2), Vector2(0.6, 0.0))
	here.put("picnic_basket:open", Vector2(-0.9, 1.9))
	here.put("lantern", Vector2(2.4, 1.9))
	here.finish()


func _jetty() -> void:
	var lake: Vector2 = world.LAKE
	var toward := (LAKE_AT - lake).normalized()
	var aside := Vector2(-toward.y, toward.x)
	var here := corner(world.village(LAKE_AT), 3.2, world.village(lake))
	var jetty := Props.jetty(world, world.village(lake + toward * 10.6), world.village(lake + toward * 4.8), 1.3, {"head": 1.3})
	Props.afloat(world, "rowing_boat", world.village(lake + toward * 6.2 + aside * 3.0), world.village(lake + aside * 7.0), {"tie": jetty})
	here.put("bench", Vector2(2.3, 0.9), Vector2(1.0, -4.0))
	here.cat(Vector2(-2.2, 0.4), Vector2(-1.0, -4.0), {"name": "Kelo", "coat": {"build": "slim", "fur": Pal.GREY, "belly": Pal.CREAM}, "gear": "glasses", "work": "read", "also": ["wave"],
			"every": Vector2(60, 120), "lines": ["Tässä järvessä ui ruskakala. Se on kuin lehti!", "Naapurissa on kukkia, ja täällä on ruska. Kiva hyppiä edestakaisin!"]})
	here.put("crate:apples", Vector2(-2.7, 1.7))
	here.finish()


func _camp() -> void:
	var here := corner(world.night(CAMP_AT), 3.8, world.night(world.FAR_LAKE))
	here.put("tent:tipi", Vector2(0.6, 2.3), Vector2(0.0, -4.0))
	here.put("lamp", Vector2(2.8, -0.6))
	here.put("bench:log", Vector2(-2.5, 0.4), Vector2(0.0, 0.0))
	var teller := here.cat(Vector2(0.0, 0.5), Vector2(0.0, -2.0), {"name": "Hämy", "coat": {"build": "fluffy", "fur": Pal.DARK, "belly": Pal.GREY}, "gear": "nightcap_plum", "work": "read", "also": ["drink"],
			"every": Vector2(60, 120), "lines": ["Karhu kuorsaa. Kuuletko?", "Olipa kerran kaksi planeettaa, jotka pitivät toisiaan kädestä."]})
	var kits := []
	for k in 2:
		kits.append(here.cat(Vector2(-0.6 + 1.2 * k, -1.0), Vector2(0.0, 0.5), {"coat": {"build": "kitten", "fur": [Pal.CREAM, Pal.GINGER][k], "belly": Pal.WHITE}, "work": ""}))
	BusyCat.group([teller] + kits, {"as": "story"})
	here.finish()
