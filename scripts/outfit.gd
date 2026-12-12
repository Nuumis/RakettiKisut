extends RefCounted
## Dresses the girl: builds whatever she is wearing onto her model.
## Each item's "style" in items.gd picks one of the shapes below, and its
## "color" and "trim" name the colours. To add a new kind of garment, add a
## style here and use it from items.gd.
##
## Sizes are in metres and positions are measured on her model in girl.gd:
## her feet are at height 0, the dress runs from 0.27 to 0.61, her shoulders
## are at 0.575 and the middle of her head is 0.8 up.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Items := preload("res://scripts/items.gd")
const Critter := preload("res://scripts/critter.gd")


## Takes off everything put on last time, then puts on exactly what `wearing`
## says (part of her -> item id). `girl` is the node made by girl.gd.
static func dress(girl: Node3D, wearing: Dictionary) -> void:
	var pieces: Array = girl.outfit_pieces
	for piece in pieces:
		if is_instance_valid(piece):
			piece.queue_free()
	pieces.clear()
	var parts: Dictionary = girl.parts

	# Her dress and shoes are always there; clothes only change their colours.
	var dress_colors: Array = Pal.RED
	var hem_colors: Array = Pal.CREAM
	if wearing.has("dress") and Items.ITEMS.has(wearing["dress"]):
		var chosen: Dictionary = Items.ITEMS[wearing["dress"]]
		dress_colors = Pal.pair_named(chosen["color"])
		hem_colors = Pal.pair_named(chosen["trim"])
	parts["dress"].material_override = Mat.pair(dress_colors)
	parts["hem"].material_override = Mat.pair(hem_colors)
	parts["collar"].material_override = Mat.pair(hem_colors)
	for lock in parts["fringe"]:
		lock.visible = true  # a hat that covers her forehead hides it again below
	var shoe_colors: Array = Pal.DARK
	if wearing.has("feet") and Items.ITEMS.has(wearing["feet"]):
		shoe_colors = Pal.pair_named(Items.ITEMS[wearing["feet"]]["color"])
	parts["shoe_l"].material_override = Mat.pair(shoe_colors)
	parts["shoe_r"].material_override = Mat.pair(shoe_colors)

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
			"feet":
				_boots(girl, main)
			"back":
				_jetpack(girl, main, trim)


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
			form.parts = {"body": body, "arm_l": Build.pivot(body, Vector3(-0.125, 0.575, 0.0), Vector3(0.0, 0.0, -10.0)),
					"arm_r": Build.pivot(body, Vector3(0.125, 0.575, 0.0), Vector3(0.0, 0.0, 10.0))}
			_jacket(form, style, main, trim)
		"neck":
			form.parts = {"body": Build.pivot(form, Vector3(0.0, -0.64, 0.0))}
			_scarf(form, main, trim)
		"dress":
			Build.cylinder(form, 0.085, 0.215, 0.34, main, Vector3(0.0, -0.175, 0.0))
			Build.cylinder(form, 0.22, 0.225, 0.035, trim, Vector3(0.0, -0.34, 0.0))
			Build.cylinder(form, 0.1, 0.115, 0.04, trim, Vector3(0.0, -0.01, 0.0))
		"head":
			# How far each hat has to be moved for its lowest edge to rest on a shelf.
			var rest: Vector3 = {"bow": Vector3(0.0, 0.1, -0.25), "straw": Vector3(0.0, -0.11, 0.0),
					"flowers": Vector3(0.0, -0.08, 0.0), "antlers": Vector3(0.0, -0.09, 0.0)}.get(style, Vector3(0.0, 0.1, 0.0))
			form.parts = {"head": Build.pivot(form, rest), "fringe": []}
			_headwear(form, style, main, trim)
		"feet":
			for side in [-1.0, 1.0]:
				var leg := Build.pivot(form, Vector3(0.075 * side, 0.31, 0.0))
				form.parts["leg_l" if side < 0.0 else "leg_r"] = leg
				Build.sphere(leg, 0.058, main, Vector3(0.0, -0.26, 0.0), Vector3.ONE, 10)
			_boots(form, main)
		"back":
			form.parts = {"body": Build.pivot(form, Vector3(0.0, -0.3, -0.16))}
			_jetpack(form, main, trim)
	Build.no_shadows(form)
	return form


## Hides the hair on her forehead, for hats that sit low over it.
static func _tuck_fringe(girl: Node3D) -> void:
	for lock in girl.parts["fringe"]:
		lock.visible = false


## Remembers a piece so it can be taken off again later.
static func _keep(girl: Node3D, piece: Node) -> void:
	girl.outfit_pieces.append(piece)


## How wide her dress is at a given height: it is a cone, narrow at the top.
static func _dress_radius(height: float) -> float:
	return 0.215 - (height - 0.27) / 0.34 * 0.13


