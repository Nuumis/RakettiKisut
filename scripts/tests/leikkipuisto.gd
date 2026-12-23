extends RefCounted
## The playground (scripts/playground.gd): --test=leikkipuisto, and pictures of it.
##
## In an album list, stage=leikkipuisto:strip:WHAT:FROM:MANY:TICKS:WAIT takes a strip of MANY
## pictures of a movement, TICKS sixtieths of a second apart, after WAIT of them: WHAT is
## up, down, pole, slide, belly, spin or walkon; FROM is "own" (the toy's own camera) or an
## angle round her in degrees, how far off it is and how high above her ("90,3.2,0.7"); with
## a c behind it ("90,3.2,0.7c") only the middle of each picture is kept, larger.

const Act := preload("res://scripts/playground/act.gd")
const Tower := preload("res://scripts/playground/tower.gd")

const WIDE := 480


func stage(dev: Node, space: Node, word: String) -> void:
	var parts := word.split(":")
	var tower := _tower(dev)
	match parts[0]:
		"platform":
			# Up on the platform, looking out at this angle.
			var angle := float(parts[1]) if parts.size() > 1 else 0.0
			_put(space, tower, tower.round_at(angle, 0.5, 3.62), tower.way(angle))
			await dev._ticks(40)
		"behind":
			# On the ground behind the rocket, seen from its other side.
			var side := float(parts[1]) if parts.size() > 1 else 200.0
			_put(space, tower, tower.way(side) * 3.4 + Vector3(0.0, 0.05, 0.0), tower.way(side))
			await dev._ticks(60)
		"hide":
			# Without all that is the playground's: what is it that it costs?
			var place: Node3D = dev.get_tree().root.find_child("Playground", true, false)
			for one: Node in _all(dev, place):
				(one as Node3D).visible = false
		"bake":
			dev.get_tree().root.find_child("Playground", true, false).bake()
		"count":
			# What each part has in triangles, how far it is seen and whether it casts a shadow.
			var all := []
			for part: Node in _all(dev, dev.get_tree().root.find_child("Playground", true, false)):
				all.append_array(part.find_children("*", "GeometryInstance3D", true, false))
			for one: GeometryInstance3D in all:
				var many := 0
				if one is MeshInstance3D and one.mesh != null:
					for k in one.mesh.get_surface_count():
						var corners: Variant = one.mesh.surface_get_arrays(k)[Mesh.ARRAY_INDEX]
						many += (corners.size() if corners != null else one.mesh.surface_get_array_len(k)) / 3
				if many > 300:
					print("COUNT %6d %s far %d %s %s" % [many, "shadow" if one.cast_shadow else "      ", one.visibility_range_end, "seen" if one.is_visible_in_tree() else "hidden", String(one.get_path()).right(70) + " " + (String(one.mesh.resource_path).get_file() if one is MeshInstance3D else "")])
		"strip":
			await _strip(dev, space, tower, parts)


func _tower(dev: Node) -> Node3D:
	return dev.get_tree().root.find_child("Playground", true, false).tower


## Puts her at a place of the tower's own metres, facing `ahead`, with the camera behind her.
func _put(space: Node, tower: Node3D, at: Vector3, ahead: Vector3) -> void:
	var who: Node3D = space.player
	var place: Vector3 = tower.to_global(at)
	who.place(place.normalized(), tower.to_global(at + ahead * 5.0).normalized())
	who.global_position = place
	who.rig.snap_to(who)



## All that is the playground's.
func _all(dev: Node, place: Node3D) -> Array:
	return [place, place.tower, place.swing, place.trampoline, place.sandpit, place.tyre, place.seesaw, place.merry, place.dome, place.playhouse, place.drinking, place.bell,
			place.digger, place.granny, place.swing.kitten, place.seesaw.kitten, place.playhouse.kitten, dev.get_tree().root.find_child("PlaygroundPlants", true, false)] + place.riders


