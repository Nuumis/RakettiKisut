extends RefCounted
## Dresses the girl: builds whatever she is wearing onto her model.
## Each item's "style" in items.gd picks one of the shapes below, and its
## "color" and "trim" name the colours. To add a new kind of garment, add a
## style here and use it from items.gd.
##
## Sizes are in metres and positions are measured on her model in girl.gd:
## her feet are at height 0, the dress runs from 0.27 to 0.61, her shoulders
## are at 0.575 and the middle of her head is 0.8 up. Loose ends are handed to
## sway() in girl.gd, so that they flutter when she runs.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Monkey := preload("res://scripts/monkey.gd")
const Items := preload("res://scripts/items.gd")
const Critter := preload("res://scripts/critter.gd")

## Jackets that reach down over her skirt.
const LONG_COATS := ["rain", "fur"]


## Takes off everything put on last time, then puts on exactly what `wearing`
## says (part of her -> item id). `girl` is the node made by girl.gd.
static func dress(girl: Node3D, wearing: Dictionary) -> void:
	var pieces: Array = girl.outfit_pieces
	for piece in pieces:
		if is_instance_valid(piece):
			piece.queue_free()
	pieces.clear()
	girl.outfit_sways.clear()
	var parts: Dictionary = girl.parts
	parts["wings"] = []

	# Her dress and shoes are always there; clothes only change their colours.
	var dress_colors: Array = Pal.RED
	var hem_colors: Array = Pal.CREAM
	if wearing.has("dress") and Items.ITEMS.has(wearing["dress"]):
		var chosen: Dictionary = Items.ITEMS[wearing["dress"]]
		dress_colors = Pal.pair_named(chosen["color"])
		hem_colors = Pal.pair_named(chosen["trim"])
	for shape in parts["dress"]:
		shape.material_override = Mat.pair(dress_colors)
	for shape in parts["trim"]:
		shape.material_override = Mat.pair(hem_colors)
	for lock in parts["fringe"] + parts["tuft"]:
		lock.visible = true  # a hat that covers her hair hides it again below
	# Under a jacket there is no room for puffed sleeves, nor for the bow on her back.
	var coat: String = Items.ITEMS.get(wearing.get("jacket", ""), {}).get("style", "")
	for shape in parts["puffs"]:
		shape.visible = coat == ""
	parts["bow"].visible = coat == "" and not wearing.has("back") and not wearing.has("pack")
	parts["long_coat"] = coat in LONG_COATS
	parts["jacket"] = coat != ""  # (her arms hang further out, see girl.gd)
	var shoe_colors: Array = Pal.DARK
	if wearing.has("feet") and Items.ITEMS.has(wearing["feet"]):
		shoe_colors = Pal.pair_named(Items.ITEMS[wearing["feet"]]["color"])
	for shape in parts["shoes"]:
		shape.material_override = Mat.pair(shoe_colors)

	for part in wearing:
		var id: String = wearing[part]
		if not Items.ITEMS.has(id):
			continue
		var look: Dictionary = Items.ITEMS[id]
		var main := Mat.pair(Pal.pair_named(look.get("color", "RED")))
		var trim := Mat.pair(Pal.pair_named(look.get("trim", "CREAM")))
		var style: String = look.get("style", "")
		match part:
			"jacket":
				_jacket(girl, style, main, trim)
			"head":
				_headwear(girl, style, main, trim)
			"neck":
				_scarf(girl, main, trim)
			"necklace":
				var lace := Build.pivot(parts["body"])
				_keep(girl, lace)
				_necklace(lace, style, main, trim, _round_her_neck(wearing.has("jacket")))
			"feet":
				_boots(girl, main)
			"back":
				_baby_monkey(girl, wearing.has("pack"))
			"pack" when style == "wings":
				_wings(girl, main, trim)
			"pack":
				_jetpack(girl, main, trim, coat != "")


## One piece of clothing by itself, as it hangs on the coat rack (rack.gd):
## the very same shapes she wears. A jacket, dress or scarf hangs down from
## this node's position; a hat or a pair of boots stands on it. It faces -Z.
static func piece(id: String) -> Node3D:
	var look: Dictionary = Items.ITEMS[id]
	var main := Mat.pair(Pal.pair_named(look.get("color", "RED")))
	var trim := Mat.pair(Pal.pair_named(look.get("trim", "CREAM")))
	var style: String = look.get("style", "")
	# A stand-in for the girl, with only the parts this garment needs.
	var form := Form.new()
	match look["wear"]:
		"jacket":
			var body := Build.pivot(form, Vector3(0.0, -0.645, 0.0))
			var arm_l := Build.pivot(body, Vector3(-0.12, 0.575, 0.0), Vector3(0.0, 0.0, -10.0))
			var arm_r := Build.pivot(body, Vector3(0.12, 0.575, 0.0), Vector3(0.0, 0.0, 10.0))
			form.parts = {"body": body, "arm_l": arm_l, "arm_r": arm_r,
					"fore_l": Build.pivot(arm_l, Vector3(0.0, -0.115, 0.0)), "fore_r": Build.pivot(arm_r, Vector3(0.0, -0.115, 0.0))}
			_jacket(form, style, main, trim)
		"neck":
			form.parts = {"body": Build.pivot(form, Vector3(0.0, -0.64, 0.0))}
			_scarf(form, main, trim)
		"necklace":
			# Hanging on a hook: a long narrow loop.
			var loop: Array[Vector3] = []
			for i in 21:
				var a := i / 20.0 * TAU
				loop.append(Vector3(sin(a) * 0.06 * sin(a * 0.5), -0.075 + cos(a) * 0.075, 0.0))
			_necklace(form, style, main, trim, loop)
		"dress":
			Build.lathe(form, [Vector3(0.05, 0.0, 0.0), Vector3(0.086, -0.018, 0.0), Vector3(0.1, -0.05, 0.0), Vector3(0.097, -0.14, 0.0), Vector3(0.107, -0.17, 0.001),
					Vector3(0.142, -0.212, 0.004), Vector3(0.177, -0.272, 0.009), Vector3(0.212, -0.35, 0.015), Vector3(0.1, -0.22, 0.0)], main, Vector3.ZERO, Vector3.ZERO, 50, 10)
			Build.lathe(form, [Vector3(0.2055, -0.328, 0.0133), Vector3(0.2185, -0.352, 0.0155), Vector3(0.2175, -0.361, 0.0155), Vector3(0.2, -0.354, 0.013)], trim, Vector3.ZERO, Vector3.ZERO, 50, 10)
			Build.torus(form, 0.046, 0.092, trim, Vector3(0.0, -0.014, 0.0), Vector3.ZERO, Vector3(1.0, 0.6, 1.0))
			Build.lathe(form, [Vector3(0.098, -0.14, 0.0), Vector3(0.107, -0.146, 0.0), Vector3(0.109, -0.166, 0.0), Vector3(0.1, -0.176, 0.0)], trim)
			for side: float in [-1.0, 1.0]:
				Build.sphere(form, 1.0, main, Vector3(0.118 * side, -0.065, 0.0), Vector3(0.05, 0.05, 0.05), 12)
		"head":
			# How far each hat has to be moved for its lowest edge to rest on a shelf.
			var rest: Vector3 = {"bow": Vector3(0.0, 0.1, -0.25), "straw": Vector3(0.0, -0.11, 0.0),
					"flowers": Vector3(0.0, -0.08, 0.0), "antlers": Vector3(0.0, -0.09, 0.0), "feelers": Vector3(0.0, -0.09, 0.0), "santa": Vector3(0.0, 0.01, 0.0),
					"helmet": Vector3(0.0, 0.16, 0.0)}.get(style, Vector3(0.0, 0.1, 0.0))
			form.parts = {"head": Build.pivot(form, rest), "fringe": [], "tuft": []}
			_headwear(form, style, main, trim)
		"feet":
			for side in [-1.0, 1.0]:
				form.parts["shin_l" if side < 0.0 else "shin_r"] = Build.pivot(form, Vector3(0.075 * side, 0.18, 0.0))
			_boots(form, main)
		"back":
			form.parts = {"body": Build.pivot(form, Vector3(0.0, -0.3, -0.16))}
			_baby_monkey(form, false)
		"pack":
			form.parts = {"body": Build.pivot(form, Vector3(0.0, -0.3, -0.16))}
			if style == "wings":
				_wings(form, main, trim)
			else:
				_jetpack(form, main, trim, false)
	Build.no_shadows(form)
	return form


