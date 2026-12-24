class_name UpgradeData
extends Resource
## One line at the melting scale. A new upgrade is a new file in data/upgrades, no code needed.

@export var id := ""
@export var order := 0
@export var title := ""
@export var description := ""
@export var target := ""  ## Path of a weapon or ability. Empty: the body, then `property` is "health" or "residuum".
@export var property := ""
@export var step := 1.0  ## Added per bought step.
@export var costs: Array[int] = [3, 6]
