extends Node2D

var player: Node2D
var enemies: Node2D
var data = preload("res://data/slash.tres").duplicate()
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
			enemies.slash(dir, data.reach, data.damage)
			timer = data.cooldown
			show_time = 0.12
	queue_redraw()

func blade(mid, axis, half, width, color):
	var n = axis.orthogonal() * width
	draw_colored_polygon(PackedVector2Array([mid - axis * half, mid + n, mid + axis * half, mid - n]), color)

func _draw():
	if show_time <= 0.0:
		return
	var fade = show_time / 0.12
	var mid = dir * data.reach * 0.6
	var half = data.reach * 0.48
	for side in [[PI / 4, Color("ff3b5c")], [-PI / 4, Color("3ee6e0")]]:
		var axis = dir.rotated(side[0])
		for i in [2, 1]:
			blade(mid - dir * 7.0 * i, axis, half, 4.0, Color(side[1], fade * 0.25 / i))
		blade(mid, axis, half, 6.0 * fade + 1.0, Color(side[1], fade))
		blade(mid, axis, half * 0.8, 2.0 * fade + 0.5, Color(1, 1, 1, fade))