## What a strip shows: [the toy (an Act), the node whose metres count, where she stands, where she looks, camera ready].
func _what(dev: Node, what: String) -> Array:
	var place: Node3D = dev.get_tree().root.find_child("Playground", true, false)
	var tower: Node3D = place.tower
	var inside := Vector3(0.0, 3.62, 0.0)
	match what:
		"up": return [tower.ladder, tower, tower.ladder.foot() + tower.way(Tower.LADDER) * 0.9, -tower.way(Tower.LADDER)]
		"down": return [tower.ladder, tower, inside, tower.way(Tower.LADDER)]
		"pole": return [tower.pole, tower, inside, tower.way(Tower.POLE)]
		"walkon": return [tower.slide, tower, inside - tower.way(Tower.SLIDE) * 0.7, tower.way(Tower.SLIDE)]
		"swing", "swinghigh", "swingjump": return [place.swing.seat, place.swing, Vector3(-0.3, 0.05, -1.7), Vector3(0.0, 0.0, 1.0)]
		"sand", "cat", "dragon", "flat": return [place.sandpit, place.sandpit, Vector3(2.4, 0.1, -1.6), Vector3(-1.0, 0.0, 0.7)]
		"kitten": return [tower.slide, tower, Vector3(4.4, 0.1, -3.6), Vector3(-1.0, 0.0, 0.8), place.slider.cat]
		"digger": return [place.sandpit, place.sandpit, Vector3(1.0, 0.1, -5.6), Vector3(0.0, 0.0, 1.0), place.digger]
		"bounce": return [place.trampoline, place.trampoline, Vector3(0.0, 2.4, -0.5), Vector3(0.3, 0.0, 1.0)]
		"tyre": return [place.tyre, place.tyre, Vector3(0.0, 0.05, -1.7), Vector3(0.0, 0.0, 1.0)]
		"snail", "shuttle", "purr":
			var rider: Node3D = place.riders[["snail", "shuttle", "purr"].find(what)]
			return [rider, rider, Vector3(1.0, 0.05, 1.0), Vector3(-0.8, 0.0, -1.0)]
		"merrycat": return [place.merry, place.merry, Vector3(0.8, 0.05, -2.0), Vector3(-0.4, 0.0, 1.0), place.merry.kitten.cat]
		"merry", "merryoff": return [place.merry, place.merry, Vector3(0.8, 0.05, -2.0), Vector3(-0.4, 0.0, 1.0)]
		"peek": return [place.playhouse, place.playhouse, Vector3(1.2, 0.05, -1.6), Vector3(-0.8, 0.0, 0.4)]
		"steer": return [place.helm, place.helm, Vector3(0.1, 0.03, 0.9), Vector3(0.0, 0.0, -1.0)]
		"ring": return [place.bell, place.bell, Vector3(0.45, -1.25, -0.95), Vector3(0.235, -1.25, -0.37)]
		"drink", "squirt": return [place.drinking, place.drinking, Vector3(0.5, 0.05, -1.7), Vector3(-0.3, 0.0, 1.0)]
		"dome": return [place.dome, place.dome, Vector3(0.5, 0.05, -2.3), Vector3(-0.2, 0.0, 1.0)]
		"seesaw": return [place.seesaw, place.seesaw, Vector3(1.3, 0.05, 1.3), Vector3(-1.0, 0.0, 0.0)]
		"nest": return [place.swing.nest, place.swing, Vector3(1.1, 0.05, -1.9), Vector3(0.0, 0.0, 1.0)]
	return [tower.slide, tower, inside, tower.way(Tower.SLIDE)]


