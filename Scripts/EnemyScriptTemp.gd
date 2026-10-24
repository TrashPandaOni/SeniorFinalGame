extends CharacterBody2D

signal escaped
signal died(special: int, reward: int)

@export var speed := 100.0
@export var max_hp := 30
@export var reward := 10
@export var special := 1

var path: Path2D
var distance := 0.0
var health := 0

#slowtime
var aura_slows := {}
var slow_factor := 1.0
var slow_time := 0.0

func _ready() -> void:
	health = max_hp
	$Health.max_value = max_hp
	$Health.value = health
	$Health.visible = false 
	
func _physics_process(delta: float) -> void:
	if path == null:
		return
	
	if slow_time > 0.0:
		slow_time -= delta
		if slow_time <= 0.0:
			slow_factor = 1.0
	
	distance += speed * get_speed_multiplier() * delta
	
	if distance >= path.curve.get_baked_length():
		escaped.emit()
		queue_free()
		return	
	
	global_position = path.to_global(path.curve.sample_baked(distance))
	
func take_damage(amount: int) -> void:
	#print("[f", Engine.get_physics_frames(), "] enemy ", get_instance_id(), " takes ", amount, " | before: ", health)
	#print(name, " takes ", amount, " | health before: ", health, " / ", max_hp)
	health -= amount
	$Health.value = amount
	$Health.visible = health < max_hp
	if health <= 0:
		died.emit(reward, special)
		queue_free()

func get_speed_multiplier() -> float:
	var m := slow_factor
	for f in aura_slows.values():
		m = minf(m, f)
	return m
	
func apply_slow(factor: float, duration: float) -> void:
	slow_factor = minf(slow_factor, factor) if slow_time > 0.0 else factor
	slow_time = maxf(slow_time, duration)
	
func set_aura_slow(source: Node, factor: float) -> void:
	aura_slows[source] = factor
	
func clear_aura_slow(source: Node) -> void:
	aura_slows.erase(source)
