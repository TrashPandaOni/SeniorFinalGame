extends CanvasLayer

signal endless_chosen 

@export_file("*.tscn") var main_menu_path := "res://Scenes//Levels//main_menu.tscn"

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	%Endless.pressed.connect(_on_endless)
	%Retry.pressed.connect(_on_retry)
	%Return.pressed.connect(_on_return)
	
func show_win(allow_endless := true) -> void:
	%message.text = "Level Complete!"
	%Endless.disabled = not allow_endless
	%Endless.tooltip_text = "" if allow_endless else "Not available in the tutorial"
	_open()

func show_lose() -> void:
	%message.text = "Defeat..."
	%Endless.disabled = true
	%Endless.tooltip_text = "Beat the level to go into endless mode."
	_open()

func _open() -> void:
	get_tree().paused = true
	show()

func _on_endless() -> void:
	get_tree().paused = false
	hide()
	endless_chosen.emit()
	
func _on_retry() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()
	
func _on_return() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(main_menu_path)