func _strip(dev: Node, space: Node, _tower_: Node3D, parts: PackedStringArray) -> void:
	var what := parts[1].trim_suffix("+boy")
	var from := parts[2]
	if parts[1].ends_with("+boy"):
		space.player.girl.set_look({"kind": "boy"})
	var many := int(parts[3])
	var ticks := int(parts[4])
	var who: Node3D = space.player
	var it := _what(dev, what)
	var act: Node3D = it[0]
	var home: Node3D = it[1]
	var star: Node3D = it[4] if it.size() > 4 else who
	_put(space, home, it[2], it[3])
	if what in ["sand", "cat", "dragon"]:
		act.set_script_state(["sand", "cat", "dragon"].find(what), 0)
	await dev._ticks(35 if what != "bounce" else 1)
	if from.begins_with("to,"):
		# From one place of the playground to another: x, y, how high, x, y, how high.
		var place: Node3D = dev.get_tree().root.find_child("Playground", true, false)
		var n := from.substr(3).trim_suffix("c").split_floats(",")
		var eye: Vector3 = place.frame(Vector2(n[0], n[1]), Vector2(n[3], n[4])).origin
		var on: Vector3 = place.frame(Vector2(n[3], n[4]), Vector2(n[0], n[1])).origin
		eye += eye.normalized() * n[2]
		on += on.normalized() * n[5]
		Act.watched = func() -> Transform3D: return Transform3D(Basis.looking_at(on - eye, eye.normalized()), eye)
		who.rig.show_from(Act.watched, 0.01)
	elif from != "own":
		var numbers := from.trim_suffix("c").split(",")
		var angle := deg_to_rad(float(numbers[0]))
		var away := float(numbers[1])
		var above := float(numbers[2]) if numbers.size() > 2 else away * 0.22
		Act.watched = func() -> Transform3D:
			var on: Vector3 = home.to_local(star.global_position) + Vector3(0.0, 0.45 if star == who else 0.16, 0.0)
			var eye := on + Vector3(sin(angle), 0.0, -cos(angle)) * away + Vector3(0.0, above, 0.0)
			return home.global_transform.orthonormalized() * Transform3D(Basis.looking_at(on - eye, Vector3.UP), eye)
		who.rig.show_from(Act.watched, 0.01)
	await dev._ticks(3)
	match what:
		"walkon": dev._push_for("move_forward:1.2")
		"bounce", "digger": pass
		"kitten": it[4].get_parent()._wait = 0.0
		_: act.interact(who)
	if what in ["sand", "cat", "dragon"]:
		# All of it: she presses again and again.
		for k in 5:
			_later(dev, 60 + k * 90, func() -> void: act._more = true)
	match what:
		"belly": _later(dev, 20, func() -> void: act.interact(who))
		"squirt": _later(dev, 105, func() -> void: act.interact(who))
		"snail", "shuttle", "purr": _press_in_time(dev, act, 5, func() -> bool: return absf(act.going) < 0.25 and absf(act.tilt) > 0.08)
		"merry", "merrycat": _press_in_time(dev, act, 9, func() -> bool: return act._phase == act.RIDE and act.time - act._pressed > 0.5)
		"merryoff":
			_press_in_time(dev, act, 6, func() -> bool: return act._phase == act.RIDE and act.time - act._pressed > 0.4)
			_later(dev, 460, func() -> void: act._off = true)
		"dome":
			for k in 3:
				_later(dev, 290 + 42 * k, func() -> void: act.interact(who))
			_later(dev, 590, func() -> void: act.jump_off())
		"steer":
			_later(dev, 90, func() -> void: dev._push_for("move_right:1.1"))
			_later(dev, 190, func() -> void: act.interact(who))
			_later(dev, 230, func() -> void: dev._push_for("move_left:1.4"))
		"peek":
			for k in 9:
				_later(dev, 250 + 66 * k, func() -> void: act.interact(who))
		"seesaw": _press_in_time(dev, act, 6, func() -> bool: return act._low < 0.05)
		"spin": _later(dev, 150, func() -> void: act.interact(who))
		"swinghigh", "swingjump":
			for k in 9:
				_later(dev, 170 + k * 74, func() -> void: act._kick = 1.0; act._aim = minf(act.MOST, act._aim + act.MORE))
			if what == "swingjump":
				_later(dev, 610, func() -> void: await _when(dev, func() -> bool: return act.angle > 0.35 and act.going > 0.5); act._fly())
	await dev._ticks(int(parts[5]) if parts.size() > 5 else 1)
	var shots: Array[Image] = []
	for k in many:
		await RenderingServer.frame_post_draw
		var shot: Image = dev.get_viewport().get_texture().get_image()
		if from.ends_with("c"):
			shot = shot.get_region(Rect2i(shot.get_width() / 2 - 250, shot.get_height() / 2 - 220, 500, 440))
		shot.resize(WIDE, WIDE * shot.get_height() / shot.get_width(), Image.INTERPOLATE_BILINEAR)
		shots.append(shot)
		await dev._ticks(ticks)
	Act.watched = Callable()
	who.rig.stop_showing(0.1)
	var high := shots[0].get_height()
	var across := 4
	var sheet := Image.create(WIDE * across, high * ceili(many / float(across)), false, shots[0].get_format())
	for k in many:
		sheet.blit_rect(shots[k], Rect2i(0, 0, WIDE, high), Vector2i(k % across * WIDE, k / across * high))
	var file := "%s/strip_%s_%s.png" % [dev._args["into"], parts[1].replace("+", "_"), from.replace(",", "_").trim_suffix("c")]
	sheet.save_png(file)
	print("shot: ", file)


## Once she is on, she presses `count` times, each time at the right moment.
func _press_in_time(dev: Node, act: Node3D, count: int, ready: Callable) -> void:
	await dev._ticks(230)
	for k in count:
		await _when(dev, ready)
		if act.busy:
			act.interact(null)
		await dev._ticks(24)


func _when(dev: Node, ready: Callable) -> void:
	for k in 200:
		if ready.call():
			return
		await dev._ticks(1)


func _later(dev: Node, ticks: int, what: Callable) -> void:
	await dev._ticks(ticks)
	what.call()


## Waits until `ready` is true, at most so many seconds of the game. Tells whether it came.
func _until(dev: Node, seconds: float, ready: Callable) -> bool:
	for k in int(seconds * 60.0):
		if ready.call():
			return true
		await dev._ticks(1)
	return ready.call()


## On her own feet again, on the ground, with the camera behind her.
func _is_free(who: Node3D) -> bool:
	return not who.riding and who.is_on_floor() and not who.rig._shot.is_valid()


