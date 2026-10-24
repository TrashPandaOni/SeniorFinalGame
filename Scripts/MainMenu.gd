extends Control

@onready var options: Control = $options
@onready var levels: Control = $levels
@onready var volume_label: Label = $options/VBoxContainer/GridVolume/VolumePercent
@onready var LevelSelect: Button = $"MainMenu/GridContainer/LevelSelect"
@onready var options_button: Button = $MainMenu/GridContainer/Options
@onready var volume_slider: HSlider = $options/VBoxContainer/VolumeSlider
@onready var mute: CheckButton = $options/VBoxContainer/GridMute/MarginContainer/MuteCheck
@onready var resolution: OptionButton = $options/VBoxContainer/GridRes/MarginContainer/resolutionButton
@onready var quit: Button = $MainMenu/GridContainer/Quit
@onready var profile: Button = $Profile
@export var level_scenes: Dictionary[String, PackedScene]

#MainMenuOnStart
func _ready() -> void:
	_close_menus()
	options_button.pressed.connect(_on_options_button_pressed)
	LevelSelect.pressed.connect(_on_Level_Select_pressed)
	quit.pressed.connect(_on_quit_pressed)
	
	volume_slider.value_changed.connect(_on_volume_changed)
	_on_volume_changed(volume_slider.value)
	mute.toggled.connect(_on_mute_toggled)
	resolution.item_selected.connect(_on_resolution_selected)
	_setup_level_buttons()

#VisibilityandYou
func _open_menu(menu: Control) -> void:
		var opening := not menu.visible
		options.visible = false
		levels.visible = false
		menu.visible = false
		menu.visible = opening
		_update_profile()
		
func _setup_level_buttons() -> void:
	for node in levels.find_children("*", "Button", true, false):
		var b := node as Button
		var key := str(b.name)
		if level_scenes.has(key) and level_scenes[key] != null:
			b.pressed.connect(_start_level.bind(level_scenes[key]))
		else:
			b.disabled = true

func _start_level(scene: PackedScene) -> void:
	get_tree().change_scene_to_packed(scene)

func _close_menus() -> void:
	options.visible = false
	levels.visible = false
	_update_profile()
	
func _update_profile() -> void:
	profile.visible = not (options.visible or levels.visible)

func _on_options_button_pressed() -> void: 
	_open_menu(options)
	
func _on_Level_Select_pressed() -> void:
	_open_menu(levels)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and (options.visible or levels.visible):
		_close_menus()
		get_viewport().set_input_as_handled()

#Options Menu Buttons
func _on_volume_changed(value: float) -> void:
	var linear := value / volume_slider.max_value
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), linear_to_db(linear))
	volume_label.text = "%d%%" % roundi(linear * 100)

func _on_mute_toggled(toggled_on: bool) -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), toggled_on)
	
func _on_resolution_selected(index: int) -> void:
	print("resolution changed: ", index)
	var resolutions:= [
		Vector2i(640, 480),
		Vector2i(1280, 720),
		Vector2i(1280, 800),
		Vector2i(1280, 960),
		Vector2i(1366, 768),
		Vector2i(1440, 900),
		Vector2i(1600, 900),
		Vector2i(1680, 1050),
		Vector2i(1920, 1080),
		Vector2i(1792, 1344),
		Vector2i(1856, 1392),
		Vector2i(2048, 1152),
		Vector2i(2560, 1440)
	]
	get_window().size = resolutions[index]
	
#Quit
func _on_quit_pressed() -> void:
	get_tree().quit()

#profile
