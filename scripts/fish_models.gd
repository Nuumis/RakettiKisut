extends RefCounted
## Every fish as a model to look at closely: sculpted and painted in models/fishes_*.py.
##
##   var fish := FishModels.make("pike", 74.0)       74 cm long; 0 = the middle size of its kind
##   add_child(fish)                                 nose toward -Z, the middle of its body at 0,0,0
##   fish.wiggle(1.0)                                it swims; 3 = wriggles in her hands, 6 = thrashes, 0 = still
##   FishModels.make("pike", 90.0, true)             a golden one
##   FishModels.grip("pike", 74.0)                   where its mouth is, how thick it is ...
##   FishModels.sized("pike", 0.5, "fried")          half a metre long, over the campfire

const SHADER := preload("res://shaders/fish.gdshader")
const Fishes := preload("res://scripts/fishes.gd")

static var _skins := {}
static var _pictures := {}

## Where the paints of a golden and of a fried fish lie: the darkest, the middle and the
## lightest one, each lit and in the shade.
const RAMPS := {
	"golden": [["bd7618", "8a5212"], ["f4b63a", "c98a22"], ["fff2a6", "eccb62"]],
	"fried": [["7a4526", "57301b"], ["bd7a3e", "8f5629"], ["eac48a", "c39658"]],
}
## Paints that every fish keeps whatever its colour: the eye, and what only darkens or lightens.
const KEPT := ["iris", "ink", "light", "tone", "gloss"]


## A fish of kind `id`, `cm` long. It is a Swimmer (below), ready to be put anywhere.
static func make(id: String, cm := 0.0, golden := false) -> Node3D:
	return _swimmer(id, metres(id, cm), "golden" if golden else "")


## The same, `long` metres from nose to tail whatever its kind. look: "", "golden", "fried",
## or "shape": only its outline in one colour (see tint()).
static func sized(id: String, long: float, look := "") -> Node3D:
	return _swimmer(id, long, look)


static func _swimmer(id: String, long: float, look: String) -> Node3D:
	var fish := Swimmer.new()
	fish.id = id
	fish.long = long
	fish.skin = MeshInstance3D.new()
	fish.skin.name = "Skin"
	fish.skin.mesh = mesh(id)
	fish.skin.material_override = paint(id, look)
	fish.skin.scale = Vector3.ONE * long
	fish.skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fish.add_child(fish.skin)
	return fish


## The middle length of its kind, in centimetres.
static func middle(id: String) -> float:
	var cm: Array = (Fishes.FISHES.get(id, {}) as Dictionary).get("cm", [15, 45])
	return lerpf(float(cm[0]), float(cm[1]), 0.4)


## How long a fish of `cm` is shown, in metres: small ones a little bigger than life, so that
## she sees them, and the giants a little smaller, so that they still fit beside her.
static func metres(id: String, cm := 0.0) -> float:
	var m := (cm if cm > 0.0 else middle(id)) / 100.0
	if m < 0.4:
		return 0.12 + 0.70 * m
	if m > 1.4:
		return 1.4 + 1.1 * (1.0 - exp(-(m - 1.4) / 2.2))
	return m


## Where to take hold of it, in metres from its middle: "mouth" (there the hook sits; nose toward
## -Z), "high" and "wide" (how thick its body is without the fins), "long", and "stands": whether
## it is one of those that swim upright.
static func grip(id: String, cm := 0.0) -> Dictionary:
	var shape := mesh(id)
	var long := metres(id, cm)
	var marks: Dictionary = shape.get_meta("marks")
	var girth: Array = shape.get_meta("girth")
	var mouth: Array = marks.get("mouth", [0.0, 0.0, -0.45])
	return {"mouth": Vector3(mouth[0], mouth[1], mouth[2]) * long, "high": float(girth[0]) * long, "wide": float(girth[1]) * long, "girth": float(girth[0]) * long,
			"long": long, "stands": upright(id)}


## Is it one of those that swim upright?
static func upright(id: String) -> bool:
	return id in ["seahorse", "jellyfish", "octopus"]


