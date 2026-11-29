extends "res://scripts/world.gd"
## The second planet, where the rocket lands. It is still quiet here: soft
## lilac ground, rocks, a few plants and mushrooms, a little pond, and the
## rocket for flying home. The story will continue here later.
##
## It is built with the same tools as the home planet (world.gd); only the
## parts that differ are written here.

const LANDING_AT := Vector2(0.0, -3.0)


func _ready() -> void:
	_build_planet_two()
	_build_light_and_sky()
	_build_landing()
	_build_wilds()
	_build_player()
	player.place(village(Vector2(0.0, 2.0)), village(LANDING_AT))
	_build_motes()
	var blaster: Node3D = load("res://scripts/blaster.gd").new()
	blaster.set("world", self)
	blaster.name = "Blaster"
	add_child(blaster)
	_say_hello_two.call_deferred()


func _say_hello_two() -> void:
	await get_tree().create_timer(1.2).timeout
	Game.toast.emit("Uusi planeetta! Täällä on vielä hiljaista...")


func _build_planet_two() -> void:
	planet = Planet.new()
	planet.name = "Planet"
	planet.flat_spots = [[planet.plaza_dir, 14.0]]
	planet.pond_dir = planet.plaza_to_dir(Vector2(9.0, 6.0))
	planet.pond_radius = 4.0
	add_child(planet)
	planet.set_paths([], [[planet.plaza_dir, 3.0]])
	# Lilac ground and pale paths instead of green grass.
	var ground: ShaderMaterial = planet.ground_material
	ground.set_shader_parameter("grass_lit", Color("c8b6e4"))
	ground.set_shader_parameter("grass_shade", Color("9f8bc4"))
	ground.set_shader_parameter("clover_lit", Color("d6c6ee"))
	ground.set_shader_parameter("clover_shade", Color("ab99cf"))
	planet.water_material.set_shader_parameter("water_lit", Color("6fb6d8"))
	planet.water_material.set_shader_parameter("water_shade", Color("4f90b4"))


func _build_landing() -> void:
	var rocket := Decor.rocket()
	stand(rocket, village(LANDING_AT), planet.plaza_dir)
	var spot := LaunchSpot.new()
	spot.world = self
	spot.rocket = rocket
	rocket.add_child(spot)


func _build_wilds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2222
	_sprinkle(220, rng, func() -> Node3D: return Decor.rock(rng), 5.0, 2.0, false)
	_sprinkle(140, rng, func() -> Node3D: return Decor.bush(rng), 7.0, 2.5, false)
	_sprinkle(80, rng, func() -> Node3D: return Decor.pine(rng), 12.0, 4.0, true)
	_sprinkle(120, rng, func() -> Node3D: return Decor.mushroom(), 4.0, 1.5, false)
	_tufts(_spots(4000, rng, 0.0, 1.0))


## □ at the rocket here: fly home.
class LaunchSpot extends Node3D:
	const Flight := preload("res://scripts/flight.gd")
	var world
	var rocket: Node3D

	func _ready() -> void:
		add_to_group("interactable")

	func reach_distance(from: Vector3) -> float:
		return from.distance_to(global_position) - 0.6

	func prompt() -> String:
		return "[E]  Lennä kotiin"

	func interact(_who: Node) -> void:
		Flight.launch(world, rocket, 1)
