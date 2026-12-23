extends MeshInstance3D
## A planet as it is seen from another one: everything big on it and its ground in one draw (models/far/, made by
## far_maker.gd with --fars), instead of the hundred or so of the real one. space.gd has one for each planet and shows
## either it or the real planet; the change between the two happens far out in space, a dot at a time (`give_way`).

const FOLDER := "res://models/far/"

## The planet it stands for.
var land: Node3D
## True while the real planet should be drawn.
var real := false
## 1: only this is drawn, 0: only the real planet.
var here := 1.0


## The one of `of`, or null if none has been made.
static func of_land(of: Node3D) -> MeshInstance3D:
	if not ResourceLoader.exists(file_of(of.name)):
		return null
	var it := new()
	it.land = of
	it.name = String(of.name) + "Far"
	it.mesh = load(file_of(of.name))
	it.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	it.position = of.position
	return it


static func file_of(land_name: String) -> String:
	return FOLDER + land_name.to_snake_case() + ".res"


## Goes on with the change between the two; true when it is over. (`at_once` when nobody sees it.)
func give_way(delta: float, at_once := false) -> bool:
	var aim := 0.0 if real else 1.0
	here = aim if at_once else move_toward(here, aim, delta / 0.9)
	visible = here > 0.0
	(mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter(&"here", here)
	return here == aim
