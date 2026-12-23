extends RefCounted
## The soft sounds of the things she buys for her home. Each is made when it is first heard.

const RATE := 22050


static func play(sound: String, volume_db := 0.0, pitch := 1.0) -> void:
	if not Sfx._sounds.has(sound):
		Sfx._sounds[sound] = _make(sound)
	Sfx.play(sound, volume_db, pitch)


## How much faster a tone must be played to sound `half_tones` higher.
static func up(half_tones: float) -> float:
	return pow(2.0, half_tones / 12.0)


static func _make(sound: String) -> AudioStreamWAV:
	match sound:
		"home_piano": return _strings(261.63, 1.5, [1.0, 0.42, 0.20, 0.10], 1.7, 0.9)   # the C in the middle
		"home_wood": return _strings(523.25, 0.45, [1.0, 0.0, 0.0, 0.32], 9.0, 5.0)      # a bar of a xylophone, an octave higher
		"home_cuckoo": return Sfx._tones([[659.0, 655.0, 0.0, 0.20, 0.30], [523.0, 520.0, 0.27, 0.34, 0.30]])
		"home_spring": return Sfx._tones([[240.0, 420.0, 0.0, 0.05, 0.16], [420.0, 260.0, 0.05, 0.06, 0.12], [270.0, 390.0, 0.11, 0.05, 0.08]])
		"home_beep": return Sfx._tones([[880.0, 890.0, 0.0, 0.08, 0.18], [1175.0, 1180.0, 0.10, 0.12, 0.18]])
		"home_kick": return Sfx._noise(0.10, 0.16, 0.05, 74.0)
		"home_hat": return Sfx._brush(0.07, 0.10, 0.85, 0.05)
		"home_creak": return Sfx._tones([[148.0, 172.0, 0.0, 0.16, 0.10], [172.0, 150.0, 0.16, 0.12, 0.07]])
		"home_blow": return Sfx._brush(0.70, 0.10, 0.40, 0.35)
		"home_snap": return Sfx._tones([[520.0, 190.0, 0.0, 0.06, 0.28], [300.0, 140.0, 0.05, 0.05, 0.16]])
	return Sfx._bell(1046.5, 1.2)


## A string struck by a soft hammer: `loud` is how loud it is and its overtones are.
static func _strings(pitch: float, seconds: float, loud: Array, fades: float, faster: float) -> AudioStreamWAV:
	var length := int(seconds * RATE)
	var buffer := PackedFloat32Array()
	buffer.resize(length)
	for k in loud.size():
		if loud[k] <= 0.0:
			continue
		var step := TAU * pitch * (k + 1) * (1.0 + 0.0004 * k * k) / RATE
		var keeps := exp(-(fades + faster * k) / RATE)
		var much: float = loud[k] * 0.34
		var angle := 0.0
		for i in length:
			buffer[i] += sin(angle) * much
			angle += step
			much *= keeps
	for i in mini(110, length):
		buffer[i] *= i / 110.0
	var tail := mini(1500, length)
	for i in tail:
		buffer[length - 1 - i] *= i / float(tail)
	return Sfx._wav(buffer)
