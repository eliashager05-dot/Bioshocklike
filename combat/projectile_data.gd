class_name ProjectileData
extends Resource
## Flight and impact of anything that travels: flares, light bolts, later grenades.

@export var speed := 32.0
@export var gravity := 5.0
@export var lifetime := 5.0
@export var color := Color(1.0, 0.35, 0.12)
@export var size := 0.045
@export var light := 3.0
@export var damage := 30.0
@export var damage_type := Damage.Type.FIRE
@export var burn := 0.0  ## Seconds a living target keeps burning.
@export var explosion_radius := 0.0
@export var explosion_damage := 0.0
@export var impact_sound := "flare_hit"
