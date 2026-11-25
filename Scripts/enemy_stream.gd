class_name EnemyStream
extends Resource

@export var scene: PackedScene
@export var icon: Texture2D #shows next wave preview
@export var first_wave := 1
@export var every_n_waves := 1 # 1 = every wave, 5 = every 5th from first wave 
@export var base_count := 10
@export var count_growth := 0.5 #enemy increase per wave
@export var max_count := 0 #0 = no cap
@export var interval := 1.0 # seconds between spawns
@export var start_delay := 0.0 #seconds after wave starts
@export var health_growth := 1.15 # per-wave health multi
@export var path_index := -1 # -1 = alt between tracks, 0 = first track, 
							 # 1 = second track

func count_for_wave(w: int) -> int:
	if w < first_wave or (w - first_wave) % maxi(every_n_waves, 1) != 0:
		return 0
	var n := base_count + int((w - first_wave) * count_growth)
	return mini(n, max_count) if max_count > 0 else n 