## Hides the hair on her forehead, for hats that sit low over it, and the tuft
## on top, for hats with a crown.
static func _tuck_fringe(girl: Node3D, forehead := true) -> void:
	if forehead:
		for lock in girl.parts["fringe"]:
			lock.visible = false
	for lock in girl.parts["tuft"]:
		lock.visible = false


## Remembers a piece so it can be taken off again later.
static func _keep(girl: Node3D, piece: Node) -> void:
	girl.outfit_pieces.append(piece)


## How wide her dress is at a given height: it is a cone, narrow at the top.
static func _dress_radius(height: float) -> float:
	return 0.215 - (height - 0.27) / 0.34 * 0.13


## How wide a jacket is at a given height, a little outside her dress.
static func _coat_radius(height: float) -> float:
	const WIDE := [[0.31, 0.228], [0.36, 0.204], [0.4, 0.178], [0.46, 0.146], [0.52, 0.133], [0.575, 0.129], [0.61, 0.108], [0.635, 0.076]]
	for k in WIDE.size() - 1:
		if height <= float(WIDE[k + 1][0]):
			return lerpf(WIDE[k][1], WIDE[k + 1][1], clampf(inverse_lerp(WIDE[k][0], WIDE[k + 1][0], height), 0.0, 1.0))
	return 0.076


