extends "res://scripts/props/rest.gd"
## A log by the campfire. She sits down; □ takes a stick and she holds a sausage (or a marshmallow, by turns) over the fire. It
## goes golden, then brown, then black. With a raw fish in her bag that is offered too, by turns: it never burns, and goes back into
## the bag cooked. □ takes it away: golden is just right and everybody is glad, a black one makes them all laugh.
## A jump, or the stick, and she gets up.

const Props := preload("res://scripts/props.gd")
const Paint := preload("res://scripts/props/paint.gd")
const Eating := preload("res://scripts/eating.gd")
const FishModels := preload("res://scripts/fish_models.gd")
const Puffs := preload("res://scripts/puffs.gd")

const FOODS := [["sausage", "[E]  Paista makkara"], ["marshmallow", "[E]  Paista vaahtokarkki"]]
## What it looks like after so many seconds over the fire: its skin and its lighter marks, lit and in shade.
const LOOKS := {
	"sausage": [[0.0, "d98872", "b0604f", "eab09a", "c98572"], [4.5, "c96f45", "9c4b32", "e2a068", "b97b4a"], [6.0, "bd5f2c", "8f4121", "f0b458", "c98a3c"], [9.0, "a34c26", "78351d", "d89a48", "a8702f"],
			[10.5, "5b382b", "40261f", "7a4e38", "5a392a"], [12.0, "332a2b", "241d20", "4a3d3b", "352b2b"]],
	"marshmallow": [[0.0, "fff6ec", "e9d3cf", "ffffff", "f0dedb"], [4.0, "fbe6c0", "e0bd8e", "fff4dd", "e8d0a8"], [5.5, "efbd6c", "cc9048", "fbe0a4", "dcb068"], [8.5, "dca04c", "b2762f", "efc274", "c78f45"],
			[10.0, "7a5236", "573826", "8f6544", "694730"], [11.5, "3a2f2e", "282023", "554643", "3a302f"]],
}
const GOLDEN := {"fish": Vector2(5.0, 99.0), "sausage": Vector2(5.4, 9.6), "marshmallow": Vector2(4.9, 9.1)}
const BLACK := {"fish": 999.0, "sausage": 11.4, "marshmallow": 10.9}

const FISH_LONG := 0.42  # metres on the stick, whatever its kind

signal ready_now(how: String)  # "golden", "pale", "black"

var fire: Node3D
var steam: Node3D

var food := ""
var roasting := false
var over_fire := 0.0
var fish := ""        # which one is on the stick, when it is a fish

static var _turn := 0

var _stick: Node3D
var _bite: Node3D
var _skin: ShaderMaterial
var _up := 0.0        # how far the stick is out over the fire, 0 to 1
var _shake := 0.0
var _laughs := 0.0
var _smoke := 0.0
var _told := false


func prompt() -> String:
	if _who == null:
		return super()
	if roasting:
		return "[E]  Ota pois tulesta"
	return "" if _who.has_node(^"Eating") or _laughs > 0.0 else String(_next()[1])


func interact(who: Node3D) -> void:
	if _who == null:
		super(who)
		who.rig.look_toward(fire.global_position)
	elif roasting:
		_take_off()
	elif not _who.has_node(^"Eating") and _laughs <= 0.0 and not _off:
		_begin()


func get_up(way := Vector3.ZERO) -> void:
	if _who != null and not _off:
		_put_away()
	super(way)


func _forget() -> void:
	_put_away()
	super()


## What comes next: a sausage, a marshmallow, a fish of hers.
func _next() -> Array:
	var raw: String = Game.first_cookable()
	var many := 3 if raw in Game.Items.FISH else 2
	return FOODS[_turn % many] if _turn % many < 2 else ["fish", "[E]  Paista kala"]


func _begin() -> void:
	food = _next()[0]
	fish = Game.first_cookable() if food == "fish" else ""
	_turn += 1
	roasting = true
	over_fire = 0.0
	_told = false
	_stick = Props.make("lake_stick")
	if fish != "":
		_bite = FishModels.sized(fish, FISH_LONG)
		_bite.process_mode = Node.PROCESS_MODE_DISABLED  # (it lies still)
		_bite.position = _stick_tip() + Vector3(0.0, 0.0, FISH_LONG * 0.36)
		_skin = FishModels.paint(fish).duplicate()
	else:
		_bite = Props.make("lake_" + food)
		_bite.position = _stick_tip()
		_skin = Paint.with([Pal.RED, Pal.WHITE], Paint.SHADER).duplicate()
	_stick.add_child(_bite)
	for mesh in _bite.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = _skin
	_look(0.0)
	_who.girl.hold_thing(_stick)
	_hush("wood", -14.0)


const Pal := preload("res://scripts/pal.gd")
const Clay := preload("res://scripts/clay.gd")


func _stick_tip() -> Vector3:
	return Clay.mark("prop_lake_stick", "tip")


## A fish goes from its own colours to a crisp brown.
func _look_fish(done: float) -> void:
	var raw := FishModels.paint(fish)
	var fried := FishModels.paint(fish, "fried")
	for what: StringName in [&"lits", &"shades"]:
		var from: PackedColorArray = raw.get_shader_parameter(what)
		var to: PackedColorArray = fried.get_shader_parameter(what)
		var now := PackedColorArray()
		for k in from.size():
			now.append(from[k].lerp(to[k].lerp(Color("a85f2a") if what == &"lits" else Color("7c421f"), 0.3), done))
		_skin.set_shader_parameter(what, now)
	_skin.set_shader_parameter(&"kinds", (fried if done > 0.6 else raw).get_shader_parameter(&"kinds"))


