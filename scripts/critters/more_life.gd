extends RefCounted
## The animals of area elaimet2 that the planets get besides their old herds. Each planet calls it once, right before it
## adds its Wildlife:   MoreLife.add(life, self, "water")
##
## At home an animal that a place has added itself (world.herds) is not added a second time.

## For each planet: [the animal, how many, their coats, where (x to the right, y toward the viewer from the plaza), how wide].
## Without a place they live anywhere.
const HERDS := {
	"home": [["dragonfly", 3, [0, 1], Vector2(25.0, 9.0), 4.5], ["bumblebee", 3, [0], Vector2(-4.0, 3.0), 12.0],
			["caterpillar", 3, [0, 1], Vector2(-20.0, 20.0), 6.0], ["newt", 2, [0, 1], Vector2(-1.0, -74.0), 2.0],
			["otter", 2, [0, 1], Vector2(25.0, 53.0), 4.0], ["beaver", 1, [0], Vector2(8.5, -64.5), 3.0], ["heron", 1, [0], Vector2(-31.5, 60.0), 2.5]],
	"mushroom": [["caterpillar", 6, [2, 0, 1]], ["newt", 3, [2, 0]]],
	"ring": [["seal", 1, [1], Vector2(22.5, -12.0), 2.0]],
	"water": [["gull", 3, [0], Vector2(7.0, 1.5), 6.0], ["gull", 2, [0], Vector2(8.5, -8.5), 4.0], ["seal", 1, [1], Vector2(-11.8, 9.6), 1.6]],
	"sakura": [["dragonfly", 3, [2], Vector2(13.0, 8.0), 4.0], ["caterpillar", 3, [2]]],
	"mars": [["newt", 3, [2], Vector2(25.0, -17.0), 5.0], ["dragonfly", 3, [2], Vector2(25.0, -17.0), 5.0]],
	"jungle": [["dragonfly", 4, [0, 1], Vector2(-24.0, -20.0), 6.0], ["newt", 3, [0, 1], Vector2(-14.0, -21.0), 3.0],
			["caterpillar", 5, [0, 1, 2]], ["otter", 2, [1], Vector2(-24.0, -20.0), 4.0]],
	"maze": [["bumblebee", 4, [0], Vector2(0.0, -6.0), 12.0], ["dragonfly", 2, [0], Vector2(15.5, 4.0), 3.0], ["caterpillar", 3, [0, 1]]],
	"winter": [["seal", 2, [0, 1], Vector2(0.0, 0.0), 3.0]],
}


## `place`: what turns a Vector2 into a direction, if it is not the planet's village(). `at`: added to every place.
static func add(life: Node, world: Node, planet: String, place := Callable(), at := Vector2.ZERO) -> void:
	var placed: Array = world.herds.map(func(h: Array) -> String: return h[0]) if "herds" in world else []
	for herd: Array in HERDS[planet]:
		if placed.has(herd[0]):  # (a place has its own already)
			continue
		var home := Vector3.ZERO
		if herd.size() > 3:
			home = place.call(herd[3] + at) if place.is_valid() else world.village(herd[3] + at)
		life.add_herd(herd[0], herd[1], herd[2], home, herd[4] if herd.size() > 4 else 4.0)
