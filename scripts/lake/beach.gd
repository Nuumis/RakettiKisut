extends Node3D
## The beach of the lake, where the road from the village ends: towels and parasols, deck chairs, a high chair with the lifeguard
## Majakka, an ice box with free ice creams, a striped hut where she changes into her swimming things and back, a sand castle
## to build (the sandpit of the playground does it), a ball in the water's edge, and dunes with long grass.

const Pal := preload("res://scripts/pal.gd")
const Props := preload("res://scripts/props.gd")
const Nature := preload("res://scripts/nature.gd")
const BusyCat := preload("res://scripts/busy_cat.gd")
const Cast := preload("res://scripts/cat_cast.gd")
const Clay := preload("res://scripts/clay.gd")
const Hut := preload("res://scripts/lake/hut.gd")
const IceBox := preload("res://scripts/lake/ice_box.gd")
const Shells := preload("res://scripts/lake/shells.gd")
const Chips := preload("res://scripts/lake/chips.gd")
const Sandpit := preload("res://scripts/playground/sandpit.gd")

## Where things are: degrees round the lake (0 east, 90 south, 180 west) and metres from its middle. The road comes
## down at 217: from there she sees the water, so nothing high stands between 203 and 225.
const CHAIR := [231.0, 14.0]
const HUT := [243.0, 18.3]
const BOX := [228.5, 17.7]
const CASTLE := [208.5, 14.6]

var world
var side: Node3D             # lake_side.gd
var shells: Shells
var chips: Chips
var guard: Node3D  # Majakka


func build(plants: Node3D, rng: RandomNumberGenerator) -> void:
	var at: Callable = side.shore
	var out: Vector3 = world.village(world.LAKE_AT)
	var set_out := Props.start(world)
	# The lifeguard, seen from the road against the water.
	var chair := set_out.put("lake_guard_chair", at.call(CHAIR[0], CHAIR[1]), out)
	var seat := Node3D.new()
	seat.position = Clay.mark("prop_lake_guard_chair", "cat")
	chair.add_child(seat)
	side.later(_guard.bind(seat))
	# Three little camps on the sand, each with its own colours.
	set_out.put("beach_spot", at.call(200.5, 15.2), out, {"turn": 8.0})
	set_out.put("deck_chair", at.call(189.0, 15.0), out, {"turn": -14.0, "colors": {"cloth": Pal.YELLOW}})
	set_out.put("deck_chair", at.call(193.6, 15.1), out, {"turn": 12.0})
	set_out.put("parasol", at.call(191.3, 15.9), out, {"colors": {"one": Pal.LEAF, "two": Pal.WHITE}})
	var table := set_out.put("cafe_table", at.call(191.2, 14.6), out, {"size": 0.78})
	chips = Chips.new()
	chips.world = world
	table.add_child(chips)
	chips.position = Vector3(-0.13, 0.533, 0.0)
	chips.scale = Vector3.ONE / 0.78 * 1.15
	chips.build()
	set_out.put("blanket:striped", at.call(206.0, 17.4), out, {"turn": 24.0})
	set_out.put("picnic_basket:open", at.call(203.2, 17.9), out, {"turn": -20.0, "solid": false})
	set_out.put("sand_toys", at.call(204.6, 13.5), out, {"turn": 60.0, "solid": false})
	set_out.put("surfboards", at.call(236.5, 17.9), out, {"turn": 4.0})
	set_out.put("towel:rolled", at.call(233.3, 14.9), out, {"turn": 60.0, "solid": false})
	set_out.finish()
	# Somebody naps on a towel, and a kitten looks at what the waves bring.
	world.note_thing(at.call(196.5, 13.7), 0.5)
	side.later(_kitten)
	var ball := Props.make("beach_ball", {}, {"rolls": true})
	world.stand(ball, at.call(222.5, 13.9), out)
	var hut := Hut.new()
	hut.world = world
	world.stand(hut, at.call(HUT[0], HUT[1]), at.call(214.0, 14.0))
	hut.build()
	var box := IceBox.new()
	box.world = world
	world.stand(box, at.call(BOX[0], BOX[1]), at.call(216.0, 15.5))
	box.build()
	# A flat place for building in the sand, wet from the water. (Its floor is the ground itself.)
	var pit := Sandpit.new()
	pit.world = world
	pit.place = "beach"
	world.stand(pit, at.call(CASTLE[0], CASTLE[1]), out)
	pit.position -= pit.position.normalized() * (Sandpit.FLOOR + 0.01)
	world.note_thing(at.call(CASTLE[0], CASTLE[1]), 1.3)
	# Dunes: long grass behind the sand in a few thick groups, driftwood, and stones where the beach ends.
	for clump: Array in [[186.0, 17.6, 1.5], [196.0, 18.2, 1.7], [211.0, 19.6, 0.9], [235.0, 19.8, 1.4], [250.0, 17.0, 1.0]]:
		Nature.drift(world, plants, at.call(clump[0], clump[1]), clump[2], {"grass_tall": 6, "hay": 3, "harebell": 1, "heather": 1}, rng)
	Nature.put(plants, "driftwood", at.call(185.0, 14.2), rng, {"turn": 1.0})
	for stone: Array in [[180.5, 13.3, 1.1], [179.0, 13.9, 0.7], [239.0, 13.2, 0.6], [186.8, 13.0, 0.5]]:
		Nature.put(plants, "stone", at.call(stone[0], stone[1]), rng, {"size": stone[2]})
	shells = Shells.new()
	shells.world = world
	shells.side = side
	add_child(shells)
	shells.build()


func _guard(seat: Node3D) -> void:
	guard = BusyCat.place(world, Vector3.ZERO, Vector3.ZERO, {"name": "Majakka", "seat": seat, "gear": "visor_red,shades_yellow,whistle", "size": 1.05, "also": ["wave", "sit", "wash"], "pet": false,
			"coat": {"build": "cat", "fur": Pal.GINGER, "belly": Pal.CREAM, "socks": Pal.WHITE, "stripes": Cast.TABBY, "bib": 0.7},
			"lines": ["Vesi on lämmintä. Kokeilin tassulla!", "Hyppytornista saa hypätä niin monta kertaa kuin haluaa.", "Minä katson, että kaikilla on kivaa.", "Voltti ilmassa ja sitten molskis!"]})


func _kitten() -> void:
	BusyCat.place(world, side.shore(196.5, 13.0), side.shore(196.5, 6.0), {"work": "fish", "also": ["sit", "wash", "loaf"], "gear": "sailor", "size": 0.85, "coat": {"build": "kitten"}})
