extends Node3D
## A market stall with a cat behind the counter.
## `kind` is "kiosk", "goods", "clothes", "night", "shroom" or "mars" (one of the shops in
## items.gd) and must be set before the stall is added to the world.
## Customers stand at the front, which is toward -Z.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Decor := preload("res://scripts/decor.gd")
const Cat := preload("res://scripts/cat.gd")
const Items := preload("res://scripts/items.gd")
const Rack := preload("res://scripts/rack.gd")
const Outfit := preload("res://scripts/outfit.gd")
const BikeTrack := preload("res://scripts/bike_track.gd")

## The stall roof ends here; the name board stands on top of it.
const BOARD_BOTTOM := 2.67

var kind := "kiosk"
var keeper: Cat

var _title := ""
var _icon: Node3D
var _icon_height := 4.0
var _time := 0.0


func _ready() -> void:
	add_to_group("interactable")
	_title = Items.SHOPS[kind]["title"]
	_build()


## How far `from` is from the spot in front of the counter.
func reach_distance(from: Vector3) -> float:
	return from.distance_to(global_transform * Vector3(0.0, 0.5, -1.9))


func prompt() -> String:
	return "[E]  " + _title


func interact(_player: Node) -> void:
	Game.shop_requested.emit(kind)


func _process(delta: float) -> void:
	_time += delta
	_icon.rotation.y += delta * 0.8
	_icon.position.y = _icon_height + sin(_time * 1.5) * 0.08


