extends Control
## The last opening of the picnic album (ui_picnics.gd): on the left a summer sky with the clouds she has seen turn into
## something, on the right the figures of the stars. What she has not seen yet is only a wisp, or a few loose stars.

const Style := preload("res://scripts/ui_style.gd")
const Ink := preload("res://scripts/ui_ink.gd")
const SkyShow := preload("res://scripts/picnic/sky_show.gd")

const SHEET := Vector2(505.0, 580.0)
const SKY := Vector2(430.0, 474.0)
const DAY := [Color("a9d8e8"), Color("d9eee6")]
const NIGHT := [Color("263a63"), Color("4c5f8c")]
const LIT := Color("fff3c4")

var night := false
var seen := {}

static var _round: ImageTexture


func _init(at_night: bool, figures: Dictionary) -> void:
	night = at_night
	seen = figures
	size = SHEET
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## Where the figures are, as the middles of their places on the sheet.
static func spots(at_night: bool) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var corner := Vector2((SHEET.x - SKY.x) * 0.5, 80.0)
	if at_night:
		for k in 6:
			out.append(corner + Vector2(SKY.x * (0.27 + 0.46 * (k % 2)), SKY.y * (0.18 + 0.32 * (k / 2)) + (12.0 if k % 2 == 1 else -4.0)))
		return out
	for k in 10:
		var row: int = [0, 0, 0, 1, 1, 2, 2, 2, 3, 3][k]
		var column: int = [0, 1, 2, 0, 1, 0, 1, 2, 0, 1][k]
		var x := 0.18 + 0.32 * column if row % 2 == 0 else 0.33 + 0.34 * column
		out.append(corner + Vector2(SKY.x * x, SKY.y * (0.14 + 0.24 * row) + [0.0, 9.0, -5.0][column]))
	return out


func _draw() -> void:
	var item := get_canvas_item()
	draw_string(Style.font_names(), Vector2(0.0, 48.0), "Tähdet" if night else "Pilvet", HORIZONTAL_ALIGNMENT_CENTER, SHEET.x, Style.NAMES + 4, Style.INK)
	var corner := Vector2((SHEET.x - SKY.x) * 0.5, 80.0)
	var paints: Array = NIGHT if night else DAY
	var edge := Ink.outline(SKY, 12.0, 12 if night else 11, 1.6)
	Ink.shadow(item, edge, corner + Vector2(2.0, 4.0))
	Ink.cut_out(item, edge, corner, paints[0], paints[1], 40.0)
	Ink.ink(item, edge, corner, 2.2, Style.INK, 12 if night else 11)
	var figures: Dictionary = SkyShow.STARS if night else SkyShow.CLOUDS
	var places := spots(night)
	if night:
		# The small stars that belong to nothing.
		for k in 46:
			var at := corner + Vector2(18.0 + fposmod(k * 137.3, SKY.x - 36.0), 16.0 + fposmod(k * 91.7, SKY.y - 32.0))
			_disc(at, 0.8 + 0.5 * (k % 3), Color(LIT, 0.35))
	var k := 0
	for id: String in figures:
		if night:
			_stars(figures[id], places[k], 62.0, seen.has("star_" + id))
		elif seen.has(id):
			_cloud(figures[id], places[k], 51.0)
		else:
			_wisp(places[k], k)
		k += 1


## A round spot. All are painted with one small picture, so that the computer draws them in one go.
func _disc(at: Vector2, wide: Variant, color: Color) -> void:
	if _round == null:
		var picture := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		for y in 128:
			for x in 128:
				picture.set_pixel(x, y, Color(1.0, 1.0, 1.0, clampf(61.5 - Vector2(x - 63.5, y - 63.5).length(), 0.0, 1.0)))
		picture.generate_mipmaps()
		_round = ImageTexture.create_from_image(picture)
	var half: Vector2 = (wide if wide is Vector2 else Vector2(wide, wide)) * 64.0 / 61.0
	draw_texture_rect(_round, Rect2(at - half, half * 2.0), false, color)


func _cloud(figure: Array, at: Vector2, big: float) -> void:
	var puffs: Array = figure[0]
	for layer in 3:
		for puff: Array in puffs:
			var middle := at + Vector2(puff[0], -puff[1]) * big
			var wide: float = puff[2] * big
			match layer:
				0: _disc(middle, wide + 2.2, Style.INK)
				1: _disc(middle, wide, Color("d7dfe4"))
				2: _disc(middle + Vector2(-0.10, -0.14) * wide, wide * 0.87, Color("fffaf0"))
	for mark: Array in figure[1]:
		_disc(at + Vector2(mark[0], -mark[1]) * big, Vector2(mark[2], mark[3]) * big, Style.INK)


## A cloud that is nothing yet.
func _wisp(at: Vector2, k: int) -> void:
	for m in 4:
		var middle := at + Vector2(-27.0 + m * 18.0, [4.0, -3.0, 0.0, 5.0][(m + k) % 4])
		_disc(middle, [9.0, 15.0, 13.0, 8.0][m], Color(1.0, 1.0, 1.0, 1.0).lerp(DAY[0], 0.62))


func _stars(figure: Array, at: Vector2, big: float, known: bool) -> void:
	var before := at
	for star: Array in figure:
		var here := at + Vector2(star[0], -star[1]) * big
		if known and star[3] == 1:
			draw_line(before, here, Color(LIT, 0.55), 1.8, true)
		before = here
	for star: Array in figure:
		var here := at + Vector2(star[0], -star[1]) * big
		var wide: float = star[2] * big * (1.25 if known else 0.6)
		if known:
			_disc(here, wide * 2.0, Color(LIT, 0.16))
		_disc(here, wide, Color(LIT, 1.0 if known else 0.5))
