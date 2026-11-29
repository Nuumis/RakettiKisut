extends Node
## Everything the player owns, plus the signals the rest of the game listens to.
## This is loaded once when the game starts and is reachable everywhere as `Game`.

signal changed                       # coins, belongings or clothes changed
signal toast(text: String)           # show a short message at the top of the screen
signal prompt_changed(text: String)  # the "press E" line changed
signal shop_requested(kind: String)  # open a shop window
signal effects_changed               # a soda or lollipop started or wore off

const Items := preload("res://scripts/items.gd")
const START_COINS := 10
const SAVE_VERSION := 1
## How long a soda or a lollipop works, in seconds (unless items.gd says otherwise).
const EFFECT_SECONDS := 120.0
## The most of anything a save file may claim.
const MOST := 999999

## There are three save slots. Each is one file, with a backup beside it.
const SLOTS := 3
## The one save file of the very first version, which becomes slot 1.
const OLD_SAVE := "user://save.json"

## Which slot is being played (0, 1 or 2), or -1 before one has been chosen on
## the start screen.
var slot := -1
## Where progress is kept. Starting with --save=FILE uses another file (for testing).
var save_path := "user://slot1.json"
## The start of every slot's file name. Tests use a different one.
var slot_prefix := "user://slot"

var coins := START_COINS
var counts := {}   # item id -> how many, for things that stack (fish, candy)
var owned := {}    # item id -> true, for things you have one of (rod, bow)
var wearing := {}  # body part -> item id
## Anything else worth keeping, by name: which fish she has caught (the fish
## book), the fishing gear in use, and so on. Saved and loaded as it is.
var extra := {}
## What is working on her right now: "jump" (soda) or "glow" (lollipop) -> seconds left.
var effects := {}
## Which slot of the action bar is chosen (an index into the items she carries).
var bar_index := 0

## True while a shop window or the pause menu is open.
var ui_open := false
## False when started with --nosave (used for testing, so tests never touch a real save).
var save_enabled := true

var _ui_closed_tick := -1000
var _prompt := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg in OS.get_cmdline_user_args():
		var word: String = arg
		if word == "--nosave":
			save_enabled = false
			if not OS.get_cmdline_user_args().has("--title"):
				slot = 0
		elif word.begins_with("--planet="):
			extra["planet"] = int(word.substr(9))
		elif word.begins_with("--save="):
			save_path = word.substr(7)
			slot = 0
			load_game()
	# Only a real game (never a test) touches the save files.
	if save_enabled and slot < 0 and OS.get_cmdline_user_args().is_empty():
		_move_old_save()


## Starts playing in save slot `which`: an empty slot is a new game.
func choose_slot(which: int) -> void:
	slot = which
	save_path = slot_path(which)
	_start_fresh()
	load_game()
	changed.emit()
	effects_changed.emit()


func slot_path(which: int) -> String:
	return slot_prefix + "%d.json" % (which + 1)


## What the start screen shows about a slot: coins, fish caught, when it was
## last played. Empty if nothing has been saved there.
func slot_summary(which: int) -> Dictionary:
	var data = _read(slot_path(which))
	if data == null:
		data = _read(slot_path(which) + ".bak")
	return data if data != null else {}


## Empties a save slot for good (with its backup).
func delete_slot(which: int) -> void:
	for ending in ["", ".bak", ".tmp", ".broken"]:
		var path: String = slot_path(which) + ending
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _start_fresh() -> void:
	coins = START_COINS
	counts.clear()
	owned.clear()
	wearing.clear()
	effects.clear()
	extra.clear()
	bar_index = 0


## The first version kept one save.json; a copy of it becomes slot 1, so
## nothing is lost. The original stays, so the old version still finds it.
func _move_old_save() -> void:
	if FileAccess.file_exists(OLD_SAVE) and not FileAccess.file_exists(slot_path(0)):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(OLD_SAVE), ProjectSettings.globalize_path(slot_path(0)))


func count(id: String) -> int:
	return int(counts.get(id, 0))


func has(id: String) -> bool:
	return owned.has(id)


func is_wearing(id: String) -> bool:
	return wearing.values().has(id)


## Gives the player something for free (a caught fish, or the result of buying).
func add(id: String, amount := 1) -> void:
	var item: Dictionary = Items.ITEMS[id]
	if item.get("stack", false):
		counts[id] = count(id) + amount
	else:
		owned[id] = true
		if item.has("wear"):
			wearing[item["wear"]] = id
	_touch()


## What `id` costs right now. Normally the price in items.gd, but an item marked
## gift_if_stuck is free when she has none, cannot afford it and has nothing to sell.
func price(id: String) -> int:
	var item: Dictionary = Items.ITEMS[id]
	var normal: int = item.get("price", 0)
	if item.get("gift_if_stuck", false) and not has(id) and coins < normal and not _has_something_to_sell():
		return 0
	return normal


