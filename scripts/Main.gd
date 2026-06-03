extends Node2D

const VIEW_SIZE := Vector2(1280, 720)
const GAME_DURATION := 60.0
const ENEMY_POOL_SIZE := 90
const BULLET_POOL_SIZE := 70
const ENEMY_CONTACT_DAMAGE := 10
const HP_MAX := 100
const DASH_COOLDOWN := 1.3

const COL_BG := Color(0.025, 0.035, 0.042)
const COL_GRID := Color(0.12, 0.19, 0.2, 0.38)
const COL_CYAN := Color(0.16, 0.78, 0.92)
const COL_CYAN_DIM := Color(0.08, 0.38, 0.48)
const COL_AMBER := Color(1.0, 0.68, 0.18)
const COL_ARMOR := Color(0.18, 0.28, 0.32)
const COL_ARMOR_DARK := Color(0.06, 0.09, 0.11)
const COL_WARNING := Color(1.0, 0.22, 0.13)

const TEX_MUZZLE: Texture2D = preload("res://addons/kenney_particle_pack/muzzle_04.png")
const TEX_SPARK: Texture2D = preload("res://addons/kenney_particle_pack/spark_04.png")
const TEX_SMOKE: Texture2D = preload("res://addons/kenney_particle_pack/smoke_07.png")
const TEX_FLARE: Texture2D = preload("res://addons/kenney_particle_pack/flare_01.png")

const AUDIO_GATLING: AudioStream = preload("res://addons/kenney_ui_audio/click5.wav")
const AUDIO_DASH: AudioStream = preload("res://addons/kenney_ui_audio/switch22.wav")
const AUDIO_HIT: AudioStream = preload("res://addons/kenney_ui_audio/switch3.wav")
const AUDIO_DESTROY: AudioStream = preload("res://addons/kenney_ui_audio/switch37.wav")
const AUDIO_CORE: AudioStream = preload("res://addons/kenney_ui_audio/switch33.wav")

const PLAYER_SPRITE_ROOT := "res://assets/mecha_unit_xf01/player"
const PLAYER_ANIM_FPS := 9.0
const EnemyScript := preload("res://scripts/Enemy.gd")
const BulletScript := preload("res://scripts/Bullet.gd")
const HudScript := preload("res://scripts/Hud.gd")
const WaveManagerScript := preload("res://scripts/WaveManager.gd")

const UPGRADE_RESOURCES := [
	preload("res://resources/upgrades/gauss_damage.tres"),
	preload("res://resources/upgrades/fire_rate.tres"),
	preload("res://resources/upgrades/pulse_field.tres"),
	preload("res://resources/upgrades/composite_armor.tres"),
	preload("res://resources/upgrades/core_overcharge.tres")
]

const HEAT_MAX := 100.0
const HEAT_COOL_RATE := 26.0
const HEAT_FIRE_GAIN := 3.0
const HEAT_DASH_GAIN := 18.0
const HEAT_CORE_GAIN := 28.0
const OVERDRIVE_DURATION := 3.0
const COOLING_DURATION := 1.4

var player_position := VIEW_SIZE * 0.5
var player_velocity := Vector2.ZERO
var player_direction := Vector2.RIGHT
var player_anim_time := 0.0
var player_hp := HP_MAX
var kills := 0
var elapsed := 0.0
var dash_timer := 0.0
var dash_cooldown := 0.0
var invulnerable_timer := 0.0
var ultimate_charge := 0.0
var ultimate_flash := 0.0
var game_over := false
var victory := false
var upgrade_pending := false
var upgrade_options: Array[Dictionary] = []
var player_level := 1
var player_xp := 0
var xp_to_next_level := 8

var spawn_timer := 0.0
var target_refresh_timer := 0.0
var pulse_timer := 0.0
var gatling_timer := 0.0
var contact_damage_timer := 0.0
var nearest_enemy = null
var scan_sweep := 0.0
var bullet_damage := 8.0
var gatling_interval := 0.13
var pulse_damage := 12.0
var pulse_range := 155.0
var core_damage := 45.0
var heat := 0.0
var overdrive_timer := 0.0
var cooling_timer := 0.0

