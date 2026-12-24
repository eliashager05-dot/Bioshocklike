class_name Burning
extends Node3D
## Damage over time on a living body. Standing water puts it out.

const TICK := 0.5

var seconds := 0.0
var per_second := 9.0
var source: Node3D

var _next := TICK


static func ignite(body: Node3D, p_seconds: float, p_source: Node3D) -> void:
	var flames := body.get_node_or_null("Burning") as Burning
	if flames == null:
		flames = Burning.new()
		flames.name = "Burning"
		body.add_child(flames)
		flames.add_child(Fx.flames())
	flames.seconds = maxf(flames.seconds, p_seconds)
	flames.source = p_source


func _physics_process(delta: float) -> void:
	seconds -= delta
	_next -= delta
	var health := Health.of(get_parent())
	for water: Node in get_tree().get_nodes_in_group("water"):
		if (water as Area3D).overlaps_body(get_parent()):
			seconds = 0.0
			Sfx.play_at("steam", global_position, -4.0)
			break
	if seconds <= 0.0 or health == null or health.is_dead():
		queue_free()
		return
	if _next <= 0.0:
		_next += TICK
		var damage := Damage.new(per_second * TICK, Damage.Type.FIRE, source if is_instance_valid(source) else null)
		damage.position = global_position + Vector3.UP
		damage.over_time = true
		health.take(damage)
