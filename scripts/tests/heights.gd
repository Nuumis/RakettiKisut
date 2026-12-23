extends RefCounted
## Writes down how high the ground of every planet is at the same thousand places, to
## compare two versions of the game with each other: --test=heights --out=FILE

func run(dev: Node, space: Node) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var all := {}
	for land: Node3D in space.lands:
		var planet: Node3D = land.planet
		var rows := []
		for i in 1000:
			var dir := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
			rows.append([snappedf(planet.height(dir), 0.0001), snappedf(minf(planet.bank_distance(dir), 20.0), 0.0001), snappedf(minf(planet.path_distance(dir), 20.0), 0.0001), planet.water_kind(dir)])
		all[String(land.name)] = rows
	var file := FileAccess.open(dev._args["out"], FileAccess.WRITE)
	file.store_string(JSON.stringify(all))
	print("heights written")