## Buys one of `id`. Returns false if there is not enough money or it is already owned.
func buy(id: String) -> bool:
	var item: Dictionary = Items.ITEMS[id]
	var cost := price(id)
	if cost > 0 and coins < cost:
		return false
	if not item.get("stack", false) and has(id):
		return false
	coins -= cost
	add(id)
	return true


func _has_something_to_sell() -> bool:
	for id in counts:
		if count(id) > 0 and Items.ITEMS.has(id) and Items.ITEMS[id].has("sell"):
			return true
	return false


## Sells up to `amount` of `id`. Returns how many coins that brought in.
func sell(id: String, amount := 1) -> int:
	var n := mini(amount, count(id))
	if n <= 0:
		return 0
	var each: int = Items.ITEMS[id]["sell"]
	counts[id] = count(id) - n
	coins += each * n
	_touch()
	return each * n


## Puts on something she owns, in place of whatever was on that part of her.
func wear(id: String) -> void:
	var item: Dictionary = Items.ITEMS.get(id, {})
	if not has(id) or not item.has("wear"):
		return
	wearing[item["wear"]] = id
	_touch()


## Takes `id` off if she is wearing it.
func take_off(id: String) -> void:
	for part in wearing.keys():
		if wearing[part] == id:
			wearing.erase(part)
	_touch()


## The ids in the action bar right now: everything in Items.BAR she has at least one of.
func bar_items() -> Array:
	var list := []
	for id in Items.BAR:
		var have := has(id) if Items.ITEMS[id].get("tool", false) else count(id) > 0
		if have:
			list.append(id)
	return list


## The id in the chosen slot of the action bar, or "" when the bar is empty.
func bar_selected() -> String:
	var list := bar_items()
	if list.is_empty():
		return ""
	bar_index = posmod(bar_index, list.size())
	return list[bar_index]


## Moves the choice in the action bar one step left (-1) or right (+1).
func bar_step(by: int) -> void:
	var list := bar_items()
	if list.is_empty():
		return
	bar_index = posmod(bar_index + by, list.size())
	changed.emit()


## The first thing she carries that can be cooked (a fish first, then
## mushrooms), or "" if there is nothing.
func first_cookable() -> String:
	for id in Items.FISH.keys() + ["chanterelle", "false_chanterelle"]:
		if count(id) > 0:
			return id
	return ""


## The best fishing rod she owns, or "" if she has none.
func best_rod() -> String:
	for id in ["rod_best", "rod_good", "rod"]:
		if has(id):
			return id
	return ""


## How good her best rod is: {"reel": how fast, "hold": how long she may hold
## on while a fish thrashes, "rare": how much more often rare fish bite}.
func rod_stats() -> Dictionary:
	var rod := best_rod()
	return Items.ITEMS[rod]["rod"] if rod != "" else {"reel": 1.0, "hold": 1.4, "rare": 1.0}


## The lure she uses, or "" for none.
func lure() -> String:
	var id: String = extra.get("lure", "")
	return id if has(id) else ""


func set_lure(id: String) -> void:
	extra["lure"] = id
	_touch()


## How many raw fish of every kind she carries together.
func fish_total() -> int:
	var total := 0
	for id in Items.FISH:
		total += count(id)
	return total


## How many of each fish she has ever caught (the fish book): id -> number.
func caught() -> Dictionary:
	if typeof(extra.get("caught")) != TYPE_DICTIONARY:
		extra["caught"] = {}
	return extra["caught"]


## Writes a catch in the fish book. True if it was the first of its kind.
func note_catch(id: String) -> bool:
	var book := caught()
	var first := int(book.get(id, 0)) == 0
	book[id] = int(book.get(id, 0)) + 1
	return first


## What a campfire says once something is done, e.g. "Paistettu ahven on valmis!".
func cooked_message(raw: String) -> String:
	var done: String = Items.ITEMS[Items.ITEMS[raw]["cooks_into"]]["name"]
	return done + " on valmis!"


## Cooks one of `id` (a fish on the campfire): it turns into whatever its
## "cooks_into" says. Returns false if she has none or it cannot be cooked.
func cook(id: String) -> bool:
	var item: Dictionary = Items.ITEMS.get(id, {})
	if count(id) <= 0 or not item.has("cooks_into"):
		return false
	counts[id] = count(id) - 1
	add(item["cooks_into"])
	return true


## Eats or drinks one of `id`. Returns what it does (see "use" in items.gd),
## or "" if she has none or it is not something to eat. Effects other than
## "treat" then last the item's "seconds".
func consume(id: String) -> String:
	var item: Dictionary = Items.ITEMS.get(id, {})
	if count(id) <= 0 or not item.has("use"):
		return ""
	counts[id] = count(id) - 1
	_touch()
	var kind: String = item["use"]
	if kind != "treat":
		effects[kind] = float(item.get("seconds", EFFECT_SECONDS))
		# The two glows do not mix: a new one replaces the other.
		if kind == "glow":
			effects.erase("glow_purple")
		elif kind == "glow_purple":
			effects.erase("glow")
		effects_changed.emit()
	return kind


