extends RefCounted
## The voices of the birds and the small animals (area elaimet2). They cost nothing until one is heard: Sfx.play("quack")
## asks here the first time. A note is [from, to (Hz), when, how long (s), how loud, what kind]:
##   0 a flute (chicks, owls), 1 a reed (ducks, hens), 2 a hollow throat (frogs, seals), 3 a knock on wood

const RATE := 22050

const NOTES := {
	"quack": [[430.0, 310.0, 0.0, 0.17, 0.42, 1], [400.0, 290.0, 0.20, 0.15, 0.36, 1], [380.0, 270.0, 0.38, 0.13, 0.26, 1]],
	"honk": [[392.0, 440.0, 0.0, 0.20, 0.34, 1], [587.0, 523.0, 0.20, 0.38, 0.32, 1]],
	"trumpet": [[520.0, 700.0, 0.0, 0.10, 0.26, 1], [700.0, 690.0, 0.09, 0.24, 0.30, 1], [560.0, 740.0, 0.40, 0.08, 0.24, 1], [740.0, 620.0, 0.47, 0.34, 0.28, 1]],
	"cluck": [[390.0, 460.0, 0.0, 0.07, 0.32, 1], [400.0, 470.0, 0.15, 0.07, 0.32, 1], [410.0, 640.0, 0.30, 0.17, 0.34, 1], [600.0, 430.0, 0.46, 0.13, 0.24, 1]],
	"crow": [[470.0, 520.0, 0.0, 0.14, 0.30, 1], [600.0, 620.0, 0.18, 0.12, 0.32, 1], [640.0, 860.0, 0.34, 0.24, 0.34, 1], [860.0, 820.0, 0.57, 0.22, 0.34, 1], [820.0, 470.0, 0.78, 0.46, 0.28, 1]],
	"peep": [[2500.0, 3300.0, 0.0, 0.06, 0.20, 0], [2700.0, 3500.0, 0.11, 0.07, 0.20, 0]],
	"croak": [[190.0, 150.0, 0.0, 0.26, 0.34, 2]],
	"hoot": [[330.0, 350.0, 0.0, 0.42, 0.36, 0], [330.0, 345.0, 0.62, 0.12, 0.30, 0], [350.0, 320.0, 0.80, 0.70, 0.36, 0]],
	"knock": [[900.0, 700.0, 0.0, 0.05, 0.40, 3], [900.0, 700.0, 0.075, 0.05, 0.42, 3], [905.0, 700.0, 0.15, 0.05, 0.42, 3], [905.0, 700.0, 0.225, 0.05, 0.40, 3], [900.0, 700.0, 0.30, 0.05, 0.36, 3],
			[900.0, 700.0, 0.375, 0.05, 0.30, 3], [900.0, 700.0, 0.45, 0.05, 0.22, 3]],
	"squawk": [[760.0, 1080.0, 0.0, 0.13, 0.26, 1], [1040.0, 700.0, 0.12, 0.20, 0.26, 1], [820.0, 1120.0, 0.42, 0.10, 0.20, 1]],
	"penguin": [[300.0, 420.0, 0.0, 0.14, 0.32, 1], [440.0, 410.0, 0.15, 0.10, 0.30, 1], [330.0, 470.0, 0.30, 0.12, 0.30, 1], [480.0, 360.0, 0.42, 0.22, 0.28, 1]],
	"gull": [[900.0, 1250.0, 0.0, 0.16, 0.24, 1], [1250.0, 860.0, 0.15, 0.30, 0.24, 1], [1180.0, 880.0, 0.52, 0.14, 0.22, 1], [1160.0, 860.0, 0.70, 0.13, 0.20, 1], [1140.0, 840.0, 0.87, 0.13, 0.17, 1]],
	"ribbit": [[210.0, 330.0, 0.0, 0.11, 0.42, 2], [250.0, 430.0, 0.14, 0.13, 0.42, 2]],
	"arf": [[330.0, 250.0, 0.0, 0.15, 0.40, 2], [350.0, 260.0, 0.24, 0.13, 0.40, 2], [360.0, 270.0, 0.44, 0.12, 0.34, 2]],
	"chitter": [[1100.0, 1500.0, 0.0, 0.06, 0.20, 1], [1200.0, 1600.0, 0.09, 0.06, 0.20, 1], [1150.0, 1500.0, 0.17, 0.06, 0.20, 1], [1300.0, 1000.0, 0.26, 0.12, 0.20, 1]],
	"whine": [[620.0, 820.0, 0.0, 0.16, 0.24, 1], [780.0, 560.0, 0.16, 0.22, 0.22, 1]],
	"clicks": [[2300.0, 2600.0, 0.0, 0.02, 0.30, 3], [2400.0, 2700.0, 0.05, 0.02, 0.30, 3], [2500.0, 2800.0, 0.10, 0.02, 0.30, 3], [2000.0, 3300.0, 0.17, 0.30, 0.13, 0]],
	"slap": [[160.0, 90.0, 0.0, 0.12, 0.55, 3], [900.0, 500.0, 0.0, 0.03, 0.30, 3]],
	"buzz": [[205.0, 225.0, 0.0, 0.34, 0.12, 1], [225.0, 190.0, 0.32, 0.30, 0.10, 1]],
	"snip": [[2600.0, 2100.0, 0.0, 0.018, 0.26, 3], [2500.0, 2000.0, 0.11, 0.018, 0.24, 3]],
	"glug": [[210.0, 420.0, 0.0, 0.10, 0.34, 0], [260.0, 520.0, 0.13, 0.10, 0.30, 0]],
	"squish": [[300.0, 520.0, 0.0, 0.14, 0.22, 2], [520.0, 380.0, 0.13, 0.12, 0.16, 2]],
}


