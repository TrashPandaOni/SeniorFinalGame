extends Area2D

var direction := Vector2.ZERO
var speed := 600.0
var dmg := 10
var pierce := 0
var lifetime := 3.0

func _ready() -> void: 
	body_entered.connect(_on_body_entered)
	get_tree().create_timer(lifetime, false).timeout.connect(queue_free)
	
func _physics_process(delta: float) -> void:
	rotation = direction.angle()
	position += direction * speed * delta

func _on_body_entered(body: Node) -> void:
	if not body.has_method("take_damage"):
		return
	body.take_damage(dmg)
	if pierce <= 0:
		queue_free()
	else:
		pierce -= 1
