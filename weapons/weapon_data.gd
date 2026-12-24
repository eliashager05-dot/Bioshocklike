class_name WeaponData
extends Resource
## Everything that makes one firearm different from another.

@export var title := ""
@export var model: PackedScene
@export_group("Damage")
@export var damage := 30.0
@export var damage_type := Damage.Type.PHYSICAL
@export var pellets := 1
@export var projectile: ProjectileData  ## If set, the weapon launches this instead of a hitscan ray.
@export var range_m := 60.0
@export var falloff_start := 18.0  ## Damage drops linearly to 50 % between here and full range.
@export var impulse := 6.0
@export_group("Handling")
@export var fire_interval := 0.42
@export var automatic := false
@export var spread_still := 0.25  ## Degrees.
@export var spread_moving := 1.6
@export var recoil := Vector2(3.2, 0.7)  ## Camera kick in degrees (up, sideways).
@export var loudness := 38.0  ## Radius in metres in which enemies hear a shot.
@export var kick := 13.0  ## How hard the weapon jumps in the hand.
@export_group("Ammunition")
@export var ammo_type := "revolver"
@export var magazine := 6
@export var reload_seconds := 2.3
@export_group("View")
@export var hold_position := Vector3(0.115, -0.125, -0.33)
@export var muzzle_offset := Vector3(0.0, 0.034, -0.225)
@export var fire_sound := "revolver_fire"
@export var open_sound := "cylinder_open"
@export var close_sound := "cylinder_close"
