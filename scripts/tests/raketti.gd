extends RefCounted
## A game saved before the home planet was built anew: the rocket was left where a shop, a house or a tree stands now.


func run(dev: Node, space: Node) -> void:
	var home: Node3D = space.home
	var rocket: Node3D = space.rocket
	var tree: SceneTree = dev.get_tree()
	Game.extra["rocket_fixed"] = true
	for metres: Vector2 in [Vector2(15.4, 1.3), Vector2(-11.9, -10.0), Vector2(0.0, -15.5), Vector2(27.0, -38.0), Vector2(30.0, 46.0), Vector2(-3.0, -60.0)]:
		var was: Vector3 = home.village(metres)
		Game.extra["rocket_at"] = [was.x, was.y, was.z]
		rocket.put_back()
		space._free_the_rocket()
		for i in 8:
			await tree.physics_frame
		var dir: Vector3 = rocket.global_position.normalized()
		var again: Vector3 = space.open_ground(dir, 1.2, 0.5)
		dev._check(again != Vector3.ZERO, "the rocket stands in the open, not in what is at %s now (%.0f m away)" % [metres, home.planet.arc(dir, was)])
		dev._check(home.planet.arc(dir, was) < 41.0 or home.planet.arc(dir, home.rocket_home()) < 1.0, "and not far from where it was left")
	var open: Vector3 = space.open_ground(home.village(Vector2(27.0, -20.0)), 2.6, 34.0)
	Game.extra["rocket_at"] = [open.x, open.y, open.z]
	rocket.put_back()
	space._free_the_rocket()
	for i in 8:
		await tree.physics_frame
	dev._check(home.planet.arc(rocket.global_position.normalized(), open) < 0.6, "in an open place it stays where it was left")
