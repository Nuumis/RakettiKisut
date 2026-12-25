extends "res://scripts/far/far_places.gd"
## The small places of the lake planet: Tuike's telescope by the clearing (the cat itself belongs to sky_quest.gd), a jetty
## with a boat on the big lake, and a camp for night fishing on the far side.

const Stars := preload("res://scripts/sky_quest.gd")

const LAKE_AT := Vector2(12.4, 6.6)
const CAMP_AT := Vector2(3.5, -10.0)    # on the night side


func corners() -> Array:
	return [_tower, _jetty, _camp]


func _tower() -> void:
	var here := corner(world.village(Stars.TOWER_AT), 3.0, world.clearing(3.0))
	here.put("telescope", Vector2(-1.5, -0.1), Vector2(-3.0, -4.0))
	here.put("lantern", Vector2(1.5, 0.5))
	here.put("crate", Vector2(1.3, 1.5))
	here.put("flower_pot:2", Vector2(-1.4, 1.5))
	here.finish()


func _jetty() -> void:
	var lake: Vector2 = world.BIG_LAKE
	var here := corner(world.village(LAKE_AT), 3.4, world.village(lake))
	var jetty := Props.jetty(world, world.village(lake + Vector2(-12.4, 1.6)), world.village(lake + Vector2(-6.2, 0.8)), 1.4, {"head": 1.4})
	Props.afloat(world, "rowing_boat:oars", world.village(lake + Vector2(-7.6, 4.0)), world.village(lake + Vector2(-2.0, 7.0)), {"tie": jetty})
	here.cat(Vector2(-2.4, -0.2), Vector2(-1.0, -4.0), {"name": "Koho", "coat": {"build": "round", "fur": Pal.GREY, "belly": Pal.WHITE}, "gear": "scarf_leaf", "work": "drink", "also": ["wash", "wave"],
			"every": Vector2(60, 120), "lines": ["Täällä on kalaa joka lammessa!", "Näitkö lummekalan? Sen selässä kasvaa kukka."]})
	here.put("bench", Vector2(-2.9, 1.2), Vector2(-2.0, -4.0))
	here.put("crate:fish", Vector2(2.7, 0.0))
	here.put("bucket:water", Vector2(2.4, 1.0))
	here.finish()


func _camp() -> void:
	var here := corner(world.night(CAMP_AT), 3.6, world.night(world.FAR_LAKE))
	here.put("tent:open", Vector2(-1.8, 1.8), Vector2(-1.0, -4.0))
	here.put("bench:log", Vector2(1.9, -0.3), Vector2(0.4, -1.2))
	here.put("backpack", Vector2(0.4, 2.2))
	here.put("lamp", Vector2(-2.6, -0.8))
	here.cat(Vector2(0.4, 0.7), Vector2(0.2, -3.0), {"name": "Airo", "coat": {"build": "cat", "fur": Pal.GINGER, "belly": Pal.CREAM}, "gear": "sailor", "work": "roast", "also": ["drink"],
			"every": Vector2(50, 100), "lines": ["Yöllä kalat kuiskivat.", "Istu tulen ääreen. Täällä on lämmintä."]})
	here.finish()
