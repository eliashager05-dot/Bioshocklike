class_name EnemyData
extends Resource
## Numbers and lines of one enemy archetype.

enum Style { BRAWLER, GUNNER, LEAPER, BRUTE }

@export var title := ""
@export var style := Style.BRAWLER  ## Which set of states it fights with.
@export var model: PackedScene
@export var faces: Array[PackedScene] = []  ## Who is behind the mask; every enemy keeps one of them.
@export var face_light := 0.0  ## A lamp inside the helmet.
@export var health := 110.0
@export var body_scale := 1.0
@export var girth := 1.0  ## Widens hitboxes and body.
@export var vessel_at := Vector3(0, 1.3, 0.3)  ## Weak point on the back.
@export var vessel_size := Vector3(0.2, 0.42, 0.2)
@export var gravity := 17.0
@export var front_armour := 1.0  ## Factor for hits that come from the front.
@export var stun_resistance := 0.0  ## 0 = none, 1 = cannot be stunned.
@export var fragments := 0  ## Memory shards on the body.
@export_group("Movement")
@export var walk_speed := 1.15
@export var search_speed := 1.7
@export var run_speed := 4.1
@export var turn_rate := 7.0
@export var flinch_pause := 1.6  ## Seconds in which further body hits do not interrupt it.
@export_group("Senses")
@export var sight_range := 17.0
@export var sight_angle := 62.0  ## Half angle in degrees.
@export var close_sense := 1.6  ## Notices anyone this near, even from behind.
@export var hearing := 1.0
@export var time_to_notice := 1.1  ## Seconds at full range; much faster up close.
@export var memory := 5.0  ## Seconds before a lost target is given up.
@export_group("Attack")
@export var damage := 24.0
@export var reach := 2.45
@export var hit_time := 0.5
@export var attack_seconds := 1.13
@export var attack_pause := 0.9
@export var wait_distance := 4.2  ## Kept while another enemy attacks.
@export_group("Special")
@export var leap_range := 9.0
@export var leap_seconds := 0.75  ## Time in the air.
@export var charge_speed := 8.5
@export var slam_radius := 5.0
@export var warn_seconds := 0.7  ## Visible warning before a leap, charge or slam.
@export_group("Ranged")
@export var projectile: ProjectileData  ## If set, the enemy keeps its distance and shoots.
@export var aim_seconds := 0.85  ## Visible warning before each shot.
@export var shots_per_cover := 2
@export var cover_seconds := 2.4
@export var comfort_min := 6.0
@export var comfort_max := 15.0
@export_group("Lines")
@export var voice := "collector"  ## Prefix of the sounds _voice, _hurt, _death, _step.
@export var voice_pitch := 1.0
@export var lines_notice: PackedStringArray = []
@export var lines_hear: PackedStringArray = []
@export var lines_lost: PackedStringArray = []
@export var speaker := "ABHOLER"
