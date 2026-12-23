extends RefCounted
## The houses of the village: the building kit, the cottages, and the shops she can walk into.
## stage() sets things up for pictures (an album line with stage=talot:WORD).

const Building := preload("res://scripts/building.gd")
const ShopHouse := preload("res://scripts/shop_house.gd")
const Pal := preload("res://scripts/pal.gd")
const Items := preload("res://scripts/items.gd")


## The smallest house she can walk into, to begin one's own from: one room with an open door (open_house.gd).
class Hut extends "res://scripts/open_house.gd":
	const Wares := preload("res://scripts/wares.gd")

	func _build() -> void:
		b = Building.new(3)
		b.room(4.4, 3.8, 0.25, 2.15)
		b.hole("front", 0.0, 0.25, 1.7, 1.75, 0.5)
		var panes := [b.hole("left", 0.1, 1.0, 0.9, 0.8), b.hole("right", 0.1, 1.0, 0.9, 0.8)]
		b.gable_roof(4.6, [Color("8d6b52"), Color("5f4639")])
		b.foot()
		b.walls("boards", Building.OCHRE)
		b.part("front")
		b.casing(b.on("front"), b.holes["front"][0], 0.15, 0.09)
		for it: Dictionary in panes:
			b.window(it, Pal.LEAF, Building.CORNER, {"through": true})
		b.steps(b.on("front"), 0.25, 2.0)
		# Inside.
		for side: String in ["front", "back", "left", "right"]:
			b.inside(side, Building.PLASTER_WARM)
		b.inside_roof()
		b.part("middle")
		b.deck(-2.0, 2.0, -1.88, 1.7, 0.25, Building.TIMBER_PALE, 0.28)
		b.solid_walls()
		Wares.barrel(b.inner, Transform3D(Basis.IDENTITY, Vector3(1.5, 0.25, 1.25)), 0.28, 0.65)
		b.solid_post(Transform3D(Basis.IDENTITY, Vector3(1.5, 0.25, 1.25)), 0.3, 0.7, "thing")
		a_cat(Vector3(-1.2, 0.25, 0.9), 150.0, {"fur": Pal.GINGER, "belly": Pal.WHITE}, "sleep")
		lamps = [[Vector3(0.0, 2.0, 0.0), 2.2]]
		# How one sees in.
		plot = Rect2(-2.5, -2.3, 5.0, 4.6)
		room = AABB(Vector3(-2.2, 0.0, -1.9), Vector3(4.4, 4.4, 3.8))
		cut_room()
		cut_roof()


var dev: Node
var space: Node
var girl: CharacterBody3D


func run(the_dev: Node, the_space: Node) -> void:
	dev = the_dev
	space = the_space
	girl = space.player
	_cottages()
	for kind: String in space.here.shops:
		if space.here.shops[kind] is ShopHouse:
			await _shop(space.here.shops[kind])
	await _goods(space.here.shops["goods"])
	await _kiosk(space.here.shops["kiosk"])
	await _clothes(space.here.shops["clothes"])
	await _fishing(space.here.shops["fishing"])
	await _furniture(space.here.shops["furniture"])
	_building_time()
	await _hut()


## How long it takes to put up one more of each shop. (The computer may be busy with other things: only a very slow one fails.)
func _building_time() -> void:
	for kind: String in ShopHouse.HOUSES:
		var one: Node3D = ShopHouse.make(kind)
		one.position = Vector3(0.0, 900.0, 0.0)
		var start := Time.get_ticks_usec()
		dev.add_child(one)
		var took := (Time.get_ticks_usec() - start) * 0.001
		one.free()
		dev._check(took < 1500.0, "%s: one more is put up in %.0f ms" % [kind, took])


## Every kind of cottage is cheap, stands on the ground and is not too big; two of a kind are not alike.
func _cottages() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 4
	for kind: String in Building.COTTAGES:
		var one: Node3D = Building.cottage(dice, {}, kind)
		var two: Node3D = Building.cottage(dice, {}, kind)
		var draws := one.find_children("*", "MeshInstance3D", true, false)
		var tris := 0
		var size := AABB()
		for it: MeshInstance3D in draws:
			tris += it.mesh.surface_get_array_index_len(0) / 3
			size = size.merge(it.transform * it.mesh.get_aabb())
		var solid := one.find_children("*", "CollisionShape3D", true, false).size()
		dev._check(draws.size() <= 10 and tris < 40000 and solid > 0 and size.size.x < 8.0 and size.size.y > 3.0 and size.end.y < 7.6,
				"the %s cottage: %d draws, %d triangles, %d solids, %.1f x %.1f x %.1f m" % [kind, draws.size(), tris, solid, size.size.x, size.size.y, size.size.z])
		var mesh_a: Mesh = draws[0].mesh
		var mesh_b: Mesh = two.find_children("*", "MeshInstance3D", true, false)[0].mesh
		dev._check(mesh_a.get_aabb() != mesh_b.get_aabb() or mesh_a.surface_get_arrays(0)[Mesh.ARRAY_COLOR] != mesh_b.surface_get_arrays(0)[Mesh.ARRAY_COLOR], "two of them are not alike")
		one.free()
		two.free()


## How many draws and triangles all that is under `it` costs (without its shadows).
func _cost(it: Node) -> Vector2i:
	var sum := Vector2i.ZERO
	if it is MeshInstance3D and it.mesh != null and it.visibility_range_begin == 0.0 and it.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
		for i in it.mesh.get_surface_count():
			var corners: int = it.mesh.surface_get_array_index_len(i) if it.mesh is ArrayMesh else it.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX].size()
			sum += Vector2i(1, corners / 3)
	for child in it.get_children():
		sum += _cost(child)
	return sum


