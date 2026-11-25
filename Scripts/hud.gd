extends CanvasLayer

signal start_wave_pressed
signal auto_start_toggled(enabled: bool)
signal upgrade_pressed(tower)
signal sell_pressed(tower)
signal build_requested(key: String)

var cash := 0
var current_tower: Node = null

@onready var enemies_box: Control = $UI/WaveInformation/HBoxWaves/EnemiesInWave

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	%WaveStart.pressed.connect(func(): start_wave_pressed.emit())
	%Autowave.toggled.connect(func(on): auto_start_toggled.emit(on))
	%UpgradeButton.pressed.connect(_on_upgrade_pressed)
	%Sell.pressed.connect(_on_sell_pressed)
	for grid in [%GridTowers, %GridBuffs]:
		for b in grid.get_children():
			b.pressed.connect(func(): build_requested.emit(b.name.to_lower()))
	clear_tower()

#stats
func update_wave(wave: int, total: int) -> void:
	%Wave.text = "Wave: %d / %d" % [wave, total]

func update_player(new_cash: int, sp: int, lives: int) -> void:
	cash = new_cash
	%Cash.text = "Cash: %d" % cash
	%SP.text = "SP: %d" % sp
	%Health.text = "Health: %d" % lives
	_refresh_upgrade_button()

func update_interest(rate: float) -> void:
	%Interest.text = "Interest: %.1f%%" % (rate * 100.0)

func set_button_enabled(enabled: bool) -> void:
	%WaveStart.disabled = not enabled 

#for Tutorial
func set_build_enabled(towers: bool, buffs: bool) -> void:
	for b in %GridTowers.get_children():
		b.disabled = not towers
	for b in %GridBuffs.get_children():
		b.disabled = not buffs 

#nextwave
func show_next_wave(next_wave: int, groups: Array) -> void:
	%Waves.text = "Next: Wave %d" % next_wave
	for c in enemies_box.get_children():
		c.queue_free()
	for g in groups:
		var row := HBoxContainer.new()
		var icon := TextureRect.new()
		icon.texture = g["icon"]
		icon.custom_minimum_size = Vector2(32, 32)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var count := Label.new()
		count.text = "x%d" % g["count"]
		row.add_child(icon)
		row.add_child(count)
		enemies_box.add_child(row)

#towertime
func show_tower(tower: Node) -> void:
	current_tower = tower
	%TowerName.text = tower.tower_name
	%TowerLevel.text = "Level %d / %d" % [tower.lvl, tower.max_level]
	%Stats.text = tower.get_stats_text()
	%Sell.text = "Sell ($%d)" % tower.get_sell_value()
	%TowerDetails.visible = true
	_refresh_upgrade_button()
	
func clear_tower() -> void:
	current_tower = null
	%TowerName.text = "<Tower Name>"
	%TowerDetails.visible = false
	
func _refresh_upgrade_button() -> void:
	if current_tower == null:
		return
	if not is_instance_valid(current_tower):
		clear_tower()
		return
	if current_tower.lvl >= current_tower.max_level:
		%UpgradeButton.text = "MAX"
		%UpgradeButton.disabled = true
	else:
		var cost: int = current_tower.get_upgrade_cost()
		%UpgradeButton.text = "Upgrade ($%d)" % cost
		%UpgradeButton.disabled = cash < cost

func _on_upgrade_pressed() -> void:
	if is_instance_valid(current_tower):
		upgrade_pressed.emit(current_tower)

func _on_sell_pressed() -> void:
	if is_instance_valid(current_tower):
		sell_pressed.emit(current_tower)
