extends Node
## Everything the player owns, plus the signals the rest of the game listens to.
## This is loaded once when the game starts and is reachable everywhere as `Game`.

signal changed                       # coins, belongings or clothes changed
signal toast(text: String)           # show a short message at the top of the screen
signal prompt_changed(text: String)  # the "press E" line changed
signal shop_requested(kind: String)  # open a shop window
signal page_requested(file: String, info: Dictionary)  # open a window that has a script of its own (open_page() in hud.gd)
signal effects_changed               # a soda or lollipop started or wore off

const Items := preload("res://scripts/items.gd")
const Look := preload("res://scripts/look.gd")
const START_COINS := 10
const SAVE_VERSION := 1
## Every fishing rod, the best one first.
const RODS := ["rod_best", "rod_good", "rod"]
## How long a soda or a lollipop works, in seconds (unless items.gd says otherwise).
const EFFECT_SECONDS := 120.0
## The most of anything a save file may claim.
const MOST := 999999

## There are six save slots. Each is one file, with a backup beside it.
const SLOTS := 6
## The one save file of the very first version, which becomes slot 1.
const OLD_SAVE := "user://save.json"
const OLD_SAVE_MOVED := "user://save_moved.txt"
## How many letters there can be in the name of a save.
const LONGEST_NAME := 12
const SAVE_FAILED := "Tallennus ei onnistunut. Levy voi olla täynnä."

## Which slot is being played (0 is the first), or -1 before one has been chosen on
## the start screen.
var slot := -1
## Where progress is kept. Starting with --save=FILE uses another file (for testing).
var save_path := "user://slot1.json"
## The start of every slot's file name. Tests use a different one.
var slot_prefix := "user://slot"
## What the player has called this game: "" in saves from before they had names.
var save_name := ""
## Fingerprint of the save file as this window last read or wrote it: "" = not
## watched (tests), "none" = there was no file. See _claim().
var _known := ""
var _stamp := ""  # what _write() wrote last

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
var bar_index := 0:
	set(value):
		bar_index = value
		_bar_id = ""  # a new choice: bar_selected() looks up what is there
## What is in the chosen slot, so that the choice stays on it when other things come and go.
var _bar_id := ""

## True while a shop window or the pause menu is open.
var ui_open := false
## True while she is putting pieces together on the cube planet (build_mode.gd).
var building := false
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
			if not "\n".join(OS.get_cmdline_user_args()).contains("--title"):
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


## Starts playing in save slot `which`: an empty slot is a new game, with the
## name `named` if one is given.
func choose_slot(which: int, named := "", child := {}) -> void:
	slot = which
	save_path = slot_path(which)
	_start_fresh()
	load_game()
	_claim()
	if not child.is_empty():
		extra["look"] = Look.of(child)
	if clean_name(named) != "":
		# Saved at once, so that the name is there even if she stops right away.
		save_name = clean_name(named)
		save_game()
	changed.emit()
	effects_changed.emit()


func slot_path(which: int) -> String:
	return slot_prefix + "%d.json" % (which + 1)


## What the start screen shows about a slot: coins, fish caught, when it was
## last played. Empty if nothing has been saved there.
func slot_summary(which: int) -> Dictionary:
	var data = _read(slot_path(which))
	if data == null:
		data = _read(slot_path(which) + ".tmp")
	if data == null:
		data = _read(slot_path(which) + ".bak")
	return data if data != null else {}


## What slot `which` is called on the start screen. `data` is its slot_summary().
func slot_name(which: int, data: Dictionary) -> String:
	var called := clean_name(data.get("name"))
	return called if called != "" else "Tallennus %d" % (which + 1)


## A name that fits on the start screen: only letters, numbers, single spaces and
## hyphens, and not too long. "" for anything that is not a name at all.
func clean_name(text: Variant) -> String:
	if typeof(text) != TYPE_STRING:
		return ""
	var clean := ""
	for letter: String in text:
		if letter.to_lower() != letter.to_upper() or letter in "0123456789-":
			clean += letter
		elif letter == " " and clean != "" and not clean.ends_with(" "):
			clean += letter
	return clean.left(LONGEST_NAME).strip_edges()