## Its painted meshes: how many triangles each has, and how many are drawn from near and from the other side of the square.
func _tell(called: String, house: Node3D) -> void:
	var words := ""
	var near := 0
	var afar := 0
	for it in house.get_children():
		if it is MeshInstance3D and it.mesh != null and it.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY and it.mesh is ArrayMesh:
			var many: int = it.mesh.surface_get_array_index_len(0) / 3
			words += "  %s %d" % [it.name, many]
			if it.visibility_range_begin == 0.0:
				near += many
			if it.visibility_range_end == 0.0 or it.visibility_range_end > 16.0:
				afar += many
	print("TELL %s: near %d, afar %d:%s" % [called, near, afar, words])


## Straight in from the square, to the counter, buying, and out again at a run.
func _shop(shop: Node3D) -> void:
	var kind: String = shop.kind
	dev._check(shop.keeper != null and shop.keeper.is_inside_tree() and shop.prompt() != "", "%s has a keeper" % kind)
	var under: Vector3 = (shop.transform * Vector3(0.0, 0.0, 1.0)).normalized()
	dev._check(not space.here.is_plantable(under, -99.0), "%s: no grass grows through its floor" % kind)
	var all := _cost(shop)
	var cats := Vector2i.ZERO
	var how_many := 0
	for cat in shop.get_children():
		if cat is ShopHouse.Cat or cat is ShopHouse.WalkingCat:
			cats += _cost(cat)
			how_many += 1
	dev._check(all.x - cats.x <= 25 and all.y < 160000, "%s: the house with all in it is %d draws and %d triangles, its %d cats %d draws and %d triangles" % [kind, all.x - cats.x, all.y - cats.y, how_many, cats.x, cats.y])
	# Straight at the door at a walk and at a run, in its middle and near both sides: nothing before it holds her.
	var door: float = shop.get_script().get_script_constant_map().get("DOOR", 0.0)
	var held := []
	for k in 6:
		var x: float = door + [-0.55, 0.0, 0.55][k % 3]
		put_in(space, shop, Vector3(x, 0.05, -6.6), Vector3(x, 0.0, 0.0))
		await _wait(0.15)
		if not await _walk(shop, Vector3(x, 0.0, -1.2), 2.4 if k < 3 else 1.6, k > 2, 0.4):
			held.append("%s %.2f: %s" % ["walking" if k < 3 else "running", x, _at(shop)])
	dev._check(held.is_empty(), "%s: she comes in through the door wherever she aims %s" % [kind, held])
	put_in(space, shop, Vector3(0.0, 0.1, -9.0), Vector3.ZERO)
	await _wait(0.3)
	dev._check(not shop.inside and shop.reach_distance(girl.global_position) > 2.4, "%s: outside nothing is offered yet" % kind)
	var counter: Vector3 = shop.spots[0]
	var there: bool = await _walk(shop, counter, 6.0, true)
	dev._check(there and shop.inside, "%s: she runs straight in to the counter without a jump (%s)" % [kind, _at(shop)])
	await _wait(0.3)
	dev._check(shop.reach_distance(girl.global_position) < 1.2, "%s: the keeper serves her there" % kind)
	var asked := []
	var note := func(which: String) -> void: asked.append(which)
	Game.shop_requested.connect(note)
	dev._press("interact")
	await _wait(0.4)
	dev._check(asked.size() == 1, "%s: the button opens the shop (%s)" % [kind, asked])
	Game.shop_requested.disconnect(note)
	await _close_page()
	# The camera is in the room or outside, but a wall never squeezes it against her.
	var least := 99.0
	for turn in 8:
		space.rig.look_toward(girl.global_position + shop.global_basis * (Vector3(sin(turn * TAU / 8.0), 0.0, cos(turn * TAU / 8.0)) * 5.0))
		await _wait(0.25)
		least = minf(least, space.rig.camera.global_position.distance_to(girl.global_position + shop.global_basis.y.normalized() * 0.8))
	dev._check(least > 1.6, "%s: whichever way she looks inside, the camera stays %.1f m away" % [kind, least])
	var out: bool = await _walk(shop, Vector3(0.0, 0.0, -8.5), 6.0, true)
	dev._check(out and not shop.inside, "%s: and out again at a run (%s)" % [kind, _at(shop)])
	await _wait(0.3)
	dev._check(shop._walls.collision_layer == 1, "%s: from outside its walls stop the camera" % kind)
	# Somebody takes her away in the middle of it all.
	put_in(space, shop, counter + Vector3(0.0, 0.1, 0.0), Vector3(0.0, 0.0, 3.0))
	await _wait(0.4)
	var was: bool = shop.inside
	put_in(space, shop, Vector3(0.0, 0.1, -24.0), Vector3.ZERO)
	await _wait(0.8)
	dev._check(was and not shop.inside and shop._walls.collision_layer == 1 and shop._gone.count(0.0) == 8, "%s: taken away from inside, it is an ordinary house again, with all its walls" % kind)
	# Every seat: she sits down, gets up, and can walk away from it.
	for seat: Node3D in shop.find_children("*", "Node3D", true, false):
		if not "off" in seat or not seat.has_method("prompt") or not seat.prompt().ends_with("Istu"):
			continue
		var place: Transform3D = seat.global_transform.orthonormalized()
		girl.global_transform = Transform3D(place.basis, place * (seat.off + Vector3(0.0, 0.15, 0.0)))
		girl.velocity = Vector3.ZERO
		await _wait(0.12)
		seat.interact(girl)
		await _wait(0.25)
		var sat: bool = girl.riding
		seat.interact(girl)
		await _wait(0.2)
		var from: Vector3 = girl.global_position
		var best := 0.0
		for turn in 4:
			dev._lean([0.0, 1.0, 0.0, -1.0][turn], [-1.0, 0.0, 1.0, 0.0][turn])
			await _wait(0.3)
			best = maxf(best, girl.global_position.distance_to(from))
			dev._lean(0.0, 0.0)
			if best > 0.7:
				break
		dev._check(sat and not girl.riding and best > 0.7, "%s: the seat at %s: down and up again (%.1f m)" % [kind, _in(shop, seat.global_position), best])