static func _jacket(girl: Node3D, style: String, main: Material, trim: Material) -> void:
	var parts: Dictionary = girl.parts
	var shell := Build.pivot(parts["body"])
	_keep(girl, shell)
	# Raincoats and winter coats are long; the others stop at the waist.
	var bottom := 0.31 if style in LONG_COATS else 0.385
	var puffy := style == "puffer"
	var outline := []
	for k in 25:
		var height := lerpf(0.637, bottom, k / 24.0)
		# A padded jacket bulges between its seams.
		outline.append(Vector3(_coat_radius(height) + (0.014 * absf(sin(k / 24.0 * PI * 4.0)) if puffy else 0.0), height, 0.0))
	outline.append(Vector3(_coat_radius(bottom) - 0.03, bottom + 0.012, 0.0))
	Build.lathe(shell, outline, main, Vector3.ZERO, Vector3.ZERO, 22)
	var front := func(height: float, out := 0.004) -> Vector3:
		return Vector3(0.0, height, -_coat_radius(height) - (0.012 if puffy else 0.0) - out)

	# Sleeves ride on her arms, so they swing and bend with them.
	for side: float in [-1.0, 1.0]:
		var arm := Build.pivot(parts["arm_l" if side < 0.0 else "arm_r"])
		var fore := Build.pivot(parts["fore_l" if side < 0.0 else "fore_r"])
		_keep(girl, arm)
		_keep(girl, fore)
		if puffy:
			for k in 2:
				Build.sphere(arm, 1.0, main, Vector3(0.0, -0.006 - k * 0.06, 0.0), Vector3(0.064 - k * 0.004, 0.048, 0.064 - k * 0.004), 12)
			Build.sphere(fore, 1.0, main, Vector3(0.0, -0.012, 0.0), Vector3(0.055, 0.04, 0.055), 12)
			Build.sphere(fore, 1.0, main, Vector3(0.0, -0.056, 0.0), Vector3(0.052, 0.036, 0.052), 12)
		else:
			Build.rope(arm, [Vector3(0.0, 0.006, 0.0), Vector3(0.0, -0.05, 0.0), Vector3(0.0, -0.115, 0.0)], [0.051, 0.05, 0.046], main, 12)
			Build.rope(fore, [Vector3.ZERO, Vector3(0.0, -0.04, 0.0), Vector3(0.0, -0.07, 0.0)], [0.046, 0.046, 0.044], main, 12)
		if style == "fur":
			_fluff(fore, 0.044, 0.02, -0.084, 8, trim)
		else:
			Build.lathe(fore, [Vector3(0.044, -0.074, 0.0), Vector3(0.05, -0.08, 0.0), Vector3(0.049, -0.096, 0.0), Vector3(0.036, -0.1, 0.0)], trim, Vector3.ZERO, Vector3.ZERO, 14)
		Build.bake(arm)
		Build.bake(fore)

	# The zip or the edge down the front, and a pocket on each side.
	if style != "buttons":
		var line := []
		for k in 6:
			line.append(front.call(lerpf(0.612, bottom + 0.012, k / 5.0)))
		Build.rope(shell, line, [0.006, 0.006, 0.006, 0.006, 0.006, 0.006], trim, 6, 2)
	if style != "stripe":
		var at := 0.365 if style in LONG_COATS else 0.43
		for side: float in [-1.0, 1.0]:
			var pocket := Build.pivot(shell, Vector3.ZERO, Vector3(0.0, -38.0 * side, 0.0))
			var out: Vector3 = front.call(at, 0.0)
			Build.add(pocket, Build.sphere_mesh(1.0, 12), main, out, Vector3(27.0, 0.0, 0.0), Vector3(0.034, 0.032, 0.012))
			Build.add(pocket, Build.sphere_mesh(1.0, 10), trim, out + Vector3(0.0, 0.026, 0.004), Vector3(27.0, 0.0, 0.0), Vector3(0.034, 0.006, 0.013))

	match style:
		"rain", "hood":
			# A hood lying on her shoulders, and its two strings.
			Build.rope(shell, [Vector3(-0.055, 0.612, -0.088), Vector3(-0.112, 0.64, -0.02), Vector3(-0.1, 0.655, 0.07), Vector3(0.0, 0.645, 0.135),
					Vector3(0.1, 0.655, 0.07), Vector3(0.112, 0.64, -0.02), Vector3(0.055, 0.612, -0.088)], [0.016, 0.033, 0.046, 0.06, 0.046, 0.033, 0.016], main, 10, 4)
			for side: float in [-1.0, 1.0]:
				var string := Build.pivot(shell, Vector3(0.045 * side, 0.6, -0.122))
				Build.rope(string, [Vector3.ZERO, Vector3(0.003 * side, -0.04, -0.016), Vector3(0.0, -0.085, -0.022)], [0.0055, 0.0055, 0.0055], trim, 6)
				Build.sphere(string, 0.011, trim, Vector3(0.0, -0.09, -0.022), Vector3.ONE, 7)
				Build.bake(string)
				girl.sway(string, side, 0.35)
		"fur":
			# Fluffy trim round the hem and the collar, and big buttons.
			_fluff(shell, _coat_radius(bottom) - 0.004, 0.032, bottom + 0.004, 20, trim)
			_fluff(shell, 0.092, 0.036, 0.63, 11, trim)
			for height: float in [0.42, 0.49, 0.555]:
				Build.sphere(shell, 0.018, trim, front.call(height, 0.006), Vector3(1.0, 1.0, 0.6), 9)
		"collar":
			# A turned-down collar and lapels.
			for side: float in [-1.0, 1.0]:
				Build.rope(shell, [Vector3(0.0, 0.634, 0.094), Vector3(0.088 * side, 0.634, 0.035), Vector3(0.09 * side, 0.622, -0.05), Vector3(0.05 * side, 0.6, -0.115), Vector3(0.062 * side, 0.552, -0.134)],
						[0.02, 0.022, 0.024, 0.024, 0.0], trim, 8, 3, 0.8)
				Build.sphere(shell, 0.01, trim, Vector3(0.034 * side, 0.5, -0.134), Vector3(1.0, 1.0, 0.6), 7)
		"buttons":
			# Knitted: ribs all the way round its hem, and round buttons.
			Build.lathe(shell, [Vector3(0.176, 0.412, 0.002), Vector3(0.186, 0.404, 0.003), Vector3(0.191, 0.384, 0.003), Vector3(0.15, 0.38, 0.0)], main, Vector3.ZERO, Vector3.ZERO, 72, 24)
			for height: float in [0.42, 0.475, 0.53, 0.585]:
				Build.sphere(shell, 0.016, trim, front.call(height), Vector3(1.0, 1.0, 0.6), 9)
			Build.torus(shell, 0.066, 0.104, main, Vector3(0.0, 0.625, 0.0))
		"stripe":
			for pair: Array in [[0.572, 0.545], [0.532, 0.522]]:
				Build.lathe(shell, [Vector3(_coat_radius(pair[0]), pair[0], 0.0), Vector3(_coat_radius(pair[0]) + 0.004, pair[0] - 0.002, 0.0),
						Vector3(_coat_radius(pair[1]) + 0.004, pair[1] + 0.002, 0.0), Vector3(_coat_radius(pair[1]), pair[1], 0.0)], trim, Vector3.ZERO, Vector3.ZERO, 22)
			Build.torus(shell, 0.062, 0.108, main, Vector3(0.0, 0.63, 0.0))
		"puffer":
			Build.torus(shell, 0.058, 0.124, main, Vector3(0.0, 0.638, 0.0))
	Build.bake(shell)


## A ring of soft white tufts round a hem, a cuff or a collar.
static func _fluff(parent: Node3D, wide: float, thick: float, height: float, count: int, mat: Material) -> void:
	for k in count:
		var a := k * TAU / count
		Build.sphere(parent, thick * (1.0 if k % 2 == 0 else 0.84), mat, Vector3(sin(a) * wide, height + (0.004 if k % 2 == 0 else -0.004), cos(a) * wide), Vector3.ONE, 8)