## Gives the game in slot `which` another name and leaves all the rest as it is.
func rename_slot(which: int, named: String) -> bool:
	if not save_enabled:
		return false
	var path := slot_path(which)
	if _read(path) == null:
		# As in load_game(): what is damaged goes aside, so that it does not take
		# the place of the good backup.
		if FileAccess.file_exists(path) and not _move(path, path + ".broken"):
			return false
		if _read(path + ".tmp") != null and not _move(path + ".tmp", path):
			return false
	var data := slot_summary(which)
	if data.is_empty() or clean_name(named) == "":
		return false
	data["name"] = clean_name(named)
	return _write(path, data)


## How she looks in a save (its slot_summary()): {"look": who she is (look.gd), "wearing": part of her ->
## item id, "rod": the rod on her back, "held": what is in her hand} ("" for nothing).
func slot_look(data: Dictionary) -> Dictionary:
	var who := Look.of(data["extra"].get("look") if typeof(data.get("extra")) == TYPE_DICTIONARY else null)
	var hers := {}
	if typeof(data.get("owned")) == TYPE_ARRAY:
		for id in data["owned"]:
			if typeof(id) == TYPE_STRING and Items.ITEMS.has(id):
				hers[id] = true
	var worn := {}
	if typeof(data.get("wearing")) == TYPE_DICTIONARY:
		for part in data["wearing"]:
			var id = data["wearing"][part]
			if typeof(id) == TYPE_STRING and hers.has(id):
				worn[Items.ITEMS[id].get("wear", part)] = id
	var rod := ""
	for id in RODS:
		if hers.has(id):
			rod = id
			break
	var many: Dictionary = data["counts"] if typeof(data.get("counts")) == TYPE_DICTIONARY else {}
	var bar := Items.BAR.filter(func(id: String) -> bool:
		return hers.has(id) if Items.ITEMS[id].get("tool", false) else _whole(many.get(id), 0) > 0)
	var held = data.get("held")
	if typeof(held) == TYPE_STRING and Items.ITEMS.get(held, {}).get("treat", false) and _whole(many.get(held), 0) > 0:
		bar.append(held)
	if typeof(held) != TYPE_STRING or not bar.has(held):
		held = bar[0] if not bar.is_empty() else ""
	return {"look": who, "wearing": worn, "rod": rod, "held": "" if Items.ITEMS.get(held, {}).has("wear") else held}


## The hero of the save that was played last, as slot_look() tells it ({} when there are no saves yet): for the
## moving picture behind the start screen.
func newest_look() -> Dictionary:
	var newest := -1
	var found := {}
	for i in SLOTS:
		var summary := slot_summary(i)
		var when := int(FileAccess.get_modified_time(slot_path(i))) if not summary.is_empty() else -1
		if when > newest:
			newest = when
			found = slot_look(summary)
	return found


## Empties a save slot for good (with its backup).
func delete_slot(which: int) -> void:
	for ending in ["", ".bak", ".tmp", ".broken", ".open"]:
		var path: String = slot_path(which) + ending
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _start_fresh() -> void:
	save_name = ""
	coins = START_COINS
	counts.clear()
	owned.clear()
	wearing.clear()
	effects.clear()
	extra.clear()
	bar_index = 0


## The first version kept one save.json; a copy of it becomes slot 1, so
## nothing is lost. The original stays, so the old version still finds it.
## This is done only once: if she empties slot 1 later, it stays empty.
func _move_old_save() -> void:
	if not FileAccess.file_exists(OLD_SAVE) or FileAccess.file_exists(OLD_SAVE_MOVED):
		return
	if not FileAccess.file_exists(slot_path(0)) and not FileAccess.file_exists(slot_path(0) + ".bak"):
		if DirAccess.copy_absolute(ProjectSettings.globalize_path(OLD_SAVE), ProjectSettings.globalize_path(slot_path(0))) != OK:
			return  # try again at the next start
	var mark := FileAccess.open(OLD_SAVE_MOVED, FileAccess.WRITE)
	if mark != null:
		mark.store_string("save.json was copied to slot 1")


## "1 kolikko", "5 kolikkoa".
func coins_text(amount: int) -> String:
	return "1 kolikko" if amount == 1 else "%d kolikkoa" % amount


func count(id: String) -> int:
	return int(counts.get(id, 0))


func has(id: String) -> bool:
	return owned.has(id)


func is_wearing(id: String) -> bool:
	return wearing.values().has(id)


