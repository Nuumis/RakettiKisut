extends RefCounted
## Fishes for a long time in every water and prints what comes of it: seconds from the press to the
## fish in her arms, how many are rare, how soon she has seen all the common ones, how many coins ten
## minutes bring, and how fast the ranks come. Takes some minutes, so it is no part of tests.sh:
##
##     gd.sh test kalastus --test=long/kalastus            every water
##     WATERS=pond,lake CATCHES=20 HOW=child ROD=rod_good gd.sh test ...

const Angler := preload("res://scripts/tests/long/angler.gd")
const Facts := preload("res://scripts/fishing_facts.gd")
const Fisher := preload("res://scripts/fisher.gd")
const Mine := preload("res://scripts/tests/kalastus.gd")
## Which planet the waters are on.
const WATERS := {"pond": 1, "river": 1, "lake": 1, "forest": 1, "magic": 1, "night": 1, "sea": 4, "mars": 6, "jungle": 7}


func run(dev: Node, space: Node) -> void:
	var tree := dev.get_tree()
	var waters: Array = WATERS.keys() if OS.get_environment("WATERS") == "" else Array(OS.get_environment("WATERS").split(","))
	var many := int(OS.get_environment("CATCHES")) if OS.get_environment("CATCHES") != "" else 50
	var how := OS.get_environment("HOW") if OS.get_environment("HOW") != "" else "good"
	var rod := OS.get_environment("ROD") if OS.get_environment("ROD") != "" else "rod"
	if OS.get_environment("LEGENDS") != "":
		Mine.teach_legends()
	print("table: %d catches in each water, played by \"%s\" with %s" % [many, how, rod])
	print("table: %-8s %9s %7s %6s %6s %6s %6s %6s %7s %7s %6s %6s %6s %6s" % ["water", "to card", "most", "bite", "fight", "again", "missed", "uncom.", "rare", "golden", "finds", "common", "coins", "points"])
	for kind: String in waters:
		if space.planet_number() != int(WATERS[kind]):
			await dev._visit(space, int(WATERS[kind]))
		await _water(dev, space, tree, kind, many, how, rod)
	dev._check(true, "the table is there")


func _water(_dev: Node, space: Node, tree: SceneTree, kind: String, many: int, how: String, rod: String) -> void:
	seed(11)
	Game.counts.clear()
	Game.extra.clear()
	Game.extra["rocket_fixed"] = true
	Game.extra["story"] = 9
	Game.owned.clear()
	Game.add(rod)
	Game.coins = 0
	var fishing = space.fishing
	fishing.row = 0.0
	fishing._again = Vector3.ZERO
	if Angler.stand_by(space, kind) == Vector3.ZERO:
		print("table: %-8s no place to stand" % kind)
		return
	for k in 40:
		await tree.process_frame
	var one := Angler.new(tree, fishing, how)
	one.fast = 4
	var common := []
	for id: String in Facts.all():
		if (Facts.of(id)["waters"] as Dictionary).has(kind) and int(Facts.of(id)["rare"]) == 0:
			common.append(id)
	var seen := {}
	var all_common := -1
	var sum := {"seconds": 0.0, "bite": 0.0, "fight": 0.0, "all": 0.0}
	var most := 0.0
	var missed := 0
	var rares := [0, 0, 0, 0]
	var golden := 0
	var finds := 0
	var coins := 0.0
	var caught := 0
	for k in many:
		var told: Dictionary = await one.fish(120.0)
		var what: Dictionary = told["what"]
		if OS.get_environment("SAY") != "":
			print("cast: %.1f s, bite %.1f, fight %.1f, all %.1f, missed %d, %s %s  at %s" % [told["seconds"], told["bite"], told["fight"], told["all"], told["missed"], what.get("id", "-"), what.get("cm", 0), what.get("water", "")])
		if what.is_empty():
			missed += 1
			fishing.stop()
			continue
		caught += 1
		for part: String in sum:
			sum[part] += maxf(told[part], 0.0)
		most = maxf(most, told["seconds"])
		missed += int(told["missed"])
		if what.get("find", false):
			finds += 1
			coins += float(what["coins"])
			continue
		rares[int(what["rare"])] += 1
		golden += 1 if what["golden"] else 0
		if not what["keep"]:
			coins += Game._fish_price(what["id"], -float(what["cm"]) if what["golden"] else float(what["cm"]))
		seen[what["id"]] = int(seen.get(what["id"], 0)) + 1
		if all_common < 0 and common.all(func(id: String) -> bool: return seen.has(id)):
			all_common = k + 1
	var n := maxf(caught, 1.0)
	print("table: %-8s %7.1f s %5.1f s %4.1f s %4.1f s %4.1f s %6d %5.0f%% %6.0f%% %7d %6d %3d/%-2d %6.0f %6d   %s" % [kind, sum["seconds"] / n, most, sum["bite"] / n, sum["fight"] / n, sum["all"] / n, missed,
			100.0 * rares[1] / n, 100.0 * (rares[2] + rares[3]) / n, golden, finds, all_common, common.size(), coins / maxf(sum["all"], 1.0) * 600.0, Fisher.points(), seen])
