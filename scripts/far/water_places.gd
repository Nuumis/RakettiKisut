extends "res://scripts/far/far_places.gd"
## The small places of the water planet: a corner of the lawn above the beach with parasols, a hammock, cats that lie in
## the sun, a sand castle and a big shell in which one hears the sea; and a little band.

const BEACH_AT := Vector2(-10.6, 3.7)
const BAND_AT := Vector2(-3.7, 4.3)

var shell: Spot
var _listens := 0.0


func corners() -> Array:
	return [_beach, _band]


func _beach() -> void:
	var here := corner(world.village(BEACH_AT), 3.4, world.village(Vector2(-22.0, 4.0)))
	here.put("hammock", Vector2(0.4, 2.3), Vector2(0.4, -3.0))
	here.put("parasol", Vector2(-1.5, 0.3))
	here.put("towel", Vector2(-1.9, 0.1), Vector2(-1.9, -4.0), {"rests": false, "solid": false})
	here.cat(Vector2(-1.9, 0.0), Vector2(-1.9, -4.0), {"name": "Löhö", "coat": {"build": "round", "fur": Pal.GINGER, "belly": Pal.WHITE, "bib": 1.0}, "work": "lounge", "lies": 0.0,
			"lines": ["Olen lomalla. Olen aina lomalla.", "Aurinko on paras silittäjä."]})
	here.put("towel", Vector2(-0.9, 0.2), Vector2(-0.9, -4.0), {"colors": {"one": Pal.ROSE, "three": Pal.LEAF}})
	here.put("beach_ball", Vector2(1.1, -0.9), Vector2.ZERO, {"rolls": true})
	here.put("sand_castle", Vector2(1.9, 0.2), Vector2(1.0, -4.0))
	here.cat(Vector2(1.3, 0.9), Vector2(1.8, 0.2), {"coat": {"build": "kitten", "fur": Pal.CREAM, "belly": Pal.WHITE, "ears": Pal.WOOD}, "work": "dig", "also": ["sit"]})
	# The big shell.
	var conch := Node3D.new()
	Build.rope(conch, [Vector3(0.0, 0.10, 0.12), Vector3(0.05, 0.13, 0.04), Vector3(0.0, 0.15, -0.05), Vector3(-0.04, 0.13, -0.16)], [0.03, 0.10, 0.13, 0.05], Mat.pair([Color("f6c3a6"), Color("d18f7c")]), 12, 4)
	Build.sphere(conch, 0.09, Mat.pair([Color("fff0dc"), Color("eebfae")]), Vector3(0.05, 0.15, -0.09), Vector3(0.8, 1.0, 1.0), 10)
	for k in 4:
		Build.torus(conch, 0.028 + 0.022 * k, 0.045 + 0.024 * k, Mat.pair([Color("e59c84"), Color("b8705f")]), Vector3(0.012 * k, 0.105 + 0.011 * k, 0.11 - 0.04 * k), Vector3(90.0, 0.0, 0.0))
	Build.melt(conch)
	here.model(conch, Vector2(-0.2, -1.6), Vector2(-3.0, -2.0), 0.0)
	shell = here.button("Kuuntele", Vector2(-0.2, -1.6), _listen, 1.3)
	shell.may = func() -> bool: return _listens <= 0.0
	here.finish()


## She holds her head to it and hears the waves.
func _listen() -> void:
	var her: Node3D = world.player
	_listens = 4.0
	her.face_toward((shell.global_position - world.global_position as Vector3).normalized())
	var how := func(seconds: float, _girl: Node3D) -> Dictionary:
		var k := smoothstep(0.0, 0.5, seconds) * smoothstep(3.8, 3.3, seconds)
		var pose: Array = [null, null, null, null, null, null, null, null, null, null, null, null]
		pose[11] = -0.55 * k
		return {"pose": pose, "head": Vector3(-0.10 * k, 0.0, -0.42 * k), "ears": k * (0.5 + 0.5 * sin(seconds * 3.0)), "eyes": 1.0 if k > 0.8 else 0.0}
	her.girl.pose_as(how, 0.2)
	for k in 3:
		Sfx.play("whoosh", -9.0, 0.42 + 0.05 * k)
		await get_tree().create_timer(1.25).timeout
	if is_instance_valid(her) and her.girl._posture == how:
		her.girl.pose_as(Callable(), 0.25)


func _process(delta: float) -> void:
	super(delta)
	_listens = maxf(0.0, _listens - delta)


func _band() -> void:
	var here := corner(world.village(BAND_AT), 2.2, world.village(Vector2(0.4, 8.0)))
	var cats := [
		here.cat(Vector2(-0.75, 0.5), Vector2(-0.4, -4.0), {"name": "Merri", "coat": {"build": "slim", "fur": Pal.WHITE, "belly": Pal.WHITE, "gear": "sailor"}, "work": "accordion", "lines": ["Tämä laulu kertoo merestä. Ja kalasta.", "Saa tanssia!"]}),
		here.cat(Vector2(0.45, 0.6), Vector2(0.2, -4.0), {"coat": {"build": "fluffy", "fur": Pal.DENIM, "belly": Pal.WHITE}, "work": "fiddle"}),
	]
	BusyCat.group(cats, {"as": "band"})
	here.put("barrel", Vector2(1.45, 0.75))
	here.put("crate:fish", Vector2(-1.7, 0.8))
	here.finish()
