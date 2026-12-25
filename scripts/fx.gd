extends Node2D

var bits: Array = []
var labels := 0
var shake := 0.0
var camera: Camera2D

func number(pos, value):
	if labels >= 60:
		return
	labels += 1
	var l = Label.new()
	l.text = str(int(value))
	l.size = Vector2(40, 16)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = pos + Vector2(-20 + randf_range(-6, 6), -20)
	l.add_theme_font_size_override("font_size", 11)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 3)
	add_child(l)
	var y = l.position.y
	var t = l.create_tween()
	t.tween_property(l, "position:y", y - 14.0, 0.15).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_property(l, "position:y", y - 9.0, 0.3)
	t.parallel().tween_property(l, "modulate:a", 0.0, 0.3)
	t.tween_callback(func():
		labels -= 1
		l.queue_free())

func halves(pos, way, r):
	for side in [-1.0, 1.0]:
		if bits.size() < 400:
			bits.append({"pos": pos, "vel": way.orthogonal() * side * 90.0 + way * 40.0, "life": 0.35, "size": r, "color": Color("b47cf0")})

func burst(pos, count):
	var colors = [Color("8ffcff"), Color("c77dff"), Color("ff6b85"), Color.WHITE]
	for i in count:
		if bits.size() < 400:
			bits.append({"pos": pos, "vel": Vector2.from_angle(randf() * TAU) * randf_range(40, 150), "life": randf_range(0.25, 0.5), "size": randf_range(2.0, 5.0), "color": colors.pick_random()})

func _process(delta):
	for b in bits:
		b.pos += b.vel * delta
		b.life -= delta
	bits = bits.filter(func(b): return b.life > 0.0)
	shake = move_toward(shake, 0.0, 30.0 * delta)
	camera.offset = Vector2(randf_range(-shake, shake), randf_range(-shake, shake))
	queue_redraw()

func _draw():
	for b in bits:
		draw_rect(Rect2(b.pos, Vector2(b.size, b.size)), Color(b.color, minf(b.life * 3.0, 1.0)))
