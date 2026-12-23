extends RefCounted
## What the scripts of the places lean on: poses of her own, things in her hand, the
## camera in a place of its own, and windows with a script of their own.


func run(dev: Node, space: Node) -> void:
	var player = space.player
	var girl = player.girl
	var tree: SceneTree = dev.get_tree()
	var hip: Node3D = girl.parts["leg_l"]
	girl.pose_as(func(_t: float, _girl: Node3D) -> Dictionary: return {"pose": [1.4, 1.4], "up": -0.2, "eyes": 1.0, "head": Vector3(0.3, 0.0, 0.0)})
	for i in 40:
		await tree.physics_frame
	dev._check(absf(hip.rotation.x - 1.4) < 0.05, "she takes a pose that is given to her (%.2f)" % hip.rotation.x)
	girl.pose_as(func(_t: float, _girl: Node3D) -> Dictionary: return {"pose": [0.2, 0.2]})
	for i in 40:
		await tree.physics_frame
	dev._check(absf(hip.rotation.x - 0.2) < 0.05, "and then another (%.2f)" % hip.rotation.x)
	girl.pose_as()
	for i in 40:
		await tree.physics_frame
	dev._check(absf(hip.rotation.x) < 0.1, "and goes back to standing (%.2f)" % hip.rotation.x)
	var spade := Node3D.new()
	girl.hold_thing(spade)
	dev._check(spade.is_inside_tree() and not girl._held_l.visible, "she can hold any thing, and what was in her hand is put away")
	girl.hold_thing(null)
	await tree.process_frame
	dev._check(girl._held_l.visible and not is_instance_valid(spade), "and lets go of it")
	var camera: Camera3D = player.rig.camera
	var was := camera.global_position
	var there: Vector3 = player.global_position + player.global_position.normalized() * 2.0 + player.global_basis.x * 3.0
	player.rig.show_from(func() -> Transform3D: return Transform3D(Basis(), there).looking_at(player.global_position, player.global_position.normalized()), 0.3)
	for i in 40:
		await tree.process_frame
	dev._check(camera.global_position.distance_to(there) < 0.05, "the camera goes to a place of its own (%.2f m away)" % camera.global_position.distance_to(there))
	player.rig.stop_showing(0.3)
	for i in 60:
		await tree.process_frame
	dev._check(camera.global_position.distance_to(was) < 0.4, "and comes back (%.2f m away)" % camera.global_position.distance_to(was))


## For pictures: --stage=hooks:sit puts her in a pose, so that it can be looked at from all sides.
func stage(dev: Node, space: Node, word: String) -> void:
	var girl = space.player.girl
	match word:
		"sit":
			girl.pose_as(func(_t: float, _girl: Node3D) -> Dictionary: return {"pose": [1.5, 1.4, 1.3, 1.2, 0.4, 0.5], "up": -0.22, "laugh": true})
		"spade":
			var spade := MeshInstance3D.new()
			spade.mesh = BoxMesh.new()
			spade.mesh.size = Vector3(0.05, 0.5, 0.05)
			girl.hold_thing(spade)
	await dev.get_tree().create_timer(0.4).timeout