## Up the stairs, out of the door of the loft on the roof of the veranda, and down into the hay.
func _goods(shop: Node3D) -> void:
	put_in(space, shop, Vector3(-1.2, 0.4, -0.6), Vector3(-2.0, 0.4, 1.6))
	await _wait(0.3)
	var well := true
	for at: Vector3 in [Vector3(-1.95, 0.3, 1.7), Vector3(-2.92, 0.3, 1.85), Vector3(-2.92, 2.7, -1.5)]:
		well = well and await _walk(shop, at, 4.0)
	dev._check(well and shop.to_local(girl.global_position).y > 2.5 and shop.inside, "goods: up the stairs to the loft (%s)" % _at(shop))
	well = true
	for at: Vector3 in [Vector3(-1.9, 2.7, -1.4), Vector3(0.0, 2.7, -1.2), Vector3(0.0, 2.4, -3.1), Vector3(2.7, 2.4, -3.55)]:
		well = well and await _walk(shop, at, 4.0)
	dev._check(well and shop.to_local(girl.global_position).y > 2.0 and not shop.inside, "goods: out on the roof of the veranda (%s)" % _at(shop))
	dev._check(space.rig.camera.global_position.distance_to(girl.global_position) > 1.6, "goods: up there the wall does not squeeze the camera against her")
	var hay: Node3D = shop.get_node("Hay")
	Input.action_press("jump")
	var highest := -99.0
	var fell := false
	for i in 150:
		dev._steer(space, hay.global_position.normalized(), clampf((shop.to_local(hay.global_position) - shop.to_local(girl.global_position)).slide(Vector3.UP).length(), 0.0, 1.0))
		await dev.get_tree().physics_frame
		if i == 20:
			Input.action_release("jump")
		var rising: float = girl.velocity.dot(shop.global_basis.y.normalized())
		if rising < -3.0:
			fell = true
		if fell:
			highest = maxf(highest, rising)
	dev._lean(0.0, 0.0)
	dev._check(highest > 6.0, "goods: into the hay, and it throws her up again (%.1f m/s)" % highest)


