extends Node2D
# Manual moves on top of the auto slash: Space dash, Shift leap, right click parry.

var player: Node2D
var enemies: Node2D
var fx: Node2D
var dash_t := 0.0
var dash_cd := 0.0
var dash_dir := Vector2.RIGHT
var leap_t := 0.0
var leap_cd := 0.0
var leap_from := Vector2.ZERO
var leap_to := Vector2.ZERO
var parry_cd := 0.0
var cut: Array = []
var was := {}

func pressed(key, down) -> bool:
	var now = down and not was.get(key, false)
	was[key] = down
	return now

func _process(delta):
	dash_cd -= delta
	leap_cd -= delta
	parry_cd -= delta
	player.inv -= delta
	player.parry -= delta
	var dash = pressed("dash", Input.is_physical_key_pressed(KEY_SPACE))
	var leap = pressed("leap", Input.is_physical_key_pressed(KEY_SHIFT))
	var parry = pressed("parry", Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT))
	var aim = (get_global_mouse_position() - player.position).normalized()
	if parry and parry_cd <= 0.0:
		player.parry = 0.22
		parry_cd = 0.6
	if leap and leap_cd <= 0.0 and leap_t <= 0.0:
		start_leap()
	if dash and dash_cd <= 0.0 and leap_t <= 0.0:
		dash_dir = player.move if player.move != Vector2.ZERO else aim
		dash_t = 0.15
		dash_cd = 0.8
		player.inv = 0.2
		cut.clear()
	if leap_t > 0.0:
		leap_t -= delta
		player.position = leap_from.lerp(leap_to, 1.0 - maxf(leap_t, 0.0) / 0.22)
		if leap_t <= 0.0:
			land()
	elif dash_t > 0.0:
		dash_t -= delta
		player.position += dash_dir * 700.0 * delta
		for e in enemies.list:
			if not cut.any(func(c): return is_same(c, e)) and e.pos.distance_to(player.position) < e.r + 24.0:
				cut.append(e)
				enemies.hit(e, 24.0)
				if e.hp <= 0.0:
					dash_cd = 0.0
		enemies.cleanup()
	player.locked = leap_t > 0.0 or dash_t > 0.0
	queue_redraw()

# Jumps to the enemy nearest the mouse.
func start_leap():
	var mouse = get_global_mouse_position()
	var best = null
	for e in enemies.list:
		if e.pos.distance_to(player.position) < 260.0 and e.pos.distance_to(mouse) < 100.0:
			if best == null or e.pos.distance_to(mouse) < best.pos.distance_to(mouse):
				best = e
	if best == null:
		return
	leap_from = player.position
	leap_to = best.pos
	leap_t = 0.22
	leap_cd = 1.2
	player.inv = 0.4

func land():
	for e in enemies.list:
		if e.pos.distance_to(player.position) < 60.0 + e.r:
			enemies.hit(e, 40.0)
			if e.hp <= 0.0:
				leap_cd = 0.0
				dash_cd = 0.0
	enemies.cleanup()
	fx.shake = 7.0
	enemies.hitstop()

func _draw():
	var p = player.position
	if player.parry > 0.0:
		draw_arc(p, 24.0, 0.0, TAU, 32, Color.WHITE, 3.0)
	if dash_t > 0.0:
		draw_line(p - dash_dir * 60.0, p, Color("3ee6e0"), 6.0)
