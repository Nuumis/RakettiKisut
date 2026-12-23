extends RefCounted
## What the fishing game wants to know about each fish. Most of it is in fishes.gd; what a
## fish does not say there gets a sensible guess here, so that any fish can be fished.
##
##   Facts.of("pike") -> {"cm": [35, 120], "rare": 2, "way": "strong", "pull": 2.6, "escape": true,
##                        "likes": ["lure_spoon"], "keep": false, "waters": {...}, "sell": 18, "name": "Hauki"}
##
## `way` is how it behaves on the line (fishing_fight.gd):
##   calm     comes quite nicely
##   dart     short quick turns
##   strong   long pulls
##   jump     leaps out of the water
##   dive     goes deep: slow and heavy
##   dance    an even beat that one can learn
##   sleepy   sleeps for half of the way, and is cross when it wakes up

## Also the things that hang on her hook instead of a fish (gear.gd FINDS) are asked about
## here: they have "find": true, and `way` "heavy".

const Fishes := preload("res://scripts/fishes.gd")
const Decor := preload("res://scripts/decor.gd")
const Build := preload("res://scripts/build.gd")
const Gear := preload("res://scripts/gear.gd")

const WAYS := ["calm", "dart", "strong", "jump", "dive", "dance", "sleepy", "heavy"]
## The better models, when they are there.
const MODELS := "res://scripts/fish_models.gd"

## For fish whose entry in fishes.gd does not say these things.
const GUESSES := {
	"fish": {"cm": [13, 42], "way": "calm"}, "roach": {"cm": [10, 34], "way": "dart"}, "ruffe": {"cm": [7, 18], "way": "sleepy"},
	"trout": {"cm": [24, 78], "way": "jump", "rare": 1}, "bream": {"cm": [22, 62], "way": "strong"}, "pike": {"cm": [36, 122], "way": "strong", "rare": 2},
	"marsfish": {"cm": [20, 52], "way": "dance"}, "piranha": {"cm": [14, 38], "way": "dart"}, "neonfish": {"cm": [4, 9], "way": "dance"},
	"glowfish": {"cm": [16, 46], "way": "dive", "rare": 1}, "goldfish": {"cm": [9, 36], "way": "dance", "rare": 2}, "herring": {"cm": [12, 24], "way": "calm"},
	"mackerel": {"cm": [22, 48], "way": "dart"}, "flounder": {"cm": [18, 48], "way": "dive"}, "salmon": {"cm": [45, 125], "way": "jump", "rare": 2},
}

## The shadows, by the length of the fish: small, middle, big and huge ones.
const SIZES := {"small": 0, "middle": 1, "big": 2, "huge": 3}

static var _known := {}
static var _lengths := {}
## More fish, written as in fishes.gd (for the tests).
static var more := {}


## The ids of all fish.
static func all() -> Array:
	return Fishes.FISHES.keys() + more.keys()


static func of(id: String) -> Dictionary:
	if _known.has(id):
		return _known[id]
	if Gear.FINDS.has(id):
		_known[id] = {"id": id, "name": Gear.FINDS[id]["name"], "pull": 1.0, "escape": false, "sell": 0, "waters": {}, "likes": [], "keep": false, "cm": [30, 30],
				"rare": 0, "way": "heavy", "shadow": "", "home": "", "keepsake": "", "find": true}
		return _known[id]
	var entry: Dictionary = more.get(id, Fishes.FISHES.get(id, {}))
	var guess: Dictionary = GUESSES.get(id, {})
	var pull := float(entry.get("pull", 1.0))
	var often := 0.0
	var home := ""
	for kind: String in entry.get("waters", {}):
		if float(entry["waters"][kind]) > often:
			often = float(entry["waters"][kind])
			home = kind
	var facts := {
		"id": id,
		"name": entry.get("name", id),
		"pull": pull,
		"escape": entry.get("escape", false),
		"sell": int(entry.get("sell", 4)),
		"waters": entry.get("waters", {}),
		"likes": entry.get("likes", []),
		"keep": entry.get("keep", false),
		"cm": entry.get("cm", guess.get("cm", [12, 32] if pull < 1.3 else ([24, 64] if pull < 2.2 else [45, 115]))),
		"rare": int(entry.get("rare", guess.get("rare", 2 if often <= 0.7 else (1 if often <= 1.6 else 0)))),
		"way": entry.get("way", guess.get("way", "calm" if pull < 1.3 else ("strong" if pull < 2.2 else "jump"))),
		"home": entry.get("home", home),
		"keepsake": entry.get("keepsake", ""),
		"find": false,
	}
	facts["shadow"] = entry.get("shadow", "")
	_known[id] = facts
	return facts


