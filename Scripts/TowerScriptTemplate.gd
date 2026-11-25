class_name TowerBase
extends Node2D

signal selected(tower)

#Editable variables 
@export var tower_name := ""
@export var tower_bullet: PackedScene
@export var cost := 100
@export var sell_refund := 0.5 
@export var dmg := 10
@export var atk_range := 100
@export var atkspeed := 1.5
@export var bullet_count := 5
@export var spread := 30
@export var pierce := 1
@export var bullet_scale := 1.0
@export var bullet_homing := true

#upgrades
@export var max_level := 10
@export var upgrade_cost := 50
@export var upgrade_dmg := true
@export var upgrade_speed := true
@export var upgrade_range := true
@export var dmg_per_lvl := 0.15
@export var speed_per_lvl := 0.10
@export var range_per_lvl := 0.05

var lvl := 1
var base_dmg := 0
var base_atkspeed := 0.0
var base_range := 0.0
var targets: Array = []
var ready_to_shoot := true
var invested := 0
var preview := false
var buffs := {}

var show_range := false:
	set(value):
		show_range = value
		queue_redraw()

func _ready() -> void:
	base_dmg = dmg
	base_atkspeed = atkspeed
	base_range = atk_range
	invested = cost 
	
	$ShotTimer.wait_time = atkspeed
	var shape: CircleShape2D = $Range/RangeCollision.shape.duplicate()
	shape.radius = atk_range
	$Range/RangeCollision.shape = shape
	
	if preview:
		$ShotTimer.stop()
		$Range.monitoring = false
		$ClickArea.input_pickable = false
		return
	
	$ShotTimer.one_shot = true
	$Range.body_entered.connect(_on_enemy_entered)
	$Range.body_exited.connect(func(b): targets.erase(b))
	$ShotTimer.timeout.connect(_on_cooldown_finished)
	$ClickArea.input_event.connect(_on_click)
	add_to_group("attack_towers")
	get_tree().call_group("buff_towers", "refresh_links")
	
func _draw() -> void:
	if show_range:
		draw_circle(Vector2.ZERO, atk_range, Color(1, 1, 1, 0.12))
		draw_arc(Vector2.ZERO, atk_range, 0.0, TAU, 64, Color(1, 1, 1, 0.5), 2.0)

func _on_enemy_entered(body: Node2D) -> void:
	targets.append(body)
	_try_shoot.call_deferred()
	
func _on_cooldown_finished() -> void:
	ready_to_shoot = true
	_try_shoot()

func _try_shoot() -> void:
	targets = targets.filter(is_instance_valid)
	if not ready_to_shoot or targets.is_empty():
		return
	ready_to_shoot = false
	_shoot()
	$ShotTimer.start()

func _shoot() -> void: 
	targets = targets.filter(is_instance_valid)
	if targets.is_empty():
			return
	var base_dir := global_position.direction_to(targets[0].global_position)
	for i in bullet_count:
		var offset := 0.0
		if bullet_count > 1:
			offset = lerpf(-spread / 2.0, spread / 2.0, float(i) / (bullet_count - 1))
		var bullet = tower_bullet.instantiate()
		get_tree().current_scene.add_child(bullet)
		bullet.homing = bullet_homing
		bullet.scale *= Vector2.ONE * bullet_scale
		bullet.target = targets[0]
		bullet.global_position = global_position
		bullet.direction = base_dir.rotated(deg_to_rad(offset))
		bullet.dmg = dmg
		bullet.pierce = pierce
		
func _on_click(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		selected.emit(self)

func get_upgrade_cost() -> int:
	return upgrade_cost * lvl
	
func level_up() -> void:
	if lvl >= max_level:
		return
	invested += get_upgrade_cost()
	lvl += 1
	_apply_stats()

func get_sell_value() -> int:
	return roundi(invested * sell_refund)

func get_stats_text() -> String:
	return "Damage: " + str(dmg) + "\nSpeed: " + str(snappedf(atkspeed, 0.01)) + "s\nRange: " + str(roundi(atk_range))

#Buffs
func add_buff(source: Node, dmg_bonus: int, range_bonus: int) -> void:
	buffs[source] = {"dmg": dmg_bonus, "range": range_bonus}
	_apply_stats()

func remove_buff(source: Node) -> void:
	buffs.erase(source)
	_apply_stats()

func _apply_stats() -> void:
	var steps := lvl - 1
	var extra_dmg := 0
	var extra_range := 0
	for b in buffs.values():
		extra_dmg += b["dmg"]
		extra_range += b["range"]
	
	var d := float(base_dmg)
	var s := base_atkspeed
	var r := base_range
	if upgrade_dmg:
		d *= 1.0 + dmg_per_lvl * steps
	if upgrade_speed:
		s /= 1.0 + speed_per_lvl * steps
	if upgrade_range:
		r *= 1.0 + range_per_lvl * steps
	
	dmg = roundi(d) + extra_dmg
	atkspeed = s
	atk_range = roundi(r) + extra_range
	$ShotTimer.wait_time = atkspeed
	$Range/RangeCollision.shape.radius = atk_range
	queue_redraw()
