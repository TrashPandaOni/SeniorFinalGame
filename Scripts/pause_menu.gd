extends CanvasLayer

@export_file("*.tscn") var main_menu_path := "res://Scenes/Levels/main_menu.tscn"

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	hide()
	%Resume.pressed.connect(resume)
	%Quit.pressed.connect(quit)
	
func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		resume()

func pause() -> void:
	get_tree().paused = true
	show()

func resume() -> void:
	get_tree().paused = false
	hide()

func quit() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(main_menu_path)
