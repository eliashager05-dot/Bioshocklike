extends Node
## Global signal hub (autoload "Events"). Gameplay emits, UI listens; neither knows the other.

signal focus_changed(prompt: String, usable: bool)
signal hold_progressed(ratio: float)
signal notice_requested(text: String)
signal document_opened(document: DocumentData)
signal document_closed
signal subtitle_requested(speaker: String, text: String, seconds: float)
signal title_requested(title: String, subtitle: String)
