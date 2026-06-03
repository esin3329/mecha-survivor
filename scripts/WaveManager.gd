class_name WaveManager
extends RefCounted

const WAVE_LENGTH := 15.0

func get_spawn_plan(elapsed: float) -> Dictionary:
	var wave_index := int(elapsed / WAVE_LENGTH)
	var strength := 1.0 + elapsed / 28.0
	var interval := maxf(0.2, 0.78 - wave_index * 0.08 - elapsed * 0.003)
	var count := 1
	if elapsed >= 30.0:
		count = 2
	if elapsed >= 52.0:
		count = 3
	return {
		"strength": strength,
		"interval": interval,
		"count": count
	}

func pick_enemy_kind(elapsed: float) -> String:
	var roll := randf()
	if elapsed >= 52.0 and roll < 0.22:
		return "tank"
	if elapsed >= 30.0 and roll < 0.34:
		return "tank"
	if elapsed >= 15.0 and roll < 0.46:
		return "scout"
	return "assault"
