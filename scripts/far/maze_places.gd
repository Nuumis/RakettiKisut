extends "res://scripts/far/far_places.gd"
## The small places of the maze planet: a picnic in the garden, and small surprises at the ends of six blind passages (each
## lies in the end of its passage, behind the coin that is there): a cat that reads, a bird bath, a garden swing, drawings
## in chalk, balloons and a cat in a box, and skittles to play with.

const PICNIC_AT := Vector2(-16.5, 13.6)
## The blind passages, by the number of their cell in maze.gd, which are always the same.
const ENDS := {361: "_reader", 345: "_birds", 316: "_swing", 301: "_chalk", 299: "_balloons", 287: "_skittles"}


func corners() -> Array:
	var list: Array = [_picnic]
	for cell: int in ENDS:
		if cell in world.maze.dead_ends():
			list.append(_end.bind(cell))
	return list


func _picnic() -> void:
	var here := corner(world.village(PICNIC_AT), 3.0, world.village(Vector2(0.0, 6.0)))
	here.put("picnic", Vector2(0.0, 0.3), Vector2(0.0, -4.0), {"solid": false})
	var cats := [
		here.cat(Vector2(-1.5, 0.3), Vector2(0.0, 0.3), {"name": "Piirakka", "coat": {"build": "round", "fur": Pal.GREY, "belly": Pal.WHITE, "bib": 1.0}, "gear": "bow_rose", "work": "drink", "also": ["wave"],
				"lines": ["Istu alas! Kakkua on vielä.", "Eksyin eilen sokkeloon. Löysin sieltä keinun."]}),
		here.cat(Vector2(1.55, 0.2), Vector2(0.0, 0.3), {"coat": {"build": "slim", "fur": Pal.WHITE, "belly": Pal.WHITE, "patches": [Pal.GINGER, Pal.DARK, Pal.GINGER]}, "work": "bubbles", "also": ["sit", "drink"]}),
	]
	BusyCat.group(cats, {"as": "company"})
	here.put("ball", Vector2(-1.2, -1.6), Vector2.ZERO, {"rolls": true})
	here.put("flower_bucket", Vector2(1.8, 1.5))
	here.finish()


## The end of a blind passage. Its front is the way out of it, and the middle of the corner is in the end of the passage.
func _end(cell: int) -> void:
	var maze: RefCounted = world.maze
	var middle: Vector3 = maze.place(cell)
	var out := middle
	for wall: Dictionary in maze._of_cell[cell]:
		if wall["open"]:
			out = maze.place(maze.other(wall, cell))
	var planet: Node3D = world.planet
	var frame: Basis = planet.upright_basis(middle, out)
	# (Only as far back as the hedges let: from the middle to the end it is about half the length of the cell.)
	var back := 1.5
	while back > 0.2 and not maze.in_passage((middle + frame.z * back / float(planet.ground_radius)).normalized(), 1.0):
		back -= 0.1
	var here := corner((middle + frame.z * back / float(planet.ground_radius)).normalized(), 1.6, middle)
	call(ENDS[cell], here)
	here.finish()


func _reader(here: Nook) -> void:
	here.put("bench", Vector2(0.45, 0.35), Vector2(0.45, -4.0))
	here.cat(Vector2(-0.85, 0.1), Vector2(-0.4, -4.0), {"name": "Kirjanen", "coat": {"build": "fluffy", "fur": Pal.CREAM, "belly": Pal.WHITE, "ears": Pal.WOOD, "mask": Pal.WOOD}, "work": "read", "also": ["loaf"],
			"lines": ["Täällä on ihanan hiljaista. Kukaan ei löydä minua. Paitsi sinä!", "Tämä kirja kertoo ulospääsystä. En ole vielä lukenut loppua."]})


func _birds(here: Nook) -> void:
	here.put("bird_bath", Vector2(0.0, 0.3), Vector2(0.0, -4.0))
	here.put("flower_pot:1", Vector2(-0.9, 0.5))
	here.put("flower_pot:2", Vector2(0.9, 0.5))
	here.put("birdhouse:post", Vector2(-0.5, 1.0), Vector2(0.0, -4.0))


func _swing(here: Nook) -> void:
	here.put("swing_seat", Vector2(0.0, 0.3), Vector2(0.0, -4.0))


func _chalk(here: Nook) -> void:
	for one: Array in [["cat", Vector2(-0.5, 0.4)], ["sun", Vector2(0.75, 0.7)], ["rocket", Vector2(0.7, -0.9)]]:
		here.add_child(Props.Chalk.on_ground(world, one[0], here.at(one[1]), here.at(one[1] + Vector2(0.0, 3.0)), 1.0))
	here.cat(Vector2(-0.75, 1.15), Vector2(-0.4, -1.0), {"name": "Liitu", "coat": {"build": "kitten", "fur": Pal.WHITE, "belly": Pal.WHITE, "patches": [Pal.ROSE, Pal.DENIM, Pal.YELLOW]}, "work": "", "also": ["wash", "wave"],
			"lines": ["Piirsin auringon, jotta täällä on lämmin.", "Tuo on raketti. Se on sinun!"]})


func _balloons(here: Nook) -> void:
	here.put("balloons", Vector2(-0.7, 0.4), Vector2(0.0, -4.0))
	here.cat(Vector2(0.5, 0.3), Vector2(0.2, -4.0), {"coat": {"build": "round", "fur": Pal.GINGER, "belly": Pal.WHITE}, "work": "box", "also": ["sleep"], "every": Vector2(40, 80)})


func _skittles(here: Nook) -> void:
	here.stand(Props.make("skittles", {}, {"rolls": true}), Vector2(0.0, 0.0), Vector2(0.0, -4.0))
