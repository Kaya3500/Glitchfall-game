extends Node2D

var rhythm
var player: Node2D
var enemies: Node2D
var data = preload("res://data/slash.tres").duplicate()
var on_sword_hits: Callable
var enabled := true
var timer := 0.0
var show_time := 0.0
var dir := Vector2.RIGHT

func _process(delta):
	position = player.position
	if not enabled:
		show_time = 0.0
		queue_redraw()
		return
	timer -= delta
	show_time -= delta
	if timer <= 0.0:
		var target = enemies.nearest(data.reach)
		if target != null:
			dir = player.position.direction_to(target.pos)
			enemies.slash(dir, data.reach, data.damage, on_sword_hits)
			timer = rhythm.wait_to_grid(maxf(0.17, data.cooldown / 1.5 * rhythm.BEAT)) if rhythm != null else data.cooldown
			show_time = 0.12
	queue_redraw()

func _draw():
	if show_time <= 0.0:
		return
	var fade := show_time / 0.12
	var angle := dir.angle() + (fade - 0.5) * 1.4
	var radius: float = data.reach * 0.72
	for i in range(16):
		var u := float(i) / 16.0
		var v := float(i + 1) / 16.0
		var a := Vector2.from_angle(angle - 0.8 + u * 1.1)
		var b := Vector2.from_angle(angle - 0.8 + v * 1.1)
		var ta := sin(PI * u)
		var tb := sin(PI * v)
		var outer_a := a * radius
		var outer_b := b * radius
		var inner_a := a * (radius - 7.0 * ta)
		var inner_b := b * (radius - 7.0 * tb)
		var ink := Color("c7c4b5", fade * (ta + tb) * 0.2)
		if absf((outer_b - outer_a).cross(inner_b - outer_a)) > 0.01:
			draw_colored_polygon(PackedVector2Array([outer_a, outer_b, inner_b]), ink)
		if absf((inner_b - outer_a).cross(inner_a - outer_a)) > 0.01:
			draw_colored_polygon(PackedVector2Array([outer_a, inner_b, inner_a]), ink)
		draw_line(outer_a, outer_b, Color("eee9d9", fade * (ta + tb) * 0.4), 1.1, true)
