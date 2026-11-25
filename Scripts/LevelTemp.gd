extends Node2D

signal tower_placed(tower)
signal tower_clicked(tower)
signal wave_started(n: int)
signal wave_cleared

@export var tower_scenes: Dictionary[String, PackedScene]
@export var streams: Array[EnemyStream] = []

@export var total_waves := 20
@export var starting_lives := 20
@export var starting_cash := 200
@export var starting_interest := 0.01
@export var wealth_step := 0.01
@export var wealth_cost := 1
@export var allow_endless := true
@export var level_id = ""

const GRID := 64.0

var wave := 0
var wave_active := false
var auto_start := false
var endless := false
var cash := 0
var sp := 0
var lives := 0
var game_ended := false
var interest := 0.0
var cash_fraction := 0.0
var paths: Array[Path2D] =[]
var path_counter := 0
var pending := 0

var placing: PackedScene = null
var ghost: Node2D = null
var occupied := {}

func _ready() -> void:
	lives = starting_lives
	cash = starting_cash
	interest = starting_interest
	
	for c in get_children():
		if c is Path2D:
			paths.append(c)
	
	$HUD.start_wave_pressed.connect(start_wave)
	$HUD.auto_start_toggled.connect(_on_auto_start_toggled)
	$HUD.upgrade_pressed.connect(_on_upgrade_pressed)
	$HUD.sell_pressed.connect(_on_sell_pressed)
	$HUD.build_requested.connect(_on_build_requested)
	$HUD.update_interest(interest)
	$EndScreen.endless_chosen.connect(start_endless)
	
	$HUD.update_player(cash, sp, lives)
	$HUD.update_wave(wave, total_waves)
	update_wave_preview()

#wave
func update_wave_preview() -> void:
	var next := wave + 1 
	var groups: Array = []
	for s in streams:
		var n := s.count_for_wave(next)
		if n > 0:
			groups.append({"icon": s.icon, "count": n})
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
	wave_started.emit(wave)
	pending = 0
	for s in streams:
		pending += s.count_for_wave(wave)
	$HUD.set_button_enabled(false)
	$HUD.update_wave(wave, total_waves)
	update_wave_preview()
	for s in streams:
		var n := s.count_for_wave(wave)
		if n > 0:
			_run_streams(s, n)
		if pending == 0:
			end_wave()

func _run_streams(s: EnemyStream, count: int) -> void:
	if s.start_delay > 0.0:
		await get_tree().create_timer(s.start_delay, false).timeout
	for i in count:
		if not is_inside_tree() or game_ended:
			return
		spawn_enemy(s)
		await get_tree().create_timer(s.interval, false).timeout

func spawn_enemy(s: EnemyStream) -> void:
	var p: Path2D
	if s.path_index >= 0 and s.path_index < paths.size():
		p = paths[s.path_index]
	else:
		p = paths[path_counter % paths.size()]
		path_counter += 1
	
	var enemy = s.scene.instantiate()
	enemy.path = p
	enemy.max_hp = roundi(enemy.max_hp * pow(s.health_growth, wave - 1))
	enemy.add_to_group("enemies")
	enemy.died.connect(_on_enemy_died)
	enemy.escaped.connect(_on_enemy_escaped)
	enemy.tree_exited.connect(_check_wave_end, CONNECT_DEFERRED)
	add_child(enemy)
	pending -= 1

func _check_wave_end() -> void:
	if not is_inside_tree():
		return
	if not wave_active:
		return
	if pending > 0:
		return
	if not get_tree().get_nodes_in_group("enemies").is_empty():
		return
	end_wave()

func end_wave() -> void:
	await get_tree().create_timer(2.0, false).timeout
	wave_active = false
	wave_cleared.emit()
	if wave >= total_waves and not endless:
		level_won()
		return
	$HUD.set_button_enabled(true)
	if auto_start:
		start_wave()

func level_won() -> void:
	Profiles.complete_level(level_id)
	$EndScreen.show_win(allow_endless)

func start_endless() -> void:
	endless = true
	$HUD.set_button_enabled(true)

func game_over() -> void:
	game_ended = true
	$EndScreen.show_lose()

#econ/lives
func _on_enemy_died(gold_reward: int, sp_reward: int) -> void:
	var gain := gold_reward * (1.0 + interest) + cash_fraction
	var whole := int(gain)
	cash_fraction = gain - whole
	cash += whole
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
	if key == "wealth":
		buy_wealth()
		return
	cancel_placing()
	placing = tower_scenes.get(key)
	if placing == null:
		return
	ghost = placing.instantiate()
	ghost.preview = true
	add_child(ghost)
	ghost.show_range = true

func buy_wealth() -> void:
	if sp < wealth_cost:
		return
	sp -= wealth_cost
	interest += wealth_step
	$HUD.update_player(cash, sp, lives)
	$HUD.update_interest(interest)

func _process(_delta: float) -> void:
	if ghost == null:
		return
	var cell := _mouse_cell()
	ghost.global_position = _cell_center(cell)
	if can_place(cell):
		ghost.modulate = Color(0.6, 1.0, 0.6, 0.75)
	else: 
		ghost.modulate = Color(1.0, 0.5, 0.5, 0.75)

func _mouse_cell() -> Vector2i:
	return Vector2i((get_global_mouse_position() / GRID).floor()) 

func _cell_center(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * GRID 

func _has_wall(cell: Vector2i) -> bool:
	var per := GRID / float($WallLayer.tile_set.tile_size.x)
	var first: Vector2i = $WallLayer.local_to_map(($WallLayer.to_local(Vector2(cell) * GRID)))
	for x in per:
		for y in per:
			@warning_ignore("integer_division", "narrowing_conversion")
			if $WallLayer.get_cell_source_id(first + Vector2i(x, y)) != -1:
				return true
	return false

func can_place(cell: Vector2i) -> bool:
	return _has_wall(cell) and not occupied.has(cell)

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
	tower.add_to_group("towers")
	
	var uses_sp: bool = tower is BuffTower
	if (sp if uses_sp else cash) < tower.cost:
		tower.free()
		return
	if uses_sp:
		sp -= tower.cost
	else: 
		cash -= tower.cost
	
	tower.global_position = _cell_center(cell)
	add_child(tower)
	occupied[cell] = tower
	tower.tree_exited.connect(func(): occupied.erase(cell))
	tower.selected.connect($HUD.show_tower)
	$HUD.update_player(cash, sp, lives)
	cancel_placing()
	
	tower.selected.connect(func(t): tower_clicked.emit(t))
	tower_placed.emit(tower)

#Tower Sell
func _on_sell_pressed(tower: Node) -> void:
	if not is_instance_valid(tower):
		return
	cash += tower.get_sell_value()
	$HUD.clear_tower()
	tower.queue_free()
	$HUD.update_player(cash, sp, lives)