## The jelly throws her up on the tent, the tent up to the ice cream; and the machine with the balls.
func _kiosk(shop: Node3D) -> void:
	var up := shop.global_basis.y.normalized()
	var jelly: Node3D = shop.get_node("Jelly")
	put_in(space, shop, shop.to_local(jelly.global_position) + Vector3(0.0, 1.6, 0.0), Vector3.ZERO)
	Input.action_press("jump")
	var top := 0.0
	var goal := Vector3(0.6, 4.4, -0.6)
	for i in 900:
		var at := shop.to_local(girl.global_position)
		top = maxf(top, at.y)
		var left := (goal - at) * Vector3(1.0, 0.0, 1.0)
		# First high enough over the jelly, then in over the tent, and up to the middle.
		var over: bool = at.y > 2.9 or Vector2(at.x, at.z).length() < 4.2
		dev._steer(space, shop.to_global(goal if over else jelly.position).normalized(), clampf(left.length(), 0.0, 1.0) if over else clampf((jelly.position - at).slide(Vector3.UP).length() * 1.5, 0.0, 0.6))
		await dev.get_tree().physics_frame
		if left.length() < 0.6 and at.y > 3.9 and girl.is_on_floor():
			break
	dev._lean(0.0, 0.0)
	Input.action_release("jump")
	await _wait(0.3)
	var at := shop.to_local(girl.global_position)
	dev._check(at.y > 3.8 and at.length() < 5.6, "kiosk: from the jelly over the bouncy tent up to the giant ice cream (%s)" % _at(shop))
	var line := _nearest()
	dev._check(line.ends_with("Maista"), "kiosk: up there she may taste it (%s)" % line)
	dev._press("interact")
	await _wait(0.3)
	dev._check(shop._licks == 1, "kiosk: and she does")
	for spot: Vector3 in shop.spots.slice(1):
		put_in(space, shop, spot + Vector3(0.0, 0.05, 0.0), Vector3.ZERO)
		await _wait(0.2)
		dev._check(shop.reach_distance(girl.global_position) < 0.6 and _nearest() in [shop.prompt(), "[E]  Istu"], "kiosk: the cat serves her from outside too (%s: %s)" % [_at(shop), _nearest()])
	# From the doorstep in under the counters beside it, as far as she can get, and away again.
	for x: float in [-1.0, 1.0]:
		for z: float in [-2.2, -2.6, -3.0]:
			put_in(space, shop, Vector3(x, 0.35, -3.5), Vector3(x * 2.0, 0.0, -2.5))
			await _wait(0.1)
			await _walk(shop, Vector3(x * 2.4, 0.0, z), 0.8, true)
			var from := shop.to_local(girl.global_position)
			await _walk(shop, Vector3(x * 1.5, 0.0, -7.0), 0.8, true)
			dev._check(from.distance_to(shop.to_local(girl.global_position)) > 1.5, "kiosk: from the doorstep to the counter at %.1f and away again" % (from.x))
	# She stands right outside and the camera comes in over the counter behind her: that side goes, or she would be hidden.
	for it: Array in [[90.0, "right"], [-90.0, "left"], [45.0, "front"]]:
		var way := Vector3(sin(deg_to_rad(it[0])), 0.0, -cos(deg_to_rad(it[0])))
		put_in(space, shop, way * 4.1 + Vector3(0.0, 0.1, 0.0), way * 20.0)
		await _wait(0.8)
		var eye := shop.to_local(space.rig.camera.global_position)
		dev._check(shop._within(eye) and not shop.inside and shop._gone[Building.PART[it[1]]] == 1.0 and shop._gone.count(0.0) == 7,
				"kiosk: she is outside at %.0f degrees and the camera inside: only the %s goes (%s)" % [it[0], it[1], shop._gone])
	# Also when the camera is just over the wall, among the flowers.
	put_in(space, shop, Vector3(8.0, 0.1, 0.0), Vector3(20.0, 0.0, 0.0))
	await _wait(1.4)
	var over := shop.to_local(space.rig.camera.global_position).x
	dev._check(over > 3.0 and over < 3.6 and shop._gone[Building.PART["right"]] == 1.0, "kiosk: the camera right over a low wall (%.2f m from the middle): the wall and its flowers go" % over)
	put_in(space, shop, Vector3(0.0, 0.1, -12.0), Vector3(0.0, 0.0, -20.0))
	await _wait(0.8)
	dev._check(shop._gone.count(0.0) == 8, "kiosk: and it is whole again when she has gone")
	put_in(space, shop, Vector3(0.0, 0.4, -0.9), Vector3(0.0, 0.0, -20.0))
	await _wait(0.4)
	var hidden: bool = not shop.keeper.visible
	put_in(space, shop, Vector3(0.0, 0.4, -0.9), Vector3(0.0, 0.0, 20.0))
	await _wait(0.4)
	dev._check(hidden and shop.keeper.visible, "kiosk: the keeper does not sit between her and the camera, and is there when she looks at him")
	var gum: Node3D = shop.get_node("GumMachine")
	put_in(space, shop, shop.to_local(gum.to_global(Vector3(0.0, 0.05, -0.75))), shop.to_local(gum.global_position))
	await _wait(0.3)
	dev._check(_nearest().ends_with("Pyöritä"), "kiosk: the machine with the balls offers its handle (%s)" % _nearest())
	for i in 7:
		dev._press("interact")
		await _wait(0.72)
	dev._check(gum._given >= 6 and gum._balls.size() > 0, "kiosk: balls roll out of it (%d given, %d out)" % [gum._given, gum._balls.size()])
	var stays := true
	for ball: Array in gum._balls:
		stays = stays and (ball[1] as Vector3).y >= 0.0 and (ball[1] as Vector3).length() < 6.0
	await _wait(4.4)
	dev._check(stays and gum._balls.is_empty(), "kiosk: and every one becomes a bubble and pops")


