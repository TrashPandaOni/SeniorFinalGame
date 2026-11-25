extends Control

const ALWAYS_OPEN := ["tutoriallevel"]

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
@onready var profiles_menu: ProfileMenu = $profiles

@export var level_scenes: Dictionary[String, PackedScene]

var level_buttons: Array[Button] = []
var lookup := {}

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
	
	profile.pressed.connect(func(): _open_menu(profiles_menu))
	profiles_menu.profile_changed.connect(_on_profile_changed)
	_update_profile_label()

#VisibilityandYou
func _open_menu(menu: Control) -> void:
		var opening := not menu.visible
		options.visible = false
		levels.visible = false
		profiles_menu.visible = false
		menu.visible = false
		menu.visible = opening
		_update_profile()
		
func _setup_level_buttons() -> void:
	for k in level_scenes:
		lookup[str(k).to_lower()] = level_scenes[k]
	for node in levels.find_children("*", "Button", true, false):
		var b := node as Button
		level_buttons.append(b)
		var scene: PackedScene = lookup.get(str(b.name).to_lower())
		if scene != null:
			b.pressed.connect(_start_level.bind(scene))
	_refresh_level_locks()

func _start_level(scene: PackedScene) -> void:
	get_tree().change_scene_to_packed(scene)

func _refresh_level_locks() -> void:
	var previous_done := true
	for b in level_buttons:
		var key := str(b.name).to_lower()
		var open := true
		if key not in ALWAYS_OPEN:
			open = previous_done or Profiles.is_debug()
			previous_done = Profiles.is_completed(key)
		b.disabled = not (open and lookup.get(key) != null)
		b.tooltip_text = "" if open else "Beat the previous level to unlock"

func _close_menus() -> void:
	options.visible = false
	levels.visible = false
	profiles_menu.visible = false
	_update_profile()
	
func _update_profile() -> void:
	profile.visible = not (options.visible or levels.visible or profiles_menu.visible)

func _on_options_button_pressed() -> void: 
	_open_menu(options)
	
func _on_Level_Select_pressed() -> void:
	_open_menu(levels)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and (options.visible or levels.visible or profiles_menu.visible):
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
func _update_profile_label() -> void:
	profile.text = "Profile: " + Profiles.current

func _on_profile_changed() -> void:
	_update_profile_label()
	_refresh_level_locks()