## Gives the player something for free (a caught fish, or the result of buying).
func add(id: String, amount := 1) -> void:
	var item: Dictionary = Items.ITEMS[id]
	var before := treat_now()
	if item.get("stack", false):
		counts[id] = count(id) + amount
	else:
		owned[id] = true
		if item.has("wear") and Look.suits(id, look()):
			_dress_in(id)
		if item.has("float"):
			extra["float"] = id  # (kalastus: a new float is on her line at once)
	if item.get("treat", false):
		extra["treat"] = before if before != "" else id  # (the one in the action bar stays there when she gets others)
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
	var paid := worth(id, n)
	for k in n:
		bag_sizes(id).pop_front()  # (the biggest ones first)
	counts[id] = count(id) - n
	coins += paid
	_touch()
	return paid


## Puts on something she owns, in place of whatever was on that part of her.
func wear(id: String) -> void:
	var item: Dictionary = Items.ITEMS.get(id, {})
	if not has(id) or not item.has("wear"):
		return
	_dress_in(id)
	_touch()


## What cannot be worn together: a dress or dungarees go on in place of a shirt and trousers.
const CLASH := {"dress": ["shirt", "legs"], "shirt": ["dress"], "legs": ["dress"]}


func _dress_in(id: String) -> void:
	put_in(wearing, id)


## Puts `id` among the clothes `worn` (part of the body -> item id), in place of what cannot stay with it.
func put_in(worn: Dictionary, id: String) -> void:
	var part: String = Items.ITEMS[id]["wear"]
	for other: String in CLASH.get(part, []):
		worn.erase(other)
	worn[part] = id


## What the hero looks like: a whole look (see look.gd). Before anybody has chosen, today's girl.
func look() -> Dictionary:
	return Look.of(extra.get("look"))


## Makes the hero this child, for good. What does not suit a boy (or a girl) comes off.
func set_look(to: Dictionary) -> void:
	var whole := Look.of(to)
	extra["look"] = whole
	for part: String in wearing.keys():
		if not Look.suits(wearing[part], whole):
			wearing.erase(part)
	_touch()


## A garment of hers goes to somebody else, for `paid` coins (Piilo: second_hand.gd). It comes off first.
func part_with(id: String, paid := 0) -> void:
	if not has(id):
		return
	for part in wearing.keys():
		if wearing[part] == id:
			wearing.erase(part)
	owned.erase(id)
	coins += paid
	_touch()


## Takes `id` off if she is wearing it.
func take_off(id: String) -> void:
	for part in wearing.keys():
		if wearing[part] == id:
			wearing.erase(part)
	_touch()


## True while the thing chosen in the action bar is for shooting with (the toy
## blaster or the snow cannon).
func holding_tool() -> bool:
	var chosen: Dictionary = Items.ITEMS.get(bar_selected(), {})
	return chosen.get("tool", false) and not chosen.get("gadget", false)


## The ids in the action bar right now: everything in Items.BAR she has at least one of.
func bar_items() -> Array:
	var list := []
	for id in Items.BAR:
		var have := has(id) if Items.ITEMS[id].get("tool", false) else count(id) > 0
		if have:
			list.append(id)
	if treat_now() != "":
		list.append(treat_now())
	return list


## The good things to eat she carries that share one place in the action bar (treats.gd).
func treats() -> Array:
	var all := Items.Treats.TREATS
	return all.keys().filter(func(id: String) -> bool: return count(id) > 0 and all[id].get("treat", false))


## The one of them that is in the action bar now, or "" when she has none.
func treat_now() -> String:
	var chosen = extra.get("treat")
	if typeof(chosen) == TYPE_STRING and count(chosen) > 0 and Items.ITEMS.get(chosen, {}).get("treat", false):
		return chosen
	var list := treats()
	return list[0] if not list.is_empty() else ""


## Takes this one of them in her hand.
func set_treat(id: String) -> void:
	extra["treat"] = id
	bar_index = maxi(0, bar_items().find(id))
	_touch()


## The id in the chosen slot of the action bar, or "" when the bar is empty.
func bar_selected() -> String:
	var list := bar_items()
	if list.is_empty():
		return ""
	var at := list.find(_bar_id)
	if at < 0:
		at = posmod(bar_index, list.size())
	bar_index = at
	_bar_id = list[at]  # (after bar_index, whose setter empties it)
	return _bar_id