func _look(seconds: float) -> void:
	if fish != "":
		_look_fish(smoothstep(0.8, 6.5, seconds))
		return
	var list: Array = LOOKS[food]
	var k := 0
	while k < list.size() - 2 and seconds > float(list[k + 1][0]):
		k += 1
	var a: Array = list[k]
	var b: Array = list[k + 1]
	var part := clampf((seconds - float(a[0])) / (float(b[0]) - float(a[0])), 0.0, 1.0)
	var lit := PackedColorArray()
	var shade := PackedColorArray()
	for i: int in [1, 3]:
		lit.append(Color(a[i]).lerp(Color(b[i]), part))
		shade.append(Color(a[i + 1]).lerp(Color(b[i + 1]), part))
	lit.resize(8)
	shade.resize(8)
	_skin.set_shader_parameter(&"lit_colors", lit)
	_skin.set_shader_parameter(&"shade_colors", shade)


func _take_off() -> void:
	var golden: Vector2 = GOLDEN[food]
	if over_fire < golden.x - 1.6:
		_shake = 1.0  # not yet: she looks at it and holds it out again
		_hush("nope", -16.0)
		return
	roasting = false
	if over_fire > golden.y + 0.6:
		_laughs = 2.6
		_smoke = 1.6
		_hush("whistle", -20.0)
		Sfx.play("foomp", -12.0, 1.4)
		ready_now.emit("black")
		return
	var good := over_fire >= golden.x
	var what := food
	var who := _who
	_put_away()
	if good:
		Puffs.stars(who, who.global_position + who.global_basis.y * 0.8 - who.global_basis.z * 0.3, who.global_basis.y.normalized())
		Sfx.play("sparkle", -8.0)
	if fish != "":
		if Game.cook(fish):
			Game.toast.emit(Game.cooked_message(fish))
		who.girl.celebrate()
	else:
		Eating.start(who, what)
	ready_now.emit("golden" if good else "pale")


## The stick is gone from her hand.
func _put_away() -> void:
	roasting = false
	_laughs = 0.0
	_smoke = 0.0
	if _stick != null and is_instance_valid(_stick) and _who != null and is_instance_valid(_who):
		_who.girl.hold_thing(null)
	_stick = null


func _physics_process(delta: float) -> void:
	super(delta)
	if _who == null:
		return
	_up = move_toward(_up, 1.0 if roasting and _shake <= 0.0 else 0.0, delta * 1.8)
	_shake = maxf(_shake - delta * 0.9, 0.0)
	if roasting and _up > 0.8:
		var before := over_fire
		over_fire += delta
		_look(over_fire)
		if int(before / 1.7) != int(over_fire / 1.7):
			_hush("sizzle", -24.0)
		if not _told and over_fire >= float(GOLDEN[food].x):
			_told = true
			Sfx.play("chime", -16.0, 1.2)
		if before < float(BLACK[food]) and over_fire >= float(BLACK[food]):
			fire.flare()
			_smoke = 9.0
			Sfx.play("foomp", -14.0, 1.2)
	if _smoke > 0.0 and _stick != null and is_instance_valid(_stick):
		var was := _smoke
		_smoke -= delta
		if int(was / 0.16) != int(_smoke / 0.16):
			var at := _bite.global_position
			steam.puff(at, at.normalized() * 0.8, 0.15, 1.6, 0.8)
	if _laughs > 0.0:
		_laughs -= delta
		if _laughs <= 0.0:
			_put_away()
	if _stick != null and is_instance_valid(_stick) and _stick.is_inside_tree():
		# Over the flames, or before her nose.
		var hand: Vector3 = _stick.get_parent().global_position
		var up: Vector3 = _who.global_basis.y.normalized()
		var out := fire.global_position + up * (0.70 + 0.02 * sin(over_fire * 2.1))
		var near_her := hand - _who.global_basis.z * 0.95 + up * 0.75 + _who.global_basis.x * 0.25
		var to := near_her.lerp(out, smoothstep(0.0, 1.0, _up))
		_stick.global_transform = Transform3D(Basis.looking_at((to - hand).normalized(), up).rotated((to - hand).normalized(), over_fire * 0.9), hand)


func _posture(seconds: float, girl: Node) -> Dictionary:
	var made: Dictionary = super(seconds, girl)
	if _stick == null or _who == null:
		return made
	var pose: Array = made.get("pose", [null, null, null, null, null, null, null, null, null, null, null, null]).duplicate()
	pose.resize(12)
	pose[5] = lerpf(0.75, 1.02, _up)
	pose[7] = 0.10
	pose[9] = lerpf(1.15, 0.45, _up)
	pose[4] = 0.55
	pose[6] = 0.05
	pose[8] = 0.75
	made["pose"] = pose
	made["head"] = Vector3(-0.16, -0.05, 0.10 * sin(_shake * 14.0) * _shake)
	made["gaze"] = Vector2(-0.1, -0.35)
	if _laughs > 0.0:
		made["laugh"] = true
		made["head"] = Vector3(0.10 + 0.05 * sin(_laughs * 16.0), 0.0, 0.0)
	return made
