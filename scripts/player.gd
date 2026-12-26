extends Node2D

const USE_DUELIST_SPRITE = true
const DUELIST_IDLE: Texture2D = preload("res://assets/sprites/nocturne_dual_idle.png")
const DUELIST_RUN: Texture2D = preload("res://assets/sprites/nocturne_dual_run.png")
const DUELIST_ATTACK: Texture2D = preload("res://assets/sprites/nocturne_dual_attack.png")
const DUELIST_INBETWEENS: Texture2D = preload("res://assets/sprites/nocturne_attack_inbetweens.png")
const ATTACK_STEPS := [0.0, 0.14, 0.28, 0.36, 0.43, 0.54, 0.68, 0.84]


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
var attack_motion_dir := Vector2.RIGHT
var _anim_frame := 0
var _anim_clock := 0.0
var _run_phase := 0.0
var _run_blend := 0.0
var _idle_frame := 0

func _ready():
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

func _process(delta):
	var dir = input_direction()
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
	# Drive the stride from actual travel speed, including the start and stop.
	var speed_ratio := clampf(velocity.length() / maxf(speed, 1.0), 0.0, 1.5)
	_run_blend = move_toward(_run_blend, speed_ratio, delta * 9.0)
	_moving = _run_blend > 0.16
	if velocity.length_squared() > 16.0 and not locked:
		face_vector(velocity.normalized())
	_run_phase = fposmod(_run_phase + delta * 2.8 * speed_ratio, 1.0)
	_anim_clock += delta
	while _anim_clock >= 0.24:
		_anim_clock -= 0.24
		_idle_frame = (_idle_frame + 1) % 4
	_anim_frame = mini(int(_run_phase * 4.0), 3) if _moving else _idle_frame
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

func attack_frame_at(progress: float) -> float:
	for i in range(1, ATTACK_STEPS.size()):
		if progress < ATTACK_STEPS[i]:
			return float(i - 1) + inverse_lerp(ATTACK_STEPS[i - 1], ATTACK_STEPS[i], progress)
	return 7.0

# Screen-space follow-through keeps the collision position unchanged.
func attack_visual_offset(progress: float, pose: int, direction: Vector2) -> Vector2:
	var step := smoothstep(0.25, 0.53, progress) * (1.0 - smoothstep(0.62, 0.96, progress))
	var load := smoothstep(0.0, 0.22, progress) * (1.0 - smoothstep(0.25, 0.43, progress))
	return direction * ((5.0 if pose == 2 else 3.0) * step - 1.5 * load)

func _down(a, b) -> bool:
	return Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b)

func _draw():
	draw_circle(Vector2(0, 11), 9, Color(0, 0, 0, 0.18))
	var visual_offset := Vector2(0, -lift)
	if attack_pose >= 0:
		visual_offset += attack_visual_offset(attack_progress, attack_pose, attack_motion_dir)
	draw_set_transform(visual_offset)
	if USE_DUELIST_SPRITE:
		var sheet := DUELIST_RUN if _moving else DUELIST_IDLE
		var frame = facing_direction * 4 + _anim_frame
		if attack_pose >= 0:
			# Alternate original poses and rendered in-betweens.
			var step := roundi(attack_frame_at(attack_progress) * 2.0)
			var sheet_attack := DUELIST_ATTACK if step % 2 == 0 else DUELIST_INBETWEENS
			var column := attack_pose * 8 + (step >> 1) if step % 2 == 0 else attack_pose * 7 + (step >> 1)
			draw_texture_rect_region(sheet_attack, Rect2(-48, -48, 96, 96), Rect2(column * 384, attack_direction * 384, 384, 384))
		else:
			draw_texture_rect_region(sheet, Rect2(-48, -48, 96, 96), Rect2(frame * 256, 0, 256, 256))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		draw_rect(Rect2(-8, -12, 16, 22), Color("eef0ff"))
		draw_rect(Rect2(facing * 3 - 2, -8, 4, 4), Color("12101c"))
	draw_set_transform(Vector2.ZERO)
	if inv > 0:
		draw_arc(Vector2(0, 10), 12.0, 0, TAU, 24, Color(0.25, 0.9, 0.95, 0.65), 2.0)


