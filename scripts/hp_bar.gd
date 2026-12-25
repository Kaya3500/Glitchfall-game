extends Node2D

var player: Node2D

func _process(_delta):
	queue_redraw()

func _draw():
	draw_rect(Rect2(-14, 16, 28, 5), Color.BLACK)
	draw_rect(Rect2(-13, 17, 26.0 * clampf(player.hp / player.MAX_HP, 0.0, 1.0), 3), Color("ff3b5c"))
	var text = "%d/%d" % [ceili(maxf(player.hp, 0.0)), int(player.MAX_HP)]
	draw_string_outline(ThemeDB.fallback_font, Vector2(-30, 31), text, HORIZONTAL_ALIGNMENT_CENTER, 60, 10, 3, Color.BLACK)
	draw_string(ThemeDB.fallback_font, Vector2(-30, 31), text, HORIZONTAL_ALIGNMENT_CENTER, 60, 10)
