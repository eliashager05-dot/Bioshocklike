class_name CoverFinder
extends RefCounted
## Picks standing places on the navigation mesh, either hidden from the target or with a clear shot.


static func find(enemy: Enemy, target: CharacterBody3D, hidden: bool) -> Vector3:
	var map := enemy.get_world_3d().navigation_map
	var space := enemy.get_world_3d().direct_space_state
	var eyes: Vector3 = target.global_position + Vector3.UP * target.eye_height()
	var best := Vector3.INF
	var best_score := INF
	for i in 22:
		var angle := i * 2.399
		var guess := enemy.global_position + Vector3(sin(angle), 0, cos(angle)) * lerpf(1.5, 9.0, i / 21.0)
		var spot := NavigationServer3D.map_get_closest_point(map, guess)
		if Vector2(spot.x - guess.x, spot.z - guess.z).length() > 1.2 or absf(spot.y - enemy.global_position.y) > 1.5:
			continue
		var query := PhysicsRayQueryParameters3D.create(eyes, spot + Vector3.UP * 1.45, 1)
		if space.intersect_ray(query).is_empty() == hidden:
			continue
		var distance := spot.distance_to(target.global_position)
		var data := enemy.data
		var score := spot.distance_to(enemy.global_position)
		score += maxf(data.comfort_min - distance, 0.0) * 4.0 + maxf(distance - data.comfort_max, 0.0) * 1.5
		for other: Enemy in enemy.get_tree().get_nodes_in_group("enemies"):
			if other != enemy and not other.dormant and other.global_position.distance_to(spot) < 2.0:
				score += 5.0
		if score < best_score:
			best_score = score
			best = spot
	return best
