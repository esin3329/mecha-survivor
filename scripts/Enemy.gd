class_name Enemy
extends Area2D

const KINDS := {
	"scout": {
		"hp": 10.0,
		"speed": 128.0,
		"radius": 12.0,
		"color": Color(0.95, 0.26, 0.16),
		"edge": Color(1.0, 0.58, 0.26)
	},
	"assault": {
		"hp": 18.0,
		"speed": 90.0,
		"radius": 16.0,
		"color": Color(0.78, 0.14, 0.12),
		"edge": Color(1.0, 0.36, 0.22)
	},
	"tank": {
		"hp": 38.0,
		"speed": 54.0,
		"radius": 22.0,
		"color": Color(0.45, 0.1, 0.09),
		"edge": Color(1.0, 0.44, 0.18)
	}
}

var velocity := Vector2.ZERO
var hp := 16.0
var max_hp := 16.0
var speed := 88.0
var active := false
var pull_velocity := Vector2.ZERO
var radius := 16.0
var kind := "assault"
var hull_color := Color(0.78, 0.14, 0.12)
var edge_color := Color(1.0, 0.36, 0.22)
var collision_shape: CollisionShape2D

func _ready() -> void:
	monitoring = active
	monitorable = active
	collision_shape = CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = radius
	collision_shape.shape = circle
	add_child(collision_shape)

func spawn_at(spawn_position: Vector2, strength: float, enemy_kind: String = "assault") -> void:
	kind = enemy_kind if KINDS.has(enemy_kind) else "assault"
	var data: Dictionary = KINDS[kind]
	global_position = spawn_position
	radius = float(data["radius"])
	max_hp = float(data["hp"]) + strength * 7.0
	hp = max_hp
	speed = float(data["speed"]) + strength * 4.0
	hull_color = data["color"]
	edge_color = data["edge"]
	pull_velocity = Vector2.ZERO
	active = true
	visible = true
	_update_collision_radius()
	set_deferred("monitoring", true)
	set_process(true)
	queue_redraw()

func deactivate() -> void:
	active = false
	visible = false
	set_deferred("monitoring", false)
	set_process(false)

func take_damage(amount: float) -> bool:
	if not active:
		return false
	hp -= amount
	queue_redraw()
	return hp <= 0.0

func apply_pull(center: Vector2, force: float) -> void:
	var to_center := center - global_position
	if to_center.length() > 1.0:
		pull_velocity += to_center.normalized() * force

func tick(delta: float, player_position: Vector2) -> void:
	if not active:
		return
	var chase := (player_position - global_position).normalized() * speed
	velocity = chase + pull_velocity
	global_position += velocity * delta
	pull_velocity = pull_velocity.move_toward(Vector2.ZERO, 900.0 * delta)

func _update_collision_radius() -> void:
	if collision_shape == null or collision_shape.shape == null:
		return
	var circle := collision_shape.shape as CircleShape2D
	if circle != null:
		circle.radius = radius

func _draw() -> void:
	if not active:
		return
	draw_circle(Vector2.ZERO, radius * 1.45, Color(0.8, 0.05, 0.04, 0.1))
	var hull := PackedVector2Array([
		Vector2(0, -radius),
		Vector2(radius * 0.95, -radius * 0.25),
		Vector2(radius * 0.68, radius * 0.9),
		Vector2(0, radius * 0.55),
		Vector2(-radius * 0.68, radius * 0.9),
		Vector2(-radius * 0.95, -radius * 0.25)
	])
	draw_colored_polygon(hull, hull_color)
	var hull_closed := PackedVector2Array(hull)
	hull_closed.append(hull[0])
	draw_polyline(hull_closed, edge_color, 2.0)
	draw_circle(Vector2.ZERO, radius * 0.38, Color(0.12, 0.04, 0.03))
	draw_line(Vector2(-radius * 0.9, 0.0), Vector2(radius * 0.9, 0.0), Color(0.26, 0.03, 0.02), 2.0)
	draw_line(Vector2(0.0, -radius * 0.8), Vector2(0.0, radius * 0.75), Color(0.26, 0.03, 0.02), 2.0)
	var hp_ratio: float = clamp(hp / max_hp, 0.0, 1.0)
	draw_rect(Rect2(Vector2(-radius, -radius - 11.0), Vector2(radius * 2.0, 4.0)), Color(0.18, 0.03, 0.03, 0.9))
	draw_rect(Rect2(Vector2(-radius, -radius - 11.0), Vector2(radius * 2.0 * hp_ratio, 4.0)), Color(1.0, 0.35, 0.2))
