extends Node3D
## A golden statue of herself on the square, as she looked on the day she found the great treasure: one arm
## up, on a stone with a paw. It is built from her own model, painted gold, and never moves.

const Girl := preload("res://scripts/girl.gd")
const Look := preload("res://scripts/look.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Tools := preload("res://scripts/treasure/tools.gd")

const GOLD := [Color("f7d25a"), Color("c98a2b")]
const DEEP := [Color("e6b640"), Color("a96d22")]
const STONE := [Color("ded6c2"), Color("a59c8a")]
## How high the stone is that she stands on, and how much larger than life she is.
const HIGH := 0.62
const LARGE := 1.18

## What she looked like then (Game.look() and Game.wearing).
var look := {}
var wearing := {}
var _girl: Node3D
var _ticks := 0


func _ready() -> void:
	var foot := Node3D.new()
	add_child(foot)
	Build.lathe(foot, [Vector3(0.0, HIGH, 0.0), Vector3(0.40, HIGH, 0.0), Vector3(0.44, HIGH - 0.03, 0.0), Vector3(0.44, HIGH - 0.09, 0.0), Vector3(0.36, HIGH - 0.13, 0.0), Vector3(0.36, 0.19, 0.0), Vector3(0.46, 0.13, 0.0), Vector3(0.52, 0.10, 0.0),
			Vector3(0.52, 0.0, 0.0)], Mat.pair(STONE), Vector3.ZERO, Vector3.ZERO, 20)
	# A golden paw on the front.
	var paw := Mat.pair(GOLD)
	Build.sphere(foot, 0.075, paw, Vector3(0.0, 0.29, -0.355), Vector3(1.1, 0.85, 0.35), 12)
	for k in 4:
		var a := lerpf(-0.95, 0.95, k / 3.0)
		Build.sphere(foot, 0.030, paw, Vector3(sin(a) * 0.105, 0.30 + cos(a) * 0.095, -0.350), Vector3(0.9, 1.15, 0.5), 8)
	Build.bake(foot, true)
	_girl = Girl.new()
	_girl.look = Look.of(look)
	_girl.only_rod = ""
	_girl.on_floor = true
	_girl.position.y = HIGH
	_girl.scale = Vector3.ONE * LARGE
	add_child(_girl)
	_girl.set_outfit(wearing)
	# Chest out, one hand on her hip and the other as high as it goes, with the spade in it.
	_girl.pose_as(func(_t: float, _who: Node3D) -> Dictionary:
		return {"pose": [0.10, -0.06, 0.0, 0.0, -0.45, 2.72, 0.75, 0.30, 1.55, 0.10, 0.16, -0.05], "head": Vector3(0.14, 0.0, 0.05), "laugh": true, "tail": 0.4}, 0.01)
	var in_hand := Node3D.new()
	var spade := Tools.spade()
	spade.position.y = -0.36  # (its leaf is where her fingers point: up)
	in_hand.add_child(spade)
	_girl.hold_thing(in_hand)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var round_ := CylinderShape3D.new()
	round_.radius = 0.50
	round_.height = 2.0
	shape.shape = round_
	shape.position.y = 1.0
	body.add_child(shape)
	add_child(body)


func _process(_delta: float) -> void:
	_ticks += 1
	if _ticks < 12:
		return
	# She holds still from now on, and is of gold.
	_girl.process_mode = Node.PROCESS_MODE_DISABLED
	var gold := Mat.pair(GOLD)
	var deep := Mat.pair(DEEP)
	for part: MeshInstance3D in _girl.find_children("*", "MeshInstance3D", true, false):
		for k in maxi(1, part.get_surface_override_material_count()):
			var was: Material = part.material_override if part.material_override != null else part.get_active_material(k)
			var paint := gold
			if was is ShaderMaterial and (was as ShaderMaterial).shader != null:
				var kind: String = (was as ShaderMaterial).shader.resource_path.get_file()
				if kind == "hero_face.gdshader":
					var face: ShaderMaterial = was.duplicate()
					for word: Array in [["skin_lit", GOLD[0]], ["skin_shade", GOLD[1]], ["blush_lit", Color("f2b84a")], ["blush_shade", Color("b9782a")], ["lips", Color("9a5a1e")], ["brow_lit", Color("9a6420")], ["brow_shade", Color("7c4c18")],
							["iris", Color("b77a26")], ["iris_low", Color("e4b04a")], ["ink", Color("6b3f16")]]:
						face.set_shader_parameter(word[0], word[1])
					if part.material_override != null:
						part.material_override = face
					else:
						part.set_surface_override_material(k, face)
					continue
				if kind == "hero_hair.gdshader":
					paint = deep
			if part.material_override != null:
				part.material_override = paint
			else:
				part.set_surface_override_material(k, paint)
	set_process(false)