## Moves the choice in the action bar one step left (-1) or right (+1).
func bar_step(by: int) -> void:
	var list := bar_items()
	if list.is_empty():
		return
	bar_selected()  # brings bar_index up to date with what she carries now
	bar_index = posmod(bar_index + by, list.size())
	changed.emit()


## The first thing she carries that can be cooked (a fish first, then
## mushrooms), or "" if there is nothing.
func first_cookable() -> String:
	for id in Items.FISH.keys() + ["chanterelle", "false_chanterelle"]:
		if count(id) > 0 and Items.ITEMS[id].has("cooks_into"):  # (kalat) not every fish is eaten
			return id
	return ""


## The best fishing rod she owns, or "" if she has none.
func best_rod() -> String:
	for id in RODS:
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


# ---- kalastus: how long her fish were, and which were golden ----

## A fish she has caught herself: `cm` long, perhaps a `golden` one. Writes it in the fish
## book and says what was special about it: {"first": the first of its kind, "record": longer
## than any of its kind before (never for the first), "before": the longest one until now,
## "count": how many of them she has caught, "golden"}. It does not go into her bag here.
func landed(id: String, cm: float, golden := false) -> Dictionary:
	var longest := fish_records()
	var before := float(longest.get(id, 0.0))
	var told := {"first": note_catch(id), "record": before > 0.0 and cm > before, "before": before, "count": int(caught()[id]), "golden": golden}
	longest[id] = maxf(before, cm)
	if golden:
		var gold := golden_fish()
		gold[id] = int(gold.get(id, 0)) + 1
	return told


## Puts a fish of `cm` centimetres in her bag, so that its size is remembered there.
func bag_fish(id: String, cm: float, golden := false) -> void:
	var sizes := bag_sizes(id)
	sizes.append(-cm if golden else cm)
	extra["bag_cm"][id] = sizes
	add(id)
	bag_sizes(id)


## How long the fish of this kind in her bag are, the most precious first; golden ones are
## less than 0. There may be fewer of them than fish: those that she was given have no size.
func bag_sizes(id: String) -> Array:
	if typeof(extra.get("bag_cm")) != TYPE_DICTIONARY:
		extra["bag_cm"] = {}
	var sizes: Array = extra["bag_cm"].get(id, [])
	sizes.sort_custom(func(a: float, b: float) -> bool: return _fish_price(id, a) > _fish_price(id, b))
	# (What has been cooked or given away meanwhile were the smallest ones.)
	while sizes.size() > count(id) and Items.FISH.has(id):
		sizes.pop_back()
	if sizes.is_empty():
		extra["bag_cm"].erase(id)
	return sizes


func longest_in_bag(id: String) -> float:
	var longest := 0.0
	for cm in bag_sizes(id):
		longest = maxf(longest, absf(float(cm)))
	return longest


## Takes `many` fish of a kind out of her bag, one of them at least `over` cm long: the
## smallest that will do.
func take_fish(id: String, many: int, over := 0.0) -> void:
	var sizes := bag_sizes(id)
	var left := many
	if over > 0.0:
		for k in range(sizes.size() - 1, -1, -1):
			if absf(float(sizes[k])) >= over:
				sizes.remove_at(k)
				left -= 1
				break
	while left > 0 and sizes.size() > count(id) - many:
		sizes.pop_back()
		left -= 1
	counts[id] = maxi(0, count(id) - many)


## What a kiosk pays for `amount` of these: more for a long fish, and much more for a golden one.
func worth(id: String, amount := 1) -> int:
	var each: int = Items.ITEMS[id]["sell"]
	if not Items.FISH.has(id):
		return each * amount
	var sizes := bag_sizes(id)
	var all := 0
	for k in amount:
		all += _fish_price(id, float(sizes[k])) if k < sizes.size() else each
	return all


func _fish_price(id: String, cm: float) -> int:
	var span: Array = load("res://scripts/fishing_facts.gd").of(id)["cm"]
	var much := inverse_lerp(float(span[0]), float(span[1]), absf(cm))
	return maxi(1, roundi(float(Items.ITEMS[id]["sell"]) * lerpf(0.55, 1.7, clampf(much, 0.0, 1.0)) * (3.0 if cm < 0.0 else 1.0)))


