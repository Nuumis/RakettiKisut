extends Node3D
## A prize: a parcel with a red ribbon that drops beside her, shakes itself and springs open.
## What is in it rises and turns in a rain of paper, and then she wears it. Made by
## prize() in games.gd. She may walk away: the garment is hers all the same.

const Clay := preload("res://scripts/clay.gd")
const Outfit := preload("res://scripts/outfit.gd")
const Items := preload("res://scripts/items.gd")
const Look := preload("res://scripts/look.gd")
const Puffs := preload("res://scripts/puffs.gd")
const Confetti := preload("res://scripts/games/confetti.gd")
const Noises := preload("res://scripts/games/noises.gd")

## What she gets in place of a garment when she has them all.
const RICH := 15

const FALL := 0.55
const OPENS := 1.75
const RISES := 2.05
const LEAVES := 4.3

## Set before it is added.
var world
var at: Vector3
## The garment, or "": coins.
var id := ""

var _t := 0.0
var _up := Vector3.UP
var _ground := Vector3.ZERO
var _box: Node3D
var _lid: Node3D
var _thing: Node3D
var _given := false


func _ready() -> void:
	_up = at.normalized()
	_ground = world.planet.ground_point(_up)
	var player: Node3D = world.player
	global_transform = Transform3D(world.planet.upright_basis(_up, player.global_position.normalized()), _ground)
	_box = Node3D.new()
	add_child(_box)
	Clay.still(_box, "game_parcel")
	_lid = Node3D.new()
	_box.add_child(_lid)
	_lid.position.y = 0.285
	Clay.still(_lid, "game_parcel_lid")
	if id != "":
		_thing = Node3D.new()
		add_child(_thing)
		var piece := Outfit.piece(id)
		_thing.add_child(piece)
		# Turns about its own middle.
		piece.position.y = 0.32 if Items.ITEMS[id].get("wear", "") in ["dress", "shirt", "jacket", "legs", "pack"] else -0.1
		_thing.visible = false
	Noises.at(world, at, "swish", -8.0, 0.7)
	_place()


func _exit_tree() -> void:
	_give()


func _give() -> void:
	if _given:
		return
	_given = true
	if id != "":
		Game.add(id)
	else:
		Game.coins += RICH
		Game.changed.emit()
	Game.save_game()


func _process(delta: float) -> void:
	var before := _t
	_t += delta
	if before < FALL and _t >= FALL:
		Puffs.ring(self, _ground, _up, 7, 0.6)
		Noises.at(world, at, "skittle_down", -3.0, 0.8)
	for knock: float in [0.95, 1.35]:
		if before < knock and _t >= knock:
			Noises.at(world, at, "skittle_down", -9.0, 1.5)
	if before < OPENS and _t >= OPENS:
		Sfx.play("sparkle", -4.0)
		Confetti.burst(world, _ground + _up * 0.5, 34)
	if before < LEAVES - 0.45 and _t >= LEAVES - 0.45:
		_give()
		Sfx.play("whoosh", -14.0, 1.3)
		var player: Node3D = world.player
		player.girl.celebrate()
		Puffs.stars(player, player.global_position + _up * 0.7, _up)
		Game.toast.emit("Sait palkinnon: %s!" % Items.ITEMS[id]["name"] if id != "" else "Sait %d kolikkoa!" % RICH)
	_place()
	if _t > LEAVES + 0.5:
		queue_free()


func _place() -> void:
	var fall := clampf(_t / FALL, 0.0, 1.0)
	var squash := 0.0
	if _t >= FALL:
		squash = 0.26 * exp(-(_t - FALL) * 9.0) * cos((_t - FALL) * 26.0)
	var shake := 0.0
	var hop := 0.0
	for knock: float in [0.95, 1.35]:
		var s := _t - knock
		if s > 0.0 and s < 0.34:
			shake = sin(s * 55.0) * 0.13 * (1.0 - s / 0.34)
			hop = 0.10 * sin(PI * s / 0.34)
	var gone := smoothstep(LEAVES, LEAVES + 0.4, _t)
	_box.position.y = 2.6 * (1.0 - fall * fall) + hop
	_box.rotation = Vector3(0.0, (1.0 - fall) * 2.5, shake)
	_box.scale = Vector3(1.0 + squash * 0.6, 1.0 - squash, 1.0 + squash * 0.6) * maxf(0.001, (1.0 - gone) * minf(1.0, 0.3 + fall))
	if _t > OPENS:
		var s := _t - OPENS
		_lid.position = Vector3(0.0, 0.285, 0.0) + Vector3(0.75 * s, 2.7 * s - 4.6 * s * s, 0.35 * s)
		_lid.position.y = maxf(_lid.position.y, 0.02)
		_lid.rotation.z = -minf(s, 0.72) * 6.4
	if _thing != null and _t > OPENS:
		var up := _ease_out(clampf((_t - OPENS) / 0.7, 0.0, 1.0))
		_thing.visible = _t < LEAVES
		_thing.position = Vector3(0.0, lerpf(0.2, 0.85, up) + 0.03 * sin(_t * 3.0), 0.0)
		_thing.rotation.y = (_t - RISES) * 2.4
		var big := lerpf(0.25, 1.4, up)
		if _t > LEAVES - 0.45:
			# To her.
			var k := smoothstep(LEAVES - 0.45, LEAVES, _t)
			var player: Node3D = world.player
			_thing.global_position = _thing.global_position.lerp(player.global_position + _up * 0.7, k)
			big = lerpf(1.4, 0.5, k)
		_thing.scale = Vector3.ONE * big


static func _ease_out(k: float) -> float:
	# (Over it a little, and back.)
	var s := k - 1.0
	return 1.0 + 2.6 * s * s * s + 1.6 * s * s
