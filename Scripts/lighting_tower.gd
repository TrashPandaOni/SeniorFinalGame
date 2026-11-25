extends TowerBase

@export var chain_count := 4
@export var jump_range := 150.0
@export_range(0.0, 1.0) var dmg_falloff := 0.8

func _shoot() -> void:
	targets = targets.filter(is_instance_valid)
	if targets.is_empty():
		return
	
	var current: Node2D = targets[0]
	var already_hit: Array = []
	var points: Array = [global_position]
	var hit_dmg := float(dmg)
	
	for i in chain_count:
		already_hit.append(current)
		points.append(current.global_position)
		current.take_damage(roundi(hit_dmg))
		hit_dmg *= dmg_falloff
		
		current = _find_next(current, already_hit)
		if current == null:
			break
	
	_draw_bolt(points)
	
func _find_next(from: Node2D, already_hit: Array) -> Node2D:
	var best: Node2D = null
	var best_dist := jump_range
	for e in get_tree().get_nodes_in_group("enemies"):
		if e in already_hit or not is_instance_valid(e):
			continue
		var d := from.global_position.distance_to(e.global_position)
		if d <= best_dist:
			best_dist = d
			best = e
	return best
	
func _draw_bolt(points: Array) -> void:
	var line := Line2D.new()
	line.width = 3.0
	line.default_color = Color("92b6fc")  
	line.top_level = true
	line.z_index = 10
	add_child(line)
	line.global_position = Vector2.ZERO
	for p in points:
		line.add_point(p)
	var tw := create_tween()
	tw.tween_property(line, "modulate:a", 0.0, 0.15)
	tw.tween_callback(line.queue_free)