func run(dev: Node, space: Node) -> void:
	var place: Node3D = dev.get_tree().root.find_child("Playground", true, false)
	var tower: Node3D = place.tower
	var who: Node3D = space.player
	var chute: RefCounted = tower.slide.chute

	var yard: ArrayMesh = place.Ground.baked(place.Ground.YARD)
	dev._check(place.Ground.baked() != null and yard != null and yard.get_meta("print", 0) == place.Ground.fingerprint(), "the ground and the yard are baked as they are planned (else: stage=leikkipuisto:bake)")
	dev._check(place.has_node("PlaygroundShadow") and place.tower.hull.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "one simple shape throws the shadow of all that stands still")

	# In through the arch.
	_put(space, place, place.frame(place.Plan.ARCH, Vector2.ZERO) * Vector3(0.0, 0.05, 1.6), (place.frame(place.Plan.ARCH, Vector2.ZERO).basis * Vector3(0.0, 0.0, -1.0)))
	await dev._ticks(10)
	var before: Vector3 = who.global_position
	await dev._push_for("move_forward:0.9")
	dev._check(who.global_position.distance_to(before) > 2.6, "she walks in under the arch (%.1f m)" % who.global_position.distance_to(before))

	# No wild grass on the court, the bark or the paths.
	var bare: Array = place.Plan.bare_rings()
	dev._check(bare.size() > 12 and bare.all(func(ring: Array) -> bool: return place.world.mown.any(func(one: Array) -> bool: return one[0].is_equal_approx(place.at(ring[0])))), "nothing grows by itself on the court, the bark and the paths")

	# The bell on the arch.
	_put(space, place.bell, Vector3(0.0, -1.25, -0.75), Vector3(0.0, 0.0, 1.0))
	await dev._ticks(15)
	dev._press("interact")
	await dev._ticks(60)
	dev._check(place.bell.rung == 1 and absf(place.bell._angle) > 0.02, "she rings the bell")
	dev._check(place.balloon.nods == 1 and place.balloon.is_visible_in_tree(), "and the balloon nods to her")
	await dev._ticks(70)
	dev._check(_is_free(who), "and may go on")
	# Up to the balloon with a jump as high as no toy gives.
	who.global_position = place.balloon.to_global(place.balloon.MIDDLE + Vector3(0.0, 0.6, -1.7))
	await dev._ticks(3)
	dev._check(place.balloon.nods == 2, "who flies up to the balloon gets an answer")
	_put(space, place, place.frame(place.Plan.ARCH, Vector2.ZERO) * Vector3(0.0, 0.05, 1.6), (place.frame(place.Plan.ARCH, Vector2.ZERO).basis * Vector3(0.0, 0.0, -1.0)))
	await dev._ticks(10)

	# Granny has something to say, and there is room beside her.
	_put(space, place.granny, Vector3(0.0, 0.0, -0.75), Vector3.ZERO)
	await dev._ticks(15)
	dev._press("interact")
	await dev._ticks(12)
	dev._check(place.granny._doing == place.granny.TALKING, "granny on the bench has something to say")
	await dev._finish_talk(dev.get_tree().root.find_child("Hud", true, false))
	dev._check(place.granny._doing == place.granny.AT_WORK, "and knits on")
	var rest: Node3D = place._bench.get_node("Rest")
	rest.interact(who)
	await dev._ticks(60)
	dev._check(who.girl._sitting or who.riding, "she sits down beside granny")
	await _hold_until_free(dev, rest, who)
	dev._check(_is_free(who), "and gets up again")

	# From stump to stump: each has its note.
	who.place(place.stumps._tops[0].normalized(), place.stumps._tops[1].normalized())
	await dev._ticks(30)
	for k in 5:
		who.place(place.stumps._tops[k].normalized(), place.stumps._tops[mini(k + 1, 4)].normalized())
		who.global_position = place.stumps._tops[k] + place.stumps._tops[k].normalized() * 0.12
		await dev._ticks(14)
	dev._check(place.stumps.done == 1, "five stumps, five notes, and the chord at the end")

	# Up the ladder with the button.
	var out: Vector3 = tower.way(Tower.LADDER)
	_put(space, tower, tower.ladder.foot() + out * 0.8, -out)
	await dev._ticks(15)
	dev._press("interact")
	dev._check(await _until(dev, 1.0, func() -> bool: return tower.ladder.busy), "the button takes her onto the ladder")
	dev._check(await _until(dev, 7.0, func() -> bool: return not tower.ladder.busy), "she gets to its top")
	await dev._ticks(20)
	dev._check(tower.is_up(who.global_position) and who.is_on_floor(), "and stands on the platform")

	# Down the slide.
	_put(space, tower, Vector3(0.0, 3.62, 0.0) + tower.way(Tower.SLIDE) * 0.45, tower.way(Tower.SLIDE))
	await dev._ticks(15)
	dev._press("interact")
	dev._check(await _until(dev, 1.0, func() -> bool: return tower.slide.busy), "the button takes her to the slide")
	var fastest := 0.0
	for k in 60 * 9:
		await dev._ticks(1)
		fastest = maxf(fastest, tower.slide.speed)
		if not tower.slide.busy:
			break
	await dev._ticks(20)
	var landed: Vector3 = tower.to_local(who.global_position)
	dev._check(not who.riding and who.is_on_floor() and landed.distance_to(chute.place(chute.length)) < 5.5, "and lands on her feet %.1f m from its end, at most %.1f m/s fast" % [landed.distance_to(chute.place(chute.length)), fastest])

	# At the wheel.
	var helm: Node3D = place.helm
	_put(space, helm, Vector3(0.0, 0.03, 0.75), Vector3(0.0, 0.0, -1.0))
	await dev._ticks(15)
	dev._press("interact")
	dev._check(await _until(dev, 1.0, func() -> bool: return helm.busy), "the button takes her to the wheel")
	await dev._ticks(60)
	dev._push_for("move_right:1.0")
	await dev._ticks(40)
	dev._press("interact")
	await dev._ticks(40)
	dev._check(helm.turned < -1.0 and helm.puffed > 0, "she steers and gives it steam (%.1f)" % helm.turned)
	dev._press("jump")
	await dev._ticks(60)
	dev._check(_is_free(who) and tower.is_up(who.global_position), "and lets go of it, still up on the platform")

	# On her belly, by walking onto it; and the pole.
	_put(space, tower, Vector3(0.0, 3.62, 0.0) - tower.way(Tower.SLIDE) * 0.7, tower.way(Tower.SLIDE))
	await dev._ticks(15)
	dev._push_for("move_forward:1.2")
	dev._check(await _until(dev, 2.0, func() -> bool: return tower.slide.busy), "whoever walks out onto the slide slides too")
	await dev._ticks(70)
	# Something else takes her in the middle of it.
	_put(space, place, place.frame(Vector2(0.0, 1.0), Vector2(4.0, 1.0)).origin + Vector3(0.0, 0.1, 0.0), Vector3(1.0, 0.0, 0.0))
	await dev._ticks(40)
	dev._check(not tower.slide.busy and not who.riding and who.is_on_floor(), "taken away in the middle of it she stands on her own feet")
	_put(space, tower, Vector3(0.0, 3.62, 0.0) + tower.way(Tower.POLE) * 0.6, tower.way(Tower.POLE))
	await dev._ticks(15)
	dev._press("interact")
	await dev._ticks(20)
	dev._check(tower.pole.busy and await _until(dev, 6.0, func() -> bool: return not tower.pole.busy) and tower.to_local(who.global_position).y < 0.6, "the pole brings her down")

	# Behind the rocket one sees her through a hole in it.
	_put(space, tower, tower.way(200.0) * 3.4 + Vector3(0.0, 0.05, 0.0), tower.way(200.0))
	await dev._ticks(60)
	dev._check(tower._peek > 0.9, "behind the rocket she is seen through a hole in it")
	_put(space, tower, tower.way(20.0) * 4.0 + Vector3(0.0, 0.05, 0.0), tower.way(200.0))
	await dev._ticks(60)
	dev._check(tower._peek <= 0.0, "and it closes when she comes out")

	# A drink of water; and a press on the cat's paw.
	for wet: bool in [false, true]:
		_put(space, place.drinking, Vector3(0.6, 0.05, -1.7), Vector3(-0.3, 0.0, 1.0))
		await dev._ticks(15)
		dev._press("interact")
		await dev._ticks(150 if wet else 60)
		if wet:
			dev._press("interact")
		dev._check(await _until(dev, 8.0, func() -> bool: return not place.drinking.busy), "she is done at the drinking fountain")
		await dev._ticks(45)
		dev._check(_is_free(who) and (place.drinking.squirted == 1 if wet else place.drinking.drunk == 3 and place.drinking.squirted == 0), "and has had " + ("a squirt in her face" if wet else "three gulps"))

	await _swings(dev, space, place)
	await _bounces(dev, space, place)
	await _digs(dev, space, place)
	await _rocks(dev, space, place)

	await _comes_back(dev, space, place)

	# The kitten takes its turn when nobody else is at it.
	_put(space, place, place.frame(place.Plan.COURT, Vector2.ZERO).origin + Vector3(0.0, 0.1, 0.0), Vector3(0.0, 0.0, -1.0))
	var went := [false]
	dev._check(await _until(dev, 30.0, func() -> bool: went[0] = went[0] or place.slider._phase == 4; return went[0]), "a kitten slides by itself")
	dev._check(await _until(dev, 30.0, func() -> bool: return place.slider._phase == 0), "and is back at the ladder after it")


