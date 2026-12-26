extends Node2D

func _draw():
	draw_circle(Vector2.ZERO, 174, Color("17132b"))
	for r in [48.0, 95.0, 145.0, 166.0]:
		draw_arc(Vector2.ZERO, r, 0, TAU, 128, Color("4b3975"), 1.0, true)
	for i in 32:
		var dir = Vector2.from_angle(TAU * i / 32.0)
		draw_line(dir * 151, dir * 163, Color("ac67ff") if i % 4 == 0 else Color("594680"), 2.0, true)
		if i % 4 == 0:
			draw_line(dir * 96, dir * 144, Color("352957"), 1.0, true)
	draw_arc(Vector2.ZERO, 174, 0, TAU, 128, Color("8a4dff"), 3.0, true)