static func _jacket(girl: Node3D, style: String, main: Material, trim: Material) -> void:
	var parts: Dictionary = girl.parts
	var shell := Build.pivot(parts["body"])
	_keep(girl, shell)
	# Raincoats and winter coats are long; the others stop at the waist.
	var long := style == "rain" or style == "fur"
	var bottom := 0.31 if long else 0.385
	var top := 0.635

	if style == "puffer":
		# Three puffy rings, one above the other.
		for i in 3:
			var from := lerpf(bottom, top, i / 3.0)
			var to := lerpf(bottom, top, (i + 1) / 3.0)
			var middle := (from + to) * 0.5
			var wide := _dress_radius(middle) + 0.042
			Build.sphere(shell, 1.0, main, Vector3(0.0, middle, 0.0), Vector3(wide, (to - from) * 0.64, wide), 12)
	else:
		Build.cylinder(shell, _dress_radius(top) + 0.03, _dress_radius(bottom) + 0.024, top - bottom, main,
				Vector3(0.0, (bottom + top) * 0.5, 0.0), Vector3.ZERO, 12)

	# Sleeves ride on her arms, so they swing with them.
	for arm_name in ["arm_l", "arm_r"]:
		var arm: Node3D = parts[arm_name]
		_keep(girl, Build.capsule(arm, 0.049, 0.215, main, Vector3(0.0, -0.095, 0.0)))
		_keep(girl, Build.cylinder(arm, 0.051, 0.051, 0.03, trim, Vector3(0.0, -0.198, 0.0), Vector3.ZERO, 8))

	match style:
		"rain", "hood":
			# A hood hanging down the back.
			Build.sphere(shell, 0.115, main, Vector3(0.0, 0.655, 0.085), Vector3(1.15, 0.75, 0.8), 10)
			if style == "hood":
				var belly := -(_dress_radius(0.45) + 0.03)
				Build.box(shell, Vector3(0.17, 0.07, 0.03), trim, Vector3(0.0, 0.45, belly))
		"fur":
			# Fluffy trim round the hem and the collar.
			var hem := _dress_radius(bottom) + 0.024
			Build.torus(shell, hem - 0.02, hem + 0.04, trim, Vector3(0.0, bottom, 0.0))
			Build.torus(shell, 0.07, 0.135, trim, Vector3(0.0, top + 0.005, 0.0))
		"collar":
			for side in [-1.0, 1.0]:
				Build.box(shell, Vector3(0.085, 0.03, 0.06), trim, Vector3(0.05 * side, 0.642, -0.085),
						Vector3(20.0, 0.0, -25.0 * side))
		"buttons":
			for height in [0.45, 0.52, 0.59]:
				Build.sphere(shell, 0.017, trim, Vector3(0.0, height, -(_dress_radius(height) + 0.03)), Vector3.ONE, 6)
		"stripe":
			Build.cylinder(shell, _dress_radius(0.555) + 0.036, _dress_radius(0.505) + 0.036, 0.05, trim,
					Vector3(0.0, 0.53, 0.0), Vector3.ZERO, 12)
		"puffer":
			Build.torus(shell, 0.07, 0.125, main, Vector3(0.0, top + 0.005, 0.0))