## She leaves in the middle of every toy, for the far side of the planet; and when she comes back all of it works again.
func _comes_back(dev: Node, space: Node, place: Node3D) -> void:
	var who: Node3D = space.player
	var toys: Array = [place.tower.slide, place.tower.ladder, place.tower.pole, place.helm, place.swing.seat, place.swing.nest, place.tyre, place.sandpit, place.seesaw, place.merry, place.dome,
			place.playhouse, place.drinking] + place.riders
	var stuck := []
	var broken := []
	var home: Vector3 = who.global_position.normalized()
	for toy: Node3D in toys:
		var up: bool = toy.get_parent() == place.tower
		if up and toy != place.tower.ladder:
			_put(space, place.tower, Vector3(0.0, 3.62, 0.0), place.tower.way(Tower.SLIDE))
		elif up:
			_put(space, place.tower, place.tower.ladder.foot() + place.tower.way(Tower.LADDER) * 0.8, -place.tower.way(Tower.LADDER))
		else:
			_put(space, toy, Vector3(0.4, 0.05, -2.4), Vector3(0.0, 0.0, 1.0))
		await dev._ticks(6)
		toy.interact(who)
		await dev._ticks(75)
		if not toy.busy:
			broken.append(toy.get_script().resource_path.get_file())
		var far := (-home + home.cross(Vector3.UP) * 0.4).normalized()
		who.place(far, (far + Vector3(0.1, 0.0, 0.1)).normalized())
		await dev._ticks(20)
		if toy.busy or who.riding or who.rig._shot.is_valid():
			stuck.append(toy.get_script().resource_path.get_file())
	await dev._ticks(80)
	dev._check(broken.is_empty(), "every toy takes her along when she uses it" + ("" if broken.is_empty() else " (not: %s)" % [broken]))
	dev._check(stuck.is_empty(), "and lets her go when she is taken away" + ("" if stuck.is_empty() else " (not: %s)" % [stuck]))
	_put(space, place, place.frame(place.Plan.COURT, Vector2.ZERO).origin + Vector3(0.0, 0.1, 0.0), Vector3(0.0, 0.0, -1.0))
	await dev._ticks(50)
	var dead := []
	for toy: Node3D in toys:
		if not toy.is_visible_in_tree() or not toy.can_process():
			dead.append(toy.get_script().resource_path.get_file())
	dev._check(dead.is_empty(), "when she is back, all of them are awake" + ("" if dead.is_empty() else " (not: %s)" % [dead]))
	_put(space, place.merry, Vector3(0.6, 0.05, -2.2), Vector3(-0.3, 0.0, 1.0))
	await dev._ticks(15)
	dev._press("interact")
	dev._check(await _until(dev, 5.0, func() -> bool: return place.merry.busy and place.merry.turning > 1.5), "and the merry-go-round turns again")
	await _until(dev, 4.0, func() -> bool: return place.merry._phase == place.merry.RIDE)
	await dev._ticks(40)
	dev._press("jump")
	await _until(dev, 6.0, func() -> bool: return not place.merry.busy)
	await dev._ticks(30)
	dev._check(_is_free(who), "she is on her own feet")