static func make(name: String) -> AudioStreamWAV:
	var notes: Array = NOTES[name]
	var total := 0.0
	for note: Array in notes:
		total = maxf(total, float(note[2]) + float(note[3]))
	var sound := PackedFloat32Array()
	sound.resize(int(total * RATE) + 8)
	var air := RandomNumberGenerator.new()
	air.seed = hash(name)
	for note: Array in notes:
		var from: float = note[0]
		var to: float = note[1]
		var first := int(float(note[2]) * RATE)
		var length := int(float(note[3]) * RATE)
		var loud: float = note[4]
		var kind: int = note[5]
		var phase := 0.0
		var breath := 0.0
		var last := 0.0
		for i in length:
			var t := float(i) / float(length)
			var pitch := lerpf(from, to, t * t * (3.0 - 2.0 * t))
			var shape := minf(1.0, float(i) / (0.012 * RATE)) * minf(1.0, float(length - i) / (0.35 * float(length)))
			var value := 0.0
			match kind:
				0:
					pitch *= 1.0 + 0.012 * sin(TAU * 6.0 * t * float(note[3]))
					phase += TAU * pitch / RATE
					breath = lerpf(breath, air.randf_range(-1.0, 1.0), 0.25)
					value = sin(phase) + 0.10 * sin(phase * 2.0) + 0.05 * breath
				1:
					# A nasal reed: many overtones, the third and the fourth the strongest, a little rough.
					phase += TAU * pitch / RATE
					value = 0.34 * sin(phase) + 0.36 * sin(phase * 2.0) + 0.42 * sin(phase * 3.0 + 0.4) + 0.28 * sin(phase * 4.0) + 0.13 * sin(phase * 5.0 + 0.8)
					value *= 0.86 + 0.14 * sin(TAU * 38.0 * float(i) / RATE)
					value = lerpf(last, value, 0.62)
					last = value
				2:
					# Quick soft pulses in a round throat.
					phase += TAU * pitch / RATE
					var pulse := 0.5 + 0.5 * sin(TAU * 42.0 * float(i) / RATE)
					value = (sin(phase) + 0.5 * sin(phase * 2.0 + 0.5) + 0.22 * sin(phase * 3.0)) * (0.35 + 0.65 * pulse)
				3:
					phase += TAU * pitch / RATE
					breath = lerpf(breath, air.randf_range(-1.0, 1.0), 0.5)
					value = (sin(phase) + 0.45 * sin(phase * 2.7) + 0.5 * breath * (1.0 - t))
					shape = pow(1.0 - t, 2.4)
			sound[first + i] += value * shape * loud
	var bytes := PackedByteArray()
	bytes.resize(sound.size() * 2)
	for i in sound.size():
		bytes.encode_s16(i * 2, int(clampf(sound[i], -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = bytes
	return wav
