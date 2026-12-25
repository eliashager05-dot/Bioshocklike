extends Node
## Global signal hub (autoload "Events"). Gameplay emits, UI listens; neither knows the other.

signal focus_changed(prompt: String, usable: bool)
signal hold_progressed(ratio: float)
signal notice_requested(text: String)
signal document_opened(document: DocumentData)
signal document_closed
signal subtitle_requested(speaker: String, text: String, seconds: float)
signal title_requested(title: String, subtitle: String)

# Combat
signal noise_made(position: Vector3, loudness: float, source: Node3D)  ## loudness = radius in metres
signal hit_confirmed(critical: bool, killed: bool)
signal ammo_changed(loaded: int, reserve: int)
signal energy_changed(current: float, maximum: float)

signal health_changed(current: float, maximum: float)
signal player_hurt(damage: Damage)
signal player_died
signal player_respawned
signal weapon_changed(title: String)
signal ability_changed(ability: Ability)
signal saved
signal travel_requested(level_path: String)
signal fade_requested(darkness: float, seconds: float)
signal objective_changed(text: String)  ## Empty text clears it.
signal bell_tolled(seconds: float)  ## Everyone in the city stops and bows.
signal mask_changed(worn: float, cracked: float)  ## The evening face seen from inside.
signal fragments_changed(count: int)  ## Memory shards, the currency of all upgrades.
signal workshop_opened  ## The player stands at a melting scale.
signal choice_requested(title: String, text: String, options: PackedStringArray, answer: Callable)  ## answer.call(index)

signal boss_appeared(title: String, health: Health)  ## Shows it at the top of the screen.
signal wall_rammed(position: Vector3)  ## Something heavy ran into a wall.
signal city_rose(total: int, hands: int)  ## The player's power lifts Aurelia.
signal game_finished  ## An ending has been told; back to the start menu.