static func _headwear(girl: Node3D, style: String, main: Material, trim: Material) -> void:
	var parts: Dictionary = girl.parts
	var hat := Build.pivot(parts["head"])
	_keep(girl, hat)
	match style:
		"bow":
			# A big ribbon tied at the back of her hair, below the ears so they
			# are never hidden. It is a little wider than her head, so its tips
			# also show from the front.
			var ribbon := Build.pivot(hat, Vector3(0.0, 0.04, 0.245))
			for side: float in [-1.0, 1.0]:
				Build.rope(ribbon, [Vector3(0.01 * side, 0.0, 0.0), Vector3(0.11 * side, 0.072, 0.012), Vector3(0.225 * side, 0.066, 0.0), Vector3(0.235 * side, 0.0, -0.012),
						Vector3(0.215 * side, -0.058, 0.0), Vector3(0.1 * side, -0.045, 0.012), Vector3(0.01 * side, 0.0, 0.0)], [0.02, 0.036, 0.042, 0.04, 0.04, 0.034, 0.02], main, 8, 4, 0.55)
				var tail := Build.pivot(ribbon, Vector3(0.015 * side, -0.02, 0.01))
				Build.rope(tail, [Vector3.ZERO, Vector3(0.04 * side, -0.09, 0.02), Vector3(0.07 * side, -0.2, 0.015)], [0.018, 0.034, 0.042], main, 8, 3, 0.25)
				girl.sway(tail, side, 0.6)
			Build.sphere(ribbon, 0.046, Mat.cel(Pal.RED[1], Pal.RED[1].darkened(0.25)), Vector3(0.0, 0.0, 0.008), Vector3(1.0, 1.1, 0.85), 10)
		"beanie":
			# A knitted hat pulled over her hair, with her ears poking through, a
			# turned-up edge and a fluffy bobble. It is a little bigger than her
			# hair all round, and her fringe is tucked away, so no hair pokes through.
			_tuck_fringe(girl)
			var dome := []
			for k in 8:
				var a := lerpf(PI * 0.5, -0.1, k / 7.0)
				dome.append(Vector3(0.236 * cos(a), 0.065 + 0.162 * sin(a), 0.0035 * cos(a)))
			Build.lathe(hat, dome, main, Vector3(0.0, 0.0, 0.035), Vector3.ZERO, 72, 24)
			Build.lathe(hat, [Vector3(0.228, 0.078, 0.003), Vector3(0.249, 0.066, 0.004), Vector3(0.253, 0.036, 0.004), Vector3(0.246, 0.012, 0.004), Vector3(0.222, 0.006, 0.003)],
					trim, Vector3(0.0, 0.0, 0.035), Vector3.ZERO, 72, 24)
			var bobble := Build.pivot(hat, Vector3(0.0, 0.222, 0.035))
			Build.sphere(bobble, 0.05, trim, Vector3(0.0, 0.032, 0.0), Vector3.ONE, 10)
			for k in 10:
				var a := k * 2.4
				var up := lerpf(-0.5, 0.95, k / 9.0)
				var out := sqrt(1.0 - up * up)
				Build.sphere(bobble, 0.024, trim, Vector3(cos(a) * out, up, sin(a) * out) * 0.043 + Vector3(0.0, 0.032, 0.0), Vector3.ONE, 6)
			Build.bake(bobble)
			girl.sway(bobble, 0.0, 0.3)
		"santa":
			# An elf's red cap: a fluffy edge, and a long tip that flops to one side.
			_tuck_fringe(girl)
			Build.lathe(hat, [Vector3(0.2, 0.15, 0.0), Vector3(0.228, 0.1, 0.0), Vector3(0.238, 0.05, 0.0), Vector3(0.232, 0.02, 0.0)], main, Vector3(0.0, 0.0, 0.035), Vector3.ZERO, 32)
			Build.rope(hat, [Vector3(0.0, 0.12, 0.035), Vector3(0.0, 0.2, 0.045), Vector3(0.03, 0.29, 0.065), Vector3(0.1, 0.345, 0.09)], [0.212, 0.168, 0.1, 0.058], main, 16)
			var tip := Build.pivot(hat, Vector3(0.1, 0.345, 0.09))
			Build.rope(tip, [Vector3.ZERO, Vector3(0.07, 0.0, 0.02), Vector3(0.125, -0.06, 0.03)], [0.057, 0.042, 0.026], main, 12)
			Build.sphere(tip, 0.05, trim, Vector3(0.14, -0.09, 0.032), Vector3.ONE, 12)
			girl.sway(tip, 1.0, 0.5)
			for k in 20:
				var a := k * TAU / 20.0
				Build.sphere(hat, 0.044 + 0.006 * (k % 2), trim, Vector3(sin(a) * 0.232, 0.035, 0.035 + cos(a) * 0.232), Vector3.ONE, 9)
		"straw":
			# A wide straw hat with a wavy brim, and a ribbon whose ends flutter
			# behind her; her ears poke through the brim.
			_tuck_fringe(girl, false)
			var tilt := Build.pivot(hat, Vector3(0.0, 0.135, 0.025), Vector3(-6.0, 0.0, 0.0))
			Build.lathe(tilt, [Vector3(0.14, 0.02, 0.0), Vector3(0.22, 0.012, 0.001), Vector3(0.3, 0.004, 0.004), Vector3(0.352, -0.014, 0.008), Vector3(0.35, -0.024, 0.008), Vector3(0.28, -0.01, 0.003), Vector3(0.12, 0.0, 0.0)],
					main, Vector3.ZERO, Vector3.ZERO, 48, 5)
			Build.lathe(tilt, [Vector3(0.0, 0.128, 0.0), Vector3(0.08, 0.124, 0.0), Vector3(0.135, 0.1, 0.0), Vector3(0.155, 0.05, 0.0), Vector3(0.166, 0.0, 0.0)], main, Vector3.ZERO, Vector3.ZERO, 22)
			for wide: float in [0.21, 0.262, 0.314]:
				Build.torus(tilt, wide - 0.003, wide + 0.003, Mat.pair(Pal.CREAM), Vector3(0.0, 0.013 - (wide - 0.21) * 0.09, 0.0))
			Build.lathe(tilt, [Vector3(0.158, 0.058, 0.0), Vector3(0.17, 0.053, 0.0), Vector3(0.178, 0.014, 0.0), Vector3(0.164, 0.01, 0.0)], trim, Vector3.ZERO, Vector3.ZERO, 22)
			for side: float in [-1.0, 1.0]:
				var tail := Build.pivot(tilt, Vector3(0.02 * side, 0.026, 0.178), Vector3(-34.0, 0.0, 0.0))
				Build.rope(tail, [Vector3.ZERO, Vector3(0.03 * side, -0.1, 0.006), Vector3(0.042 * side, -0.24, 0.0)], [0.012, 0.024, 0.03], trim, 8, 3, 0.25)
				girl.sway(tail, side, 0.6)
			Build.sphere(tilt, 0.024, trim, Vector3(0.0, 0.034, 0.182), Vector3(1.2, 1.0, 0.7), 9)
		"cap":
			# A cap with a curved peak and a paw on its front.
			_tuck_fringe(girl)
			Build.sphere(hat, 0.236, main, Vector3(0.0, 0.06, 0.035), Vector3(1.0, 0.83, 1.0), 20)
			Build.lathe(hat, [Vector3(0.232, 0.05, 0.0), Vector3(0.241, 0.042, 0.0), Vector3(0.24, 0.018, 0.0), Vector3(0.22, 0.012, 0.0)], main, Vector3(0.0, 0.0, 0.035), Vector3.ZERO, 22)
			Build.add(hat, Build.sphere_mesh(1.0, 18), main, Vector3(0.0, 0.07, -0.205), Vector3(15.0, 0.0, 0.0), Vector3(0.15, 0.017, 0.138))
			Build.sphere(hat, 0.02, trim, Vector3(0.0, 0.257, 0.035), Vector3(1.0, 0.7, 1.0), 8)
			var badge := Build.pivot(hat, Vector3(0.0, 0.15, -0.171), Vector3(30.0, 0.0, 0.0))
			Build.sphere(badge, 1.0, trim, Vector3(0.0, -0.01, 0.0), Vector3(0.024, 0.02, 0.008), 10)
			for k in 4:
				var a := (k - 1.5) * 0.56
				Build.sphere(badge, 1.0, trim, Vector3(sin(a) * 0.031, -0.008 + cos(a) * 0.032, 0.0), Vector3(0.0085, 0.011, 0.007), 7)
		"flowers":
			# A ring of leaves with flowers all the way round.
			var ring := Build.pivot(hat, Vector3(0.0, 0.118, 0.02), Vector3(-8.0, 0.0, 0.0))
			Build.torus(ring, 0.18, 0.2, main, Vector3.ZERO)
			var petals := [trim, Mat.pair(Pal.YELLOW), Mat.pair(Pal.WHITE)]
			for i in 10:
				var flower := Build.pivot(ring, Vector3(sin(i * TAU / 10.0), 0.07, cos(i * TAU / 10.0)) * 0.2, Vector3(0.0, rad_to_deg(i * TAU / 10.0), 0.0))
				flower.rotate_object_local(Vector3.RIGHT, -0.55)
				for k in 5:
					var a := k * TAU / 5.0
					Build.sphere(flower, 1.0, petals[i % 3], Vector3(sin(a), cos(a), 0.0) * 0.022, Vector3(0.0175, 0.0175, 0.008), 7)
				Build.sphere(flower, 1.0, Mat.pair(Pal.YELLOW if i % 3 != 1 else Pal.GINGER), Vector3(0.0, 0.0, 0.005), Vector3(0.012, 0.012, 0.009), 7)
				Build.add(ring, Build.sphere_mesh(1.0, 8), main, Vector3(sin((i + 0.5) * TAU / 10.0), 0.02, cos((i + 0.5) * TAU / 10.0)) * 0.2,
						Vector3(25.0, rad_to_deg((i + 0.5) * TAU / 10.0) + 50.0, 0.0), Vector3(0.014, 0.007, 0.036))
		"helmet":
			# A crash helmet for the dirt bike, with covers for her cat's ears,
			# a peak and a guard in front of her chin.
			_tuck_fringe(girl)
			Build.sphere(hat, 0.262, main, Vector3(0.0, 0.055, 0.045), Vector3(1.0, 0.82, 0.98), 16)
			Build.sphere(hat, 0.266, trim, Vector3(0.0, 0.058, 0.045), Vector3(0.22, 0.822, 0.985), 12)
			Build.cylinder(hat, 0.236, 0.232, 0.17, main, Vector3(0.0, -0.04, 0.075), Vector3.ZERO, 16)
			Build.box(hat, Vector3(0.3, 0.018, 0.17), main, Vector3(0.0, 0.2, -0.25), Vector3(10.0, 0.0, 0.0))
			Build.box(hat, Vector3(0.08, 0.02, 0.172), trim, Vector3(0.0, 0.202, -0.25), Vector3(10.0, 0.0, 0.0))
			for side: float in [-1.0, 1.0]:
				var ear := Build.pivot(hat, Vector3(0.105 * side, 0.17, 0.008), Vector3(0.0, 0.0, -20.0 * side))
				Build.cylinder(ear, 0.0, 0.1, 0.19, main, Vector3(0.0, 0.08, 0.008), Vector3.ZERO, 10)
				Build.cylinder(ear, 0.0, 0.056, 0.12, trim, Vector3(0.0, 0.068, -0.044), Vector3.ZERO, 8)
				Build.capsule(hat, 0.026, 0.22, main, Vector3(0.12 * side, -0.115, -0.165), Vector3(90.0, -52.0 * side, 0.0))
			Build.sphere(hat, 0.036, trim, Vector3(0.0, -0.115, -0.222), Vector3(1.5, 0.9, 0.7), 8)
		"band":
			# A ninja's headband with a golden paw on her forehead, and two long
			# ends that flutter behind her.
			Build.lathe(hat, [Vector3(0.222, 0.075, 0.0), Vector3(0.236, 0.066, 0.0), Vector3(0.24, 0.03, 0.0), Vector3(0.228, 0.02, 0.0)], main, Vector3(0.0, 0.0, 0.035), Vector3(7.0, 0.0, 0.0), 40)
			Build.sphere(hat, 0.034, trim, Vector3(0.0, 0.07, -0.205), Vector3(1.1, 0.9, 0.4), 10)
			for k in 3:
				Build.sphere(hat, 0.0145, trim, Vector3((k - 1) * 0.029, 0.106 - absf(k - 1) * 0.007, -0.2), Vector3(1.0, 1.1, 0.5), 7)
			var knot := Build.pivot(hat, Vector3(0.0, 0.02, 0.275))
			Build.sphere(knot, 0.035, main, Vector3.ZERO, Vector3(1.2, 1.0, 0.8), 9)
			for side: float in [-1.0, 1.0]:
				var tail := Build.pivot(knot, Vector3(0.012 * side, -0.01, 0.01))
				Build.rope(tail, [Vector3.ZERO, Vector3(0.05 * side, -0.1, 0.04), Vector3(0.07 * side, -0.24, 0.05), Vector3(0.11 * side, -0.38, 0.04)], [0.016, 0.034, 0.036, 0.028], main, 8, 3, 0.25)
				girl.sway(tail, side, 1.0)
		"builder":
			# Palikka's present: a yellow builder's helmet with room for her ears.
			_tuck_fringe(girl, false)
			Build.sphere(hat, 0.25, main, Vector3(0.0, 0.085, 0.03), Vector3(1.0, 0.74, 1.04), 16)
			Build.cylinder(hat, 0.262, 0.268, 0.035, main, Vector3(0.0, 0.075, 0.03), Vector3.ZERO, 20)
			Build.sphere(hat, 0.2, main, Vector3(0.0, 0.08, -0.15), Vector3(1.0, 0.12, 0.85), 14)
			Build.box(hat, Vector3(0.06, 0.05, 0.42), trim, Vector3(0.0, 0.262, 0.03))
			for side: float in [-1.0, 1.0]:
				Build.box(hat, Vector3(0.035, 0.04, 0.36), trim, Vector3(0.085 * side, 0.243, 0.03), Vector3(0.0, 0.0, -14.0 * side))
			Build.box(hat, Vector3(0.09, 0.07, 0.03), Mat.pair(Pal.RED), Vector3(0.0, 0.15, -0.225), Vector3(-18.0, 0.0, 0.0))
		"antlers":
			# The deer's gift: a thin band with a pair of small glowing antlers,
			# just outside her own ears.
			Build.torus(hat, 0.19, 0.212, main, Vector3(0.0, 0.1, 0.03), Vector3(-14.0, 0.0, 0.0))
			for side: float in [-1.0, 1.0]:
				Build.sphere(hat, 0.034, Mat.pair(Pal.WHITE), Vector3(0.175 * side, 0.12, -0.01), Vector3.ONE, 7)
				Build.sphere(hat, 0.024, main, Vector3(0.155 * side, 0.145, -0.05), Vector3.ONE, 6)
			var horns := Build.pivot(hat, Vector3(0.0, 0.16, 0.03))
			Critter.antlers(horns, Mat.glow(Critter.ANTLER_LIGHT[0]), 0.42)
			Critter.halo(horns, Critter.ANTLER_LIGHT[0], Vector3(0.0, 0.2, 0.0), 1.0)
		"feelers":
			# A thin band with two feelers like those of a martian kitty.
			Build.torus(hat, 0.19, 0.212, main, Vector3(0.0, 0.1, 0.03), Vector3(-14.0, 0.0, 0.0))
			Critter.feelers(hat, Vector3(0.0, 0.17, 0.0), 0.5, main, Color("ffe98a"))
	if not style in ["antlers", "feelers"]:
		Build.bake(hat)


