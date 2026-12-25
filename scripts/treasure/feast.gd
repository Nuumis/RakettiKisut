extends Node3D
## The great treasure is found: the whole village has a feast on the square, cats come from all the
## planets, there are fireworks, and Kapteeni Kajuutta shows what stands under the red cloth: a golden
## statue of her. It begins by itself (treasure.gd) and goes on until she has left the square for a
## while; the statue stays for ever.
##
##     Feast.begin(world, hunt)         a page of paper covers the picture for a moment, and there she is
##     Feast.statue_for(world, info)    the statue alone, in an old save

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Props := preload("res://scripts/props.gd")
const BusyCat := preload("res://scripts/busy_cat.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Statue := preload("res://scripts/treasure/statue.gd")
const Noises := preload("res://scripts/treasure/noises.gd")

## Seconds until the cloth goes, and until she can walk about.
const UNVEIL := 3.6
const FREE := 10.5
const LEAVES := 30.0
## Where she stands while the cloth goes, metres right of the statue and behind it.
const HERE := Vector2(1.15, -1.75)
const COLORS := [Color("ff5a4a"), Color("f7b92e"), Color("4fbf74"), Color("4f9fe8"), Color("f06fb4"), Color("9a6fe0")]
const COATS := ["Mirri", "Nöpö", "Kipa", "Lumi", "Raapa", "Verso", "Sintti", "Uninen", "Lippa", "Kippari", "Unikki"]

var world: Node3D
var hunt: Node3D
var statue: Node3D
var running := false

var _at := Vector3.UP
var _frame := Transform3D.IDENTITY
var _time := 0.0
var _cloth: Node3D
var _cats: Array = []
var _seat: Node3D
var _next := 0.0
var _done := {}
var _pack: Array[Node] = []


## The notes of the screen are away while the cloth falls.
func _hush(yes: bool) -> void:
	var hud := get_tree().root.find_child("Hud", true, false)
	if hud != null:
		hud.ceremony = yes


func _exit_tree() -> void:
	_hush(false)


## Where the statue stands: a place on the square with the most room round it. Always the same one, for it is written down.
static func place_for(of_world: Node3D) -> Vector3:
	var best: Vector3 = of_world.village(Vector2(0.0, 6.0))
	var most := -1.0
	for ring: float in [5.6, 6.6]:
		for k in 16:
			var a := k * TAU / 16.0
			var at := Vector2(cos(a), sin(a)) * ring
			var dir: Vector3 = of_world.village(at)
			if of_world.is_taken(dir):
				continue
			var room := 0.0
			for r: float in [1.2, 2.4, 3.6]:
				for q in 10:
					if not of_world.is_taken(of_world.village(at + Vector2.from_angle(q * TAU / 10.0) * r)):
						room += 1.0
			# (South of the fountain it is seen from the road that comes from the station.)
			room += 1.5 * sin(a)
			if room > most:
				most = room
				best = dir
	return best


static func statue_for(of_world: Node3D, info: Dictionary) -> Node3D:
	var one := Statue.new()
	one.name = "GoldenStatue"
	var look: Variant = info.get("look")
	var wearing: Variant = info.get("wearing")
	one.look = look if look is Dictionary else {}
	one.wearing = wearing if wearing is Dictionary else {}
	var list: Variant = info.get("at")
	var at := Vector3.ZERO
	if list is Array and list.size() == 3 and list.all(func(part: Variant) -> bool: return typeof(part) in [TYPE_FLOAT, TYPE_INT]):
		at = Vector3(list[0], list[1], list[2])
	if at.length() < 0.5:
		at = place_for(of_world)
	at = at.normalized()
	of_world.stand(one, at, of_world.planet.plaza_dir)
	of_world.note_thing(at, 0.8)
	of_world.horizon.watch(one, at, 0.6, 2.4)
	return one


static func begin(of_world: Node3D, of_hunt: Node3D) -> Node3D:
	var feast := new()
	feast.name = "Feast"
	feast.world = of_world
	feast.hunt = of_hunt
	of_world.add_child(feast)
	feast.add_to_group("interactable")
	feast._cover()
	return feast


## Paper over everything for a moment, and behind it the square is made ready.
func _cover() -> void:
	_hush(true)
	var layer := CanvasLayer.new()
	layer.layer = 40
	layer.custom_viewport = get_tree().root
	add_child(layer)
	var sheet := ColorRect.new()
	sheet.color = Color("f8f1cb", 0.0)
	sheet.size = Vector2(4000.0, 3000.0)  # (a full rectangle would be as big as the 3D picture, not as the screen)
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(sheet)
	var tween := create_tween()
	tween.tween_property(sheet, "color:a", 1.0, 0.45)
	tween.tween_callback(_make)
	tween.tween_interval(0.35)
	tween.tween_property(sheet, "color:a", 0.0, 0.7)
	tween.tween_callback(layer.queue_free)


func _make() -> void:
	# (She has the crown on when she sees herself in gold, and so has the statue.)
	Game.wear("hat_crown")
	var info := {"look": Game.look().duplicate(true), "wearing": Game.wearing.duplicate()}
	_at = place_for(world)
	info["at"] = [_at.x, _at.y, _at.z]
	Game.extra["statue"] = info
	Game.save_game()
	statue = statue_for(world, info)
	_frame = statue.global_transform.orthonormalized()
	# (Its -Z looks at the fountain: that is where she stands, and the feast is all round.)
	_cloth = Node3D.new()
	statue.add_child(_cloth)
	var drape := []
	for row: Array in [[2.95, 0.02], [2.90, 0.12], [2.55, 0.26], [2.0, 0.40], [1.3, 0.52], [0.6, 0.66], [0.05, 0.82]]:
		drape.append(Vector3(row[1], row[0], 0.06 * float(row[1]) / 0.82))
	Build.lathe(_cloth, drape, Mat.pair(Pal.RED), Vector3.ZERO, Vector3.ZERO, 40, 11)
	Build.sphere(_cloth, 0.05, Mat.pair(Pal.YELLOW), Vector3(0.0, 2.97, 0.0), Vector3.ONE, 8)
	_guests()
	_seat = Node3D.new()
	add_child(_seat)
	_seat.global_transform = _stand(HERE, Vector2(0.0, 0.0))
	var who: Node3D = world.player
	who.board(_seat)
	who.girl.sit(false)
	who.girl.pose_as(Callable(), 0.1)
	who.rig.show_from(_view, 0.05)
	running = true
	Noises.play("fanfare", -6.0)


## A place on the ground beside the statue, metres right and behind it, looking at another one.
func _spot(at: Vector2) -> Vector3:
	return world.planet.offset_dir(_at, _frame.basis.x, _frame.basis.z, at)


func _stand(at: Vector2, toward: Vector2) -> Transform3D:
	var dir := _spot(at)
	return Transform3D(world.planet.upright_basis(dir, _spot(toward)), world.global_position + world.planet.ground_point(dir))


func _guests() -> void:
	var works := ["accordion", "wave", "drink", "wave", "accordion", "drink", "wave", "drink", "wave", "wave", "drink"]
	var number := 0
	for k in 11:
		# All round, with room in the middle before the statue.
		var a := lerpf(-0.80, PI + 0.80, k / 10.0)
		var out := 2.5 if k % 2 else 3.3
		var at := Vector2(cos(a) * out, sin(a) * out * 0.92)
		if world.is_taken(_spot(at)):
			continue
		var cat: Node3D = BusyCat.place(world, _spot(at), _spot(Vector2(0.2, -2.4)), {"coat": COATS[k], "work": works[k], "every": Vector2(30.0, 60.0), "solid": false, "moves": true, "greets": false})
		_cats.append(cat)
		_pack.append(cat)
		number += 1
	var captain: Node3D = BusyCat.place(world, _spot(Vector2(-0.95, -0.75)), _spot(Vector2(0.4, -3.0)), {"coat": "Kapteeni Kajuutta", "work": "wave", "solid": false, "moves": true, "greets": false, "size": 1.12})
	_cats.append(captain)
	_pack.append(captain)
	for side: float in [-1.0, 1.0]:
		var at := Vector2(4.4 * side, -1.6)
		if not world.is_taken(_spot(at)):
			_put(Props.make("picnic_table:laid"), at, Vector2(0.0, -2.0))
	# Little flags from pole to pole behind them all.
	var tops := []
	for at: Vector2 in [Vector2(-4.8, 0.6), Vector2(-2.6, 4.0), Vector2(2.6, 4.0), Vector2(4.8, 0.6)]:
		if not world.is_taken(_spot(at)):
			_put(Props.make("pole"), at, Vector2.ZERO)
			tops.append(_stand(at, Vector2.ZERO) * Vector3(0.0, 2.55, 0.0))
	for k in range(1, tops.size()):
		var flags := Props.bunting(tops[k - 1], tops[k], 0.45)
		world.add_child(flags)
		_pack.append(flags)


func _put(thing: Node3D, at: Vector2, toward: Vector2) -> void:
	world.stand(thing, _spot(at), _spot(toward))
	_pack.append(thing)


## Slowly past her shoulder toward the statue, and then up and back, so that one sees all of it.
func _view() -> Transform3D:
	var k := smoothstep(0.0, UNVEIL, _time)
	var far := smoothstep(UNVEIL + 0.6, FREE - 1.0, _time)
	var from := Vector3(-0.2, 1.45, -5.4).lerp(Vector3(-0.9, 1.15, -4.2), k).lerp(Vector3(-1.2, 1.7, -7.2), far)
	var on := Vector3(0.3, 1.0, -0.5).lerp(Vector3(0.25, 1.35, 0.0), k).lerp(Vector3(0.2, 2.6, 0.0), far)
	var eye := _frame * from
	return Transform3D(Basis(), eye).looking_at(_frame * on, _frame.basis.y)


## While the cloth goes the button is for nobody else. [player.gd asks every "interactable"]
func reach_distance(_from: Vector3) -> float:
	return -1.0 if running and not _done.has("free") else INF


func prompt() -> String:
	return ""


func interact(_who: Node) -> void:
	pass


func _now(at: float, what: String) -> bool:
	if _time < at or _done.has(what):
		return false
	_done[what] = true
	return true


func _process(delta: float) -> void:
	if not running:
		return
	_time += delta
	var who: Node3D = world.player
	var here: bool = world.space.here == world
	if not _done.has("free") and (who._seat != _seat or not here):
		_done["free"] = true  # (something else has taken her away)
		_hush(false)
		if here:
			who.rig.stop_showing(0.8)
	if _now(1.2, "look") and not _done.has("free"):
		who.girl.react("hands")
	if _cloth != null:
		var pull := clampf((_time - UNVEIL + 0.35) / 0.35, 0.0, 1.0)
		var off := clampf((_time - UNVEIL) / 0.75, 0.0, 1.0)
		# It is pulled down a little first, and then it flies away over the roofs.
		_cloth.scale = Vector3(1.0 + 0.10 * pull - 0.55 * off, 1.0 - 0.06 * pull + 0.25 * off, 1.0 + 0.10 * pull - 0.55 * off)
		_cloth.position = Vector3(2.6 * off * off, 5.5 * off * off, 1.6 * off)
		_cloth.rotation.z = -1.3 * off
		if off >= 1.0:
			_cloth.queue_free()
			_cloth = null
	if _now(UNVEIL + 0.12, "gold"):
		Noises.play("fanfare", -3.0, 1.12)
		Puffs.stars(world, _frame * Vector3(0.0, 1.5, -0.3), _frame.basis.y)
		if not _done.has("free"):
			who.girl.react("laugh")
		for cat in _cats:
			cat.body.glad()
		_next = _time + 0.3
	if _now(UNVEIL + 2.6, "again") and not _done.has("free"):
		who.girl.react("laugh")
	if _time > UNVEIL and here:
		if _time > _next:
			# Many at first, then now and then as long as the feast goes on.
			_next = _time + (randf_range(0.28, 0.62) if _time < FREE + 9.0 else randf_range(2.2, 5.5))
			_burst()
	if _now(FREE, "free"):
		_hush(false)
		who.leave(_spot(HERE), _at)
		who.rig.look_toward(_frame * Vector3(0.0, 1.0, 0.0))
		who.rig.stop_showing(1.6)
	if _time > FREE and (not here or who.global_position.distance_to(_frame.origin) > LEAVES):
		end()


## One rocket of the fireworks: a spark climbs up over the roofs, and there it opens like a flower.
func _burst() -> void:
	var one := Firework.new()
	one.color = randi() % COLORS.size()
	one.top = _frame * Vector3(randf_range(-7.5, 7.5), randf_range(5.0, 9.0), randf_range(4.0, 9.0))
	one.up = _frame.basis.y
	one.size = randf_range(1.5, 2.6)
	add_child(one)


## A picture book's idea of fireworks: two rings of bright drops that spring out, hang for a moment, fall and are gone.
class Firework extends Node3D:
	var color := 0
	var top := Vector3.ZERO
	var up := Vector3.UP
	var size := 2.0
	var _age := 0.0
	var _spark: MeshInstance3D
	var _rings: Array = []
	const CLIMB := 0.55

	func _ready() -> void:
		_spark = Build.sphere(self, 0.10, Mat.glow(Color("fff0b0")), Vector3.ZERO, Vector3(0.7, 2.2, 0.7), 6)
		_spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		global_transform = Transform3D(Basis(up.cross(Vector3(0.31, 0.2, 0.92)).normalized(), up, up.cross(Vector3(0.31, 0.2, 0.92)).normalized().cross(up)), top - up * 5.0)

	func _open() -> void:
		_spark.queue_free()
		var camera := get_viewport().get_camera_3d()
		var toward := (camera.global_position - top).normalized() if camera != null else Vector3.BACK
		global_transform = Transform3D(Basis.looking_at(-toward, up), top)
		for k in 3:
			var ring := Node3D.new()
			add_child(ring)
			var many: int = [16, 11, 7][k]
			var from: float = [0.60, 0.36, 0.10][k]
			var to: float = [1.0, 0.56, 0.26][k]
			for q in many:
				var a := TAU * (q + 0.5 * k) / many
				var out := Vector3(cos(a), sin(a), 0.0)
				Build.rope(ring, [out * from, out * lerpf(from, to, 0.6), out * to], [0.008, 0.026, 0.040], Mat.glow(COLORS[(color + 2 * k) % COLORS.size()]), 5, 1)
			Build.bake(ring, false)
			for part: MeshInstance3D in ring.find_children("*", "MeshInstance3D", true, false):
				part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_rings.append(ring)
		Sfx.play("land", -9.0, randf_range(0.7, 1.0))
		Sfx.play("sparkle", -13.0, randf_range(0.8, 1.25))

	func _process(delta: float) -> void:
		_age += delta
		if _rings.is_empty():
			var k := clampf(_age / CLIMB, 0.0, 1.0)
			global_position = top - up * 5.0 * pow(1.0 - k, 2.0)
			_spark.scale = Vector3(0.7, 2.2, 0.7) * lerpf(1.0, 0.5, k)
			if k >= 1.0:
				_open()
				_age = 0.0
			return
		var open := 1.0 - pow(1.0 - clampf(_age / 0.55, 0.0, 1.0), 3.0)
		var gone := smoothstep(0.85, 1.55, _age)
		global_position = top - up * 0.9 * _age * _age * 0.6
		for k in _rings.size():
			var late := clampf(open * 1.15 - 0.10 * k, 0.02, 1.05)
			# (The drops grow thin and go out from within.)
			_rings[k].scale = Vector3.ONE * size * late * (1.0 + 0.10 * gone)
			_rings[k].rotation.z = 0.10 * _age * (1.0 if k % 2 else -1.0)
			_rings[k].visible = gone < 0.98 and (gone < 0.25 or fmod(_age * (17.0 + 4.0 * k), 1.0) > gone * 0.9)
		if gone >= 1.0:
			queue_free()


## The guests have gone home; the statue stands there.
func end() -> void:
	running = false
	for thing in _pack:
		if is_instance_valid(thing):
			thing.queue_free()
	queue_free()