func _build() -> void:
	var wood := Mat.pair(Pal.WOOD)
	var dark := Mat.pair(Pal.DARK)
	var cream := Mat.pair(Pal.CREAM)

	var roof_colors: Array = Pal.RED
	var wall_colors: Array = Pal.CREAM
	var fur: Array = Pal.GINGER
	var belly: Array = Pal.CREAM
	# Long names go on two lines so the letters can stay big. Finnish needs a
	# hyphen where one word is split over two lines.
	var board_text := _title.to_upper()
	match kind:
		"goods":
			roof_colors = Pal.LEAF
			wall_colors = Pal.SAND
			fur = Pal.DARK
			board_text = "TAVARA-\nKAUPPA"
		"clothes":
			roof_colors = Pal.ROSE
			fur = Pal.WHITE
			belly = Pal.PINK
			board_text = "VAATE-\nKAUPPA"
		"night":
			roof_colors = Pal.PLUM
			wall_colors = Pal.SAND
			fur = Pal.GREY
			board_text = "YÖKIOSKI"
		"shroom":
			roof_colors = [Color("ef476f"), Color("b83a68")]
			wall_colors = Pal.WHITE
			fur = Pal.PLUM
			belly = Pal.PINK
			board_text = "SIENI-\nKIOSKI"
		"mars":
			roof_colors = [Color("8fdcb4"), Color("5fae8a")]
			wall_colors = Pal.WHITE
			fur = [Color("9fdc8c"), Color("69ab66")]
			belly = [Color("e4f6c6"), Color("b9d59a")]
			board_text = "MARS-\nKIOSKI"
		"jungle":
			roof_colors = [Color("f2d24c"), Color("c9a52e")]
			wall_colors = Pal.SAND
			fur = Pal.WHITE
			belly = Pal.PINK
			board_text = "BANAANI-\nBAARI"
	var roof_mat := Mat.pair(roof_colors)
	var two_lines := board_text.contains("\n")
	var board_height := 1.36 if two_lines else 0.92
	var board_y := BOARD_BOTTOM + board_height * 0.5
	_icon_height = BOARD_BOTTOM + board_height + 0.75

	# Floor, sunk a little so the curved ground never shows a gap underneath.
	Build.box(self, Vector3(3.5, 0.5, 2.7), dark, Vector3(0.0, -0.13, 0.0))
	# Back wall and four corner posts.
	Build.box(self, Vector3(3.2, 2.1, 0.14), Mat.pair(wall_colors), Vector3(0.0, 1.17, 1.15))
	for x in [-1.55, 1.55]:
		for z in [-1.15, 1.15]:
			Build.box(self, Vector3(0.16, 2.4, 0.16), wood, Vector3(x, 1.3, z))
	# Counter with a pale top.
	Build.box(self, Vector3(3.0, 0.86, 0.5), wood, Vector3(0.0, 0.55, -1.0))
	Build.box(self, Vector3(3.3, 0.08, 0.72), cream, Vector3(0.0, 1.02, -1.0))

	# Striped awning, sloping down toward the front.
	var roof := Build.pivot(self, Vector3(0.0, 2.62, -0.15), Vector3(-10.0, 0.0, 0.0))
	for i in 9:
		Build.box(roof, Vector3(0.4, 0.08, 3.3), roof_mat if i % 2 == 0 else cream, Vector3(-1.6 + i * 0.4, 0.0, 0.0))
	Build.box(roof, Vector3(3.7, 0.16, 0.1), dark, Vector3(0.0, -0.05, -1.68))

	# Name board above the front, on two short posts.
	for x in [-1.1, 1.1]:
		Build.box(self, Vector3(0.1, 0.5, 0.1), wood, Vector3(x, 2.62, -1.3))
	Build.box(self, Vector3(3.05, board_height + 0.15, 0.06), dark, Vector3(0.0, board_y, -1.27))
	Build.box(self, Vector3(2.9, board_height, 0.08), cream, Vector3(0.0, board_y, -1.3))
	var label := Label3D.new()
	label.text = board_text
	label.font_size = 96
	# Two-line and long names get smaller letters so they fit the board.
	label.pixel_size = 0.0052 if two_lines or board_text.length() > 6 else 0.0066
	label.line_spacing = -22.0
	label.modulate = Pal.COFFEE
	label.outline_size = 0
	label.double_sided = false
	label.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	label.position = Vector3(0.0, board_y, -1.35)
	label.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	add_child(label)

	# A warm lantern hanging at each front corner.
	for x in [-1.55, 1.55]:
		Build.box(self, Vector3(0.2, 0.05, 0.2), dark, Vector3(x, 2.13, -1.42))
		Build.box(self, Vector3(0.15, 0.2, 0.15), Mat.glow(Pal.GOLD), Vector3(x, 2.0, -1.42))
		Build.box(self, Vector3(0.18, 0.04, 0.18), dark, Vector3(x, 1.88, -1.42))

	# The shopkeeper, sitting on a crate so its head shows over the counter.
	Build.box(self, Vector3(0.7, 0.5, 0.7), dark, Vector3(0.0, 0.37, 0.15))
	keeper = Cat.new()
	keeper.fur = fur
	keeper.belly = belly
	keeper.feelers = kind == "mars"
	keeper.position = Vector3(0.0, 0.62, 0.15)
	add_child(keeper)

	# A big slowly turning picture of what the shop is about, and goods on the counter.
	match kind:
		"goods":
			# A rod, not a fish: a fish up here would suggest this shop buys fish.
			_icon = Decor.rod()
			_goods_on_counter()
		"clothes":
			_icon = Decor.bow()
			_clothes_on_counter()
		"night":
			_icon = Decor.lollipop()
			_drinks_on_counter()
		"jungle":
			_icon = Node3D.new()
			for k in 3:
				var fruit := BikeTrack.banana(0.62)
				fruit.rotation_degrees = Vector3(0.0, k * 120.0, 0.0)
				fruit.position = Vector3(0.0, -0.1, 0.0)
				_icon.add_child(fruit)
			_drinks_on_counter()
		"mars":
			# The feelers it sells.
			_icon = Node3D.new()
			var band := Outfit.piece("feelers")
			band.scale = Vector3.ONE * 2.6
			band.position.y = -0.4
			_icon.add_child(band)
			_drinks_on_counter()
		"shroom":
			# The jetpack it sells, so that she can see where to get one.
			_icon = Node3D.new()
			var pack := Outfit.piece("jetpack")
			pack.scale = Vector3.ONE * 2.8
			pack.position.y = -0.45
			_icon.add_child(pack)
			_drinks_on_counter()
		_:
			_icon = Decor.candy()
			_sweets_on_counter()
	_icon.position = Vector3(0.0, _icon_height, -0.9)
	add_child(_icon)

	Decor.solid_box(self, Vector3(3.5, 3.2, 2.7), Vector3(0.0, 1.4, 0.0))
	Build.bake(self, true)


func _sweets_on_counter() -> void:
	var cream := Mat.pair(Pal.CREAM)
	var colors := [Mat.pair(Pal.RED), Mat.pair(Pal.ROSE), Mat.pair(Pal.GRASS), Mat.pair(Pal.GINGER)]
	# A bowl heaped with sweets.
	Build.cylinder(self, 0.26, 0.18, 0.12, Mat.pair(Pal.ROCK), Vector3(0.85, 1.12, -1.0), Vector3.ZERO, 10)
	for i in 9:
		var a := i * TAU / 9.0
		var ring := 0.13 if i < 6 else 0.0
		var lift := 1.2 if i < 6 else 1.26
		Build.sphere(self, 0.062, colors[i % 4], Vector3(0.85 + cos(a) * ring, lift, -1.0 + sin(a) * ring),
				Vector3.ONE, 7)
	# A jar of lollipops.
	Build.cylinder(self, 0.11, 0.11, 0.2, cream, Vector3(-0.85, 1.16, -1.0), Vector3.ZERO, 10)
	for i in 3:
		var lean := Vector3(-12.0 + i * 12.0, 0.0, -14.0 + i * 14.0)
		var stick := Build.pivot(self, Vector3(-0.85, 1.2, -1.0), lean)
		Build.cylinder(stick, 0.012, 0.012, 0.34, cream, Vector3(0.0, 0.17, 0.0), Vector3.ZERO, 5)
		Build.cylinder(stick, 0.085, 0.085, 0.035, colors[i], Vector3(0.0, 0.37, 0.0), Vector3(90.0, 0.0, 0.0), 10)


