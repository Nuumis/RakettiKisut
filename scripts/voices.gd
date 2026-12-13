extends RefCounted
## Recorded voices for what the characters say. Each line that has a recording
## is listed here with the name of its file in the folder `voices` (mp3, ogg or
## wav). A line that is not listed, or whose file is missing, is shown as text
## with a little blip, as before. So if the words of a line are changed, it is
## silent until it has been recorded again.
##
## The recordings are made beforehand with voices/make_voices.py, which reads
## this list; the game needs no internet for them.

const FOLDER := "res://voices/"

## {who says it: {the words exactly as in the story: the file, without its ending}}
const LINES := {
	"Raketti": {
		"Vanha raketti on rikki.": "raketti_01",
		"Siitä puuttuu moottori ja ikkuna, ja taikakivi, joka saa sen lentämään.": "raketti_02",
		"Ehkä kissat tietävät, mistä osia saa?": "raketti_03",
		"Vielä puuttuu: moottori, ikkuna, taikakivi.": "raketti_04",
		"Vielä puuttuu: taikakivi.": "raketti_05",
	},
	"Mirri": {
		"Aiotko korjata raketin? Ihanaa!": "mirri_01",
		"Minulla on raketin moottori ja ikkuna.": "mirri_02",
	},
}


## The recording of a line, or null if there is none.
static func find(speaker: String, line: String) -> AudioStream:
	var file: String = LINES.get(speaker, {}).get(line, "")
	if file != "":
		for ending in [".mp3", ".ogg", ".wav"]:
			if ResourceLoader.exists(FOLDER + file + ending):
				return load(FOLDER + file + ending) as AudioStream
	return null
