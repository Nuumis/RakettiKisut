extends RefCounted
## The start of the game (--test=alku --slowly): the far planets are built piece by piece while she already plays. `--print`
## writes a sum of everything on every planet, to compare two ways of building them.


func run(dev: Node, space: Node) -> void:
	var tree := dev.get_tree()
	var last: Node = space.lands[space.lands.size() - 1]
	dev._check(space.home.built and not last.built, "she can play before the far planets are there")
	# She goes to one of them before its turn, and it is there at once.
	var early: Node = space.lands[7]
	space.finish(early)  # (its pieces are not measured)
	dev._check(early.built and early.quest != null and early.house != null, "a planet she needs at once is there at once")
	var frames := 0
	while not (last.built and last.has_meta(&"out")) and frames < 60 * 60:
		await tree.process_frame
		frames += 1
	var all := true
	for land: Node in space.lands:
		all = all and land.built and (land.visible or land.has_meta(&"out")) and land.planet != null and (land == space.home or land.quest != null)
	dev._check(all, "all of them are there after %d pictures, the longest piece took %.0f ms" % [frames, space.longest_piece / 1000.0])
	dev._check(not space.slowly, "and nothing is left waiting")
	space._change_planet(last)
	for i in 30:
		await tree.physics_frame
	dev._check(space.here == last and last.process_mode == Node.PROCESS_MODE_INHERIT, "she can go to the last one")


## What is on a planet, as one line of numbers.
static func sum(land: Node) -> String:
	var count := {}
	var all := [0.0, 0.0, 0]
	_add(land, count, all, land)
	return "%s nodes %d places %.2f turns %.2f" % [land.name, all[2], all[0], all[1]]


static func _add(node: Node, count: Dictionary, all: Array, land: Node) -> void:
	all[2] += 1
	if node is Node3D and node != land:
		var at: Transform3D = node.transform
		all[0] += absf(at.origin.x) + 2.0 * absf(at.origin.y) + 3.0 * absf(at.origin.z)
		all[1] += at.basis.x.x + 2.0 * at.basis.y.z + 3.0 * at.basis.z.y
	if node is MultiMeshInstance3D and node.multimesh != null:
		all[2] += node.multimesh.instance_count
	for child in node.get_children():
		_add(child, count, all, land)
