extends Node2D

const USE_DUELIST_SPRITE = true
const DUELIST_IDLE: Texture2D = preload("res://assets/sprites/nocturne_idle.png")
const DUELIST_RUN: Texture2D = preload("res://assets/sprites/nocturne_run.png")
const DUELIST_ATTACK: Texture2D = preload("res://assets/sprites/nocturne_attack.png")


var speed := 220.0
const ACCELERATION := 2200.0
const DECELERATION := 2800.0
var velocity := Vector2.ZERO
const MAX_HP := 100.0
var hp := MAX_HP
var facing := 1.0
var _moving := false
var move := Vector2.ZERO
var locked := false
var inv := 0.0
var parry := 0.0
var lift := 0.0
var attack_pose := -1
var attack_progress := 0.0
var facing_direction := 1
var attack_direction := 1
var _anim_frame := 0
var _anim_clock := 0.0

func _ready():
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _process(delta):
	var dir = input_direction()
	_moving = dir.length_squared() > 0.0
	move = dir
	if not locked:
		var target = dir * speed
		var rate = ACCELERATION if dir != Vector2.ZERO else DECELERATION
		if velocity.dot(target) < 0.0:
			rate = DECELERATION * 1.5
		velocity = velocity.move_toward(target, rate * delta)
		position += velocity * delta
	else:
		velocity = Vector2.ZERO
	if dir != Vector2.ZERO and not locked:
		face_vector(dir)
	_anim_clock += delta
	var frame_duration := 0.14 if _moving else 0.24
	if _anim_clock >= frame_duration:
		_anim_clock = fmod(_anim_clock, frame_duration)
		_anim_frame = (_anim_frame + 1) % 4
	queue_redraw()

func input_direction() -> Vector2:
	return Vector2(
		int(_down(KEY_D, KEY_RIGHT)) - int(_down(KEY_A, KEY_LEFT)),
		int(_down(KEY_S, KEY_DOWN)) - int(_down(KEY_W, KEY_UP))).normalized()

func direction_for_vector(dir: Vector2) -> int:
	if absf(dir.x) > absf(dir.y):
		return 0 if dir.x > 0 else 2
	return 1 if dir.y >= 0 else 3

func face_vector(dir: Vector2):
	if dir != Vector2.ZERO:
		facing_direction = direction_for_vector(dir)
		if dir.x != 0:
			facing = signf(dir.x)

func _down(a, b) -> bool:
	return Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b)

func _draw():
	draw_circle(Vector2(0, 11), 9, Color(0, 0, 0, 0.18))
	draw_set_transform(Vector2(0, -lift))
	if USE_DUELIST_SPRITE:
		var sheet := DUELIST_RUN if _moving else DUELIST_IDLE
		draw_set_transform(Vector2(0, -lift))
		var frame = facing_direction * 4 + _anim_frame
		if attack_pose >= 0:
			# 192px cells: 12 columns (3 hits x 4 frames), 4 rows (directions)
			var column = attack_pose * 4 + clampi(int(attack_progress * 4.0), 0, 3)
			draw_texture_rect_region(DUELIST_ATTACK, Rect2(-48, -48, 96, 96), Rect2(column * 192, attack_direction * 192, 192, 192))
		else:
			draw_texture_rect_region(sheet, Rect2(-32, -32, 64, 64), Rect2(frame * 128, 0, 128, 128))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		draw_rect(Rect2(-8, -12, 16, 22), Color("eef0ff"))
		draw_rect(Rect2(facing * 3 - 2, -8, 4, 4), Color("12101c"))
	draw_set_transform(Vector2.ZERO)
	if inv > 0:
		draw_arc(Vector2(0, 10), 12.0, 0, TAU, 24, Color(0.25, 0.9, 0.95, 0.65), 2.0)
