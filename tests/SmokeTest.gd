extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var scene_resource: PackedScene = load("res://scenes/Main.tscn")
	if scene_resource == null:
		_fail("Main scene did not load")
		return

	var scene: Node = scene_resource.instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame

	_assert(InputMap.has_action("move_up"), "move_up action exists")
	_assert(InputMap.has_action("dash"), "dash action exists")
	_assert(InputMap.has_action("ultimate"), "ultimate action exists")
	_assert(_has_middle_mouse_ultimate(), "middle mouse ultimate binding exists")
	_assert(scene.enemies.size() == 90, "enemy pool size")
	_assert(scene.bullets.size() == 70, "bullet pool size")
	_assert(scene.hud != null, "hud is built")
	_assert(scene.player_frames["front"].size() > 0, "front player frames loaded")

	scene._spawn_enemy(1.0)
	_assert(scene._first_inactive_enemy() != null, "enemy pool still has inactive entries")
	var enemy = scene.enemies[0]
	enemy.spawn_at(Vector2.ZERO, 1.0, "tank")
	_assert(enemy.kind == "tank", "enemy kind can be configured")
	_assert(enemy.radius > 16.0, "tank enemy uses larger radius")

	scene._gain_xp(scene.xp_to_next_level)
	_assert(scene.player_level == 2, "xp gain increases level")
	_assert(scene.upgrade_pending == true, "level-up upgrade offer appears")
	_assert(scene.upgrade_options.size() == 3, "level-up upgrade offer has three choices")
	scene.upgrade_options.clear()
	scene.upgrade_options.append({
		"id": "gatling_damage",
		"name": "테스트 강화",
		"description": "테스트"
	})
	var previous_damage: float = scene.bullet_damage
	scene._apply_upgrade(0)
	_assert(scene.upgrade_pending == false, "upgrade selection closes")
	_assert(scene.bullet_damage > previous_damage, "upgrade changes weapon data")
	_assert(scene._xp_for_enemy(enemy) == 10, "enemy kind maps to xp reward")

	scene.ultimate_charge = 100.0
	scene._fire_ultimate()
	_assert(scene.ultimate_charge == 0.0, "ultimate consumes charge")

	scene._end_game(false)
	_assert(scene.game_over == true, "game over flag set")
	scene._restart()
	_assert(scene.game_over == false, "restart clears game over")
	_assert(scene.player_hp == scene.HP_MAX, "restart restores HP")
	_assert(scene.player_level == 1, "restart resets level")
	_assert(scene.player_xp == 0, "restart resets xp")

	for key in scene.player_frames.keys():
		scene.player_frames[key].clear()
	root.remove_child(scene)
	scene.queue_free()
	await process_frame
	await process_frame

	print("SmokeTest passed")
	quit(0)

func _assert(condition: bool, message: String) -> void:
	if not condition:
		_fail(message)

func _has_middle_mouse_ultimate() -> bool:
	for event in InputMap.action_get_events("ultimate"):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_MIDDLE:
			return true
	return false

func _fail(message: String) -> void:
	push_error("SmokeTest failed: " + message)
	quit(1)
