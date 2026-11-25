extends Node2D

signal selected(tower)

@export var tower_name := "Freeze"
@export var slow := 0.5
@export var atkrange := 200.0
@export var cost := 100
@export var sell_refund := 0.5 

#upgrades
@export var max_level := 10
@export var upgrade_cost := 50
@export var slow_per_level := 0.03
@export var min_slow := 0.25
@export var range_per_level := 0.05 

var lvl := 1
var base_slow := 0.0
var base_range := 0.0
var affected: Array = []
var invested := 0

var preview := false
var show_range := false:
	set(value):
		show_range = value
		queue_redraw()

func _ready() -> void:
	base_slow = slow
	base_range = atkrange
	invested = cost
	var shape: CircleShape2D = $Range/RangeCollision.shape.duplicate()
	shape.radius = atkrange
	$Range/RangeCollision.shape = shape
	
	if preview:
		$ShotTimer.stop()
		$Range.monitoring = false
		$ClickArea.input_pickable = false
		return
	
	$Range.body_entered.connect(_on_body_entered)
	$Range.body_exited.connect(_on_body_exited)
	$ClickArea.input_event.connect(_on_click)
	
func _draw() -> void:
	if show_range:
		draw_circle(Vector2.ZERO, atkrange, Color(1, 1, 1, 0.12))
		draw_arc(Vector2.ZERO, atkrange, 0.0, TAU, 64, Color(1, 1, 1, 0.5), 2.0)

func _on_body_entered(body: Node2D) -> void:
	#print("freeze saw: ", body.name, " | set_slow: ", body.has_method("set_slow"), " | slow: ", slow)
	if body.has_method("set_slow"):
		body.set_slow(self, slow)
		affected.append(body)

func _on_body_exited(body: Node2D) -> void:
	if body.has_method("clear_slow"):
		body.clear_slow(self)
	affected.erase(body)

func _exit_tree() -> void:
	for body in affected:
		if is_instance_valid(body):
			body.clear_slow(self)

#upgrade script
func _on_click(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		selected.emit(self)
		
func get_upgrade_cost() -> int:
	return upgrade_cost * lvl
	
func level_up() -> void:
	if lvl >= max_level:
		return
	lvl += 1
	invested += get_upgrade_cost()
	var steps := lvl - 1
	slow = maxf(base_slow - slow_per_level * steps, min_slow)
	atkrange = base_range * (1.0 + range_per_level * steps)
	$Range/RangeCollision.shape.radius = atkrange
	
	affected = affected.filter(is_instance_valid)
	for body in affected:
		body.set_slow(self, slow)

func get_sell_value() -> int:
	return roundi(invested * sell_refund)

func get_stats_text() -> String:
	return "Slow: " + str(roundi(slow)) +  "s\nRange: " + str(roundi(atkrange))