func _swings(dev: Node, space: Node, place: Node3D) -> void:
	var who: Node3D = space.player
	for toy: Node3D in [place.swing.seat, place.swing.nest, place.tyre]:
		var called := "the seat" if toy == place.swing.seat else ("the nest" if toy.nest else "the tyre")
		var home: Node3D = toy
		_put(space, home, Vector3(toy.pivot.position.x, 0.05, -1.0), Vector3(0.0, 0.0, 1.0))
		await dev._ticks(12)
		dev._press("interact")
		dev._check(await _until(dev, 1.0, func() -> bool: return toy.busy), "the button takes her to %s of the swing" % called)
		await dev._ticks(60 * 5)
		var easy: float = toy._aim
		var high := 0.0
		var pressed := 0
		for k in 60 * 9:
			# She presses where it turns.
			if absf(toy.going) < 0.25 and k - pressed > 30:
				pressed = k
				dev._press("interact")
			await dev._ticks(1)
			high = maxf(high, absf(toy.angle))
		dev._check(high > easy + 0.3 and high < 1.35, "%s goes higher when she presses in time (%.2f, by itself %.2f)" % [called, high, easy])
		if toy.nest:
			dev._push_for("move_left:0.6")
			await dev._ticks(60 * 4)
			dev._check(_is_free(who), "the stick brings her out of %s" % called)
		else:
			await _until(dev, 3.0, func() -> bool: return toy.angle > 0.3 and toy.going > 0.4)
			var from: Vector3 = who.global_position
			dev._press("jump")
			await dev._ticks(150)
			dev._check(_is_free(who) and who.global_position.distance_to(from) > 1.0, "she flies off %s and lands (%.1f m)" % [called, who.global_position.distance_to(from)])
	# Nobody on it: it comes to rest and costs nothing.
	await dev._ticks(60 * 12)
	dev._check(absf(place.swing.seat.angle) < 0.12, "an empty swing comes to rest")


