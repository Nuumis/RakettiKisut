extends "res://scripts/far/far_places.gd"
## The small places of the cube planet: eight coloured blocks in a row that play a scale when she walks or jumps on them,
## and two cats at chess. They stand where nothing has been built: if something of hers stands in the first place, the next
## one is taken, and if there is no room anywhere, there is no such corner. Nothing can be built on them (blocks.gd).

const Notes := preload("res://scripts/far/notes.gd")

## Where they would like to be: the side of the cube, and metres east and south of its middle.
const NOTES_AT := [[0, Vector2(9.0, -13.0)], [0, Vector2(-9.0, -12.0)], [1, Vector2(0.0, 0.0)], [2, Vector2(0.0, 0.0)], [3, Vector2(0.0, 0.0)]]
const CHESS_AT := [[0, Vector2(-14.0, 0.0)], [0, Vector2(15.0, -7.5)], [0, Vector2(-14.5, -14.0)], [4, Vector2(0.0, 0.0)], [5, Vector2(0.0, 0.0)]]
const COLORS := [Pal.RED, [Color("f0843c"), Color("bf5c28")], Pal.YELLOW, Pal.GRASS, [Color("4fc3b0"), Color("318a80")], Pal.DENIM, [Color("8f7fe0"), Color("6355ae")], Pal.ROSE]

var notes: Notes


func corners() -> Array:
	return [_notes, _chess]


## The first of these places where there is room for `size` metres to each side; [] if there is none.
func _room(places: Array, size: float) -> Array:
	for one: Array in places:
		var free := true
		var steps := ceili(size / 1.2)
		for x in range(-steps, steps + 1):
			for y in range(-steps, steps + 1):
				var at: Vector3 = world.on_side(one[0], one[1] + Vector2(x, y) * size / steps)
				if world.blocks.is_taken(at) or world.is_taken(at):
					free = false
		if free:
			world.blocks.close_off(one[0], one[1], size)
			return one
	return []


func _notes() -> void:
	var where := _room(NOTES_AT, 3.6)
	if where.is_empty():
		return
	var here := corner(world.on_side(where[0], where[1]), 3.8, world.on_side(where[0], where[1] + Vector2(0.0, 5.0)))
	notes = Notes.new()
	notes.world = world
	notes.sound = func(k: int) -> void: Sfx.play("log", -4.0, Notes.pitch(k))
	here.add_child(notes)
	for k in 8:
		var place := Vector2(2.87 - 0.82 * k, 0.0)  # (from left to right for one who stands before them)
		var block := Node3D.new()
		var high := 0.16 + 0.012 * k
		Build.box(block, Vector3(0.74, high, 0.74), Mat.pair(COLORS[k]), Vector3(0.0, high * 0.5, 0.0))
		Build.box(block, Vector3(0.46, 0.02, 0.46), Mat.pair([(COLORS[k][0] as Color).lerp(Color.WHITE, 0.45), COLORS[k][0]]), Vector3(0.0, high + 0.004, 0.0))
		notes.add_pad(Transform3D(world.planet.upright_basis(here.at(place), here.at(place + Vector2(0.0, -4.0))), here.point(place)), 0.37, high, block, true)
	here.cat(Vector2(0.6, 1.7), Vector2(0.6, -4.0), {"name": "Sointu", "coat": {"build": "cat", "fur": Pal.GREY, "belly": Pal.WHITE, "socks": Pal.WHITE, "gear": "bowtie_red"}, "work": "", "also": ["wash", "cheer"], "every": Vector2(25, 50),
			"lines": ["Hypi laatikolta toiselle, niin syntyy laulu!", "Punainen on matala, pinkki on korkea."]})
	here.finish()


func _chess() -> void:
	var where := _room(CHESS_AT, 2.4)
	if where.is_empty():
		return
	var here := corner(world.on_side(where[0], where[1]), 2.6, world.on_side(where[0], Vector2.ZERO))
	var pair := [
		here.cat(Vector2(-0.28, 0.0), Vector2(4.0, 0.0), {"name": "Torni", "coat": {"build": "slim", "fur": Pal.WHITE, "belly": Pal.WHITE}, "gear": "glasses", "work": "chess", "lines": ["Hiljaa... mietin.", "Hevonen liikkuu näin. Tai näin. Hmm."]}),
		here.cat(Vector2(0.28, 0.0), Vector2(-4.0, 0.0), {"name": "Lähetti", "coat": {"build": "round", "fur": Pal.DARK, "belly": Pal.CREAM}, "work": "chess", "lines": ["Olen melkein voittanut. Eilisestä asti.", "Shakki on kuin nukkumista, mutta istuen."]}),
	]
	BusyCat.group(pair, {"as": "chess"})
	here.put("stool", Vector2(0.0, 1.1))
	here.put("bench", Vector2(0.0, -1.6), Vector2(0.0, 0.0))
	here.put("flower_pot:4", Vector2(1.5, 1.2))
	here.finish()
