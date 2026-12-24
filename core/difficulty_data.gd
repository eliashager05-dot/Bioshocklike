class_name DifficultyData
extends Resource
## One difficulty level. All values are factors on the balanced numbers in data/, so 1.0 changes nothing.
## Edit data/difficulty/*.tres to retune the whole game at once; the player can switch levels at any time.

@export var title := ""
@export var damage_to_player := 1.0
@export var damage_to_enemies := 1.0
@export var ammo := 1.0  ## Rounds found in the world and on bodies.
@export var healing := 1.0
@export var residuum_recovery := 1.0
@export var enemy_pause := 1.0  ## Longer pauses between attacks and longer visible warnings.
@export var fragments := 1.0