func _bounces(dev: Node, space: Node, place: Node3D) -> void:
	var who: Node3D = space.player
	var mat: Node3D = place.trampoline
	var best := [0.0, 0.0]
	for timed in 2:
		_put(space, mat, Vector3(0.2, 1.6, 0.1), Vector3(0.0, 0.0, 1.0))
		var first: int = mat.bounces
		for k in 60 * 7:
			if timed == 1 and mat.busy and mat._since < 0.03:
				dev._press("jump")
			await dev._ticks(1)
			best[timed] = maxf(best[timed], mat.to_local(who.global_position).y)
		dev._check(mat.bounces - first >= 3, "the trampoline throws her up again and again (%d times, %.1f m high)" % [mat.bounces - first, best[timed]])
	dev._check(best[1] > best[0] + 0.5, "and higher when she jumps in time (%.1f m, else %.1f m)" % [best[1], best[0]])
	# She can walk off it.
	dev._push_for("move_forward:2.5")
	await dev._ticks(60 * 4)
	dev._check(_is_free(who) and mat.to_local(who.global_position).y < 0.4, "she gets off it")
	# And up the steps, without jumping.
	_put(space, mat, Vector3(0.0, 0.05, -3.2), Vector3(0.0, 0.0, 1.0))
	await dev._ticks(12)
	var was: int = mat.bounces
	dev._push_for("move_forward:0.9")
	await dev._ticks(90)
	dev._check(mat.bounces > was, "she can walk up the steps onto it")


func _digs(dev: Node, space: Node, place: Node3D) -> void:
	var who: Node3D = space.player
	var pit: Node3D = place.sandpit
	pit.set_script_state(0, 0)
	_put(space, pit, Vector3(1.4, 0.1, -2.6), Vector3(-0.4, 0.0, 1.0))
	await dev._ticks(12)
	dev._check(String(pit.prompt()).contains("hiekkalinna"), "the sandpit offers a castle")
	dev._press("interact")
	dev._check(await _until(dev, 1.0, func() -> bool: return pit.busy), "the button takes her to the sand")
	for k in 5:
		await _until(dev, 6.0, func() -> bool: return pit.left[1] > k)
		await _until(dev, 3.0, func() -> bool: return pit._phase == pit.PLAY)
		dev._check(pit.left[1] == k + 1, "part %d of the castle is there" % (k + 1))
		if k < 4:
			dev._press("interact")
			await dev._ticks(4)
	await dev._ticks(60)
	dev._push_for("move_back:0.5")
	await dev._ticks(80)
	dev._check(_is_free(who) and not pit.busy, "the stick brings her out of the sand")
	dev._check(pit._parts.size() == 5 and is_instance_valid(pit._parts[4]), "and the castle stays")
	_put(space, pit, Vector3(-1.2, 0.1, -2.7), Vector3(0.4, 0.0, 1.0))
	await dev._ticks(12)
	dev._check(String(pit.prompt()).contains("Tasoita"), "later she can smooth it out")
	dev._press("interact")
	await dev._ticks(60 * 5)
	dev._check(pit.left[0] == 1 and pit.left[1] == 0 and pit._parts.is_empty() and String(pit.prompt()).contains("hiekkakissa"), "and then a cat is next")
	dev._press("jump")
	await dev._ticks(60)
	dev._check(_is_free(who), "a jump brings her out too")
	pit.set_script_state(0, 0)