## How each is seen best when it hangs on a wall or stands on a page: [turned, tipped] in degrees;
## 90 is from its left side, 180 from the front. The flat ones are seen from above.
const SEEN := {"flounder": [90, 66], "ray": [64, 52], "crayfish": [62, 58], "jellyfish": [156, 4], "octopus": [150, 4], "seahorse": [112, 0], "puffer": [128, 6],
	"ufofish": [122, 6], "legend_night": [100, 0], "legend_lake": [122, 10], "electric_catfish": [112, 6], "sculpin": [112, 20], "armor_catfish": [110, 6], "tri_eye": [116, 6]}


## A fish as in a picture: nose to the left, its middle at 0,0,0, seen from +Z, as big as fits into
## `room` metres. look as in sized(). The Swimmer is its only child.
static func portrait(id: String, room: Vector2, look := "") -> Node3D:
	var how: Array = SEEN.get(id, [102, 4])
	var turn := Basis(Vector3.RIGHT, deg_to_rad(float(how[1]))) * Basis(Vector3.UP, deg_to_rad(float(how[0])))
	var box: Array = mesh(id).get_meta("box")
	var low := Vector3(box[0][0], box[0][1], box[0][2])
	var seen := Transform3D(turn, Vector3.ZERO) * AABB(low, Vector3(box[1][0], box[1][1], box[1][2]) - low)
	var long := minf(room.x / seen.size.x, room.y / seen.size.y)
	var holder := Node3D.new()
	var fish := _swimmer(id, long, look)
	fish.transform = Transform3D(turn, -seen.get_center() * long)
	holder.add_child(fish)
	return holder


static func mesh(id: String) -> ArrayMesh:
	var file := "res://models/fish_%s.res" % ("perch" if id == "fish" else id)
	return load(file if ResourceLoader.exists(file) else "res://models/fish_perch.res")


static func paint(id: String, look := "") -> ShaderMaterial:
	var key := id + ":" + look
	if not _skins.has(key):
		var shape := mesh(id)
		var m := ShaderMaterial.new()
		m.shader = SHADER
		m.set_shader_parameter(&"skin", _picture(id, shape))
		m.set_shader_parameter(&"pages", int(shape.get_meta("pages")))
		m.set_shader_parameter(&"far", float(shape.get_meta("far")))
		m.set_shader_parameter(&"along", TAU / float(shape.get_meta("long")))
		var slots: Array = shape.get_meta("paints")
		var lits := PackedColorArray()
		var shades := PackedColorArray()
		var kinds := PackedInt32Array()
		for slot: Array in slots:
			lits.append(Color(String(slot[1])))
			shades.append(Color(String(slot[2])))
			kinds.append(int(slot[3]))
		if RAMPS.has(look):
			_gild(RAMPS[look], slots, lits, shades, kinds)
		m.set_shader_parameter(&"paints", 1 if look == "shape" else lits.size())
		lits.resize(13)
		shades.resize(13)
		kinds.resize(13)
		m.set_shader_parameter(&"lits", lits)
		m.set_shader_parameter(&"shades", shades)
		m.set_shader_parameter(&"kinds", kinds)
		if look == "shape":
			tint(m, Color("cdb78f"))
		_skins[key] = m
	return _skins[key]


## Gives an outline (look "shape") its one colour.
static func tint(m: ShaderMaterial, color: Color) -> void:
	var one := PackedColorArray([color])
	one.resize(13)
	m.set_shader_parameter(&"lits", one)
	m.set_shader_parameter(&"shades", one)
	var flat := PackedInt32Array([4])
	flat.resize(13)
	m.set_shader_parameter(&"kinds", flat)


## Other colours that keep the pattern: its darkest paint gets the darkest of the ramp.
static func _gild(ramp: Array, slots: Array, lits: PackedColorArray, shades: PackedColorArray, kinds: PackedInt32Array) -> void:
	var low := 1.0
	var high := 0.0
	for i in slots.size():
		if not slots[i][0] in KEPT and not kinds[i] & 2:
			low = minf(low, lits[i].get_luminance())
			high = maxf(high, lits[i].get_luminance())
	for i in slots.size():
		if slots[i][0] in KEPT or kinds[i] & 2:
			continue
		var t := clampf((lits[i].get_luminance() - low) / maxf(high - low, 0.05), 0.0, 1.0) * 2.0
		var from := mini(int(t), 1)
		lits[i] = Color(String(ramp[from][0])).lerp(Color(String(ramp[from + 1][0])), t - from)
		shades[i] = Color(String(ramp[from][1])).lerp(Color(String(ramp[from + 1][1])), t - from)


