extends RefCounted
## Small helpers for the things of the woods: a round hard middle, a pose for a moment, a look from beside.


static func solid(on: Node3D, radius: float, high: float) -> void:
	var body := StaticBody3D.new()
	body.collision_mask = 0
	var part := CollisionShape3D.new()
	part.shape = CylinderShape3D.new()
	part.shape.radius = radius
	part.shape.height = high
	part.position.y = high * 0.5 - 0.1
	body.add_child(part)
	on.add_child(body)


## A pose for a moment, unless she walks off or does something else.
static func gesture(who: Node3D, how: Callable, seconds: float) -> void:
	who.girl.pose_as(how, 0.15)
	var left := [seconds]
	while left[0] > 0.0 and is_instance_valid(who):
		await who.get_tree().physics_frame
		left[0] -= 1.0 / Engine.physics_ticks_per_second
		if who.velocity.length() > 1.0 or who.riding:
			break
	if is_instance_valid(who) and who.girl._posture == how:
		who.girl.pose_as()


## What she does with her back to us is seen from beside her, from `eye` toward `at` (places of the thing `on`), until
## `seconds` have gone or she walks off. It is always the side she turns less to.
static func look_on(who: Node3D, on: Node3D, eye: Vector3, at: Vector3, seconds: float) -> void:
	var s := 1.0 if on.to_local(who.global_position).x < 0.05 else -1.0
	var view := func() -> Transform3D:
		return Transform3D(Basis(), on.to_global(eye * Vector3(s, 1.0, 1.0))).looking_at(on.to_global(at * Vector3(s, 1.0, 1.0)), on.global_basis.y)
	who.rig.show_from(view, 0.7)
	var past := 0.0
	while past < seconds and is_instance_valid(on) and (past < 0.5 or who.velocity.length() < 0.6) and not who.riding:
		await who.get_tree().process_frame
		past += who.get_process_delta_time()
	if is_instance_valid(who) and who.rig._shot == view:
		who.rig.stop_showing(0.7)
