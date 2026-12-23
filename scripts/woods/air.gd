extends Node
## The air of each forest: walk in among the trees and the sky, the light and the haze between the trunks slowly become the
## wood's own; walk out and they are as before. Under the spruces it is green and a little darker, in the birch grove light
## as lemonade, in the magic forest violet. It costs nothing to draw: only the colours of the planet change (world.gd `sky`,
## `day_tint`, `dusk_tint`), and space.gd and looks.gd go by them.

## (The magic pond, a little way from its forest, has the same air, and so has the ground between them.)
const ALSO := {"MAGIC_AT": [[Vector2(-58.0, -17.0), 8.0, 14.0], [Vector2(-53.0, -30.0), 7.0, 14.0]]}
## wood -> [how far from its middle it is all there, how far out it begins, day tint, dusk tint, colours of the sky]
const AIRS := {
	"SPRUCES_AT": [13.0, 21.0, Vector3(0.88, 0.95, 0.88), Vector3(0.88, 0.90, 0.80), {
			"day_horizon": Color("dbe8c2"), "day_zenith": Color("a9c99c"), "cloud_day": Color("e9f0c6"), "cloud_day_under": Color("c6dcae"),
			"dusk_horizon": Color("d5dcae"), "dusk_zenith": Color("86ab90"), "cloud_dusk": Color("e6e7ba")}],
	"BIRCHES_AT": [10.0, 18.0, Vector3(1.0, 1.0, 0.95), Vector3(1.0, 0.92, 0.80), {
			"day_horizon": Color("f7f6cd"), "day_zenith": Color("dcebb9"), "cloud_day": Color("fffde6"), "cloud_day_under": Color("e6efc4"),
			"dusk_horizon": Color("f6dc9c"), "dusk_zenith": Color("b9cf9a"), "cloud_dusk": Color("fdf0c4")}],
	"MAGIC_AT": [11.0, 20.0, Vector3(0.88, 0.85, 1.0), Vector3(0.84, 0.80, 0.98), {
			"day_horizon": Color("f6c9cf"), "day_zenith": Color("8f86cf"), "cloud_day": Color("f3d3e6"), "cloud_day_under": Color("c9b2e2"),
			"dusk_horizon": Color("f2b3bd"), "dusk_zenith": Color("4b479c"), "cloud_dusk": Color("eec0e0"),
			"night_horizon": Color("4d3a78"), "night_zenith": Color("241c48"), "cloud_night": Color("6b549a")}],
}

## Somebody far off among the trees: wood -> [sound, how loud, how many times at most, seconds between].
const VOICES := {"SPRUCES_AT": [["metsat_tit", -17.0, 2, 1.7], ["metsat_owl", -21.0, 1, 1.0], ["metsat_tit", -20.0, 1, 1.0]], "BIRCHES_AT": [["metsat_cuckoo", -16.0, 6, 1.15], ["metsat_tit", -18.0, 2, 1.5]],
		"MAGIC_AT": [["metsat_glass", -18.0, 3, 0.8]]}
const GLASS := [0.75, 0.84, 1.0, 1.125, 1.26]

var world
var _call_in := 7.0

var _usual := {}
var _usual_day: Vector3
var _usual_dusk: Vector3
var _much := {}     # wood -> how much of its air there is now
var _dirs := {}
var _changed := false


func _ready() -> void:
	name = "WoodAir"
	_usual = world.sky.duplicate()
	_usual_day = world.day_tint
	_usual_dusk = world.dusk_tint
	for wood: String in AIRS:
		_much[wood] = 0.0
		_dirs[wood] = world.village(world.get(wood))


func _process(delta: float) -> void:
	var player: Node3D = world.player
	if player == null:
		return
	var here: bool = world.space.here == world and not player.indoors
	var at: Vector3 = player.global_position - world.global_position
	var high: float = at.length() - float(world.planet.ground_radius)
	var any := false
	for wood: String in AIRS:
		var wanted := 0.0
		if here and high < 30.0:
			var off: float = world.planet.arc(at.normalized(), _dirs[wood])
			var near := 1.0 - smoothstep(AIRS[wood][0], AIRS[wood][1], off)
			for spot: Array in ALSO.get(wood, []):
				near = maxf(near, 1.0 - smoothstep(spot[1], spot[2], world.planet.arc(at.normalized(), world.village(spot[0]))))
			wanted = near * (1.0 - smoothstep(14.0, 28.0, high))
		var much: float = lerpf(_much[wood], wanted, 1.0 - exp(-2.0 * delta))
		_much[wood] = much if much > 0.002 or wanted > 0.0 else 0.0
		any = any or _much[wood] > 0.0
	if not any and not _changed:
		return
	_changed = any
	var day := _usual_day
	var dusk := _usual_dusk
	var sky := _usual.duplicate()
	for wood: String in AIRS:
		var k: float = _much[wood]
		if k > 0.0:
			day = day.lerp(AIRS[wood][2], k)
			dusk = dusk.lerp(AIRS[wood][3], k)
			for part: String in AIRS[wood][4]:
				sky[part] = (sky[part] as Color).lerp(AIRS[wood][4][part], k)
	world.day_tint = day
	world.dusk_tint = dusk
	for part: String in sky:
		if world.sky[part] != sky[part]:
			world.sky[part] = sky[part]
			if here:
				world.space._sky.set_shader_parameter(part, sky[part])


	if here:
		_call(delta)


## Every now and then, from far away. It is quiet in between: that is what a wood sounds like.
func _call(delta: float) -> void:
	_call_in -= delta
	if _call_in > 0.0 or Game.ui_open:
		return
	_call_in = randf_range(14.0, 34.0)
	for wood: String in _much:
		if _much[wood] > 0.75:
			var one: Array = VOICES[wood][randi() % VOICES[wood].size()]
			var pitch := randf_range(0.96, 1.04)
			for k in randi_range(1, one[2]):
				Sfx.paws(one[0], one[1] + randf_range(-1.5, 1.0), GLASS[randi() % GLASS.size()] if one[0] == "metsat_glass" else pitch)
				await get_tree().create_timer(one[3]).timeout
				if _much[wood] < 0.5:
					return


## Pictures: it is there at once.
func settle() -> void:
	for k in 40:
		_process(0.1)
