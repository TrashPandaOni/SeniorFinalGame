class_name  BuffTower
extends Node2D

signal selected(tower)

const TILE := 64

@export var tower_name := ""
@export var cost := 1
@export var dmg_bonus := 5
@export var range_bonus := 0
@export var link_tiles := 4
@export var max_links := 0
@export var line_color := Color(0.65, 0.65, 0.65, 1.0)

#no levels, will read as max
var lvl := 1
var max_level := 1

var preview := false
var linked: Array = []
var show_range := false:
	set(value):
		show_range = value
		queue_redraw()

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	if preview:
		$ClickArea.input_pickable = false
		return
	$ClickArea.input_event.connect(_on_click)
	add_to_group("buff_towers")
	refresh_links()

func _process(_delta: float) -> void:
	if preview:
		return
	var before := linked.size()
	linked = linked.filter(func(t): return is_instance_valid(t) and not t.is_queued_for_deletion())
	if linked.size() != before:
		refresh_links()

func _exit_tree() -> void:
	for t in linked:
		if is_instance_valid(t):
			t.remove_buff(self)

func refresh_links() -> void:
	if preview:
		return
	var reach := link_tiles * TILE + 1.0
	var candidates: Array = []
	for t in get_tree().get_nodes_in_group("attack_towers"):
		if not is_instance_valid(t) or t.is_queued_for_deletion():
			continue
		var d := global_position.distance_to(t.global_position)
		if d <= reach:
			candidates.append([d, t])
	candidates.sort_custom(func(a, b): return a[0] < b[0])
	
	var wanted: Array = []
	for c in candidates:
		if max_links > 0 and wanted.size() >= max_links:
			break
		wanted.append(c[1])
	
	for t in linked:
		if is_instance_valid(t) and t not in wanted:
			t.remove_buff(self)
	for t in wanted:
		if t not in linked:
			t.add_buff(self, dmg_bonus, range_bonus)
	linked = wanted
	queue_redraw()

func _draw() -> void:
	if show_range:
		var r := link_tiles * TILE
		draw_circle(Vector2.ZERO, r, Color(1, 1, 1, 0.08))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 64, Color(1, 1, 1, 0.4), 2.0)
	for t in linked:
		if is_instance_valid(t):
			draw_line(Vector2.ZERO, to_local(t.global_position), line_color, 3.0)

func _on_click(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		selected.emit(self)

#hud stuff
func get_upgrade_cost() -> int:
	return 0

func level_up() -> void:
	pass

func get_sell_value() -> int:
	return 0

func get_stats_text() -> String:
	var lines := PackedStringArray()
	if dmg_bonus != 0:
		lines.append("Damage: +%d" % dmg_bonus)
	if range_bonus != 0:
		lines.append("Range: +%d" % range_bonus)
	lines.append("Links: %d / %s" % [linked.size(), str(max_links) if max_links > 0 else "any"])
	return "\n".join(lines)
