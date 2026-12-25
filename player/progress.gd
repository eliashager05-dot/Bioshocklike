class_name Progress
extends Node
## What the player has gathered and learned: memory shards, bought upgrades and given-back memories.
## Upgrades change numbers on shared resources (weapons, abilities); the original numbers are read from disk, so
## loading or starting again never adds anything twice.

const DIR := "res://data/upgrades/"
const STRAIN_PER_HAND := 100.0

var fragments := 0
var tiers: Dictionary[String, int] = {}  ## Upgrade id to bought steps.
var returned: PackedStringArray = []  ## People whose memory was given back.
var kept: PackedStringArray = []  ## People whose memory was used up.
var catalog: Array[UpgradeData] = []
var risen := 0  ## Hand-widths the city has climbed because of the player's own power.

var _player: Player
var _strain := 0.0


func _ready() -> void:
	_player = get_parent() as Player
	for file in ResourceLoader.list_directory(DIR):
		if file.ends_with(".tres"):
			catalog.append(load(DIR + file))
	catalog.sort_custom(func(a: UpgradeData, b: UpgradeData) -> bool: return a.order < b.order)
	for upgrade in catalog:
		_apply(upgrade)


## Power spent in a fight. Every STRAIN_PER_HAND of it lifts the city by one hand-width.
func strain(cost: float) -> void:
	if not get_tree().get_nodes_in_group("enemies").any(func(e: Enemy) -> bool: return e.is_hunting()) and not get_tree().has_group("duel"):
		return
	_strain += cost
	if _strain >= STRAIN_PER_HAND:
		_strain -= STRAIN_PER_HAND
		rise(1)


func rise(hands: int) -> void:
	risen += hands
	Events.city_rose.emit(risen, hands)


## Adds shards (after difficulty) and returns how many it really were.
func gain(count: int) -> int:
	var real := roundi(count * Settings.rules().fragments)
	fragments += real
	Events.fragments_changed.emit(fragments)
	return real


func tier(upgrade: UpgradeData) -> int:
	return tiers.get(upgrade.id, 0)


func is_known(upgrade: UpgradeData) -> bool:
	if upgrade.target.is_empty():
		return true
	var target := load(upgrade.target)
	return target in _player.weapons.owned if target is WeaponData else target in _player.abilities.owned


func can_buy(upgrade: UpgradeData) -> bool:
	return is_known(upgrade) and tier(upgrade) < upgrade.costs.size() and fragments >= upgrade.costs[tier(upgrade)]


func buy(upgrade: UpgradeData) -> bool:
	if not can_buy(upgrade):
		return false
	fragments -= upgrade.costs[tier(upgrade)]
	tiers[upgrade.id] = tier(upgrade) + 1
	_apply(upgrade)
	if upgrade.target.is_empty():
		_player.apply_upgrade(upgrade.property, upgrade.step)
	Events.fragments_changed.emit(fragments)
	return true


func _apply(upgrade: UpgradeData) -> void:
	if upgrade.target.is_empty():
		return
	var pristine := ResourceLoader.load(upgrade.target, "", ResourceLoader.CACHE_MODE_IGNORE)
	var value: Variant = pristine.get(upgrade.property)
	var changed: float = value + upgrade.step * tier(upgrade)
	load(upgrade.target).set(upgrade.property, roundi(changed) if value is int else changed)


func save_state() -> Dictionary:
	return {"fragments": fragments, "tiers": tiers, "returned": returned, "kept": kept, "risen": risen}


func load_state(state: Dictionary) -> void:
	fragments = state.get("fragments", 0)
	tiers.assign(state.get("tiers", {}))
	returned = state.get("returned", PackedStringArray())
	kept = state.get("kept", PackedStringArray())
	risen = state.get("risen", 0)
	for upgrade in catalog:
		_apply(upgrade)
	Events.fragments_changed.emit(fragments)
