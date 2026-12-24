class_name AudioLogData
extends Resource
## An audio recording. Lines are shown as subtitles; `voice` is optional until lines are recorded.

@export var title := ""
@export var speaker := ""
@export_multiline var transcript := ""  ## One subtitle per line.
@export var voice: AudioStream
@export var seconds_per_character := 0.062


func lines() -> PackedStringArray:
	return transcript.strip_edges().split("\n", false)
