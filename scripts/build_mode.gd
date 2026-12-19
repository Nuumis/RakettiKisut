extends Node3D
## Building on the cube planet. △ with the magic hammer begins it. Then
##   L1 and R1  choose a piece (build_bar.gd shows them along the bottom)
##   □          puts it where its see-through picture shows
##   △          changes its colour
##   up, △ on "Valmis" or going away ends it
## She walks, runs and jumps as usual meanwhile. The picture is always right in
## front of her: a wall on the nearest edge between two cells, everything else
## in the cell she looks at. A roof covers the whole floor at once.
##
## player.gd calls steer() every step while `on` is true.

const Pal := preload("res://scripts/pal.gd")
const Mat := preload("res://scripts/mat.gd")
const Build := preload("res://scripts/build.gd")
const Blocks := preload("res://scripts/blocks.gd")
const BuildBar := preload("res://scripts/build_bar.gd")
const Puffs := preload("res://scripts/puffs.gd")
const GHOST_SHADER := preload("res://shaders/ghost.gdshader")

## The first two in the row are not pieces: they end the building, and take a piece away.
const READY := "ready"
const TAKE := "take"

## Set by cube_planet.gd before this is added to it.
var world
var quest

var on := false
## The number of what is chosen in choices().
var choice := 2

var _colors := {}  # kind -> the number of its colour
var _aim := {}     # what □ would do now, see _look()
var _ghost: Node3D
var _ghost_id := ""
var _frame: MeshInstance3D  # round the piece that would be taken away
var _bar: BuildBar
var _last := ""  # where □, still held down, has put something last
var _used := false
var _grid := 0.0

static var _ghosts := {}


func _ready() -> void:
	add_to_group("builder_hammer")
	add_to_group("build_mode")
	var screen := CanvasLayer.new()
	screen.layer = 8
	screen.custom_viewport = get_tree().root
	add_child(screen)
	_bar = BuildBar.new()
	_bar.mode = self
	_bar.visible = false
	screen.add_child(_bar)
	_frame = Build.box(self, Vector3.ONE, _ghostly(Color("ff5a4f")))
	_frame.visible = false
	_frame.set_meta("keep", true)


func _exit_tree() -> void:
	if on:
		Game.building = false


func choices() -> Array:
	return [READY, TAKE] + quest.kinds()


func chosen() -> String:
	var list := choices()
	choice = posmod(choice, list.size())
	return list[choice]


func color_of(kind: String) -> int:
	return _colors.get(kind, 0)


## △ with the hammer in her hand.
func call_here() -> void:
	if not Game.has("builder_hammer"):
		return
	var player = world.player
	if world.space.here != world:
		Sfx.play("nope")
		Game.toast.emit("Taikavasara toimii vain Kuutioplaneetalla!")
	elif player.indoors:
		Sfx.play("nope")
		Game.toast.emit("Rakentaa voi vain ulkona!")
	elif player.riding:
		Sfx.play("nope")
		Game.toast.emit("Nouse ensin pois kyydistä!")
	elif not on:
		start()


func start() -> void:
	on = true
	_last = ""
	Game.building = true
	if choice < 2:
		choice = 2
	_bar.show_up()
	var hud: Node = quest.hud()
	if hud != null:
		hud.show_guide("build")
	Sfx.play("open")
	if not Game.extra.get("built_before", false):
		Game.extra["built_before"] = true
		Game.toast.emit("Valitse pala, katso minne se menee, ja paina □!")


func stop() -> void:
	if not on:
		return
	on = false
	Game.building = false
	_bar.visible = false
	_drop_ghost()
	_frame.visible = false
	var hud: Node = quest.hud()
	if hud != null:
		hud.show_guide("")
	Sfx.play("blip", -4.0, 0.8)


# ------------------------------------------------------------ the buttons