func _drinks_on_counter() -> void:
	var cream := Mat.pair(Pal.CREAM)
	var colors := [Mat.pair(Pal.RED), Mat.pair(Pal.GRASS), Mat.pair(Pal.GINGER), Mat.pair(Pal.ROSE)]
	# A row of soda bottles.
	for i in 4:
		var at := Vector3(0.55 + i * 0.2, 1.06, -1.0)
		Build.cylinder(self, 0.06, 0.07, 0.22, colors[i], at + Vector3(0.0, 0.11, 0.0), Vector3.ZERO, 8)
		Build.cylinder(self, 0.025, 0.045, 0.1, colors[i], at + Vector3(0.0, 0.27, 0.0), Vector3.ZERO, 8)
		Build.cylinder(self, 0.03, 0.03, 0.03, cream, at + Vector3(0.0, 0.33, 0.0), Vector3.ZERO, 8)
	# A jar of lollipops.
	Build.cylinder(self, 0.11, 0.11, 0.2, cream, Vector3(-0.85, 1.16, -1.0), Vector3.ZERO, 10)
	for i in 3:
		var lean := Vector3(-12.0 + i * 12.0, 0.0, -14.0 + i * 14.0)
		var stick := Build.pivot(self, Vector3(-0.85, 1.2, -1.0), lean)
		Build.cylinder(stick, 0.012, 0.012, 0.34, cream, Vector3(0.0, 0.17, 0.0), Vector3.ZERO, 5)
		Build.cylinder(stick, 0.085, 0.085, 0.035, colors[i], Vector3(0.0, 0.37, 0.0), Vector3(90.0, 0.0, 0.0), 10)


func _goods_on_counter() -> void:
	var wood := Mat.pair(Pal.WOOD)
	# Fishing rods leaning in the corner.
	for i in 3:
		var rod := Build.pivot(self, Vector3(1.15 + i * 0.12, 0.12, -1.42), Vector3(6.0, 0.0, -5.0 - i * 4.0))
		Build.cylinder(rod, 0.01, 0.022, 1.9, wood, Vector3(0.0, 0.95, 0.0), Vector3.ZERO, 6)
		Build.cylinder(rod, 0.04, 0.04, 0.035, Mat.pair(Pal.RED), Vector3(0.035, 0.45, 0.0), Vector3(0.0, 0.0, 90.0), 8)
	# A bucket with a fish in it, and a red tackle box.
	Build.cylinder(self, 0.19, 0.15, 0.28, Mat.pair(Pal.ROCK), Vector3(0.8, 1.2, -1.0), Vector3.ZERO, 10)
	var catch_of_the_day := Decor.fish()
	catch_of_the_day.position = Vector3(0.8, 1.33, -1.0)
	catch_of_the_day.rotation_degrees = Vector3(-70.0, 30.0, 0.0)
	add_child(catch_of_the_day)
	Build.box(self, Vector3(0.42, 0.2, 0.26), Mat.pair(Pal.RED), Vector3(-0.8, 1.16, -1.0))
	Build.box(self, Vector3(0.44, 0.04, 0.28), Mat.pair(Pal.DARK), Vector3(-0.8, 1.27, -1.0))


func _clothes_on_counter() -> void:
	var dark := Mat.pair(Pal.DARK)
	# The bow on a little display stand.
	Build.cylinder(self, 0.1, 0.12, 0.04, dark, Vector3(0.85, 1.08, -1.0), Vector3.ZERO, 10)
	Build.cylinder(self, 0.015, 0.015, 0.3, dark, Vector3(0.85, 1.23, -1.0), Vector3.ZERO, 6)
	var display := Decor.bow()
	display.scale = Vector3.ONE * 0.38
	display.position = Vector3(0.85, 1.45, -1.0)
	add_child(display)
	# Folded cloth in a neat pile.
	var cloths := [Mat.pair(Pal.RED), Mat.pair(Pal.GRASS), Mat.pair(Pal.ROSE)]
	for i in 3:
		Build.box(self, Vector3(0.44 - i * 0.03, 0.07, 0.3 - i * 0.02), cloths[i], Vector3(-0.8, 1.1 + i * 0.075, -1.0))
	# The coat rack beside the stall is where she changes into clothes she already owns.
	var rack := Rack.new()
	rack.position = Vector3(-3.25, 0.0, -0.7)
	add_child(rack)