static func _picture(id: String, shape: ArrayMesh) -> ImageTexture:
	if not _pictures.has(id):
		var packed: PackedByteArray = shape.get_meta("skin")
		var image := Image.new()
		if packed[0] == 0x89:
			image.load_png_from_buffer(packed)
		else:
			image.load_webp_from_buffer(packed)
		image.generate_mipmaps()
		_pictures[id] = ImageTexture.create_from_image(image)
	return _pictures[id]


## A fish that can swim on the spot. It moves nothing but its own body.
class Swimmer extends Node3D:
	var id := ""
	var long := 0.0          # metres from nose to tail
	var skin: MeshInstance3D

	var _own: ShaderMaterial
	var _speed := 0.0
	var _reach := 0.0
	var _to_speed := 0.0
	var _to_reach := 0.0
	var _beat := Vector2.ZERO

	func _ready() -> void:
		set_process(_to_speed > 0.0 or _speed > 0.0)

	func wiggle(speed: float, reach := -1.0) -> void:
		_to_speed = maxf(speed, 0.0)
		_to_reach = 0.0 if speed <= 0.0 else (reach if reach >= 0.0 else clampf(0.45 + 0.2 * speed, 0.45, 1.6))
		own_paint()
		set_process(true)

	func curl(side: float, up := 0.0) -> void:
		own_paint().set_shader_parameter(&"bend", Vector2(side, up))

	## Its own copy of its paint: every one that moves has one.
	func own_paint() -> ShaderMaterial:
		if _own == null:
			_own = skin.material_override.duplicate()
			skin.material_override = _own
			_beat = Vector2(randf(), randf()) * TAU
		return _own

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		var soft := 1.0 - exp(-delta * 7.0)
		_speed = lerpf(_speed, _to_speed, soft)
		_reach = lerpf(_reach, _to_reach, soft)
		if _to_speed == 0.0 and _reach < 0.004:
			_reach = 0.0
			_speed = 0.0
			set_process(false)
		_beat.x = fposmod(_beat.x + delta * _speed * TAU, TAU)
		_beat.y = fposmod(_beat.y + delta * (0.35 + _speed * 0.3) * TAU, TAU)
		_own.set_shader_parameter(&"beat", _beat)
		_own.set_shader_parameter(&"swing", Vector2(_reach, minf(_reach * 1.6, 1.2)))


# ------------------------------------------------------------ what the legends give her

const Build := preload("res://scripts/build.gd")
const Mat := preload("res://scripts/mat.gd")
const Pal := preload("res://scripts/pal.gd")


static func scale_pond() -> Node3D:
	return _scale(["a8854c", "7a5d33"], ["7fae4e", "57823a"], ["d9bd7c", "b39454"])

static func scale_river() -> Node3D:
	return _scale(["dd8d4a", "ab6431"], ["4a6e55", "33503d"], ["ffd9a0", "dcae72"])

static func scale_forest() -> Node3D:
	return _scale(["8b6a4d", "634a36"], ["5b4534", "42311f"], ["c5a57c", "9a7e58"])

static func scale_magic() -> Node3D:
	return _scale(["ffd2e2", "e2a2bd"], ["f07aa6", "bf5480"], ["fffaf2", "ecd9d8"])

static func scale_night() -> Node3D:
	return _scale(["fff2c2", "dfc88e"], ["b9a4e6", "8f79c2"], ["fffbe6", "efe0b0"])

static func scale_jungle() -> Node3D:
	return _scale(["f0455c", "b92a45"], ["3f7d70", "2b5b52"], ["ff9aa0", "dc5f70"])


