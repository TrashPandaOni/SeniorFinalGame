extends Area2D

var direction := Vector2.ZERO
var speed := 450.0
var dmg := 10
var pierce := 0
var lifetime := 3.0
var target: Node2D = null
var turn_rate := 8.0
var snap_distance := 120.0
var retarget_range := 300.0
var already_hit: Array = []
var homing := true

func _ready() -> void: 
	body_entered.connect(_on_body_entered)
	get_tree().create_timer(lifetime, false).timeout.connect(queue_free)
	
func _physics_process(delta: float) -> void:
	if homing:
		if not is_instance_valid(target):
			target = _find_new_target()
		if is_instance_valid(target):
			var to_target := target.global_position - global_position
			var desired := to_target.normalized()
			if to_target.length() < snap_distance and to_target.length() > 2.0:
				direction = desired
			else:
				var max_turn := turn_rate * delta
				direction = direction.rotated(clampf(direction.angle_to(desired), -max_turn, max_turn))
	rotation = direction.angle()
	global_position += direction * speed * delta

func _on_body_entered(body: Node) -> void:
	#print("[f", Engine.get_physics_frames(), "] bullet ", get_instance_id(), " touched ", body.get_instance_id())
	#print("touched: ", body.name, " | take_damage: ", body.has_method("take_damage"), " | dmg: ", dmg)
	if not body.has_method("take_damage") or body in already_hit:
		return
	already_hit.append(body)
	body.take_damage(dmg)
	if pierce <= 0:
		queue_free()
	else:
		pierce -= 1
		target = null
		
func _find_new_target() -> Node2D:
	var best: Node2D = null
	var best_d := retarget_range
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or e in already_hit:
			continue
		var d := global_position.distance_to(e.global_position)
		if d < best_d:
			best_d = d
			best = e
	return best