var enemies: Array = []
var bullets: Array = []
var effects: Array[Dictionary] = []
var hud
var wave_manager
var gatling_audio: AudioStreamPlayer
var dash_audio: AudioStreamPlayer
var hit_audio: AudioStreamPlayer
var destroy_audio: AudioStreamPlayer
var core_audio: AudioStreamPlayer
var core_ready_announced := false
var player_frames := {
	"front": [],
	"side": [],
	"back": []
}

func _ready() -> void:
	randomize()
	_load_player_frames()
	_ensure_input_map()
	_build_world()
	_build_hud()
	wave_manager = WaveManagerScript.new()
	_build_audio()
	_build_pools()
	set_process(true)

func _ensure_input_map() -> void:
	_bind_keys("move_up", [KEY_W, KEY_UP])
	_bind_keys("move_down", [KEY_S, KEY_DOWN])
	_bind_keys("move_left", [KEY_A, KEY_LEFT])
	_bind_keys("move_right", [KEY_D, KEY_RIGHT])
	_bind_keys("dash", [KEY_SPACE])
	_bind_keys("ultimate", [KEY_SHIFT])
	_bind_mouse_buttons("ultimate", [MOUSE_BUTTON_MIDDLE])
	_bind_keys("restart", [KEY_R])

func _bind_keys(action: StringName, keycodes: Array[int]) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	if not InputMap.action_get_events(action).is_empty():
		return
	for keycode in keycodes:
		var event := InputEventKey.new()
		event.keycode = keycode
		event.physical_keycode = keycode
		InputMap.action_add_event(action, event)

func _bind_mouse_buttons(action: StringName, buttons: Array[int]) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	for button in buttons:
		var exists := false
		for event in InputMap.action_get_events(action):
			if event is InputEventMouseButton and event.button_index == button:
				exists = true
				break
		if exists:
			continue
		var mouse_event := InputEventMouseButton.new()
		mouse_event.button_index = button
		InputMap.action_add_event(action, mouse_event)

func _process(delta: float) -> void:
	if game_over:
		if Input.is_action_just_pressed("restart"):
			_restart()
		return
	if upgrade_pending:
		_update_upgrade_input()
		return

	_update_timers(delta)
	_update_player(delta)
	_update_spawning(delta)
	_update_enemies(delta)
	_update_targeting(delta)
	_update_weapons(delta)
	_update_bullets(delta)
	_update_contact_damage(delta)
	_update_goal_state()
	_update_effects(delta)
	_update_hud()
	queue_redraw()

func _build_world() -> void:
	var background := ColorRect.new()
	background.color = COL_BG
	background.size = VIEW_SIZE
	background.z_index = -100
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	move_child(background, 0)

func _build_hud() -> void:
	hud = HudScript.new()
	add_child(hud)

func _build_audio() -> void:
	gatling_audio = _make_audio_player(AUDIO_GATLING, -18.0)
	dash_audio = _make_audio_player(AUDIO_DASH, -8.0)
	hit_audio = _make_audio_player(AUDIO_HIT, -16.0)
	destroy_audio = _make_audio_player(AUDIO_DESTROY, -9.0)
	core_audio = _make_audio_player(AUDIO_CORE, -6.0)