static func _headwear(girl: Node3D, style: String, main: Material, trim: Material) -> void:
	var parts: Dictionary = girl.parts
	var hat := Build.pivot(parts["head"])
	_keep(girl, hat)
	match style:
		"bow":
			# A big ribbon tied at the back of her hair, below the ears so they
			# are never hidden. It is a little wider than her head, so its tips
			# also show from the front.
			var ribbon := Build.pivot(hat, Vector3(0.0, 0.03, 0.25))
			for side in [-1.0, 1.0]:
				var loop := Build.cylinder(ribbon, 0.13, 0.025, 0.22, main, Vector3(0.125 * side, 0.0, 0.0),
						Vector3(0.0, 0.0, -90.0 * side), 8)
				loop.scale = Vector3(1.0, 1.0, 0.45)
			Build.sphere(ribbon, 0.05, Mat.cel(Pal.RED[1], Pal.RED[1].darkened(0.25)), Vector3.ZERO, Vector3.ONE, 8)
		"beanie":
			# A woolly hat pulled over her hair, with her ears poking through
			# and a bobble on top. It is a little bigger than her hair all
			# round, and her fringe is tucked away, so no hair pokes through.
			_tuck_fringe(girl)
			Build.sphere(hat, 0.236, main, Vector3(0.0, 0.065, 0.035), Vector3(1.0, 0.68, 1.0), 12)
			Build.torus(hat, 0.2, 0.248, trim, Vector3(0.0, 0.03, 0.035))
			Build.sphere(hat, 0.055, trim, Vector3(0.0, 0.232, 0.035), Vector3.ONE, 8)
		"straw":
			# A wide straw hat with a ribbon round it; her ears poke through the brim.
			Build.cylinder(hat, 0.34, 0.34, 0.018, main, Vector3(0.0, 0.135, 0.02), Vector3(-6.0, 0.0, 0.0), 16)
			Build.cylinder(hat, 0.15, 0.17, 0.1, main, Vector3(0.0, 0.19, 0.03), Vector3(-6.0, 0.0, 0.0), 14)
			Build.cylinder(hat, 0.172, 0.176, 0.03, trim, Vector3(0.0, 0.158, 0.03), Vector3(-6.0, 0.0, 0.0), 14)
		"cap":
			_tuck_fringe(girl)
			Build.sphere(hat, 0.236, main, Vector3(0.0, 0.06, 0.035), Vector3(1.0, 0.66, 1.0), 12)
			Build.box(hat, Vector3(0.24, 0.016, 0.16), main, Vector3(0.0, 0.08, -0.25), Vector3(-12.0, 0.0, 0.0))
			Build.sphere(hat, 0.022, trim, Vector3(0.0, 0.216, 0.035), Vector3.ONE, 6)
		"flowers":
			# A ring of leaves with flowers all the way round.
			var ring := Build.pivot(hat, Vector3(0.0, 0.115, 0.02), Vector3(-8.0, 0.0, 0.0))
			Build.torus(ring, 0.175, 0.205, main, Vector3.ZERO)
			var petals := [trim, Mat.pair(Pal.RED), Mat.pair(Pal.WHITE)]
			for i in 9:
				var a := i * TAU / 9.0
				Build.sphere(ring, 0.036, petals[i % 3], Vector3(cos(a) * 0.19, 0.012, sin(a) * 0.19), Vector3.ONE, 6)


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


static func _scarf(girl: Node3D, main: Material, trim: Material) -> void:
	var parts: Dictionary = girl.parts
	var scarf := Build.pivot(parts["body"])
	_keep(girl, scarf)
	Build.torus(scarf, 0.075, 0.132, main, Vector3(0.0, 0.632, 0.0))
	# One end hangs down in front.
	var tail := Build.pivot(scarf, Vector3(-0.07, 0.61, -0.1), Vector3(10.0, 0.0, 6.0))
	Build.box(tail, Vector3(0.078, 0.2, 0.03), main, Vector3(0.0, -0.1, 0.0))
	if trim != main:
		# Stripes: bands of the second colour across the hanging end and round the neck.
		for drop in [-0.05, -0.13]:
			Build.box(tail, Vector3(0.08, 0.035, 0.032), trim, Vector3(0.0, drop, 0.0))
		Build.torus(scarf, 0.118, 0.136, trim, Vector3(0.0, 0.632, 0.0))


static func _boots(girl: Node3D, main: Material) -> void:
	var parts: Dictionary = girl.parts
	# Her shoes have already been coloured; boots add a leg above each one.
	for leg_name in ["leg_l", "leg_r"]:
		var leg: Node3D = parts[leg_name]
		_keep(girl, Build.cylinder(leg, 0.056, 0.059, 0.13, main, Vector3(0.0, -0.195, 0.0), Vector3.ZERO, 8))


## Two little rocket tanks on her back, with straps over her shoulders. The
## flames are made by jetpack.gd.
static func _jetpack(girl: Node3D, main: Material, trim: Material) -> void:
	var pack := Build.pivot(girl.parts["body"], Vector3(0.0, 0.46, 0.18))
	_keep(girl, pack)
	var dark := Mat.pair(Pal.DARK)
	for side: float in [-1.0, 1.0]:
		var x := 0.08 * side
		Build.cylinder(pack, 0.07, 0.07, 0.24, main, Vector3(x, 0.0, 0.0), Vector3.ZERO, 10)
		Build.cylinder(pack, 0.0, 0.07, 0.11, trim, Vector3(x, 0.175, 0.0), Vector3.ZERO, 10)
		Build.cylinder(pack, 0.073, 0.073, 0.03, trim, Vector3(x, -0.04, 0.0), Vector3.ZERO, 10)
		Build.cylinder(pack, 0.035, 0.06, 0.07, dark, Vector3(x, -0.155, 0.0), Vector3.ZERO, 8)
		Build.box(pack, Vector3(0.03, 0.15, 0.02), dark, Vector3(0.075 * side, 0.09, -0.245), Vector3(-12.0, 0.0, 0.0))
		Build.box(pack, Vector3(0.03, 0.02, 0.22), dark, Vector3(0.075 * side, 0.165, -0.13))
	Build.sphere(pack, 0.03, Mat.glow(Color("ffd76a")), Vector3(0.0, 0.05, 0.055), Vector3.ONE, 8)


## Holds a garment that nobody is wearing (see piece()).
class Form extends Node3D:
	var parts := {}
	var outfit_pieces: Array = []