## A big scale, a hand high: narrow and dark at its root, round at its edge, with the ring of every year.
static func _scale(skin: Array, root: Array, rim: Array) -> Node3D:
	var all := Node3D.new()
	var foot := Vector2(0.0, 0.118)
	var parts := [1.0, 0.88, 0.70, 0.655, 0.47, 0.425, 0.30]
	for k in parts.size():
		# (All rings begin at the root; each lies a hair in front of the one before it.)
		var line := []
		for i in 36:
			var a := TAU * i / 36.0
			var up := cos(a)
			var wide := lerpf(0.118, 0.040, smoothstep(-0.35, 1.0, up))
			line.append((Vector2(sin(a) * wide, up * 0.118 - 0.012 * maxf(0.0, up) * absf(sin(a))) - foot) * float(parts[k]) + foot - Vector2(0.0, 0.004 * k))
		var pair: Array = [rim, skin, [rim[1], rim[1]], skin, [rim[1], rim[1]], skin, root][k]
		var one := Build.plate(all, line, 0.018 if k == 0 else 0.004, Mat.cel(Color(pair[0]), Color(pair[1])), Vector3.ZERO, Vector3.ZERO, 0.005 if k == 0 else 0.0012)
		one.position = Vector3(0.0, 0.0, 0.0 if k == 0 else -0.0085 - 0.0022 * k)
	var gleam := Build.rope(all, [Vector3(-0.060, 0.010, -0.0245), Vector3(-0.078, -0.028, -0.0225), Vector3(-0.066, -0.066, -0.0215)], [0.002, 0.0075, 0.002], Mat.glow(Color("fffdf0")), 6, 3, 0.4)
	gleam.name = "Gleam"
	Build.no_shadows(all)
	return all


## A hair from his moustache, tied into a loop with a red ribbon.
static func scale_lake() -> Node3D:
	var all := Node3D.new()
	var line := []
	var thick := []
	for i in 15:
		var t := i / 14.0
		thick.append(lerpf(0.014, 0.003, t))
		var a := lerpf(-0.6, 5.2, t)
		line.append(Vector3(cos(a) * lerpf(0.095, 0.055, t), sin(a) * lerpf(0.095, 0.055, t) + 0.01, -0.012 * t))
	Build.rope(all, line, thick, Mat.cel(Color("f3ead2"), Color("c9b990")))
	_ribbon(all, line[0])
	Build.no_shadows(all)
	return all


static func _ribbon(all: Node3D, at: Vector3) -> void:
	var red := Mat.pair(Pal.RED)
	Build.sphere(all, 0.017, red, at, Vector3.ONE, 8)
	for side: float in [-1.0, 1.0]:
		var loop := Build.sphere(all, 0.026, red, at + Vector3(side * 0.030, 0.012, 0.0), Vector3(1.0, 0.62, 0.45), 10)
		loop.rotation_degrees.z = side * 24.0


## A pearl in half of its shell.
static func scale_sea() -> Node3D:
	var all := Node3D.new()
	var shell := Mat.cel(Color("8fb9d8"), Color("6288ae"))
	for k in 7:
		var a := lerpf(-1.05, 1.05, k / 6.0)
		var rib := Build.sphere(all, 0.036, shell if k % 2 == 0 else Mat.cel(Color("b6d4e6"), Color("83a7c4")), Vector3(sin(a) * 0.062, cos(a) * 0.062 - 0.030, 0.012), Vector3(0.62, 1.9, 0.5), 10)
		rib.rotation.z = -a
	Build.sphere(all, 0.046, Mat.cel(Color("fff4f0"), Color("d9c3d4")), Vector3(0.0, -0.024, -0.022), Vector3.ONE, 16)
	Build.sphere(all, 0.009, Mat.glow(Color("fffdf6")), Vector3(-0.017, -0.004, -0.060), Vector3(1.0, 1.4, 0.6), 8)
	Build.no_shadows(all)
	return all


## The shiniest rivet of all.
static func scale_mars() -> Node3D:
	var all := Node3D.new()
	var brass := Mat.cel(Color("f2c95a"), Color("c19538"))
	Build.cylinder(all, 0.036, 0.036, 0.11, Mat.cel(Color("d9a944"), Color("a67b2c")), Vector3(0.0, -0.050, 0.0), Vector3.ZERO, 14)
	Build.torus(all, 0.030, 0.042, Mat.cel(Color("cf6f3e"), Color("9c4c2a")), Vector3(0.0, -0.062, 0.0), Vector3.ZERO)
	Build.sphere(all, 0.082, brass, Vector3(0.0, 0.012, 0.0), Vector3(1.0, 0.72, 1.0), 18)
	Build.sphere(all, 0.014, Mat.glow(Color("fffbe2")), Vector3(-0.030, 0.046, -0.050), Vector3(1.2, 1.6, 0.6), 8)
	Build.no_shadows(all)
	return all