func steer() -> void:
	if Input.is_action_just_pressed("lures"):
		stop()
		return
	for step: Array in [["bar_prev", -1], ["bar_next", 1]]:
		if Input.is_action_just_pressed(step[0]):
			choice = posmod(choice + int(step[1]), choices().size())
			Sfx.play("blip", -10.0)
	for i in mini(choices().size(), Controls.SLOT_KEYS.size()):
		if Input.is_action_just_pressed("slot_%d" % (i + 1)):
			choice = i
			Sfx.play("blip", -10.0)
	var kind := chosen()
	_aim = _look(kind)
	_show_aim(kind)
	if Input.is_action_just_pressed("eat"):
		if kind == READY:
			stop()
		elif kind != TAKE:
			_colors[kind] = (color_of(kind) + 1) % (Blocks.PIECES[kind]["paints"] as Array).size()
			_bar.repaint(kind)
			Sfx.play("blip", -6.0, 1.4)
		return
	var press := Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("fire")
	if press:
		_last = ""
	elif not (Input.is_action_pressed("interact") or Input.is_action_pressed("fire")):
		return
	if press and kind == READY:
		stop()
	elif kind == TAKE:
		if press:
			_take()
	elif press or (not _last.is_empty() and _aim.get("id", "") != _last):
		# (With □ held down she lays a whole row while she walks.)
		_put(kind, press)


func _put(kind: String, press: bool) -> void:
	if not _aim.get("ok", false):
		if press and _aim.get("why", "") != "":
			Sfx.play("nope")
			Game.toast.emit(_aim["why"])
		return
	if world.blocks.built() >= Blocks.MOST:
		if press:
			Sfx.play("nope")
			Game.toast.emit("Palikat loppuivat! Ota ensin jotain pois.")
		return
	if not press and Blocks.PIECES[kind]["slot"] in ["t", "c"]:
		return  # (furniture one at a time)
	_last = _aim["id"]
	if _aim.has("plan"):
		world.blocks.put_roof(_aim["f"], _aim["plan"], color_of(kind))
	else:
		world.blocks.put(kind, _aim["f"], _aim["l"], _aim["i"], _aim["j"], _aim["slot"], _aim["turn"], color_of(kind))
	var at: Transform3D = world.blocks.frame(_aim["f"]) * (_aim["where"] as Transform3D)
	Puffs.ring(world.player, at.origin, at.basis.y.normalized(), 7, 1.3)
	Sfx.play("pop", -3.0, randf_range(0.8, 1.1))
	Sfx.play("land", -9.0, 1.4)


func _take() -> void:
	if not _aim.has("take"):
		Sfx.play("nope")
		return
	Puffs.ring(world.player, _frame.global_position, world.player.global_basis.y, 8, 0.9)
	world.blocks.take(_aim["take"])
	Sfx.play("plop", -2.0, 0.8)


# ------------------------------------------------------------ where it would go