## A thick scarf wound twice round her neck. One end hangs on her chest and the
## long one flies behind her when she runs.
static func _scarf(girl: Node3D, main: Material, trim: Material) -> void:
	var scarf := Build.pivot(girl.parts["body"])
	_keep(girl, scarf)
	Build.torus(scarf, 0.062, 0.136, main, Vector3(0.0, 0.628, 0.0), Vector3(4.0, 0.0, 3.0), Vector3(1.0, 0.85, 1.0))
	Build.torus(scarf, 0.066, 0.128, main, Vector3(0.0, 0.656, 0.0), Vector3(-5.0, 0.0, -4.0), Vector3(1.0, 0.8, 1.0))
	Build.sphere(scarf, 0.036, main, Vector3(-0.062, 0.622, -0.112), Vector3(1.0, 1.1, 0.8), 10)
	if trim != main:
		Build.torus(scarf, 0.118, 0.139, trim, Vector3(0.0, 0.628, 0.0), Vector3(4.0, 0.0, 3.0))
	for end: Array in [[Vector3(-0.07, 0.606, -0.118), 0.17, 0.4, 14.0, -1.0], [Vector3(0.088, 0.62, 0.104), 0.3, 1.25, -12.0, 0.0]]:
		var tail := Build.pivot(scarf, end[0], Vector3(end[3], 0.0, 4.0 * float(end[4])))
		var long: float = end[1]
		Build.rope(tail, [Vector3.ZERO, Vector3(0.0, -long * 0.5, 0.0), Vector3(0.0, -long, 0.0)], [0.03, 0.04, 0.043], main, 8, 3, 0.36)
		if trim != main:
			for k in 3:
				Build.box(tail, Vector3(0.084, 0.022, 0.034), trim, Vector3(0.0, -long * (0.4 + k * 0.24), 0.0))
		# A fringe along its edge.
		for k in 4:
			Build.cylinder(tail, 0.006, 0.004, 0.035, trim, Vector3(-0.027 + k * 0.018, -long - 0.026, 0.0), Vector3.ZERO, 5)
		Build.bake(tail)
		girl.sway(tail, end[4], end[2])
	Build.bake(scarf)


