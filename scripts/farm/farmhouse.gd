extends RefCounted
## The yellow farmhouse of Hilla and Kaura: a tall roof of red tiles, a veranda along its front with a bench and a rocking
## chair, a dormer, flowers under its windows, firewood at its side and smoke from its chimney.

const Building := preload("res://scripts/building.gd")
const Pal := preload("res://scripts/pal.gd")

const WIDE := 5.2
const DEEP := 3.9
const LOW := 0.34
## How far out the veranda reaches.
const PORCH := 1.55


static func make() -> Node3D:
	var b := Building.new(23)
	b.room(WIDE, DEEP, LOW, 2.65)
	var red := [Color("b5503c"), Color("83352f")]
	var butter := [Color("f3d98f"), Color("cfa964")]
	var green := [Color("4f8a5b"), Color("2f5f48")]
	var way := b.hole("front", 0.35, LOW, 0.95, 1.6, 0.4)
	var big := b.hole("front", -1.45, 1.0, 1.05, 0.95)
	var small := b.hole("front", 1.75, 1.05, 0.75, 0.85)
	var sides := [b.hole("left", 0.0, 1.0, 1.0, 0.95), b.hole("right", 0.55, 1.0, 0.8, 0.95), b.hole("left", 0.0, 3.35, 0.7, 0.8, 1.0), b.hole("right", 0.0, 3.35, 0.7, 0.8, 1.0)]
	var behind := [b.hole("back", -1.35, 1.0, 0.9, 0.95), b.hole("back", 1.15, 1.0, 0.9, 0.95)]
	b.gable_roof(5.5, red, {"along": "x", "bell": 0.14, "sag": 0.13, "over": 0.4, "lace": true})
	b.foot()
	b.walls("clap", butter)
	b.door(way, green, Building.CORNER, {"half": true, "cut": "heart"})
	b.window(big, green, Building.CORNER, {"down": 2, "curtains": Pal.RED, "cat": 0.1})
	b.window(small, [], Building.CORNER, {"curtains": Pal.CREAM, "flowers": [0, 2]})
	b.window(sides[0], green, Building.CORNER, {"curtains": Pal.ROSE, "flowers": [1, 3]})
	b.window(sides[1], green, Building.CORNER, {"curtains": Pal.CREAM})
	b.window(sides[2], [], Building.CORNER, {"curtains": Pal.YELLOW})
	b.window(sides[3], [], Building.CORNER, {"curtains": Pal.YELLOW})
	b.window(behind[0], green, Building.CORNER, {"curtains": Pal.RED, "flowers": [2, 0]})
	b.window(behind[1], green, Building.CORNER, {"curtains": Pal.CREAM, "cat": 0.15})
	b.dormer("back", 0.1, 3.45, 0.0, 0.95, 0.9, butter, red, {})
	b.dormer("front", -0.2, 3.45, 0.0, 1.0, 0.95, butter, red, {})
	b.chimney(b.place(1.45, 0.0, 0.55), 6.1, 0.66)
	b.veranda("front", 0.0, WIDE - 0.1, PORCH, 2.62, red, {"gap": 1.35, "gap_at": 0.35, "drop": 0.55, "lanterns": [-1.4], "railing": Building.CORNER})
	b.part("right")
	b.firewood(b.on("right", -1.0), 1.3, 0.85)
	b.part("left")
	b.creeper(b.on("left"), [Vector2(-1.75, 0.0), Vector2(-1.65, 1.1), Vector2(-1.72, 2.2), Vector2(-1.2, 2.85)], 0.3, 22, 1)
	b.part("back")
	b.creeper(b.on("back"), [Vector2(-0.1, 0.0), Vector2(-0.18, 1.0), Vector2(0.0, 1.9), Vector2(-0.5, 2.5)], 0.32, 24, 1)
	b.greens(b.on("back", -1.6), 1.3, 0.36, [1, 3, 0], 0.36)
	b.greens(b.on("back", 1.35), 1.1, 0.36, [0, 2, 4], 0.36)
	b.part("front")
	b.greens(b.on("front", -2.15, 0.0, PORCH + 0.3), 0.85, 0.36, [0, 3, 1], 0.36)
	b.greens(b.on("front", 1.95, 0.0, PORCH + 0.3), 1.1, 0.36, [2, 4, 1], 0.36)
	return b.finish()


static func sample() -> Dictionary:
	return {"farmhouse": make()}