func _make_audio_player(stream: AudioStream, volume_db: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db
	add_child(player)
	return player

func _play_sfx(player: AudioStreamPlayer, min_pitch: float = 0.96, max_pitch: float = 1.04) -> void:
	if player == null:
		return
	player.pitch_scale = randf_range(min_pitch, max_pitch)
	player.stop()
	player.play()

func _build_pools() -> void:
	for i in range(ENEMY_POOL_SIZE):
		var enemy = EnemyScript.new()
		enemy.deactivate()
		add_child(enemy)
		enemies.append(enemy)

	for i in range(BULLET_POOL_SIZE):
		var bullet = BulletScript.new()
		bullet.deactivate()
		add_child(bullet)
		bullets.append(bullet)

func _update_timers(delta: float) -> void:
	elapsed += delta
	dash_timer = maxf(0.0, dash_timer - delta)
	dash_cooldown = maxf(0.0, dash_cooldown - delta)
	invulnerable_timer = maxf(0.0, invulnerable_timer - delta)
	ultimate_flash = maxf(0.0, ultimate_flash - delta)
	contact_damage_timer = maxf(0.0, contact_damage_timer - delta)
	_update_heat(delta)

func _update_player(delta: float) -> void:
	var input_vector := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if input_vector.length() > 0.05:
		player_direction = input_vector.normalized()
		player_anim_time += delta
	elif dash_timer > 0.0:
		player_anim_time += delta

	if Input.is_action_just_pressed("dash") and dash_cooldown <= 0.0:
		dash_timer = 0.16
		dash_cooldown = DASH_COOLDOWN
		invulnerable_timer = 0.28
		_add_heat(HEAT_DASH_GAIN)
		_play_sfx(dash_audio, 0.94, 1.02)
		_add_effect(player_position - player_direction * 24.0, Color(0.2, 0.72, 1.0), 0.25, 46.0, TEX_SMOKE)

	if Input.is_action_just_pressed("ultimate") and ultimate_charge >= 100.0:
		_fire_ultimate()

	var target_speed := 245.0
	if dash_timer > 0.0:
		target_speed = 760.0
	player_velocity = input_vector.normalized() * target_speed if input_vector.length() > 0.05 else Vector2.ZERO
	player_position += player_velocity * delta
	player_position = player_position.clamp(Vector2(28, 28), VIEW_SIZE - Vector2(28, 28))

func _update_spawning(delta: float) -> void:
	spawn_timer -= delta
	if spawn_timer > 0.0:
		return
	var plan: Dictionary = wave_manager.get_spawn_plan(elapsed)
	var wave_strength: float = plan["strength"]
	spawn_timer = plan["interval"]
	var count: int = plan["count"]
	for i in range(count):
		_spawn_enemy(wave_strength)

func _spawn_enemy(strength: float) -> void:
	var enemy = _first_inactive_enemy()
	if enemy == null:
		return
	var enemy_kind: String = wave_manager.pick_enemy_kind(elapsed)
	var side := randi_range(0, 3)
	var pos := Vector2.ZERO
	match side:
		0:
			pos = Vector2(randf_range(0.0, VIEW_SIZE.x), -36.0)
		1:
			pos = Vector2(VIEW_SIZE.x + 36.0, randf_range(0.0, VIEW_SIZE.y))
		2:
			pos = Vector2(randf_range(0.0, VIEW_SIZE.x), VIEW_SIZE.y + 36.0)
		_:
			pos = Vector2(-36.0, randf_range(0.0, VIEW_SIZE.y))
	enemy.spawn_at(pos, strength, enemy_kind)

func _update_enemies(delta: float) -> void:
	for enemy in enemies:
		enemy.tick(delta, player_position)

func _update_targeting(delta: float) -> void:
	target_refresh_timer -= delta
	if target_refresh_timer > 0.0:
		return
	target_refresh_timer = 0.1
	nearest_enemy = null
	var best_distance := INF
	for enemy in enemies:
		if not enemy.active:
			continue
		var distance := player_position.distance_squared_to(enemy.global_position)
		if distance < best_distance:
			best_distance = distance
			nearest_enemy = enemy

func _update_weapons(delta: float) -> void:
	pulse_timer -= delta
	gatling_timer -= delta

	if pulse_timer <= 0.0:
		pulse_timer = 0.45
		_fire_defense_pulse()

	if gatling_timer <= 0.0:
		gatling_timer = gatling_interval
		_fire_gatling()

func _fire_defense_pulse() -> void:
	if nearest_enemy == null or not nearest_enemy.active:
		return
	if player_position.distance_to(nearest_enemy.global_position) > pulse_range:
		return
	_play_sfx(hit_audio, 1.1, 1.24)
	_add_effect(nearest_enemy.global_position, Color(0.35, 0.95, 1.0), 0.16, 28.0, TEX_SPARK)
	_kill_check(nearest_enemy, _scaled_damage(pulse_damage))

func _fire_gatling() -> void:
	if cooling_timer > 0.0:
		return
	var bullet = _first_inactive_bullet()
	if bullet == null:
		return
	var fire_direction := _get_auto_fire_direction()
	_add_heat(HEAT_FIRE_GAIN)
	bullet.fire(player_position + fire_direction * 30.0, fire_direction, _scaled_damage(bullet_damage))
	_play_sfx(gatling_audio, 1.25, 1.55)
	_add_effect(player_position + fire_direction * 48.0, COL_AMBER, 0.08, 22.0, TEX_MUZZLE)

func _get_auto_fire_direction() -> Vector2:
	if nearest_enemy != null and nearest_enemy.active:
		var to_enemy: Vector2 = nearest_enemy.global_position - player_position
		if to_enemy.length_squared() > 1.0:
			return to_enemy.normalized()
	return player_direction

func _fire_ultimate() -> void:
	ultimate_charge = 0.0
	_add_heat(HEAT_CORE_GAIN)
	core_ready_announced = false
	ultimate_flash = 0.45
	_play_sfx(core_audio, 0.74, 0.82)
	_add_effect(player_position, Color(0.35, 0.8, 1.0), 0.5, 150.0, TEX_FLARE)
	for enemy in enemies:
		if not enemy.active:
			continue
		var distance := player_position.distance_to(enemy.global_position)
		if distance <= 360.0:
			enemy.apply_pull(player_position, 1250.0)
			_kill_check(enemy, _scaled_damage(core_damage))

func _update_bullets(delta: float) -> void:
	for bullet in bullets:
		if not bullet.active:
			continue
		bullet.tick(delta)
		if not bullet.active:
			continue
		for enemy in enemies:
			if not enemy.active:
				continue
			if bullet.global_position.distance_squared_to(enemy.global_position) <= 360.0:
				bullet.deactivate()
				_play_sfx(hit_audio, 0.96, 1.12)
				_add_effect(enemy.global_position, Color(1.0, 0.72, 0.22), 0.14, 22.0, TEX_SPARK)
				_kill_check(enemy, bullet.damage)
				break

func _update_contact_damage(delta: float) -> void:
	if contact_damage_timer > 0.0 or invulnerable_timer > 0.0:
		return
	for enemy in enemies:
		if enemy.active and player_position.distance_squared_to(enemy.global_position) <= 900.0:
			player_hp -= ENEMY_CONTACT_DAMAGE
			invulnerable_timer = 0.55
			contact_damage_timer = 0.55
			_play_sfx(hit_audio, 0.72, 0.86)
			_add_effect(player_position, Color(1.0, 0.2, 0.15), 0.24, 42.0, TEX_SPARK)
			if player_hp <= 0:
				_end_game(false)
			return

func _kill_check(enemy, damage: float) -> void:
	if enemy.take_damage(damage):
		_play_sfx(destroy_audio, 0.86, 1.0)
		_add_effect(enemy.global_position, Color(1.0, 0.42, 0.12), 0.28, 50.0, TEX_FLARE)
		_add_effect(enemy.global_position + Vector2(randf_range(-12, 12), randf_range(-12, 12)), Color(0.7, 0.9, 1.0), 0.35, 38.0, TEX_SMOKE)
		enemy.deactivate()
		kills += 1
		_gain_xp(_xp_for_enemy(enemy))
		var previous_charge := ultimate_charge
		ultimate_charge = minf(100.0, ultimate_charge + 9.0)
		if previous_charge < 100.0 and ultimate_charge >= 100.0 and not core_ready_announced:
			core_ready_announced = true
			_play_sfx(core_audio, 1.18, 1.28)

func _update_goal_state() -> void:
	if game_over:
		return
	if elapsed >= GAME_DURATION:
		_end_game(true)

func _end_game(won: bool) -> void:
	game_over = true
	victory = won
	upgrade_pending = false
	for bullet in bullets:
		bullet.deactivate()
	hud.hide_upgrade()
	hud.show_result(won, kills)
	_update_hud()

func _update_hud() -> void:
	var time_left: int = maxi(0, ceili(GAME_DURATION - elapsed))
	var target_text := "조준 없음"
	if nearest_enemy != null and nearest_enemy.active:
		target_text = "거리 %.0fm" % (player_position.distance_to(nearest_enemy.global_position) / 10.0)
	hud.update_display(
		kills,
		time_left,
		ultimate_charge,
		player_hp,
		HP_MAX,
		dash_cooldown,
		DASH_COOLDOWN,
		target_text,
		_count_active_enemies(),
		player_level,
		player_xp,
		xp_to_next_level,
		heat,
		overdrive_timer,
		cooling_timer
	)

func _update_heat(delta: float) -> void:
	if overdrive_timer > 0.0:
		overdrive_timer = maxf(0.0, overdrive_timer - delta)
		if overdrive_timer <= 0.0:
			cooling_timer = COOLING_DURATION
		return
	if cooling_timer > 0.0:
		cooling_timer = maxf(0.0, cooling_timer - delta)
		heat = move_toward(heat, 0.0, HEAT_COOL_RATE * 1.8 * delta)
		return
	heat = move_toward(heat, 0.0, HEAT_COOL_RATE * delta)

func _add_heat(amount: float) -> void:
	if cooling_timer > 0.0 or overdrive_timer > 0.0:
		return
	heat = minf(HEAT_MAX, heat + amount)
	if heat >= HEAT_MAX:
		heat = HEAT_MAX
		overdrive_timer = OVERDRIVE_DURATION

func _scaled_damage(base_damage: float) -> float:
	if overdrive_timer > 0.0:
		return base_damage * 1.65
	if heat >= 70.0:
		return base_damage * 1.15
	return base_damage

func _gain_xp(amount: int) -> void:
	if upgrade_pending:
		player_xp += amount
		return
	player_xp += amount
	while player_xp >= xp_to_next_level and not upgrade_pending:
		player_xp -= xp_to_next_level
		_level_up()

func _level_up() -> void:
	player_level += 1
	xp_to_next_level = _xp_requirement_for_level(player_level)
	upgrade_pending = true
	upgrade_options = _build_upgrade_options()
	hud.show_upgrade(player_level, upgrade_options)

func _xp_requirement_for_level(level: int) -> int:
	return 8 + (level - 1) * 5

func _xp_for_enemy(enemy) -> int:
	match String(enemy.kind):
		"scout":
			return 3
		"tank":
			return 10
		_:
			return 5

func _build_upgrade_options() -> Array[Dictionary]:
	var options: Array[Dictionary] = []
	for upgrade in UPGRADE_RESOURCES:
		options.append({
			"resource": upgrade,
			"id": upgrade.id,
			"name": upgrade.display_name,
			"description": upgrade.description
		})
	options.shuffle()
	return options.slice(0, 3)

func _update_upgrade_input() -> void:
	if Input.is_physical_key_pressed(KEY_1):
		_apply_upgrade(0)
	elif Input.is_physical_key_pressed(KEY_2):
		_apply_upgrade(1)
	elif Input.is_physical_key_pressed(KEY_3):
		_apply_upgrade(2)

func _apply_upgrade(index: int) -> void:
	if index < 0 or index >= upgrade_options.size():
		return
	var option := upgrade_options[index]
	if option.has("resource"):
		_apply_upgrade_resource(option["resource"])
	else:
		_apply_legacy_upgrade(String(option["id"]))
	upgrade_pending = false
	upgrade_options.clear()
	hud.hide_upgrade()
	if player_xp >= xp_to_next_level:
		_level_up()
	_update_hud()

func _apply_upgrade_resource(upgrade) -> void:
	match upgrade.effect_type:
		"gatling_damage":
			bullet_damage += upgrade.value
		"fire_rate":
			gatling_interval = maxf(0.065, gatling_interval * upgrade.value)
		"pulse":
			pulse_damage += upgrade.value
			pulse_range += upgrade.secondary_value
		"armor":
			player_hp = mini(HP_MAX, player_hp + int(upgrade.value))
		"core":
			core_damage += upgrade.value

func _apply_legacy_upgrade(upgrade_id: String) -> void:
	match upgrade_id:
		"gatling_damage":
			bullet_damage += 2.0
		"fire_rate":
			gatling_interval = maxf(0.065, gatling_interval * 0.85)
		"pulse":
			pulse_damage += 5.0
			pulse_range += 18.0
		"armor":
			player_hp = mini(HP_MAX, player_hp + 18)
		"core":
			core_damage += 12.0

func _restart() -> void:
	player_position = VIEW_SIZE * 0.5
	player_velocity = Vector2.ZERO
	player_direction = Vector2.RIGHT
	player_hp = HP_MAX
	kills = 0
	elapsed = 0.0
	dash_timer = 0.0
	dash_cooldown = 0.0
	invulnerable_timer = 0.0
	ultimate_charge = 0.0
	ultimate_flash = 0.0
	upgrade_pending = false
	player_level = 1
	player_xp = 0
	xp_to_next_level = 8
	spawn_timer = 0.0
	target_refresh_timer = 0.0
	pulse_timer = 0.0
	gatling_timer = 0.0
	contact_damage_timer = 0.0
	game_over = false
	victory = false
	nearest_enemy = null
	effects.clear()
	upgrade_options.clear()
	scan_sweep = 0.0
	core_ready_announced = false
	bullet_damage = 8.0
	gatling_interval = 0.13
	pulse_damage = 12.0
	pulse_range = 155.0
	core_damage = 45.0
	heat = 0.0
	overdrive_timer = 0.0
	cooling_timer = 0.0
	hud.hide_upgrade()
	hud.clear_center()
	for enemy in enemies:
		enemy.deactivate()
	for bullet in bullets:
		bullet.deactivate()
	_update_hud()

func _first_inactive_enemy():
	for enemy in enemies:
		if not enemy.active:
			return enemy
	return null

func _first_inactive_bullet():
	for bullet in bullets:
		if not bullet.active:
			return bullet
	return null

func _draw() -> void:
	scan_sweep = fmod(scan_sweep + 0.025, TAU)
	_draw_grid()
	_draw_hangar_details()
	_draw_effects()
	_draw_player()
	_draw_weapon_ranges()
	if ultimate_flash > 0.0:
		var alpha := ultimate_flash / 0.45
		draw_circle(player_position, 360.0 * (1.0 - alpha * 0.25), Color(0.35, 0.8, 1.0, 0.22 * alpha))

func _draw_grid() -> void:
	var grid_color := COL_GRID
	for x in range(0, int(VIEW_SIZE.x), 64):
		draw_line(Vector2(x, 0), Vector2(x, VIEW_SIZE.y), grid_color, 1.0)
	for y in range(0, int(VIEW_SIZE.y), 64):
		draw_line(Vector2(0, y), Vector2(VIEW_SIZE.x, y), grid_color, 1.0)
	for x in range(0, int(VIEW_SIZE.x), 256):
		draw_line(Vector2(x, 0), Vector2(x, VIEW_SIZE.y), Color(0.08, 0.35, 0.38, 0.35), 2.0)
	for y in range(0, int(VIEW_SIZE.y), 256):
		draw_line(Vector2(0, y), Vector2(VIEW_SIZE.x, y), Color(0.08, 0.35, 0.38, 0.35), 2.0)
	draw_rect(Rect2(Vector2.ZERO, VIEW_SIZE), Color(0.0, 0.0, 0.0, 0.18), false, 8.0)

func _draw_hangar_details() -> void:
	for i in range(7):
		var x := 110.0 + i * 190.0
		draw_rect(Rect2(Vector2(x, 0), Vector2(18, VIEW_SIZE.y)), Color(0.02, 0.025, 0.028, 0.32))
		draw_line(Vector2(x + 9, 0), Vector2(x + 9, VIEW_SIZE.y), Color(0.15, 0.28, 0.29, 0.36), 2.0)
	for i in range(6):
		var y := 120.0 + i * 96.0
		draw_line(Vector2(0, y), Vector2(VIEW_SIZE.x, y), Color(0.04, 0.08, 0.09, 0.5), 6.0)
		draw_line(Vector2(0, y + 4), Vector2(VIEW_SIZE.x, y + 4), Color(0.16, 0.22, 0.21, 0.18), 1.0)
	draw_arc(player_position, 190.0, scan_sweep, scan_sweep + 0.85, 24, Color(0.08, 0.8, 0.9, 0.16), 3.0)

func _draw_player() -> void:
	if _draw_player_sprite():
		return

	var body_color := COL_ARMOR if invulnerable_timer <= 0.0 else Color(0.75, 0.94, 1.0)
	var right := player_direction.orthogonal()
	var nose := player_position + player_direction * 28.0
	var back := player_position - player_direction * 22.0
	var torso := PackedVector2Array([
		nose,
		player_position + right * 22.0,
		back + right * 15.0,
		back - right * 15.0,
		player_position - right * 22.0
	])
	draw_colored_polygon(torso, body_color)
	var torso_closed := PackedVector2Array(torso)
	torso_closed.append(torso[0])
	draw_polyline(torso_closed, COL_CYAN, 2.0)
	draw_line(player_position - right * 30.0, player_position + right * 30.0, COL_ARMOR_DARK, 9.0)
	draw_line(player_position - right * 31.0, player_position - right * 15.0, COL_CYAN_DIM, 4.0)
	draw_line(player_position + right * 15.0, player_position + right * 31.0, COL_CYAN_DIM, 4.0)
	draw_circle(player_position, 13.0, Color(0.02, 0.08, 0.1))
	draw_circle(player_position, 6.0, COL_CYAN)
	draw_line(player_position + right * 8.0, player_position + player_direction * 48.0 + right * 8.0, COL_AMBER, 5.0)
	draw_line(player_position - right * 8.0, player_position + player_direction * 34.0 - right * 8.0, Color(0.95, 0.95, 0.72), 3.0)
	draw_arc(player_position, 40.0, player_direction.angle() - 0.42, player_direction.angle() + 0.42, 12, Color(1.0, 0.72, 0.18, 0.5), 2.0)
	if dash_timer > 0.0:
		draw_line(back, back - player_direction * 58.0, Color(0.2, 0.75, 1.0, 0.85), 14.0)
		draw_line(back + right * 13.0, back - player_direction * 40.0 + right * 13.0, Color(0.95, 0.45, 0.12, 0.8), 7.0)
		draw_line(back - right * 13.0, back - player_direction * 40.0 - right * 13.0, Color(0.95, 0.45, 0.12, 0.8), 7.0)

func _load_player_frames() -> void:
	for row_name in player_frames.keys():
		var frames: Array[Texture2D] = []
		var directory_path := "%s/%s" % [PLAYER_SPRITE_ROOT, row_name]
		var directory := DirAccess.open(directory_path)
		if directory == null:
			player_frames[row_name] = frames
			continue

		var frame_files: Array[String] = []
		directory.list_dir_begin()
		var file_name := directory.get_next()
		while file_name != "":
			if not directory.current_is_dir() and file_name.get_extension().to_lower() == "png":
				frame_files.append(file_name)
			file_name = directory.get_next()
		directory.list_dir_end()
		frame_files.sort()
		for frame_file in frame_files:
			var texture := _load_png_texture("%s/%s" % [directory_path, frame_file])
			if texture != null:
				frames.append(texture)
		player_frames[row_name] = frames

func _load_png_texture(path: String) -> Texture2D:
	var image := Image.new()
	if image.load(path) != OK:
		return null
	return ImageTexture.create_from_image(image)

func _draw_player_sprite() -> bool:
	var row_name := _player_sprite_row()
	var frames: Array = player_frames[row_name]
	if frames.is_empty():
		return false

	var frame_index := 0
	if player_velocity.length() > 1.0 or dash_timer > 0.0:
		frame_index = int(player_anim_time * PLAYER_ANIM_FPS) % frames.size()
	var texture: Texture2D = frames[frame_index]
	if texture == null:
		return false

	var target_height := 82.0
	var scale_factor := target_height / float(texture.get_height())
	var size := Vector2(texture.get_width(), texture.get_height()) * scale_factor
	var draw_pos := player_position - size * 0.5
	var color := Color.WHITE if invulnerable_timer <= 0.0 else Color(0.75, 0.94, 1.0)

	if row_name == "side" and player_direction.x < 0.0:
		draw_texture_rect(texture, Rect2(draw_pos + Vector2(size.x, 0.0), Vector2(-size.x, size.y)), false, color)
	else:
		draw_texture_rect(texture, Rect2(draw_pos, size), false, color)

	if dash_timer > 0.0:
		var back := player_position - player_direction.normalized() * 28.0
		var right := player_direction.orthogonal()
		draw_line(back, back - player_direction * 58.0, Color(0.2, 0.75, 1.0, 0.85), 14.0)
		draw_line(back + right * 13.0, back - player_direction * 40.0 + right * 13.0, Color(0.95, 0.45, 0.12, 0.8), 7.0)
		draw_line(back - right * 13.0, back - player_direction * 40.0 - right * 13.0, Color(0.95, 0.45, 0.12, 0.8), 7.0)
	return true

func _player_sprite_row() -> String:
	if absf(player_direction.x) > absf(player_direction.y):
		return "side"
	if player_direction.y < 0.0:
		return "back"
	return "front"

func _draw_weapon_ranges() -> void:
	if nearest_enemy != null and nearest_enemy.active:
		draw_line(player_position, nearest_enemy.global_position, Color(1.0, 0.25, 0.16, 0.38), 2.0)
		var lock_pos: Vector2 = nearest_enemy.global_position
		draw_arc(lock_pos, 25.0, 0.0, TAU, 32, COL_WARNING, 2.0)
		draw_line(lock_pos + Vector2(-34, -34), lock_pos + Vector2(-18, -34), COL_WARNING, 2.0)
		draw_line(lock_pos + Vector2(-34, -34), lock_pos + Vector2(-34, -18), COL_WARNING, 2.0)
		draw_line(lock_pos + Vector2(34, -34), lock_pos + Vector2(18, -34), COL_WARNING, 2.0)
		draw_line(lock_pos + Vector2(34, -34), lock_pos + Vector2(34, -18), COL_WARNING, 2.0)
		draw_line(lock_pos + Vector2(-34, 34), lock_pos + Vector2(-18, 34), COL_WARNING, 2.0)
		draw_line(lock_pos + Vector2(-34, 34), lock_pos + Vector2(-34, 18), COL_WARNING, 2.0)
		draw_line(lock_pos + Vector2(34, 34), lock_pos + Vector2(18, 34), COL_WARNING, 2.0)
		draw_line(lock_pos + Vector2(34, 34), lock_pos + Vector2(34, 18), COL_WARNING, 2.0)

func _add_effect(pos: Vector2, color: Color, life: float, size: float, texture: Texture2D = null) -> void:
	effects.append({
		"pos": pos,
		"color": color,
		"life": life,
		"max_life": life,
		"size": size,
		"texture": texture,
		"rotation": randf_range(0.0, TAU)
	})

func _update_effects(delta: float) -> void:
	for i in range(effects.size() - 1, -1, -1):
		var life: float = effects[i]["life"] - delta
		effects[i]["life"] = life
		if life <= 0.0:
			effects.remove_at(i)

func _draw_effects() -> void:
	for effect in effects:
		var ratio: float = clampf(effect["life"] / effect["max_life"], 0.0, 1.0)
		var color: Color = effect["color"]
		color.a = 0.45 * ratio
		draw_circle(effect["pos"], effect["size"] * (1.0 - ratio * 0.45), color)
		var texture: Texture2D = effect["texture"]
		if texture != null:
			var size: float = effect["size"] * (1.25 - ratio * 0.35)
			var rect := Rect2(effect["pos"] - Vector2(size, size) * 0.5, Vector2(size, size))
			color.a = 0.72 * ratio
			draw_set_transform(effect["pos"], effect["rotation"], Vector2.ONE)
			draw_texture_rect(texture, Rect2(Vector2(-size, -size) * 0.5, Vector2(size, size)), false, color)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _count_active_enemies() -> int:
	var count := 0
	for enemy in enemies:
		if enemy.active:
			count += 1
	return count
