class_name Pickup
extends Node3D
## Something the player takes once: weapon, ammunition, bandages or an ability.

@export var interactable: Interactable
@export var weapon: WeaponData
@export var ammo_type := "revolver"
@export var rounds := 0
@export var healing := 0.0
@export var ability: Ability
@export var notice := ""
@export var hint := ""  ## Control hint shown shortly afterwards.
@export var fragments := 0  ## Memory shards for the melting scale.
@export var checkpoint := false
@export var upgrade := ""  ## "health", "residuum" or a weapon resource path.
@export var upgrade_amount := 0.0


func _ready() -> void:
	interactable.interacted.connect(_on_taken)


func _on_taken(actor: Node3D) -> void:
	var player := actor as Player
	if player == null:
		return
	if healing > 0.0 and player.health.current >= player.health.maximum:
		Events.notice_requested.emit("Du bist unverletzt.")
		return
	if checkpoint:
		player.set_checkpoint(Transform3D(Basis(Vector3.UP, player.view.yaw), player.global_position))
		SaveGame.request()
	if not upgrade.is_empty():
		player.apply_upgrade(upgrade, upgrade_amount)
	if weapon:
		player.weapons.give(weapon, scaled(rounds))
	elif rounds > 0:
		player.weapons.add_ammo(ammo_type, scaled(rounds))
	if healing > 0.0:
		player.health.heal(healing * Settings.rules().healing)
	if fragments > 0:
		player.progress.gain(fragments)
	if ability:
		player.abilities.learn(ability)
		player.view.add_trauma(0.5)
		Fx.vapour(global_position, Vector3.UP, 50)
	Sfx.play_ui("vessel_open" if ability or not upgrade.is_empty() else "pickup", -4.0)
	if rounds > 0 and weapon == null:
		notice = "%d %s" % [scaled(rounds), WeaponRig.AMMO_NAMES[ammo_type]]
	if not notice.is_empty():
		Events.notice_requested.emit(notice)
	if not hint.is_empty():
		get_tree().create_timer(3.2, false).timeout.connect(func() -> void: Events.notice_requested.emit(hint))
	queue_free()


## Rounds after difficulty. At least one, never zero.
static func scaled(count: int) -> int:
	return maxi(roundi(count * Settings.rules().ammo), 1) if count > 0 else 0


func save_state() -> Variant:
	return true


func load_state(_state: Variant) -> void:
	pass