## What □ would do now: {ok, why (if not), f, l, i, j, slot, turn, where (on its
## side), id, plan (for a roof)} or {take (the id of a piece)}.
func _look(kind: String) -> Dictionary:
	var blocks: Blocks = world.blocks
	var player = world.player
	var f := blocks.side_at(player.global_position)
	if f < 0 or kind == READY:
		return {}
	var into := blocks.frame(f).affine_inverse()
	var her: Vector3 = into * player.global_position
	var ahead: Vector3 = into.basis * player.facing
	ahead.y = 0.0
	if ahead.length() < 0.01:
		return {}
	ahead = ahead.normalized()
	var l := clampi(floori((her.y + 0.45) / Blocks.CELL), 0, Blocks.TOP)
	var along_x := absf(ahead.x) > absf(ahead.z)
	var step := Vector2i(int(signf(ahead.x)), 0) if along_x else Vector2i(0, int(signf(ahead.z)))
	var hers := _cell(her)
	var cell := _cell(her + ahead * 1.9)
	# The edge she looks at: across the way she faces.
	var wall := her + ahead * 1.4
	var edge := _cell(wall)
	if along_x:
		edge.x = roundi((wall.x + Blocks.HALF) / Blocks.CELL)
	else:
		edge.y = roundi((wall.z + Blocks.HALF) / Blocks.CELL)
	var edge_slot := "x" if along_x else "z"
	if kind == TAKE:
		return _look_for_one(f, l, hers, cell, edge, edge_slot)

	var slot: String = Blocks.PIECES[kind]["slot"]
	var aim := {"ok": true, "why": "", "f": f, "turn": posmod(roundi(atan2(-ahead.x, -ahead.z) / (PI * 0.5)), 4)}
	match slot:
		"e":
			slot = edge_slot
			cell = edge
			aim["turn"] = 0
		"t":
			if cell == hers:
				cell += step  # not on top of her
		"f":
			var there := blocks.piece(f, l, cell.x, cell.y, "f")
			if not there.is_empty() and posmod(there["color"], 9) == color_of(kind):
				# There is a floor like this already: with walls round it, the next one goes on top of them.
				if blocks.has_walls(f, l, cell.x, cell.y) and l + 1 < Blocks.TOP:
					l += 1
					if blocks.piece(f, l - 1, cell.x, cell.y, "t").get("kind", "") == "stairs":
						aim["ok"] = false  # she must be able to walk up there
					elif blocks.piece(f, l, cell.x, cell.y, "f").get("color", -1) == color_of(kind):
						aim["ok"] = false
				else:
					aim["ok"] = false
		"r":
			aim["plan"] = blocks.roof_plan(f, l, cell.x, cell.y)
			aim["turn"] = 0
			if aim["plan"].is_empty():
				aim["ok"] = false
				aim["plan"] = [[l + 1, cell.x, cell.y]]
			l = aim["plan"][0][0]
		"c":
			aim["turn"] = 0
			var roof := -1
			for k in range(Blocks.TOP, 0, -1):
				if blocks.pieces.has(Blocks.key(f, k, cell.x, cell.y, "r")):
					roof = k
					break
			if roof < 0:
				aim["ok"] = false
				aim["why"] = "Savupiippu tulee katon päälle. Katso taloa kohti!"
				roof = l + 1
			l = roof
	aim.merge({"l": l, "i": cell.x, "j": cell.y, "slot": slot, "id": Blocks.key(f, l, cell.x, cell.y, slot)})
	if not Blocks.in_grid(l, cell.x, cell.y, slot):
		return {"ok": false, "why": "Reuna on liian lähellä!"}
	if blocks.is_closed(f, Blocks.spot(l, cell.x, cell.y, slot), slot):
		return {"ok": false, "why": "Tähän ei voi rakentaa. Mene vähän kauemmas!"}
	aim["where"] = blocks.where(f, l, cell.x, cell.y, slot, aim["turn"])
	return aim


static func _cell(at: Vector3) -> Vector2i:
	return Vector2i(floori((at.x + Blocks.HALF) / Blocks.CELL), floori((at.z + Blocks.HALF) / Blocks.CELL))


## The piece that "Pois" would take: what stands in front of her first, then
## what is above, and the floor last.
func _look_for_one(f: int, l: int, hers: Vector2i, cell: Vector2i, edge: Vector2i, edge_slot: String) -> Dictionary:
	var blocks: Blocks = world.blocks
	var ids := [Blocks.key(f, l, cell.x, cell.y, "t"), Blocks.key(f, l, edge.x, edge.y, edge_slot), Blocks.key(f, l, hers.x, hers.y, "t")]
	for k in range(Blocks.TOP, l, -1):
		for slot in ["c", "r", "f"]:
			ids.append(Blocks.key(f, k, cell.x, cell.y, slot))
	ids.append(Blocks.key(f, l, cell.x, cell.y, "f"))
	for id in ids:
		var p: Dictionary = blocks.pieces.get(id, {})
		if not p.is_empty() and not blocks.is_closed(f, Blocks.spot(p["l"], p["i"], p["j"], p["slot"]), p["slot"]):
			return {"take": id}
	return {}