## The way a necklace runs round her neck and down on her chest, from the back
## of her neck and round to it again. Over a jacket it has to be a little wider.
static func _round_her_neck(over_jacket: bool) -> Array[Vector3]:
	var way: Array[Vector3] = []
	for i in 29:
		var a := lerpf(-PI, PI, i / 28.0)
		# How near the front it is: 0 at the back of her neck, 1 in the middle of her chest.
		var front := pow(0.5 + 0.5 * cos(a), 2.0)
		var height := lerpf(0.628, 0.535, front)
		var wide := maxf(_dress_radius(height) + (0.052 if over_jacket else 0.016), 0.132 if over_jacket else 0.126)
		way.append(Vector3(sin(a) * wide, height, -cos(a) * wide))
	return way


## A necklace along the points in `way`. What hangs on it hangs from the middle one.
static func _necklace(parent: Node3D, style: String, main: Material, trim: Material, way: Array[Vector3]) -> void:
	@warning_ignore("integer_division")
	var front := way[way.size() / 2]
	if style == "beads" or style == "candy":
		# Round beads all the way, the middle ones bigger.
		var sweets := [main, trim, Mat.pair(Pal.GRASS), Mat.pair(Pal.WHITE), Mat.pair(Pal.DENIM)]
		for i in range(0, way.size() - 1):
			var big := 0.013 + 0.009 * clampf(1.0 - way[i].distance_to(front) * 4.0, 0.0, 1.0)
			Build.sphere(parent, big, sweets[i % sweets.size()] if style == "candy" else main, way[i], Vector3.ONE, 7)
		Build.bake(parent)
		return
	if style == "lights":
		_light_string(parent, main, way, front)
		return
	var gold := Mat.cel(Color("f0c75e"), Color("c4953a"))
	for i in way.size() - 1:
		Critter.stick(parent, way[i], way[i + 1], 0.0065, 0.0065, gold if style != "crystal" else main)
	# Bigger than a real one would be, so that it shows from where the camera is.
	# On her it leans out as her dress does, which gets wider all the way down.
	var worn := front.z < -0.05
	var charm := Build.pivot(parent, front + Vector3(0.0, -0.055, -0.04 if worn else -0.016), Vector3(21.0 if worn else 0.0, 0.0, 0.0))
	charm.scale = Vector3.ONE * 1.5
	match style:
		"heart":
			# A gold heart behind the red one, as a rim: her own dress is red too.
			for layer in 2:
				var heart := Build.pivot(charm, Vector3(0.0, -0.002 * (1 - layer), 0.012 * (1 - layer)))
				heart.scale = Vector3.ONE * (1.32 if layer == 0 else 1.0)
				for side: float in [-1.0, 1.0]:
					Build.sphere(heart, 0.024, gold if layer == 0 else main, Vector3(0.018 * side, 0.012, 0.0), Vector3(1.0, 1.0, 0.55), 9)
					Build.box(heart, Vector3(0.034, 0.053, 0.022), gold if layer == 0 else main, Vector3(0.0105 * side, -0.01, 0.0), Vector3(0.0, 0.0, 41.0 * side))
		"star":
			Build.sphere(charm, 0.023, main, Vector3.ZERO, Vector3(1.0, 1.0, 0.6), 8)
			for k in 5:
				var a := k * TAU / 5.0
				Critter.stick(charm, Vector3(sin(a), cos(a), 0.0) * 0.008, Vector3(sin(a), cos(a), 0.0) * 0.053, 0.02, 0.001, main)
			Build.sphere(charm, 0.01, trim, Vector3(0.0, 0.0, -0.016), Vector3.ONE, 6)
		"moon":
			for k in 11:
				var a := lerpf(0.75, TAU - 0.75, k / 10.0)
				Build.sphere(charm, 0.004 + 0.013 * sin(k / 10.0 * PI), main, Vector3(cos(a) * 0.034, sin(a) * 0.034, 0.0), Vector3(1.0, 1.0, 0.8), 7)
			Build.sphere(charm, 0.011, trim, Vector3(0.014, 0.0, 0.0), Vector3.ONE, 7)
		"flower":
			for k in 5:
				var a := k * TAU / 5.0
				Build.sphere(charm, 0.021, main, Vector3(sin(a), cos(a), 0.0) * 0.026, Vector3(1.0, 1.0, 0.5), 8)
			Build.sphere(charm, 0.017, Mat.pair(Pal.YELLOW), Vector3(0.0, 0.0, -0.006), Vector3(1.0, 1.0, 0.8), 8)
			for side: float in [-1.0, 1.0]:
				Build.sphere(parent, 0.016, trim, front + Vector3(0.034 * side, -0.002, -0.008), Vector3(1.4, 0.7, 0.5), 6)
		"paw":
			Build.cylinder(charm, 0.045, 0.045, 0.016, main, Vector3.ZERO, Vector3(90.0, 0.0, 0.0), 16)
			Build.sphere(charm, 0.019, trim, Vector3(0.0, -0.013, -0.008), Vector3(1.15, 0.9, 0.5), 8)
			for k in 4:
				var a := (k - 1.5) * 0.52
				Build.sphere(charm, 0.0085, trim, Vector3(sin(a) * 0.029, -0.012 + cos(a) * 0.033, -0.008), Vector3(0.9, 1.2, 0.6), 6)
		"crystal":
			# The glowing Mars stone.
			var glow := Mat.glow(Color("7ff0d8"))
			Build.cylinder(charm, 0.023, 0.018, 0.04, glow, Vector3(0.0, 0.0, 0.0), Vector3.ZERO, 6)
			Build.cylinder(charm, 0.0, 0.023, 0.022, glow, Vector3(0.0, 0.031, 0.0), Vector3.ZERO, 6)
			Build.cylinder(charm, 0.018, 0.0, 0.032, Mat.glow(Color("d6fff4")), Vector3(0.0, -0.036, 0.0), Vector3.ZERO, 6)
			for side: float in [-1.0, 1.0]:
				Build.sphere(parent, 0.014, trim, front + Vector3(0.03 * side, 0.002, -0.004), Vector3.ONE, 7)
			Critter.halo(charm, Color("7ff0d8"), Vector3(0.0, 0.0, -0.03), 0.34)
	Build.bake(parent)