## The booth, the mirror, the round window, and the way up: the spool, the awning, the hat.
func _clothes(shop: Node3D) -> void:
	var own: Dictionary = girl.girl._dressed.duplicate()
	put_in(space, shop, Vector3(1.9, 0.35, 0.6), Vector3(2.42, 0.3, 1.6))
	await _wait(0.4)
	dev._check(_nearest() == "[E]  Kokeile asua", "clothes: before the booth she may try on clothes (%s)" % _nearest())
	dev._press("interact")
	await _wait(3.6)
	var now: Dictionary = girl.girl._dressed
	dev._check(not girl.riding and shop.booth.trying.size() > 1 and now == shop.booth.trying and now != own and Game.wearing == own, "clothes: she comes out in other clothes, which are not hers yet (%s)" % [now.values()])
	var well := true
	for id: String in now.values():
		well = well and Items.ITEMS.has(id)
	dev._check(well, "clothes: all of it is for sale")
	put_in(space, shop, Vector3(-2.5, 0.42, 0.45), Vector3(-2.5, 0.3, 2.0))
	await _wait(0.4)
	dev._check(_nearest() == "[E]  Katso peiliin", "clothes: on the stage she looks into the mirror (%s)" % _nearest())
	dev._press("interact")
	await _wait(0.8)
	dev._check(shop.mirror._shown and shop.mirror._twins.size() > 3, "clothes: and there she is in it, in %d pieces" % shop.mirror._twins.size())
	await _wait(4.0)
	dev._check(shop._posing < 0.0 and not girl.riding, "clothes: then she can go again")
	var out: bool = await _walk(shop, Vector3(0.5, 0.3, -0.8), 4.0)
	out = await _walk(shop, Vector3(0.5, 0.0, -6.5), 5.0, true) and out
	await _wait(0.3)
	dev._check(out and girl.girl._dressed == own, "clothes: outside she has her own on again (%s)" % _at(shop))
	# Up on the round stage in the window, without a jump.
	put_in(space, shop, Vector3(-0.7, 0.35, -0.2), Vector3(-2.4, 0.3, -2.0))
	await _wait(0.3)
	await _walk(shop, Vector3(-2.15, 0.6, -1.7), 3.0)
	dev._check(shop.to_local(girl.global_position).y > 0.55, "clothes: she walks up on the round stage in the window (%s)" % _at(shop))
	# From the spool to the awning, up with a bounce, and on to the brim of the hat.
	var spool := Vector3(shop.SPOOL.x, 1.4, shop.SPOOL.y)
	var top := 0.0
	var legs := [spool + Vector3(0.72, -0.8, -0.62), spool, Vector3(1.9, 2.6, -2.65), Vector3(-1.2, 5.4, -3.1)]
	put_in(space, shop, spool + Vector3(1.9, -1.3, -1.6), spool)
	await _wait(0.4)
	var leg := 0
	var on_brim := false
	for i in 1500:
		var at := shop.to_local(girl.global_position)
		top = maxf(top, at.y)
		var goal: Vector3 = legs[leg]
		var left := (goal - at) * Vector3(1.0, 0.0, 1.0)
		if leg < 2:
			# A jump at a time, up on the buttons and on the spool.
			if girl.is_on_floor() and i % 40 == 5 and left.length() < 1.6:
				Input.action_press("jump")
			elif i % 40 == 30:
				Input.action_release("jump")
			if girl.is_on_floor() and left.length() < 0.42 and at.y > goal.y - 0.25:
				leg += 1
				Input.action_release("jump")
				await _wait(0.3)
		else:
			Input.action_press("jump")
			if leg == 2 and at.y > 4.7:
				leg = 3
			elif leg == 3 and at.y < 4.4:
				leg = 2
			elif leg == 3 and left.length() < 0.6 and at.y > 5.0 and girl.is_on_floor():
				on_brim = true
				break
		# From the spool first up, then over.
		dev._steer(space, shop.to_global(goal).normalized(), clampf(left.length() * 1.2, 0.0, 1.0) if leg != 2 or at.y > 2.3 else 0.0)
		await dev.get_tree().physics_frame
	dev._lean(0.0, 0.0)
	Input.action_release("jump")
	await _wait(0.3)
	dev._check(on_brim, "clothes: up the buttons, the spool and the bouncy awning on the hat (leg %d, highest %.1f m; %s)" % [leg, top, _at(shop)])
	put_in(space, shop, Vector3(-1.45, 5.7, -3.2), Vector3(-2.4, 5.4, -2.1))
	await _wait(0.5)
	dev._check(_nearest() == "[E]  Tervehdi lintuja", "clothes: up there she may say hello to the birds (%s, %s)" % [_nearest(), _at(shop)])
	dev._press("interact")
	await _wait(0.4)
	dev._check(shop.greetings == 1, "clothes: and they answer")


## Kalakauppa: the helm rolls the house, the wooden fish sings and she dances, and a net throws her up on the boat.
func _fishing(shop: Node3D) -> void:
	put_in(space, shop, Vector3(2.27, 0.35, -0.2), Vector3(2.27, 0.3, -2.0))
	await _wait(0.4)
	dev._check(_nearest() == "[E]  Tartu ruoriin", "fishing: before the porthole she may take the helm (%s)" % _nearest())
	dev._press("interact")
	await _wait(1.7)
	dev._check(shop._sailing > 1.0 and shop._ship.visible and absf(shop._wheel.rotation.z) > 0.2, "fishing: the wheel turns and a ship goes by (%.2f)" % shop._wheel.rotation.z)
	await _walk(shop, Vector3(1.4, 0.3, 0.1), 3.0)
	await _wait(0.4)
	dev._check(shop._sailing < 0.0 and not shop._ship.visible, "fishing: when she walks away the sea is calm again")
	put_in(space, shop, Vector3(-2.25, 0.35, -1.1), Vector3(-3.0, 0.3, -1.1))
	await _wait(0.4)
	dev._check(_nearest() == "[E]  Paina nappia", "fishing: there is a button under the wooden fish (%s)" % _nearest())
	dev._press("interact")
	await _wait(2.0)
	dev._check(shop.singer.singing() and shop._dancing, "fishing: it sings and she dances")
	var waited := 0.0
	while shop._dancing and waited < 14.0:
		await _wait(0.25)
		waited += 0.25
	dev._check(not shop._dancing and waited > 1.0 and waited < 12.0, "fishing: until the song is over (%.1f s)" % waited)
	# Up on the boat from the net behind the house.
	var net := Vector3(shop.NET.x, 0.9, shop.NET.y)
	put_in(space, shop, net + Vector3(1.9, -1.0, 0.5), net)
	await _wait(0.4)
	var top := 0.0
	var up_there := false
	for i in 1500:
		var at := shop.to_local(girl.global_position)
		top = maxf(top, at.y)
		var goal := net if at.y < 5.0 else Vector3(-1.2, 5.3, 0.3)
		var left := (goal - at) * Vector3(1.0, 0.0, 1.0)
		if at.y < 0.6 and girl.is_on_floor() and i % 40 != 5:
			Input.action_release("jump")
		elif left.length() < 1.6 or at.y > 1.0:
			Input.action_press("jump")
		dev._steer(space, shop.to_global(goal).normalized(), clampf(left.length() * 1.2, 0.0, 1.0))
		if girl.is_on_floor() and at.y > 4.6:
			up_there = true
			break
		await dev.get_tree().physics_frame
	dev._lean(0.0, 0.0)
	Input.action_release("jump")
	dev._check(up_there, "fishing: the net throws her up on the boat (highest %.1f m; %s)" % [top, _at(shop)])
	put_in(space, shop, shop.to_local(shop._gull.global_position) + Vector3(-1.0, 0.0, 0.0), shop.to_local(shop._gull.global_position))
	await _wait(0.4)
	dev._check(shop._gull_hop > 0.0, "fishing: the gull hops when she comes (%s)" % _at(shop))