## Which of the four sizes of shadow a fish this long has: 0 small, 1 middle, 2 big, 3 huge.
static func size_of(id: String, cm: float) -> int:
	var said: String = of(id)["shadow"]
	if SIZES.has(said) and cm <= 0.0:
		return SIZES[said]
	return 0 if cm < 21.0 else (1 if cm < 46.0 else (2 if cm < 88.0 else 3))


## How long the next one of this kind is: mostly middling, seldom huge. `luck` (0 to 5) helps.
static func length(id: String, luck := 0.0) -> float:
	var span: Array = of(id)["cm"]
	var part := clampf(0.4 + randfn(0.0, 0.16) + luck * 0.02, 0.0, 0.84)
	if randf() < 0.07 + luck * 0.025:
		part = randf_range(0.8, 1.0)
	return snappedf(lerpf(float(span[0]), float(span[1]), part), 1.0)


# ------------------------------------------------------------ the models

## A model of the fish, `cm` long (the very small ones a little bigger than life, so that
## they can be seen), its nose toward -Z and its middle at the origin. Its metas say how
## "long", "high" and "wide" it is, in metres.
static func model(id: String, cm: float, golden := false) -> Node3D:
	var thing: bool = of(id)["find"]
	var better := ResourceLoader.exists(MODELS) or thing
	var holder := Node3D.new()
	var fish: Node3D
	if thing:
		fish = _from(Gear.FINDS[id]["photo"][2])
	else:
		fish = load(MODELS).call("make", id, cm, golden) if better else Decor.fish(id)
	holder.add_child(fish)
	var key := id + str(better)
	if better or not _lengths.has(key):
		_lengths[key] = _room(fish, fish.transform)
	var room: AABB = _lengths[key]
	# (The better models know themselves how long to be; only what would be too small to see grows.)
	var bigger := 1.0
	if not thing:
		bigger = maxf(1.0, 0.17 / maxf(room.size.z, 0.01)) if better else shown_length(cm) / maxf(room.size.z, 0.01)
	fish.transform = Transform3D(Basis.from_scale(Vector3.ONE * bigger), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -room.get_center()) * fish.transform
	holder.set_meta("long", room.size.z * bigger)
	holder.set_meta("high", room.size.y * bigger)
	holder.set_meta("wide", room.size.x * bigger)
	holder.set_meta("fish", fish)
	holder.set_meta("rest", fish.transform)
	Build.no_shadows(holder)
	return holder


## What "res://scripts/some.gd:name" makes.
static func _from(where: String) -> Node3D:
	var words := where.rsplit(":", true, 1)
	return load(words[0]).call(words[1])


## How long the model is, in metres, for a fish of `cm`.
static func shown_length(cm: float) -> float:
	return 0.05 + cm * 0.0104


## How hard it wriggles: 0 is still, 1 swims, 3 wriggles in her hands, 6 thrashes about.
## Called every frame.
static func wiggle(holder: Node3D, speed: float, delta: float) -> void:
	var fish: Node3D = holder.get_meta("fish")
	if fish.has_method("wiggle"):
		if absf(float(holder.get_meta("wiggle", -1.0)) - speed) > 0.15:
			holder.set_meta("wiggle", speed)
			fish.call("wiggle", speed)
		return
	# (A stiff model wags all of itself.)
	var beat := float(holder.get_meta("beat", 0.0)) + delta * (3.0 + speed * 3.6)
	holder.set_meta("beat", beat)
	var rest: Transform3D = holder.get_meta("rest")
	fish.transform = Transform3D(Basis(Vector3.UP, sin(beat) * minf(0.05 + speed * 0.045, 0.3)), Vector3.ZERO) * rest


static func _room(node: Node, to: Transform3D) -> AABB:
	var all := AABB()
	var first := true
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		all = to * (node as MeshInstance3D).mesh.get_aabb()
		first = false
	for child in node.get_children():
		if not child is Node3D:
			continue
		var box := _room(child, to * (child as Node3D).transform)
		if box.size == Vector3.ZERO:
			continue
		all = box if first else all.merge(box)
		first = false
	return all