## A string of Christmas lights: round her neck and down round her dress to the hem.
static func _light_string(parent: Node3D, cord: Material, way: Array[Vector3], front: Vector3) -> void:
	var line: Array[Vector3] = []
	if front.z > -0.05:
		line = way  # on its hook
	else:
		var over_jacket := -front.z - _dress_radius(front.y) > 0.03
		for i in 84:
			var part := i / 83.0
			var high := lerpf(0.615, 0.315, part)
			var wide := _coat_radius(high) + 0.022 if over_jacket else maxf(_dress_radius(high) + 0.02, 0.12)
			line.append(Vector3(sin(part * TAU * 3.5) * wide, high, -cos(part * TAU * 3.5) * wide))
	var colors := [Color("ff5a4e"), Color("ffd84a"), Color("6fe07a"), Color("6fb8ff"), Color("ff8fd0")]
	for i in line.size() - 1:
		Critter.stick(parent, line[i], line[i + 1], 0.005, 0.005, cord)
	for i in range(1, line.size(), 4 if line.size() > 40 else 3):
		Build.sphere(parent, 0.0175, Mat.glow(colors[(i / 4) % 5]), line[i] - Vector3(0.0, 0.012, 0.0), Vector3(1.0, 1.25, 1.0), 7)
	Build.bake(parent)
	if front.z <= -0.05:
		Critter.halo(parent, Color("ffcf7a"), Vector3(0.0, 0.45, 0.0), 1.1)


## Boots over her socks: a wide top, a round shiny toe and a thick sole.
static func _boots(girl: Node3D, main: Material) -> void:
	for shin_name in ["shin_l", "shin_r"]:
		var boot := Build.pivot(girl.parts[shin_name], Vector3(0.0, -0.13, 0.0), Vector3(0.0, 7.0 if shin_name == "shin_l" else -7.0, 0.0))
		_keep(girl, boot)
		Build.lathe(boot, [Vector3(0.05, 0.088, 0.0), Vector3(0.059, 0.094, 0.0), Vector3(0.062, 0.086, 0.0), Vector3(0.06, 0.07, 0.0), Vector3(0.053, 0.066, 0.0), Vector3(0.05, 0.04, 0.0),
				Vector3(0.052, 0.01, 0.0), Vector3(0.05, -0.02, 0.0)], main, Vector3.ZERO, Vector3.ZERO, 16)
		Build.sphere(boot, 1.0, main, Vector3(0.0, -0.008, -0.024), Vector3(0.056, 0.041, 0.082), 16)
		Build.sphere(boot, 1.0, Mat.pair(Pal.DARK), Vector3(0.0, -0.037, -0.022), Vector3(0.059, 0.014, 0.086), 16)
		Build.sphere(boot, 1.0, Mat.glow(Pal.WHITE[0]), Vector3(0.018, 0.019, -0.062), Vector3(0.012, 0.006, 0.016), 8)
		Build.bake(boot)


