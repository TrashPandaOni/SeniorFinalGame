extends CanvasLayer

@onready var level: Node = get_parent()
@onready var hud: Node = level.get_node("HUD")

var steps := [
	{"text": "First Tower Defense game? Enemies walk along the road. You can build towers on any of the walls with the cyan outline.", "wait": "next"},
	{"text": "Each Tower cost Cash. Start simple by selecting the Basic tower on the right side of the hud", "wait": "build", "unlock": "towers", "point": "%GridTowers/Basic"},
	{"text": "Now put that near the road. Green means it can be placed, and the circle around it shows range. Right-click cancels.", "wait": "placed"},
	{"text": "Alright, now let's send out the first wave.", "wait": "start", "unlock": "start", "point": "%WaveStart"},
	{"text": "If an enemy reaches the end you lose health. Killing them rewards cash.", "wait": "cleared_wave", "n": 1},
	{"text": "Click on your tower to view it's stats", "wait": "clicked"},
	{"text": "Notice the upgrade button? You can upgrade any tower 10 times giving it more damage, range, and rate of fire.", "wait": "upgrade", "point": "%UpgradeButton"},
	{"text": "Selling the tower will always give you half of what you have invested into it", "wait": "next"},
	{"text": "Waves will always increment. There will always be more enemies, and they will always have more health. Always add more towers to rows to make sure you do not get overwhelmed.", "wait": "next"},
	{"text": "if you are feeling confident, you can click that autowave button", "wait": "next", "point": "%Autowave"},
	{"when": "wave", "n": 5, "text": "every 5th wave, a special enemy spawns. They drop SP on kill, so don't let them escape.", "wait": "cleared_wave"},
	{"text": "SP lets you buy buffs. Click on Damage buff.", "wait": "build_damage", "unlock": "buffs", "give_sp": 1, "point": "%GridBuffs/Damage"},
	{"text": "Damage and Range work like towers. But instead give a flat buff to towers up to 4 tiles away from it.", "wait": "placed"},
	{"text": "A line shows which tower gains the buff. Wealth on the other hand is not a tower, it's a flat buff to how much money you make. Finish the remaining waves to complete the tutorial.", "wait": "next"},
]

func _ready() -> void:
	%Highlight.hide()
	hud.set_button_enabled(false)
	hud.set_build_enabled(false, false)
	var tw := create_tween().set_loops()
	tw.tween_property(%Highlight, "modulate:a", 0.3, 0.5)
	tw.tween_property(%Highlight, "modulate:a", 1.0, 0.5)
	_run()

func _run() -> void:
	for step in steps:
		if step.has("when"):
			%Box.hide()
			%Highlight.hide()
			await _wait(step["when"], step.get("n", 0))
			%Box.show()
		%Message.text = step["text"]
		%NextButton.visible = step["wait"] == "next"
		_apply_unlock(step.get("unlock",""))
		if step.has("give_sp"):
			level.sp = maxi(level.sp, step["give_sp"])
			hud.update_player(level.cash, level.sp, level.lives)
		_point_at(step.get("point", ""))
		await _wait(step["wait"], step.get("n", 0))
	_finish()

func _wait(kind: String, n := 0) -> void:
	match kind:
		"next":
			await %NextButton.pressed
		"build":
			await hud.build_requested
		"build_damage":
			while true:
				var key: String = await hud.build_requested
				if key == 'damage':
					break
		"placed":
			await level.tower_placed
		"clicked":
			await level.tower_clicked
		"upgrade":
			await hud.upgrade_pressed
		"wave":
			while level.wave < n:
				await level.wave_started
		"cleared_wave":
			while not (level.wave >= n and not level.wave_active):
				await level.wave_cleared

func _apply_unlock(what: String) -> void:
	match what:
		"towers": hud.set_build_enabled(true, false)
		"start": hud.set_button_enabled(true)
		"buffs": hud.set_build_enabled(true, true)

func _point_at(path: String) -> void:
	var c: Control = hud.get_node_or_null(path) if path != "" else null
	if c == null:
		%Highlight.hide()
		return
	%Highlight.global_position = c.global_position - Vector2(4, 4)
	%Highlight.size = c.size + Vector2(8, 8)
	%Highlight.show()

func _finish() -> void:
	%Highlight.hide()
	%Box.hide()
