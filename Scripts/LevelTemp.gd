extends Node2D

@export var enemy_scene: PackedScene
@export var Special_enemy_scene: PackedScene
@export var enemy_icon: Texture2D
@export var special_icon: Texture2D
@export var tower_scenes: Dictionary[String, PackedScene]

@export var total_waves := 20
@export var base_enemies := 10
@export var enemies_growth := 0.5
@export var health_growth := 1.15
@export var special_every := 5
@export var special_start := 5
@export var starting_lives := 20
@export var starting_cash := 200

var wave := 0
var wave_size := 0
var spawned := 0
var wave_active := false
var auto_start := false
var endless := false
var cash := 0
var sp := 0
var lives := 0

var placing: PackedScene = null
var ghost: Node2D = null
var occupied := {}

func _ready() -> void:
	lives = starting_lives
	cash = starting_cash
	
	$HUD.start_wave_pressed.connect(start_wave)
	$HUD.auto_start_toggled.connect(_on_auto_start_toggled)
	$HUD.upgrade_pressed.connect(_on_upgrade_pressed)
	$HUD.build_requested.connect(_on_build_requested)
	$SpawnTimer.timeout.connect(spawn_enemy)
	
	$HUD.update_player(cash, sp, lives)
	$HUD.update_wave(wave, total_waves)
	update_wave_preview()
	
#wave
func get_wave_size(w: int) -> int:
	return base_enemies + int(w * enemies_growth)

func is_special_wave(w: int) -> bool:
	return w >= special_start and w % special_every == 0

func update_wave_preview() -> void:
	var next := wave + 1 
	var size := get_wave_size(next)
	var groups: Array = []
	if Special_enemy_scene and is_special_wave(next):
		groups.append({"icon": special_icon, "count": 1})	
		size -= 1
	groups.append({"icon": enemy_icon, "count": size})
	$HUD.show_next_wave(next, groups)

#flow
func _on_auto_start_toggled(enabled: bool) -> void:
	auto_start = enabled
	if enabled and not wave_active:
		start_wave()
		
func start_wave() -> void:
	if wave_active:
		return
	wave_active = true
	wave += 1
	wave_size = get_wave_size(wave)
	spawned = 0
	$HUD.set_button_enabled(false)
	$HUD.update_wave(wave, total_waves)
	update_wave_preview()
	$SpawnTimer.start()

func spawn_enemy() -> void:
	var scene := enemy_scene
	if Special_enemy_scene and is_special_wave(wave) and spawned == wave_size - 1:
		scene = Special_enemy_scene
	var enemy = scene.instantiate()
	enemy.path = $Path2D
	enemy.max_hp = roundi(enemy.max_hp * pow(health_growth, wave - 1))
	enemy.add_to_group("enemies")
	enemy.died.connect(_on_enemy_died)
	enemy.escaped.connect(_on_enemy_escaped)
	enemy.tree_exited.connect(_check_wave_end, CONNECT_DEFERRED)
	add_child(enemy)
	
	spawned += 1
	if spawned >= wave_size:
		$SpawnTimer.stop()
		
func _check_wave_end() -> void:
	if not is_inside_tree():
		return
	if not wave_active:
		return
	if not wave_active:
		return
	if spawned < wave_size:
		return
	if not get_tree().get_nodes_in_group("enemies").is_empty():
		return
	end_wave()
	
func end_wave() -> void:
	await get_tree().create_timer(2.0, false).timeout
	wave_active = false
	if wave >= total_waves and not endless:
		level_won()
		return
	$HUD.set_button_enabled(true)
	if auto_start:
		start_wave()

func level_won() -> void:
	pass
	
func start_endless() -> void:
	endless = true
	$HUD.set_button_enabled(true)

func game_over() -> void:
	$SpawnTimer.stop()

#econ/lives
func _on_enemy_died(gold_reward: int, sp_reward: int) -> void:
	cash += gold_reward
	sp += sp_reward
	$HUD.update_player(cash, sp, lives)

func _on_enemy_escaped() -> void:
	lives -= 1
	$HUD.update_player(cash, sp, lives)
	if lives <= 0:
		game_over()

#towerUpgrades
func _on_upgrade_pressed(tower: Node) -> void:
	if tower.lvl >= tower.max_level:
		return
	var cost: int = tower.get_upgrade_cost()
	if cash < cost:
		return
	cash -= cost
	tower.level_up()
	$HUD.update_player(cash, sp, lives)
	$HUD.show_tower(tower)

#TowerPlacement
func _on_build_requested(key: String) -> void:
	#Below is debug code to see if the tower is called
	#print("build requested: ", key, " | In dictotionary: ", tower_scenes.has(key))
	cancel_placing()
	placing = tower_scenes.get(key)
	if placing == null:
		return
	ghost = placing.instantiate()
	ghost.preview = true
	add_child(ghost)
	ghost.show_range = true
	
func _process(_delta: float) -> void:
	if ghost == null:
		return
	var cell := _mouse_cell()
	ghost.global_position = $WallLayer.to_global($WallLayer.map_to_local(cell))
	if can_place(cell):
		ghost.modulate = Color(0.6, 1.0, 0.6, 0.75)
	else: 
		ghost.modulate = Color(1.0, 0.5, 0.5, 0.75)
		
func _mouse_cell() -> Vector2i:
	return $WallLayer.local_to_map($WallLayer.to_local(get_global_mouse_position()))
	
func can_place(cell: Vector2i) -> bool:
	if $WallLayer.get_cell_source_id(cell) == -1:
		return false
	return not occupied.has(cell)
	
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if placing != null:
			cancel_placing()
		else:
			$PauseMenu.pause()
		return
	if placing == null:
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			place_tower(_mouse_cell())
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			cancel_placing()

func cancel_placing() -> void:
	placing = null
	if ghost != null:
		ghost.queue_free()
		ghost = null

func place_tower(cell: Vector2i) -> void:
	if not can_place(cell):
		return
	var tower = placing.instantiate()
	if cash < tower.cost:
		tower.free()
		return
	cash -= tower.cost
	tower.global_position = $WallLayer.to_global($WallLayer.map_to_local(cell))
	add_child(tower)
	occupied[cell] = tower
	tower.tree_exited.connect(func(): occupied.erase(cell))
	tower.selected.connect($HUD.show_tower)
	$HUD.update_player(cash, sp, lives)
	cancel_placing()
