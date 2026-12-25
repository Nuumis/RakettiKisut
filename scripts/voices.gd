extends RefCounted
## The recorded voices. Everything that is said aloud is listed in
## voices/lines.txt, and voices/make_voices.py records it beforehand; the game
## needs no internet for it. The recording of a line is found by who says it and
## the words: voices/mirri/aiotko_korjata_raketin_ihanaa.mp3. A line without a
## recording is only text, as before. So if the words of a line are changed, it
## is silent until it has been recorded again.

const FOLDER := "res://voices/"
## Reads the messages at the top of the screen.
const NARRATOR := "Kertoja"

## How high each voice is played, where not as it was recorded (1.0). Higher is
## also a little faster: children and small animals.
const PITCH := {
	"Mirri": 1.04, "Nöpö": 1.1, "Nelli": 1.08, "Momo": 1.2, "Kiki": 1.1, "Bipsu": 1.14, "Verso": 1.08, "Helmi": 1.06,
	"Lumi": 1.14, "Kippari": 0.96, "Mars-kioski": 1.14, "Banaanibaari": 1.1, "Nappi": 1.32, "Tiuku": 1.2,
	"Palikka": 1.2, "Mestari Tassu": 0.97, "Kipa": 1.1, "Raapa": 1.05,
	"Kissa": 1.16, "Marskissa": 1.26, "Pikku-Piip": 1.4, "Pikku-Uu": 1.4, "Apina": 1.2,
	"Kapteeni Kajuutta": 0.95, "Majakka": 0.95, "Naava": 0.96, "Kattila": 1.05, "Tuomari Tassula": 1.05, "Humppa": 1.05, "Sivellin": 1.1, "Luuta": 1.08, "Pitsi": 1.05, "Kumu": 0.97, "Shakki": 1.08, "Matti": 1.1, "Vanttu": 1.06, "Pisara": 1.1, "Kuppi": 1.06, "Taimi": 1.06, "Vaahto": 1.06, "Surina": 1.06, "Omppu": 1.08, "Ruusunen": 1.04, "Tähti": 1.05, "Kampela": 0.95, "Villa-mummi": 0.94, "Hilla": 0.95, "Kaura": 0.93, "Jauho": 1.04, "Kuiske": 1.1, "Kirjastokissa": 0.95, "Huhu": 0.92, "Keila": 0.95, "Harppu": 1.05, "Vekkuli": 1.35, "Hippu": 1.35, "Mummo Ruusu": 0.98, "Pauke": 0.98, "Töttö": 1.12, "Kilinä": 1.1, "Nuppu": 1.15, "Vaapukka": 1.1, "Leija": 1.04, "Huonekalukauppa": 1.04,
	"Santtu": 1.04, "Jenni": 1.04, "Piilo": 1.04, "Do-Re-Mi": 1.12, "Pensseli": 1.06, "Satu": 1.0, "Pallero": 1.16, "Makkonen": 0.98, "Löhö": 1.0, "Merri": 0.98, "Kirsi": 1.06, "Lyyti": 1.08, "Komeetta": 1.1, "Vipu": 1.18, "Pompula": 1.12, "Mango": 1.08, "Piirakka": 1.08, "Kirjanen": 1.04, "Liitu": 1.18, "Glögi": 1.02, "Pakkanen": 0.95, "Tuikku": 1.14, "Sointu": 1.1, "Torni": 0.97, "Lähetti": 1.03, "Pahvi": 1.06, "Osoitin": 0.98,
	"Tuike": 1.12, "Koho": 0.97, "Airo": 1.08, "Kanerva": 1.05, "Kelo": 0.98, "Hämy": 0.98,
}

## Messages that are shown without reading them aloud: some come too often to be
## nice to hear, and the countdown of the rocket is better without words.
const QUIET: Array[String] = ["Sait kalan:", "Kolme...", "Kaksi...", "Yksi...", "Lähtö!", "Pehmeä lasku!", "Valojen väri:", "Olet perillä!", "Aikasi oli",
	"Reuna on liian", "Tähän ei voi rakentaa"]

## Lines that somebody has said without a recording (for the self-test): "who: words".
static var silent := {}
## Every recording heard so far, by its path. A browser keeps each copy it is given for good, so there is only one.
static var _loaded: Dictionary[String, AudioStream] = {}

static var _count_at_end: RegEx
static var _number: RegEx


## The recording of a line, or null if there is none. A count at the end of a
## message ("3/10") is not read out, and other numbers may have a recording of
## their own or one that fits them all.
static func find(who: String, line: String) -> AudioStream:
	if who == NARRATOR:
		for start in QUIET:
			if line.begins_with(start):
				return null
	if _number == null:
		_number = RegEx.create_from_string("\\d+")
		_count_at_end = RegEx.create_from_string("\\s+\\(?\\d+/\\d+\\)?$")
	var words := _count_at_end.sub(line.strip_edges(), "")
	for name in [file_name(words), file_name(_number.sub(words, "x", true))]:
		var path: String = FOLDER + file_name(who) + "/" + name + ".mp3"
		if ResourceLoader.exists(path):
			if not _loaded.has(path):
				_loaded[path] = load(path) as AudioStream
			return _loaded[path]
	silent["%s: %s" % [who, line]] = true
	return null


static func pitch(who: String) -> float:
	return PITCH.get(who, 1.0)


## "Aiotko korjata raketin? Ihanaa!" -> "aiotko_korjata_raketin_ihanaa".
## (make_voices.py has the same.)
static func file_name(words: String) -> String:
	var plain := words.to_lower().replace("ä", "a").replace("ö", "o").replace("å", "a")
	var name := ""
	for letter in plain:
		if (letter >= "a" and letter <= "z") or (letter >= "0" and letter <= "9"):
			name += letter
		elif name != "" and not name.ends_with("_"):
			name += "_"
	name = name.trim_suffix("_")
	if name.length() > 44:
		name = name.left(44).trim_suffix("_") + "_" + name.md5_text().left(4)
	return name
