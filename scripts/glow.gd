extends Node2D

var player: Node2D
var enemies: Node2D
var arsenal: Node2D
var tex := GradientTexture2D.new()

func _ready():
	var g = Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var mat = CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat
	z_index = 1

func _process(_delta):
	queue_redraw()

func halo(pos, radius, color):
	draw_texture_rect(tex, Rect2(pos - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false, color)

func _draw():
	halo(player.position, 30.0, Color(0.6, 0.6, 1.0, 0.18))
	for i in arsenal.levels.Orbit:
		halo(player.position + Vector2.from_angle(arsenal.angle + TAU * i / arsenal.levels.Orbit) * 55.0, 15.0, Color(0.2, 0.9, 0.9, 0.35))
	for g in enemies.gems.slice(-80):
		halo(g, 9.0, Color(0.3, 1.0, 0.6, 0.25))
	if enemies.chest != null:
		halo(enemies.chest, 28.0, Color(1.0, 0.8, 0.3, 0.35))
	if enemies.portal != null:
		halo(enemies.portal, 40.0, Color(0.2, 0.9, 0.9, 0.35))
