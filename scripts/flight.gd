extends RefCounted
## Flying the rocket to another planet. She sits inside, a countdown is
## shown, the rocket lifts off with flames and smoke, the screen fades to
## white, and the game is rebuilt on the other planet (planet 1 is home,
## planet 2 is the new one). The save remembers which planet she is on.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")


## Starts the trip. `rocket` is the rocket model standing on the ground;
## `to_planet` is 1 or 2.
static func launch(world: Node3D, rocket: Node3D, to_planet: int) -> void:
	var player: Node3D = world.player
	var seat := Build.pivot(rocket, Vector3(0.0, 1.6, 0.0))
	player.call("board", seat)
	player.get("girl").visible = false
	Game.set_ui_open(true)
	var tree := world.get_tree()
	for word in ["Kolme...", "Kaksi...", "Yksi...", "Lähtö!"]:
		Game.toast.emit(word)
		Sfx.play("blip" if word != "Lähtö!" else "whistle")
		await tree.create_timer(1.0).timeout

	# Flames and smoke under the rocket.
	var flame := Build.cylinder(rocket, 0.5, 0.0, 1.6, Mat.glow(Color("ffb050")), Vector3(0.0, -0.5, 0.0), Vector3.ZERO, 10)
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var smoke := CPUParticles3D.new()
	var puff := SphereMesh.new()
	puff.radius = 0.5
	puff.height = 1.0
	puff.radial_segments = 6
	puff.rings = 3
	smoke.mesh = puff
	smoke.material_override = Mat.pair(Pal.WHITE)
	smoke.amount = 40
	smoke.lifetime = 2.0
	smoke.local_coords = false
	smoke.direction = Vector3.DOWN
	smoke.spread = 25.0
	smoke.gravity = Vector3.ZERO
	smoke.initial_velocity_min = 1.0
	smoke.initial_velocity_max = 3.0
	smoke.position = Vector3(0.0, -0.6, 0.0)
	rocket.add_child(smoke)

	# Up and away, faster and faster.
	var up: Vector3 = rocket.global_position.normalized()
	var start: Vector3 = rocket.global_position
	var speed := 0.0
	var climbed := 0.0
	while climbed < 70.0:
		await tree.process_frame
		var delta: float = tree.root.get_process_delta_time()
		speed += 9.0 * delta
		climbed += speed * delta
		rocket.global_position = start + up * climbed
		flame.scale = Vector3.ONE * (0.9 + 0.2 * sin(climbed * 3.0))

	# Fade to white and wake up on the other planet.
	var screen := CanvasLayer.new()
	screen.layer = 30
	screen.custom_viewport = tree.root
	world.add_child(screen)
	var white := ColorRect.new()
	white.color = Pal.WHITE[0]
	white.size = Vector2(4000.0, 3000.0)
	white.modulate.a = 0.0
	screen.add_child(white)
	var fade := world.create_tween()
	fade.tween_property(white, "modulate:a", 1.0, 1.0)
	await fade.finished
	Game.extra["planet"] = to_planet
	Game.extra["just_flew"] = true
	Game.set_ui_open(false)
	Game.save_game()
	tree.reload_current_scene()