## Huonekalukauppa: the clocks sing, the bed bounces, the saw saws, and over the drawers one gets up to the giant chair.
func _furniture(shop: Node3D) -> void:
	# Nothing holds her up at the edge of the terrace, wherever she comes from.
	for it: Array in [["the front", Vector3(-0.6, 0.0, -5.8), Vector3(-0.6, 0.3, -3.1)], ["its end", Vector3(-6.0, 0.0, -3.1), Vector3(-2.9, 0.3, -3.1)], ["the other end", Vector3(4.6, 0.0, -2.9), Vector3(1.6, 0.3, -2.9)]]:
		put_in(space, shop, it[1], it[2])
		await _wait(0.3)
		var up_there: bool = await _walk(shop, it[2], 3.0, true)
		dev._check(up_there and shop.to_local(girl.global_position).y > 0.24, "furniture: from %s she runs straight up on the terrace (%s)" % [it[0], _at(shop)])
	put_in(space, shop, Vector3(-2.4, 0.35, shop.CORD), Vector3(-3.2, 0.3, shop.CORD))
	await _wait(0.4)
	dev._check(_nearest() == "[E]  Vedä narusta", "furniture: a cord hangs under the clocks (%s)" % _nearest())
	dev._press("interact")
	await _wait(2.2)
	var hands: Transform3D = shop._hands[0].get_instance_transform(0)
	dev._check(shop._note >= 2 and shop._watching and absf(hands.basis.x.normalized().y) < 0.1, "furniture: the cuckoos sing, and all clocks show the same time (note %d)" % shop._note)
	var waited := 0.0
	var open := 0.0
	while shop._singing >= 0.0 and waited < 14.0:
		await _wait(0.2)
		waited += 0.2
		open = maxf(open, absf(shop._tall_door.rotation.y - shop._tall_turn()))
	dev._check(waited > 2.0 and waited < 12.0 and open > 1.0 and not shop._watching, "furniture: at the end the door of the tall clock opens (%.1f s, %.1f)" % [waited, open])
	# On the bed: up and down again.
	put_in(space, shop, shop.BED + Vector3(0.0, 1.5, 0.1), shop.BED + Vector3(0.0, 0.5, -3.0))
	var top := 0.0
	await _wait(0.5)
	for i in 150:
		top = maxf(top, shop.to_local(girl.global_position).y)
		await dev.get_tree().physics_frame
	dev._check(top > 1.1, "furniture: the bed bounces (%.1f m)" % top)
	# In the workshop.
	put_in(space, shop, Vector3(5.2, 0.2, -1.0), Vector3(5.2, 0.0, 1.0))
	await _wait(0.4)
	dev._check(_nearest() == "[E]  Sahaa tukkia", "furniture: there is a log to saw (%s)" % _nearest())
	var fell := false
	for i in 3:
		dev._press("interact")
		await _wait(2.1)
		fell = fell or shop._falls >= 0.0
	dev._check(fell and shop._sawn == 3, "furniture: after three times a piece falls off (%d)" % shop._sawn)
	# The swing under the outer beam, and off it again.
	put_in(space, shop, Vector3(6.9, 0.1, shop.SWING), Vector3(5.9, 0.0, shop.SWING))
	await _wait(0.4)
	dev._check(_nearest() == "[E]  Istu keinuun", "furniture: a swing hangs in the workshop (%s)" % _nearest())
	dev._press("interact")
	var sways := [0.0, 0.0]
	for i in 300:
		await dev.get_tree().physics_frame
		var x := shop.to_local(girl.global_position).x
		sways = [minf(sways[0], x - 5.94), maxf(sways[1], x - 5.94)]
	dev._check(girl.riding and sways[0] < -0.2 and sways[1] > 0.2, "furniture: she swings there (%.2f, %.2f)" % sways)
	dev._press("interact")
	await _wait(1.0)
	dev._check(not girl.riding and girl.is_on_floor(), "furniture: and gets off (%s)" % _at(shop))
	# Up the drawers, over the roof of the workshop, on the giant chair.
	var legs := [Vector3(5.3, 0.3, -4.0), Vector3(5.3, 0.7, -3.6), Vector3(5.3, 1.05, -3.2), Vector3(5.28, 1.4, -2.7), Vector3(5.0, 2.35, -1.2), Vector3(2.9, 3.7, -0.9), Vector3(1.35, 4.7, 0.1), Vector3(0.1, 5.8, 0.1)]
	put_in(space, shop, Vector3(5.3, 0.0, -5.6), Vector3(5.3, 0.0, -3.0))
	await _wait(0.4)
	var leg := 0
	top = 0.0
	for i in 2400:
		var at := shop.to_local(girl.global_position)
		top = maxf(top, at.y)
		var goal: Vector3 = legs[leg]
		if leg == 5 and at.y < 3.75 and at.x > 3.5:
			goal = Vector3(shop.POUF.x, 9.0, shop.POUF.y)  # first up from the footstool
		var left := (goal - at) * Vector3(1.0, 0.0, 1.0)
		if left.length() < 0.36 and at.y > goal.y - 0.3 and girl.is_on_floor():
			leg += 1
			Input.action_release("jump")
			if leg == legs.size():
				break
			await _wait(0.12)
			continue
		if girl.is_on_floor() and i % 45 == 5 and goal.y > at.y + 0.2:
			Input.action_press("jump")
		elif i % 45 == 35:
			Input.action_release("jump")
		dev._steer(space, shop.to_global(goal).normalized(), clampf(left.length() * 1.6, 0.0, 1.0))
		await dev.get_tree().physics_frame
	dev._lean(0.0, 0.0)
	Input.action_release("jump")
	await _wait(0.3)
	dev._check(leg == legs.size(), "furniture: over the drawers and the roofs up on the giant chair (leg %d, highest %.1f m; %s)" % [leg, top, _at(shop)])
	dev._check(_nearest() == "[E]  Istu", "furniture: and there she can sit (%s)" % _nearest())


