class_name SoundMix
extends Resource
## Loudness corrections in dB, applied on top of what the code asks for. Edit data/sound_mix.tres.
## A key matches a sound by name or by the beginning of its name ("revolver" covers "revolver_fire").

@export var offsets: Dictionary[String, float] = {}


func offset(sound: String) -> float:
	var best := ""
	for key in offsets:
		if sound.begins_with(key) and key.length() > best.length():
			best = key
	return offsets.get(best, 0.0)