## How long the effect of item `id` lasts, in seconds.
func float_seconds(id: String) -> float:
	return float(Items.ITEMS[id].get("seconds", EFFECT_SECONDS))


func has_effect(kind: String) -> bool:
	return effects.has(kind)


## Seconds left of an effect, or 0.
func effect_left(kind: String) -> float:
	return float(effects.get(kind, 0.0))


func _process(delta: float) -> void:
	# Effects count down while the game is running, not while it is paused.
	if effects.is_empty() or get_tree().paused:
		return
	var wore_off := false
	for kind in effects.keys():
		effects[kind] = float(effects[kind]) - delta
		if effects[kind] <= 0.0:
			effects.erase(kind)
			wore_off = true
	if wore_off:
		effects_changed.emit()


## Uses up one of `id` (eating a candy). Returns false if there are none.
func use(id: String) -> bool:
	if count(id) <= 0:
		return false
	counts[id] = count(id) - 1
	_touch()
	return true


func set_ui_open(open: bool) -> void:
	ui_open = open
	if not open:
		_ui_closed_tick = Engine.get_physics_frames()


## True while a window is open and for a quarter of a second after it closes,
## so the key press that closed the window does not also make the girl jump.
func input_blocked() -> bool:
	return ui_open or Engine.get_physics_frames() - _ui_closed_tick < 15


func set_prompt(text: String) -> void:
	if text != _prompt:
		_prompt = text
		prompt_changed.emit(text)


func _touch() -> void:
	changed.emit()
	save_game()


func save_game() -> void:
	if not save_enabled:
		return
	# Write a fresh file beside the save, then swap it in and keep the old save
	# as a backup. A power cut in the middle can then never leave her with nothing.
	var fresh := save_path + ".tmp"
	var file := FileAccess.open(fresh, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify({
		"version": SAVE_VERSION,
		"coins": coins,
		"counts": counts,
		"owned": owned.keys(),
		"wearing": wearing,
		"extra": extra,
		"saved_at": _today(),
	}))
	file.close()
	if FileAccess.file_exists(save_path):
		_move(save_path, save_path + ".bak")
	_move(fresh, save_path)


## The date and time now, the Finnish way: "29.11.2026 klo 16.40".
func _today() -> String:
	var now := Time.get_datetime_dict_from_system()
	return "%d.%d.%d klo %d.%02d" % [now["day"], now["month"], now["year"], now["hour"], now["minute"]]


func load_game() -> void:
	if not save_enabled:
		return
	var data = _read(save_path)
	if data == null:
		# Missing or damaged. A damaged file is kept aside for a grown-up to look
		# at rather than overwritten, and the backup is used instead.
		if FileAccess.file_exists(save_path):
			_move(save_path, save_path + ".broken")
		data = _read(save_path + ".bak")
	if data == null:
		return
	coins = _whole(data.get("coins"), START_COINS)
	counts.clear()
	owned.clear()
	wearing.clear()
	# Only keep things the game still knows about, so old saves keep working
	# when items are renamed or removed, and never trust a number or word blindly.
	var saved_counts = data.get("counts")
	if typeof(saved_counts) == TYPE_DICTIONARY:
		for id in saved_counts:
			if Items.ITEMS.has(id):
				counts[id] = _whole(saved_counts[id], 0)
	var saved_owned = data.get("owned")
	if typeof(saved_owned) == TYPE_ARRAY:
		for id in saved_owned:
			if typeof(id) == TYPE_STRING and Items.ITEMS.has(id):
				owned[id] = true
	var saved_wearing = data.get("wearing")
	if typeof(saved_wearing) == TYPE_DICTIONARY:
		for part in saved_wearing:
			var worn = saved_wearing[part]
			if typeof(worn) == TYPE_STRING and owned.has(worn):
				wearing[part] = worn
	var saved_extra = data.get("extra")
	extra = saved_extra.duplicate(true) if typeof(saved_extra) == TYPE_DICTIONARY else {}


## The contents of a save file, or null if it is missing or not readable.
func _read(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		return null
	return json.data if typeof(json.data) == TYPE_DICTIONARY else null


## A whole number from a save file: never negative, never absurd, and
## `fallback` if the file holds something that is not a number.
func _whole(value: Variant, fallback: int) -> int:
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
		return fallback
	return int(clampf(float(value), 0.0, float(MOST)))


## Renames a file, replacing whatever was at the new name.
func _move(from: String, to: String) -> void:
	var target := ProjectSettings.globalize_path(to)
	if FileAccess.file_exists(to):
		DirAccess.remove_absolute(target)
	DirAccess.rename_absolute(ProjectSettings.globalize_path(from), target)