## A house of anybody's own making works the same way (class Hut above).
func _hut() -> void:
	var world = space.here
	var hut := Hut.new()
	hut.settle(world, world.village(Vector2(60.0, 12.5)), world.village(Vector2(50.0, 10.0)))  # (puisto: an oak stands on the meadow now)
	put_in(space, hut, Vector3(0.0, 0.1, -5.0), Vector3.ZERO)
	await _wait(0.3)
	var there: bool = await _walk(hut, Vector3(0.0, 0.25, 0.4), 4.0, true)
	dev._check(there and hut.inside, "a hut: she runs in through its door (%s)" % _at(hut))
	space.rig.look_toward(hut.to_global(Vector3(0.0, 0.8, -6.0)))
	await _wait(0.8)
	var eye := hut.to_local(space.rig.camera.global_position)
	dev._check(eye.z > 1.9 and hut._gone[Building.PART["back"]] > 0.9 and hut._gone[Building.PART["front"]] == 0.0, "a hut: when she looks out, the wall behind her is gone (the camera at %.1f)" % eye.z)
	# Out again: the camera follows through the house without a jump, and when it is outside too the house is whole.
	var leap := 0.0
	var before: Vector3 = space.rig.camera.global_position
	for i in 110:
		var far := hut.to_local(girl.global_position).z
		dev._steer(space, hut.to_global(Vector3(0.0, 0.0, -9.0)).normalized(), 1.0 if far > -8.6 else 0.0)
		await dev.get_tree().physics_frame
		leap = maxf(leap, before.distance_to(space.rig.camera.global_position))
		before = space.rig.camera.global_position
	dev._lean(0.0, 0.0)
	await _wait(0.6)
	dev._check(not hut.inside and hut._gone.count(0.0) == 8, "a hut: out again, and when the camera is out too it is whole (%s)" % _at(hut))
	dev._check(leap < 0.4, "a hut: on the way the camera never jumps (%.2f m at most in one step)" % leap)
	world.floors.pop_back()
	hut.queue_free()



## What the button would do just now.
func _nearest() -> String:
	var line := ""
	var near := 2.4
	for thing in dev.get_tree().get_nodes_in_group("interactable"):
		if thing.can_process() and thing.reach_distance(girl.global_position) < near:
			near = thing.reach_distance(girl.global_position)
			line = thing.prompt()
	return line


# ------------------------------------------------------------ helpers

func _wait(seconds: float) -> void:
	for i in ceili(seconds * 60.0):
		await dev.get_tree().physics_frame


## Where she is, in the metres of the shop.
func _at(shop: Node3D) -> String:
	return _in(shop, girl.global_position)


func _in(shop: Node3D, at: Vector3) -> String:
	var p := shop.to_local(at)
	return "%.1f, %.1f, %.1f" % [p.x, p.y, p.z]


## Pushes the stick toward a place in the shop until she is there. False when she is not there in time.
func _walk(shop: Node3D, to: Vector3, seconds: float, run_there := false, close := 0.35) -> bool:
	if run_there:
		Input.action_press("run")
	var there := false
	for i in ceili(seconds * 60.0):
		var left := (to - shop.to_local(girl.global_position)) * Vector3(1.0, 0.0, 1.0)
		if left.length() < close:
			there = true
			break
		dev._steer(space, shop.to_global(to).normalized(), clampf(left.length() * 1.4, 0.45, 1.0))
		await dev.get_tree().physics_frame
	dev._lean(0.0, 0.0)
	Input.action_release("run")
	return there


func _close_page() -> void:
	if Game.ui_open:
		dev.get_tree().root.find_child("Hud", true, false).close_window()
	await _wait(0.5)


## "cottages": one of each, in a ring on the meadow. "night": the same in the night town. "goods/1,2.8,-1/0,0,-9":
## she stands in that shop at the first place and looks toward the second (metres, as the shop counts them).
func stage(dev: Node, space: Node, word: String) -> void:
	var world = space.here
	if word.contains("/"):
		var parts := word.split("/")
		var hut: Node3D = world.get_node_or_null("Hut")
		if parts[0] == "hut" and hut == null:
			hut = Hut.new()
			hut.name = "Hut"
			hut.settle(world, world.village(world.FIELD_AT), world.village(world.FIELD_AT + Vector2(0.0, 10.0)))
		var places: Array[Vector3] = []
		for part in parts.slice(1):
			var n := part.split_floats(",")
			places.append(Vector3(n[0], n[1], n[2]))
		put_in(space, hut if parts[0] == "hut" else world.shops[parts[0]], places[0], places[1])
		await dev.get_tree().create_timer(0.7).timeout
		return
	match word:
		"tell":
			for kind: String in world.shops:
				_tell(kind, world.shops[kind])
			var dice := RandomNumberGenerator.new()
			for kind: String in Building.COTTAGES:
				var house: Node3D = Building.cottage(dice, {}, kind)
				_tell("cottage " + kind, house)
				house.free()
		"cottages":
			_ring(world, func(at: Vector2) -> Vector3: return world.around(world.FIELD_AT, at))
		"parts":
			var made := parts()
			var k := 0
			for one: String in made:
				world.stand(made[one], world.around(world.FIELD_AT, Vector2(-8.0 + k * 8.0, -6.0 + absf(k - 1.0) * 1.5)), world.around(world.FIELD_AT, Vector2(0.0, 5.0)))
				k += 1
		"night":
			_ring(world, func(at: Vector2) -> Vector3: return world.night(Vector2(0.0, 24.0) + at))


