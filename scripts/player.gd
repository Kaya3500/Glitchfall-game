extends Node2D

const USE_DUELIST_SPRITE = true
const DUELIST_IDLE: Texture2D = preload("res://assets/sprites/duelist_idle.png")
const DUELIST_RUN: Texture2D = preload("res://assets/sprites/duelist_run.png")

var speed := 220.0
const MAX_HP := 100.0
var hp := MAX_HP
var facing := 1.0
var _moving := false
var move := Vector2.ZERO
var locked := false
var inv := 0.0
var parry := 0.0
var _anim_frame := 0
var _anim_clock := 0.0

func _ready():
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _process(delta):
	var dir = Vector2(
		int(_down(KEY_D, KEY_RIGHT)) - int(_down(KEY_A, KEY_LEFT)),
		int(_down(KEY_S, KEY_DOWN)) - int(_down(KEY_W, KEY_UP))).normalized()
	_moving = dir.length_squared() > 0.0
	move = dir
	if not locked:
		position += dir * speed * delta
	if dir.x != 0:
		facing = signf(dir.x)
	_anim_clock += delta
	var frame_duration := 0.14 if _moving else 0.24
	if _anim_clock >= frame_duration:
		_anim_clock = fmod(_anim_clock, frame_duration)
		_anim_frame = (_anim_frame + 1) % 4
	queue_redraw()

func _down(a, b) -> bool:
	return Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b)

func _draw():
	draw_circle(Vector2(0, 11), 9, Color(0, 0, 0, 0.18))
	if USE_DUELIST_SPRITE:
		var sheet := DUELIST_RUN if _moving else DUELIST_IDLE
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(facing, 1.0))
		draw_texture_rect_region(sheet, Rect2(-32, -32, 64, 64), Rect2(_anim_frame * 64, 0, 64, 64))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		draw_rect(Rect2(-8, -12, 16, 22), Color("eef0ff"))
		draw_rect(Rect2(facing * 3 - 2, -8, 4, 4), Color("12101c"))
