extends SceneTree

func _initialize():
	var player := load("res://assets/sprites/nocturne_dual_idle.png") as Texture2D
	for direction in 4:
		var cell := player.get_image().get_region(Rect2i(direction * 4 * 256, 0, 256, 256))
		print("Player direction ", direction, " bounds: ", cell.get_used_rect())
	for direction in ["down", "up", "left", "right"]:
		var sprite := load("res://assets/enemies/conductor/idle_%s_0.png" % direction) as Texture2D
		print(direction, " bounds: ", sprite.get_image().get_used_rect())
	quit()