## Puts her in a house (or on its roof) at `at`, looking toward `toward`, both in the metres of the house.
static func put_in(space: Node, shop: Node3D, at: Vector3, toward: Vector3) -> void:
	var girl: Node3D = space.player
	var from := shop.to_global(at)
	var up := shop.global_basis.y.normalized()
	var way := (shop.to_global(toward) - from).slide(up).normalized()
	girl.global_transform = Transform3D(Basis.looking_at(way, up), from)
	girl.facing = way
	girl.velocity = Vector3.ZERO
	girl.rig.snap_to(girl)


func _ring(world: Node, place: Callable) -> void:
	var places := [Vector2(-10.0, 2.0), Vector2(-6.5, -5.5), Vector2(0.0, -8.0), Vector2(6.5, -5.5), Vector2(10.0, 2.0)]
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	for i in 5:
		var house: Node3D = Building.cottage(dice, {}, Building.COTTAGES[i])
		world.stand(house, place.call(places[i]), place.call(Vector2(0.0, 4.0)))


## Three houses that show the parts of the kit the cottages do not have. (gd.sh studio talot parts
## --make=res://scripts/tests/talot.gd:parts --row)
static func parts(a := "barn", c := "inn", d := "smithy") -> Dictionary:
	var made := {}
	for word: String in [a, c, d]:
		var b := Building.new(3 + made.size())
		match word:
			"barn":  # wide double doors, a hatch, a lean-to, square tiles, a gutter, boards that cross on the gable
				b.room(4.6, 4.0, 0.25, 2.3)
				var way := b.hole("front", 0.0, 0.25, 1.9, 1.9, 0.5)
				var up := b.hole("front", 0.0, 2.95, 0.8, 0.8, 1.0)
				b.gable_roof(4.9, [Color("7b6a5a"), Color("554640")], {"ears": "cross", "tile": "square", "bell": 0.12, "over": 0.45})
				b.foot()
				b.walls("boards", Building.OCHRE)
				b.door(way, [Color("a5402f"), Color("7a2b2b")], Building.CORNER, {"double": true})
				b.window(up, [], Building.CORNER)
				b.cellar_hatch(b.on("left", 0.9))
				b.gutter(b.roof_at, b.slopes[0])
				b.hanging_sign(b.on("front", 1.75, 2.1), "fish", 0.6)
			"inn":  # lying boards, a veranda, stairs outside to a door above, a stable door, an awning, a sign
				b.room(4.8, 3.4, 0.35, 3.9)
				var way := b.hole("front", 0.6, 0.35, 0.95, 1.6)
				var big := b.hole("front", -1.1, 0.95, 1.0, 0.9, 0.3)
				var up := b.hole("left", 0.75, 2.35, 0.8, 1.45)
				var low := b.hole("left", -0.85, 1.0, 0.8, 0.8)
				var w1 := b.hole("front", -1.1, 2.75, 0.7, 0.8)
				var w2 := b.hole("front", 1.1, 2.75, 0.7, 0.8)
				b.hip_roof(5.7, [Color("6d8f96"), Color("48666f")], 1.6)
				b.foot()
				b.walls("clap", [Color("f1d9a0"), Color("cdab72")])
				b.door(way, Pal.LEAF, Building.CORNER, {"half": true})
				b.window(big, [], Building.CORNER, {"down": 2, "curtains": Pal.ROSE})
				b.window(w1, Pal.LEAF, Building.CORNER, {"cat": 0.0})
				b.window(w2, Pal.LEAF, Building.CORNER, {"curtains": Pal.WHITE})
				b.window(low, [], Building.CORNER)
				b.door(up, Pal.LEAF, Building.CORNER, {"cut": "paw"})
				b.veranda("front", 0.0, 4.9, 1.3, 2.35, Pal.LEAF, {"gap": 1.5, "gap_at": 0.6, "lanterns": [-1.2]})
				b.outer_stairs("left", -2.35, 2.33)
				b.part("left")
				b.awning(b.on("left", -0.85, 2.0), 1.2, 0.6, 0.32, [Pal.RED, Pal.CREAM], 7, 0.14)
				b.hanging_sign(b.on("front", 2.25, 3.1), "cup", 0.62)
			"smithy":  # field stones, a hood over the door, pointed tiles, carved boards along the gable
				b.room(3.8, 3.4, 0.25, 2.1)
				var way := b.hole("front", 0.7, 0.25, 0.9, 1.55, 0.4)
				var big := b.hole("front", -0.8, 0.95, 0.8, 0.8)
				b.gable_roof(4.7, [Color("a5605a"), Color("75413f")], {"lace": true, "tile": "point"})
				b.foot()
				b.walls("stone", Building.STONE)
				b.door(way, Pal.YELLOW, Building.TIMBER)
				b.window(big, Pal.YELLOW, Building.TIMBER, {"cut": "star"})
				b.hood("front", 0.7, 2.35, 1.5, 0.7, [Color("a5605a"), Color("75413f")])
				b.hanging_sign(b.on("front", -1.7, 1.9), "button", 0.55)
		made[word] = b.finish()
	return made