func _rocks(dev: Node, space: Node, place: Node3D) -> void:
	var who: Node3D = space.player
	for k in 3:
		var toy: Node3D = place.riders[k]
		var from_where: Vector3 = [Vector3(0.7, 0.05, -1.0), Vector3(-0.7, 0.05, -1.0), Vector3(0.7, 0.05, 1.0)][k]
		_put(space, toy, from_where, Vector3(-from_where.x, 0.0, -from_where.z))
		await dev._ticks(12)
		dev._press("interact")
		dev._check(await _until(dev, 1.0, func() -> bool: return toy.busy), "the button takes her onto the %s" % toy.kind)
		await dev._ticks(60 * 3)
		var easy := 0.0
		var deep := 0.0
		for t in 90:
			await dev._ticks(1)
			easy = maxf(easy, absf(toy.tilt))
		var pressed := 0
		for t in 60 * 6:
			if absf(toy.going) < 0.4 and t - pressed > 26:
				pressed = t
				dev._press("interact")
			await dev._ticks(1)
			deep = maxf(deep, absf(toy.tilt))
		dev._check(deep > easy + 0.12 and deep < 0.6, "it rocks deeper when she presses in time (%.2f, by itself %.2f)" % [deep, easy])
		var from: Vector3 = who.global_position
		dev._press("jump")
		await dev._ticks(100)
		dev._check(_is_free(who) and who.global_position.distance_to(from) > 0.6, "and she hops off it (%.1f m)" % who.global_position.distance_to(from))
	var merry: Node3D = place.merry
	_put(space, merry, Vector3(-1.2, 0.05, -1.3), Vector3(0.7, 0.0, 0.7))
	await dev._ticks(12)
	dev._press("interact")
	dev._check(await _until(dev, 1.0, func() -> bool: return merry.busy), "the button takes her to the merry-go-round")
	dev._check(await _until(dev, 5.0, func() -> bool: return merry._phase == merry.RIDE), "she runs with it and hops on")
	await dev._ticks(60 * 2)
	var slow: float = merry.turning
	for k in 8:
		dev._press("interact")
		await dev._ticks(26)
	dev._check(merry.turning > slow + 1.2 and merry.turning <= merry.MOST, "every press makes it faster (%.1f, by itself %.1f)" % [merry.turning, slow])
	dev._press("jump")
	dev._check(await _until(dev, 5.0, func() -> bool: return merry._phase == merry.DIZZY), "she hops off and is dizzy")
	dev._check(await _until(dev, 3.0, func() -> bool: return _is_free(who)), "and then walks on by herself")
	var apart: float = who.global_position.distance_to(merry.global_position)
	dev._check(apart > 1.4 and apart < 3.0 and who.global_position.distance_to(place.frame(Vector2.ZERO, Vector2(0.0, 1.0)).origin) < 10.2, "on this side of the fence (%.1f m from it)" % apart)

	var dome: Node3D = place.dome
	_put(space, dome, Vector3(1.6, 0.05, -1.6), Vector3(-1.0, 0.0, 1.0))
	await dev._ticks(12)
	dev._press("interact")
	dev._check(await _until(dev, 1.0, func() -> bool: return dome.busy), "the button takes her to the climbing dome")
	dev._check(await _until(dev, 7.0, func() -> bool: return dome._phase == dome.TOP), "she climbs up to its top")
	for k in 3:
		await dev._ticks(40)
		dev._press("interact")
	dev._check(await _until(dev, 3.0, func() -> bool: return dome.raised >= 1.0), "three pulls, and the flag is up")
	dev._push_for("move_forward:0.5")
	await dev._ticks(100)
	apart = dome.to_local(who.global_position).length()
	dev._check(_is_free(who) and apart > 1.7 and apart < 4.5, "and she jumps down from it (%.1f m from its middle)" % apart)

	var house: Node3D = place.playhouse
	_put(space, house, Vector3(0.9, 0.05, 1.5), Vector3(-0.4, 0.0, -1.0))
	await dev._ticks(12)
	dev._press("interact")
	dev._check(await _until(dev, 1.0, func() -> bool: return house.busy), "the button takes her to the playhouse, also from behind it")
	dev._check(await _until(dev, 6.0, func() -> bool: return house._phase == house.PEEK), "she crawls in and looks out")
	var seen := {}
	for k in 30:
		seen[house.hole] = true
		if seen.size() == 4:
			break
		dev._press("interact")
		await dev._ticks(36)
	dev._check(seen.size() == 4, "with every press somewhere else, at all four holes in the end")
	dev._press("jump")
	dev._check(await _until(dev, 4.0, func() -> bool: return _is_free(who)) and house.to_local(who.global_position).z < -1.0, "and she crawls out at the door")

	var saw: Node3D = place.seesaw
	_put(space, saw, Vector3(1.2, 0.05, -1.4), Vector3(-0.7, 0.0, 1.0))
	await dev._ticks(12)
	dev._press("interact")
	dev._check(await _until(dev, 1.0, func() -> bool: return saw.busy), "the button takes her to the seesaw")
	dev._check(await _until(dev, 6.0, func() -> bool: return saw._phase == saw.RIDE), "round to the free end, from wherever she comes")
	var flew := [0.0, 0.0]
	for timed in 2:
		for k in 60 * 6:
			if timed == 1 and saw._low < 0.02:
				dev._press("interact")
			await dev._ticks(1)
			flew[timed] = maxf(flew[timed], saw._hop)
	dev._check(flew[1] > flew[0] + 0.1, "the kitten flies higher when she pushes off in time (%.2f m, else %.2f m)" % [flew[1], flew[0]])
	dev._push_for("move_right:1.5")
	dev._check(await _until(dev, 3.0, func() -> bool: return _is_free(who)), "the stick brings her off the seesaw")
	await dev._ticks(60 * 4)
	dev._check(is_equal_approx(saw.tilt, saw.TIP) and saw._hop == 0.0, "and it comes to rest with the kitten at its end")


## Gets up from a bench.
func _hold_until_free(dev: Node, rest: Node3D, who: Node3D) -> void:
	for k in 6:
		if _is_free(who) and not who.girl._sitting:
			return
		rest.interact(who)
		await dev._ticks(40)
