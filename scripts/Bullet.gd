class_name Bullet
extends Area2D

var direction := Vector2.RIGHT
var speed := 620.0
var damage := 8.0
var lifetime := 0.0
var active := false

func _ready() -> void:
	monitoring = active
	monitorable = false
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 5.0
	shape.shape = circle
	add_child(shape)

func fire(start_position: Vector2, fire_direction: Vector2, bullet_damage: float) -> void:
	global_position = start_position
	direction = fire_direction.normalized()
	rotation = direction.angle()
	damage = bullet_damage
	lifetime = 1.2
	active = true
	visible = true
	set_deferred("monitoring", true)
	set_process(true)

func deactivate() -> void:
	active = false
	visible = false
	set_deferred("monitoring", false)
	set_process(false)

func tick(delta: float) -> void:
	if not active:
		return
	global_position += direction * speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		deactivate()

func _draw() -> void:
	draw_line(Vector2(-12, 0), Vector2(8, 0), Color(1.0, 0.4, 0.12, 0.42), 8.0)
	draw_rect(Rect2(Vector2(-8, -3), Vector2(18, 6)), Color(1.0, 0.72, 0.18))
	draw_rect(Rect2(Vector2(-1, -2), Vector2(11, 4)), Color(1.0, 0.96, 0.55))
