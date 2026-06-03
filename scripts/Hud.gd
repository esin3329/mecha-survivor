class_name Hud
extends CanvasLayer

const VIEW_SIZE := Vector2(1280, 720)
const COL_CYAN := Color(0.16, 0.78, 0.92)
const COL_AMBER := Color(1.0, 0.68, 0.18)

var hud_panel: Panel
var stats_label: Label
var title_label: Label
var hp_bar: ProgressBar
var xp_bar: ProgressBar
var heat_bar: ProgressBar
var dash_bar: ProgressBar
var ultimate_bar: ProgressBar
var hint_label: Label
var readout_label: Label
var center_label: Label
var upgrade_panel: Panel
var upgrade_labels: Array[Label] = []

func _ready() -> void:
	_build_hud()

func update_display(
	kills: int,
	time_left: int,
	ultimate_charge: float,
	player_hp: int,
	hp_max: int,
	dash_cooldown: float,
	dash_cooldown_max: float,
	target_text: String,
	threat_count: int,
	player_level: int,
	player_xp: int,
	xp_to_next_level: int,
	heat: float,
	overdrive_timer: float,
	cooling_timer: float
) -> void:
	var heat_state := "안정"
	if cooling_timer > 0.0:
		heat_state = "냉각"
	elif overdrive_timer > 0.0:
		heat_state = "오버드라이브"
	elif heat >= 70.0:
		heat_state = "고열"
	stats_label.text = "Lv.%02d   격파 %03d   시간 %02d   %s" % [
		player_level,
		kills,
		time_left,
		heat_state
	]
	hp_bar.value = clampf(float(player_hp), 0.0, float(hp_max))
	xp_bar.max_value = maxf(1.0, float(xp_to_next_level))
	xp_bar.value = clampf(float(player_xp), 0.0, float(xp_to_next_level))
	heat_bar.value = clampf(heat, 0.0, 100.0)
	dash_bar.value = 100.0 if dash_cooldown <= 0.0 else clampf((dash_cooldown_max - dash_cooldown) / dash_cooldown_max * 100.0, 0.0, 100.0)
	ultimate_bar.value = ultimate_charge
	hint_label.text = "장갑 %03d\n열 %03d%%\n코어 %03d%%" % [
		maxi(player_hp, 0),
		int(heat),
		int(ultimate_charge)
	]
	readout_label.text = "무장 코어: 자동\n목표: %s\n위협 수: %02d" % [
		target_text,
		threat_count
	]

func show_result(won: bool, kills: int) -> void:
	if won:
		center_label.text = "임무 완료\n격파: %d\nR 키로 재시작" % kills
	else:
		center_label.text = "기체 파괴\n격파: %d\nR 키로 재시작" % kills

func clear_center() -> void:
	center_label.text = ""

func show_upgrade(level: int, options: Array[Dictionary]) -> void:
	upgrade_panel.visible = true
	center_label.text = "동기화 Lv.%02d\n모듈 선택" % level
	for i in range(upgrade_labels.size()):
		if i >= options.size():
			upgrade_labels[i].text = ""
			continue
		var option := options[i]
		upgrade_labels[i].text = "%d. %s\n%s" % [i + 1, option["name"], option["description"]]

func hide_upgrade() -> void:
	upgrade_panel.visible = false
	center_label.text = ""

func _build_hud() -> void:
	hud_panel = Panel.new()
	hud_panel.position = Vector2(16, 16)
	hud_panel.size = Vector2(438, 142)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.02, 0.035, 0.04, 0.84)
	panel_style.border_color = Color(0.16, 0.55, 0.62, 0.88)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(4)
	hud_panel.add_theme_stylebox_override("panel", panel_style)
	add_child(hud_panel)

	title_label = Label.new()
	title_label.position = Vector2(30, 23)
	title_label.text = "MX-01 공성 프레임"
	title_label.add_theme_font_size_override("font_size", 16)
	title_label.add_theme_color_override("font_color", COL_CYAN)
	add_child(title_label)

	stats_label = Label.new()
	stats_label.position = Vector2(30, 45)
	stats_label.add_theme_font_size_override("font_size", 20)
	stats_label.add_theme_color_override("font_color", Color(0.87, 0.96, 1.0))
	add_child(stats_label)

	hp_bar = _make_bar(Vector2(30, 76), Vector2(252, 10), Color(0.25, 0.95, 0.55))
	xp_bar = _make_bar(Vector2(30, 91), Vector2(252, 9), Color(0.5, 0.75, 1.0))
	heat_bar = _make_bar(Vector2(30, 105), Vector2(252, 9), Color(1.0, 0.36, 0.14))
	dash_bar = _make_bar(Vector2(30, 119), Vector2(182, 9), Color(0.2, 0.65, 1.0))
	ultimate_bar = _make_bar(Vector2(30, 133), Vector2(252, 9), COL_AMBER)

	hint_label = Label.new()
	hint_label.position = Vector2(298, 76)
	hint_label.size = Vector2(138, 56)
	hint_label.text = "스페이스 부스트\n시프트 코어"
	hint_label.add_theme_font_size_override("font_size", 14)
	hint_label.add_theme_color_override("font_color", Color(0.67, 0.88, 0.94))
	add_child(hint_label)

	readout_label = Label.new()
	readout_label.position = Vector2(VIEW_SIZE.x - 300, 22)
	readout_label.size = Vector2(280, 80)
	readout_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	readout_label.text = "자동 조준 가동 중"
	readout_label.add_theme_font_size_override("font_size", 15)
	readout_label.add_theme_color_override("font_color", Color(0.53, 0.78, 0.84))
	add_child(readout_label)

	center_label = Label.new()
	center_label.position = Vector2(0, 300)
	center_label.size = Vector2(VIEW_SIZE.x, 120)
	center_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	center_label.add_theme_font_size_override("font_size", 38)
	center_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.55))
	center_label.text = ""
	add_child(center_label)

	_build_upgrade_panel()

func _build_upgrade_panel() -> void:
	upgrade_panel = Panel.new()
	upgrade_panel.position = Vector2(320, 430)
	upgrade_panel.size = Vector2(640, 198)
	upgrade_panel.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.015, 0.025, 0.03, 0.92)
	style.border_color = Color(0.2, 0.72, 0.86, 0.95)
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	upgrade_panel.add_theme_stylebox_override("panel", style)
	add_child(upgrade_panel)

	for i in range(3):
		var label := Label.new()
		label.position = Vector2(22, 18 + i * 58)
		label.size = Vector2(596, 50)
		label.add_theme_font_size_override("font_size", 16)
		label.add_theme_color_override("font_color", Color(0.86, 0.97, 1.0))
		upgrade_panel.add_child(label)
		upgrade_labels.append(label)

func _make_bar(pos: Vector2, size: Vector2, fill_color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.position = pos
	bar.size = size
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.value = 100.0
	bar.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.035, 0.055, 0.065, 0.95)
	bg.border_color = Color(0.18, 0.42, 0.46)
	bg.set_border_width_all(1)
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	add_child(bar)
	return bar