# ------------------------------------------------------------ showing it

func _show_aim(kind: String) -> void:
	_frame.visible = _aim.has("take")
	if _aim.has("take"):
		var p: Dictionary = world.blocks.pieces[_aim["take"]]
		var big := {"f": Vector3(2.5, 0.3, 2.5), "x": Vector3(0.5, 2.6, 2.6), "z": Vector3(2.6, 2.6, 0.5), "t": Vector3(2.4, 2.4, 2.4), "r": Vector3(2.6, 1.0, 2.6), "c": Vector3(1.2, 2.2, 1.2)}
		var size: Vector3 = big[p["slot"]]
		var at: Transform3D = world.blocks.where(p["f"], p["l"], p["i"], p["j"], p["slot"], 0)
		_frame.transform = world.blocks.frame(p["f"]) * Transform3D(Basis.IDENTITY.scaled(size), at.origin + Vector3(0.0, 0.05 if p["slot"] == "f" else size.y * 0.5, 0.0))
	if not _aim.get("ok", false):
		_drop_ghost()
		return
	var id := "%s %d %s" % [kind, color_of(kind), (_aim["plan"] as Array).size() if _aim.has("plan") else 0]
	if id != _ghost_id:
		_drop_ghost()
		_ghost_id = id
		_ghost = _roof_ghost(kind) if _aim.has("plan") else world.blocks.copy_of(kind, color_of(kind))
		_make_ghostly(_ghost)
		add_child(_ghost)
	if _aim.has("plan"):
		_ghost.transform = world.blocks.frame(_aim["f"])
		for k in _ghost.get_child_count():
			var c: Array = _aim["plan"][k]
			_ghost.get_child(k).position = Blocks.spot(c[0], c[1], c[2], "r") + Vector3(0.0, 0.25, 0.0)
	else:
		_ghost.transform = world.blocks.frame(_aim["f"]) * (_aim["where"] as Transform3D).scaled_local(Vector3.ONE * 1.02)


func _roof_ghost(kind: String) -> Node3D:
	var all := Node3D.new()
	for c in _aim["plan"]:
		Build.box(all, Vector3(Blocks.CELL, 0.4, Blocks.CELL), Mat.pair(Blocks.paint(kind, color_of(kind))))
	return all


func _drop_ghost() -> void:
	if _ghost != null:
		_ghost.queue_free()
		_ghost = null
	_ghost_id = ""


## Only its picture: nothing solid, no light, no smoke.
func _make_ghostly(node: Node) -> void:
	for child in node.get_children():
		if child is MeshInstance3D:
			var paint := Color.WHITE
			var mat: Material = child.material_override
			if mat is ShaderMaterial:
				paint = mat.get_shader_parameter("lit_color")
			elif mat is StandardMaterial3D:
				paint = mat.albedo_color
			child.material_override = _ghostly(paint)
			child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_make_ghostly(child)
		elif child is CollisionObject3D or child is Light3D or child is CPUParticles3D:
			node.remove_child(child)
			child.free()
		else:
			_make_ghostly(child)


static func _ghostly(paint: Color) -> ShaderMaterial:
	var key := paint.to_html()
	if not _ghosts.has(key):
		var m := ShaderMaterial.new()
		m.shader = GHOST_SHADER
		m.set_shader_parameter("paint", paint)
		_ghosts[key] = m
	return _ghosts[key]


func _process(delta: float) -> void:
	if on and (world.player.riding or world.player.indoors or world.space.rocket.in_flight() or not Game.has("builder_hammer")):
		stop()
	var want := 1.0 if on else 0.0
	if _grid != want or on:
		_grid = move_toward(_grid, want, delta * 3.0)
		world.planet.ground_material.set_shader_parameter("grid", _grid)
		world.planet.ground_material.set_shader_parameter("grid_at", world.player.global_position)
