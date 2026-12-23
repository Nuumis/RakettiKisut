extends RefCounted
## She runs and jumps about in and round every shop and cottage without any sense, as a small child does: she must never
## get wedged somewhere she cannot walk out of, nor fall through a floor. (--seed=N: she does it differently.)

const Talot := preload("res://scripts/tests/talot.gd")
const ShopHouse := preload("res://scripts/shop_house.gd")

var talot := Talot.new()
var dev: Node
var girl: CharacterBody3D


func run(the_dev: Node, space: Node) -> void:
	dev = the_dev
	girl = space.player
	talot.dev = dev
	talot.space = space
	talot.girl = girl
	var seed_number := int(dev._args.get("seed", "1"))
	for kind: String in space.here.shops:
		var shop: Node3D = space.here.shops[kind]
		if shop is ShopHouse:
			await _wander(space, shop, kind, 55, 6.0, shop.spots[0] + Vector3(0.0, 0.1, 0.0), seed_number)
	await talot.stage(dev, space, "cottages")
	for it in space.here.get_children():
		if it.is_in_group("keep_clear") and it.get_script() == null and it.has_node("Outside"):
			await _wander(space, it, "a cottage", 16, 3.6, Vector3(0.0, 0.1, -3.6), seed_number)


## `tries` times toward some place within `reach` metres of `house`, sometimes with a jump. `from`: where she begins.
func _wander(space: Node, house: Node3D, what: String, tries: int, reach: float, from: Vector3, seed_number: int) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_number * 7
	var middle := Vector3(0.0, 0.8, 0.0)
	Talot.put_in(space, house, from, middle)
	await talot._wait(0.3)
	var still := 0
	var stuck := []
	var lost := []
	for n in tries:
		var was := house.to_local(girl.global_position)
		if dice.randf() < 0.35:
			dev._press("jump")
		await talot._walk(house, Vector3(dice.randf_range(-reach, reach), 0.0, dice.randf_range(-reach, reach)), 0.9, dice.randf() < 0.6, 0.3)
		var now := house.to_local(girl.global_position)
		still = still + 1 if now.distance_to(was) < 0.12 else 0
		if still >= 3:
			# She stands against something. Can she get away from it?
			var farthest := 0.0
			for i in 8:
				var here := house.to_local(girl.global_position)
				await talot._walk(house, here + Vector3(sin(i * PI / 4.0), 0.0, cos(i * PI / 4.0)) * 3.0, 0.5, false, 0.2)
				farthest = maxf(farthest, house.to_local(girl.global_position).distance_to(here))
				if farthest > 0.5:
					break
			if farthest < 0.5:
				stuck.append("%.2f, %.2f, %.2f" % [now.x, now.y, now.z])
			still = 0
		if now.y < -1.2:
			lost.append("%.2f, %.2f, %.2f" % [now.x, now.y, now.z])
		if stuck.size() > 0 or lost.size() > 0 or Vector2(now.x, now.z).length() > reach * 1.6 or n % 28 == 27:
			Talot.put_in(space, house, from, middle)
			await talot._wait(0.2)
	dev._check(stuck.is_empty(), "%s: she never gets stuck %s" % [what, stuck])
	dev._check(lost.is_empty(), "%s: she never falls through the floor %s" % [what, lost])
