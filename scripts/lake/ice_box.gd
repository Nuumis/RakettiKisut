extends Node3D
## A blue ice box on the beach. □: she lifts its lid, cold mist rolls out, and she has an ice cream in her hand and eats it.
## They cost nothing. It gives another when that is eaten.

const Props := preload("res://scripts/props.gd")
const Clay := preload("res://scripts/clay.gd")
const Eating := preload("res://scripts/eating.gd")
const Puffs := preload("res://scripts/puffs.gd")
const KINDS := ["ice_cream", "ice_cream_strawberry", "ice_cream_blueberry"]

var world

var _lid: Node3D
var _open := 0.0
var _opening := 0.0
var _since := 9.0
var _next := 0


func build() -> void:
	add_to_group("interactable")
	add_child(Props.make("lake_icebox"))
	_lid = Props.make("lake_icebox_lid")
	_lid.position = Clay.mark("prop_lake_icebox", "hinge")
	add_child(_lid)
	var shade := Props.make("parasol", {"one": preload("res://scripts/pal.gd").DENIM, "two": preload("res://scripts/pal.gd").WHITE})
	shade.position = Vector3(0.62, 0.0, 0.30)
	add_child(shade)
	world.horizon.watch(self, position.normalized(), 1.2, 1.9)
	set_process(false)


func reach_distance(from: Vector3) -> float:
	return from.distance_to(global_position) - 0.2 if _since > 2.2 and not world.player.has_node(^"Eating") else INF


func prompt() -> String:
	return "[E]  Ota jäätelö"


func interact(who: Node) -> void:
	_since = 0.0
	set_process(true)
	who.face_toward(global_position.normalized())
	Sfx.play("wood", -12.0, 1.3)
	var up := global_basis.y
	for k in 5:
		Puffs.one(world, to_global(Vector3(-0.25 + 0.12 * k, 0.50, -0.05)), up * randf_range(0.25, 0.5) - global_basis.z * randf_range(0.1, 0.3), randf_range(0.05, 0.09))
	var id: String = KINDS[_next % KINDS.size()]
	_next += 1
	await get_tree().create_timer(0.45).timeout
	if is_instance_valid(who) and not who.riding and who.global_position.distance_to(global_position) < 3.0:
		Eating.start(who, id)


func _process(delta: float) -> void:
	_since += delta
	var to := 1.25 if _since < 0.95 else 0.0
	_opening += ((to - _open) * 120.0 - _opening * 13.0) * delta
	_open += _opening * delta
	if _open < 0.0:
		_open = 0.0
		if _opening < -1.5:
			Sfx.play("wood", -12.0, 0.95)
		_opening *= -0.25
	_lid.rotation.x = _open
	if _since > 2.3 and absf(_opening) < 0.02:
		_lid.rotation.x = 0.0
		set_process(false)
