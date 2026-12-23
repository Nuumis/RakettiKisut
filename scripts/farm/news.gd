extends Node
## What Hilla and Kaura tell: always something that is true just now (Mansikki waits for a milker, the pumpkins are ripe, the
## hens have hidden their eggs ...), the most useful first. And they notice who helps: whoever has done three kinds of
## the farm's work gets boots from Kaura, and whoever has done all six a straw hat from Hilla (Game.extra["farm_help"]).
##
##     News.helped("milk")      somewhere in the farm's things, when the work is done

const Outfit := preload("res://scripts/outfit.gd")
const Puffs := preload("res://scripts/puffs.gd")

const WORKS := ["milk", "eggs", "wool", "garden", "hay", "apples"]
## [how many kinds of work, who gives it, what (the first she has not), what is said]
const THANKS := {
	"Kaura": [3, ["boots_cow", "boots_yellow", "boots_red"], "Olet hyvä apulainen! Näillä saappailla tarkenee lätäkössäkin."],
	"Hilla": [6, ["hat_straw", "hat_straw_white"], "Olet auttanut kaikessa! Tämä hattu on sinulle, kiitos."],
}

var world
var farm: Node3D
var hilla: Node3D
var kaura: Node3D
var _next := 0.0
var _gives := {}


static func helped(what: String) -> void:
	var done: Array = Game.extra.get("farm_help", [])
	if not done.has(what):
		done.append(what)
		Game.extra["farm_help"] = done
		Game.save_game()


func _ready() -> void:
	for cat: Node3D in [hilla, kaura]:
		cat.connect("called", _said.bind(cat))


func _process(delta: float) -> void:
	_next -= delta
	if _next > 0.0 or world.player == null:
		return
	_next = 1.0
	if world.planet.arc(world.player.global_position.normalized(), farm.at(Vector2.ZERO)) > 24.0:
		return
	_tell(hilla, "Hilla", _of_hilla())
	_tell(kaura, "Kaura", _of_kaura())


func _tell(cat: Node3D, who: String, news: Array) -> void:
	if cat._doing == cat.TALKING:
		return
	var due := _due(who)
	_gives[who] = due
	if due != "":
		news = [THANKS[who][2]]
	if cat.lines != news:
		cat.lines = news
		cat._last_line = -1  # (what is newest first)


## What this cat has to give her now, or "".
func _due(who: String) -> String:
	var it: Array = THANKS[who]
	if Game.extra.get("farm_help", []).size() < int(it[0]) or Game.extra.get("farm_thanks", []).has(who):
		return ""
	for id: String in it[1]:
		if not Game.has(id):
			return id
	return ""


func _of_hilla() -> Array:
	var out := []
	var ripe := 0
	var empty := 0
	for bed in farm.beds:
		var g: float = bed.grown()
		ripe += 1 if g >= 1.0 else 0
		empty += 1 if g <= 0.0 else 0
	if ripe > 0:
		out.append("Kasvimaalla on jo kypsää. Vedä varovasti!")
	elif empty > 2:
		out.append("Penkit ovat tyhjiä. Kylvetäänkö jotain?")
	out.append("Mansikki odottaa lypsäjää navetan vieressä." if farm.milking != null and farm.milking.ready_to_milk() else "Mansikki kiittää. Se märehtii nyt rauhassa.")
	var hidden := 0
	for nest in farm.nests:
		if nest.hidden and nest.eggs > 0:
			hidden += 1
	out.append("Kanat ovat taas piilottaneet muniaan!" if hidden > 0 else "Löysit kaikki piilopesät. Kanat ihmettelevät!")
	out.append("Pilvi on nyt kevyt ja iloinen." if farm.shearing != null and farm.shearing.is_bare() else "Pilvellä on kuuma. Sakset ovat valmiina.")
	out.append("Karitsat ja vasikka juovat mielellään maitoa.")
	out.append("Ravista omenapuuta, niin omenat putoavat!")
	return out


func _of_kaura() -> Array:
	var out := []
	var friend: bool = Game.extra.get("pony_friends", []).has("Kaneli")
	if not friend:
		out.append("Kaneli pitää omenista. Tarjoa sille yksi!")
	else:
		out.append("Varsan nimi on Nöpö. Se juoksee aina emonsa mukana.")
		out.append("Hienosti hypätty! Ruusuke sopii Kanelille." if Game.extra.get("pony_rosettes", []).has("Kaneli") else "Hyppää Kanelilla kaikki neljä estettä. Siitä saa ruusukkeen!")
	out.append("Heitä heinää aidan yli, niin kaikki tulevat syömään.")
	out.append("Hyppää rohkeasti heinäkasaan!")
	out.append("Kasvimaa kasvaa, vaikka olisit poissa.")
	out.append("Traktori ei enää liiku, mutta töötätä sillä voi.")
	return out


## She has talked to one of them: if there was something to give, here it comes, in a bow from the cat to her.
func _said(what: String, cat: Node3D) -> void:
	var who := "Hilla" if cat == hilla else "Kaura"
	var id: String = _gives.get(who, "")
	if what != "talk" or id == "":
		return
	_gives[who] = ""
	var given: Array = Game.extra.get("farm_thanks", [])
	given.append(who)
	Game.extra["farm_thanks"] = given
	var girl: Node3D = world.player
	var up := girl.global_position.normalized()
	var it := Outfit.piece(id)
	world.add_child(it)
	var from: Vector3 = cat.body.global_position + up * 0.5
	var turned := Basis.looking_at((from - girl.global_position).slide(up).normalized(), up)
	it.global_transform = Transform3D(turned.scaled(Vector3.ONE * 0.4), from)
	var fly := it.create_tween()
	fly.tween_method(func(k: float) -> void:
		var to: Vector3 = girl.global_position + up * (1.25 if id.begins_with("hat") else 0.95) - girl.girl.global_basis.z.normalized() * 0.25
		var at := from.lerp(to, k) + up * sin(k * PI) * 0.45
		it.global_transform = Transform3D((turned.rotated(up, k * TAU)).scaled(Vector3.ONE * lerpf(0.4, 1.0, minf(k * 1.6, 1.0))), at), 0.0, 1.0, 0.9).set_trans(Tween.TRANS_SINE)
	fly.tween_interval(0.5)
	fly.tween_callback(func() -> void:
		Game.add(id)
		Game.save_game()
		Sfx.play("sparkle", -5.0, 1.1)
		Puffs.stars(world, girl.global_position + up * 0.8, up)
		it.queue_free())