## Two rocket tanks with fins on her back, a dial between them, and straps over
## her shoulders. The flames are made by jetpack.gd.
static func _jetpack(girl: Node3D, main: Material, trim: Material, over_jacket: bool) -> void:
	var pack := Build.pivot(girl.parts["body"], Vector3(0.0, 0.46, 0.18))
	_keep(girl, pack)
	var dark := Mat.pair(Pal.DARK)
	var red := Mat.pair(Pal.RED)
	var gold := Mat.pair(Pal.YELLOW)
	var out := 0.026 if over_jacket else 0.0
	for side: float in [-1.0, 1.0]:
		var tank := Build.pivot(pack, Vector3(0.08 * side, 0.0, 0.0))
		Build.lathe(tank, [Vector3(0.066, 0.118, 0.0), Vector3(0.071, 0.1, 0.0), Vector3(0.072, 0.0, 0.0), Vector3(0.07, -0.1, 0.0), Vector3(0.05, -0.125, 0.0)], main, Vector3.ZERO, Vector3.ZERO, 16)
		Build.lathe(tank, [Vector3(0.0, 0.222, 0.0), Vector3(0.014, 0.215, 0.0), Vector3(0.042, 0.172, 0.0), Vector3(0.064, 0.124, 0.0), Vector3(0.067, 0.114, 0.0)], red, Vector3.ZERO, Vector3.ZERO, 16)
		for height: float in [0.07, -0.06]:
			Build.lathe(tank, [Vector3(0.07, height + 0.016, 0.0), Vector3(0.0765, height + 0.012, 0.0), Vector3(0.0765, height - 0.012, 0.0), Vector3(0.07, height - 0.016, 0.0)], trim, Vector3.ZERO, Vector3.ZERO, 16)
		Build.lathe(tank, [Vector3(0.03, -0.12, 0.0), Vector3(0.034, -0.14, 0.0), Vector3(0.056, -0.185, 0.0), Vector3(0.05, -0.185, 0.0), Vector3(0.02, -0.145, 0.0)], dark, Vector3.ZERO, Vector3.ZERO, 14)
		# A fin on the outside.
		Build.rope(tank, [Vector3(0.066 * side, 0.02, 0.01), Vector3(0.108 * side, -0.05, 0.014), Vector3(0.128 * side, -0.135, 0.018), Vector3(0.07 * side, -0.1, 0.01)], [0.008, 0.016, 0.012, 0.01], red, 7, 3, 0.45)
		# The strap: over her shoulder, down her chest and back under her arm.
		Build.rope(pack, [Vector3(0.066 * side, 0.13, -0.07), Vector3(0.07 * side, 0.172 + out * 0.6, -0.17), Vector3(0.076 * side, 0.13, -0.284 - out), Vector3(0.094 * side, 0.03, -0.287 - out),
				Vector3((0.142 + out) * side, -0.025, -0.18), Vector3(0.1 * side, -0.03, -0.06)], [0.013, 0.015, 0.015, 0.015, 0.013, 0.012], dark, 8, 4, 0.7)
		Build.box(pack, Vector3(0.036, 0.026, 0.016), gold, Vector3(0.088 * side, 0.07, -0.303 - out), Vector3(-5.0, 0.0, 0.0))
	# The middle: a dial, and pipes from tank to tank.
	Build.box(pack, Vector3(0.07, 0.16, 0.06), dark, Vector3(0.0, 0.01, -0.02))
	Build.cylinder(pack, 0.03, 0.03, 0.02, gold, Vector3(0.0, 0.05, 0.02), Vector3(90.0, 0.0, 0.0), 14)
	Build.cylinder(pack, 0.023, 0.023, 0.024, Mat.glow(Color("fff3c4")), Vector3(0.0, 0.05, 0.021), Vector3(90.0, 0.0, 0.0), 14)
	Build.box(pack, Vector3(0.005, 0.02, 0.004), red, Vector3(0.005, 0.056, 0.035), Vector3(0.0, 0.0, -32.0))
	for height: float in [-0.02, -0.05]:
		Build.rope(pack, [Vector3(-0.05, height, 0.03), Vector3(0.0, height - 0.006, 0.042), Vector3(0.05, height, 0.03)], [0.008, 0.008, 0.008], gold, 6)
	Build.bake(pack)


## Butterfly wings: two on each side, dark round the edge, with pale spots.
## wings.gd moves them.
static func _wings(girl: Node3D, main: Material, trim: Material) -> void:
	var root := Build.pivot(girl.parts["body"], Vector3(0.0, 0.46, 0.15))
	_keep(girl, root)
	var dark := Mat.pair(Pal.PLUM)
	var pale := Mat.pair(Pal.WHITE)
	var both := []
	for side: float in [-1.0, 1.0]:
		var wing := Build.pivot(root, Vector3(0.012 * side, 0.0, 0.0))
		wing.set_meta("side", side)
		wing.rotation.y = -side * 0.4
		both.append(wing)
		var upper: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(0.1, 0.17), Vector2(0.27, 0.36), Vector2(0.45, 0.4), Vector2(0.5, 0.27), Vector2(0.42, 0.1), Vector2(0.24, -0.01)]
		var lower: Array[Vector2] = [Vector2(0.0, 0.02), Vector2(0.2, 0.01), Vector2(0.35, -0.08), Vector2(0.36, -0.24), Vector2(0.26, -0.33), Vector2(0.18, -0.26), Vector2(0.08, -0.12)]
		for half: Array in [[upper, Vector2(0.26, 0.2)], [lower, Vector2(0.22, -0.13)]]:
			var heart: Vector2 = half[1]
			_petal(wing, half[0], heart, 1.0, side, 0.004, dark)
			_petal(wing, half[0], heart, 0.8, side, 0.009, main)
			_petal(wing, half[0], heart, 0.42, side, 0.013, trim)
		for spot: Vector2 in [Vector2(0.42, 0.355), Vector2(0.46, 0.27), Vector2(0.41, 0.15), Vector2(0.33, -0.22), Vector2(0.27, -0.29)]:
			Build.sphere(wing, 0.017, pale, Vector3(spot.x * side, spot.y, 0.0), Vector3(1.0, 1.0, 0.7), 8)
		Build.bake(wing)
	girl.parts["wings"] = both


## A flat leaf shape with this outline, seen from both sides, made `size` times
## as big round `heart`. `thick` is how far it stands out on either side.
static func _petal(parent: Node3D, outline: Array[Vector2], heart: Vector2, size: float, side: float, thick: float, mat: Material) -> void:
	var line := PackedVector2Array()
	var many := outline.size()
	for i in many:
		for k in 4:
			var at := outline[i].cubic_interpolate(outline[(i + 1) % many], outline[posmod(i - 1, many)], outline[(i + 2) % many], k / 4.0)
			line.append(heart + (at - heart) * size)
	var corners := Geometry2D.triangulate_polygon(line)
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	for face: float in [-1.0, 1.0]:
		for t in range(0, corners.size(), 3):
			var tri: Array[Vector3] = []
			for k in 3:
				tri.append(Vector3(line[corners[t + k]].x * side, line[corners[t + k]].y, thick * face))
			if (tri[2] - tri[0]).cross(tri[1] - tri[0]).z * face < 0.0:
				tri = [tri[0], tri[2], tri[1]]
			for corner in tri:
				points.append(corner)
				normals.append(Vector3(0.0, 0.35, face).normalized())
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	Build.add(parent, mesh, mat)


## The baby monkey from the jungle planet, holding on to her shoulders. It is
## alive: it looks about and turns its head (monkey.gd).
static func _baby_monkey(girl: Node3D, over_pack: bool) -> void:
	var baby := Monkey.new()
	baby.coat = 4
	baby.pose = "hug"
	baby.scale = Vector3.ONE * 0.62
	baby.position = Vector3(0.0, 0.4, 0.37) if over_pack else Vector3(0.0, 0.33, 0.235)
	girl.parts["body"].add_child(baby)
	_keep(girl, baby)


## Holds a garment that nobody is wearing (see piece()).
class Form extends Node3D:
	var parts := {}
	var outfit_pieces: Array = []

	## Nothing flutters on a hanger.
	func sway(_node: Node3D, _side: float, _loose: float) -> void:
		pass
