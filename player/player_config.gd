class_name PlayerConfig
extends Resource
## All tunable movement values. Edit data/player/default_player.tres, not the code.

@export_group("Speed")
@export var walk_speed := 3.4
@export var sprint_speed := 5.8
@export var crouch_speed := 1.7
@export var backward_factor := 0.8
@export_group("Response")
@export var ground_acceleration := 11.0  ## Higher = snappier; exponential approach rate.
@export var ground_friction := 13.0
@export var air_control := 2.5
@export_group("Jump")
@export var jump_height := 1.0
@export var gravity := 17.0
@export var coyote_time := 0.12
@export var jump_buffer := 0.12
@export var fall_height_heavy := 3.0  ## Falls beyond this play the heavy landing.
@export_group("Body")
@export var stand_height := 1.8
@export var crouch_height := 1.0
@export var eye_offset := 0.14  ## Distance from top of body to the eyes.
@export var crouch_rate := 9.0
@export var step_height := 0.38
@export var push_force := 2.2
@export_group("Camera")
@export var bob_frequency := 1.75  ## Bob cycles per metre is this / 2 pi.
@export var bob_vertical := 0.028
@export var bob_horizontal := 0.018
@export var landing_dip := 0.05
@export var sprint_fov_boost := 5.0
@export_group("Interaction")
@export var reach := 2.3
@export var carry_distance := 1.5
@export var throw_speed := 8.0