## A message in a bottle that came up with her line. The area of the treasure maps makes it
## give a map, and gives the id of what she got; until then ("") there are coins in it.
func found_bottle() -> String:
	# (aarteet) A treasure map, as long as she has room for one.
	for hunt in get_tree().get_nodes_in_group("treasure_hunt"):
		if not hunt.give_map().is_empty():
			extra["bottles"] = int(extra.get("bottles", 0)) + 1
			return "map_case"
	var gift := randi_range(10, 14)
	coins += gift
	extra["bottles"] = int(extra.get("bottles", 0)) + 1
	return ""


## (aarteet) Somebody gives her a treasure map (a guest at a picnic, the mole …). True if she has
## room for it: five maps are the most.
func found_map() -> bool:
	for hunt in get_tree().get_nodes_in_group("treasure_hunt"):
		if not hunt.give_map().is_empty():
			return true
	return false


## The longest of each fish she has caught, in centimetres: id -> cm.
func fish_records() -> Dictionary:
	if typeof(extra.get("records")) != TYPE_DICTIONARY:
		extra["records"] = {}
	return extra["records"]


## How many golden ones of each fish she has caught: id -> number.
func golden_fish() -> Dictionary:
	if typeof(extra.get("golden")) != TYPE_DICTIONARY:
		extra["golden"] = {}
	return extra["golden"]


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


## The game closes.
func _exit_tree() -> void:
	load("res://scripts/house.gd").forget()


## Saves. If that does not work it says why on the screen, and gives false.
func save_game() -> bool:
	if not save_enabled:
		return true
	# (A message about saving comes after whatever the game itself has just said,
	# so that it is the one that stays on the screen.)
	if _open_elsewhere():
		# The game has been started twice, and the other window is the newer one.
		toast.emit.call_deferred("Tätä peliä on pelattu toisessa ikkunassa. Sulje tämä ikkuna.")
		return false
	if not _write(save_path, {
		"version": SAVE_VERSION,
		"name": save_name,
		"coins": coins,
		"counts": counts,
		"owned": owned.keys(),
		"wearing": wearing,
		"held": bar_selected(),
		"extra": extra,
		"saved_at": _today(),
	}):
		toast.emit.call_deferred(SAVE_FAILED)
		return false
	if _known != "":
		_known = _stamp
	return true


## Writes a save. First a fresh file beside it, then that is swapped in and the
## old save is kept as a backup. A power cut in the middle can then never leave
## her with nothing.
func _write(path: String, data: Dictionary) -> bool:
	var fresh := path + ".tmp"
	var file := FileAccess.open(fresh, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data))
	file.close()
	# On a full disk the file is cut short without a word: read it back before
	# it takes the place of the good one.
	if _read(fresh) == null:
		return false
	_stamp = FileAccess.get_md5(fresh)
	# If the old save cannot be moved aside it must stay where it is.
	if FileAccess.file_exists(path) and not _move(path, path + ".bak"):
		return false
	return _move(fresh, path)  # (if that fails it waits in .tmp, and load_game() finds it there)


## Remembers what the save holds now. If it later holds something else, another
## window has played this slot, and this one stops saving old things over it.
func _claim() -> void:
	_known = ""
	if save_enabled:
		_known = FileAccess.get_md5(save_path) if FileAccess.file_exists(save_path) else "none"


func _open_elsewhere() -> bool:
	if _known == "" or not FileAccess.file_exists(save_path):
		return false
	var now := FileAccess.get_md5(save_path)
	return now != "" and now != _known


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
		data = _read(save_path + ".tmp")
		if data == null:
			data = _read(save_path + ".bak")
	if data == null:
		return
	save_name = clean_name(data.get("name"))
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
				# (The jetpack has a place of its own now.)
				wearing[Items.ITEMS[worn].get("wear", part)] = worn
	var saved_extra = data.get("extra")
	extra = saved_extra.duplicate(true) if typeof(saved_extra) == TYPE_DICTIONARY else {}
	# What she had in her hand is there again, as in the picture on the start screen.
	bar_index = maxi(0, bar_items().find(data.get("held")))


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


## Renames a file, replacing whatever was at the new name. A virus scanner may
## hold a fresh file for a moment, so it tries a few times. False if it did not work.
func _move(from: String, to: String) -> bool:
	var source := ProjectSettings.globalize_path(from)
	var target := ProjectSettings.globalize_path(to)
	for attempt in 10:
		if attempt > 0:
			OS.delay_msec(20)
		if FileAccess.file_exists(to):
			DirAccess.remove_absolute(target)
		if DirAccess.rename_absolute(source, target) == OK:
			return true
	return false

