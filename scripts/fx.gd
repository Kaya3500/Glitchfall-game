extends Node2D

var bits: Array = []
var labels := 0
var shake := 0.0
var camera: Camera2D
var dissolves: Array = []
var impacts: Array = []
var hit_audio := AudioStreamPlayer.new()
var last_sound_ms := -1000
var cut_frames := {}
var severed: Array = []

func _ready():
	var crawler: Texture2D = preload("res://assets/sprites/fodder_crawler.png")
	var source = crawler.get_image()
	for frame in 4:
		for slope in 2:
			var pieces: Array = []
			for side in 2:
				var image = source.get_region(Rect2i(frame * 32, 0, 32, 32))
				image.convert(Image.FORMAT_RGBA8)
				for y in 32:
					for x in 32:
						var half = x + y < 31 if slope == 0 else x < y
						if half != (side == 0):
							image.set_pixel(x, y, Color.TRANSPARENT)
				pieces.append(ImageTexture.create_from_image(image))
			cut_frames[Vector2i(frame, slope)] = pieces
	# Short synthesized impact, shared by all hits.
	var rate := 22050
	var count := int(rate * 0.105)
	var data := PackedByteArray()
	data.resize(count * 2)
	var noise := 0.0
	for i in count:
		var t := float(i) / rate
		noise = lerpf(noise, randf_range(-1.0, 1.0), 0.65)
		var punch = sin(TAU * (190.0 * t - 550.0 * t * t))
		var sample = (noise * 0.7 + punch * 0.45) * pow(1.0 - float(i) / count, 2.5)
		data.encode_s16(i * 2, int(clampf(sample, -1.0, 1.0) * 23000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = data
	hit_audio.stream = stream
	hit_audio.max_polyphony = 4
	hit_audio.volume_db = -8.0
	add_child(hit_audio)

func impact(pos: Vector2, direction: Vector2, lethal: bool):
	var dir = direction.normalized() if direction != Vector2.ZERO else Vector2.RIGHT
	if impacts.size() >= 100:
		impacts.pop_front()
	impacts.append({"pos": pos, "dir": dir, "age": 0.0, "lethal": lethal})
	shake = maxf(shake, 3.0 if lethal else 1.4)
	var now = Time.get_ticks_msec()
	if now - last_sound_ms >= 35:
		hit_audio.pitch_scale = randf_range(0.72, 0.84) if lethal else randf_range(0.95, 1.2)
		hit_audio.play()
		last_sound_ms = now

func sever(pos: Vector2, frame: int, direction: Vector2, mirrored: bool):
	if severed.size() >= 120:
		severed.pop_front()
	var slope = 0 if direction.x * direction.y >= 0.0 else 1
	if mirrored:
		slope = 1 - slope
	severed.append({"pos": pos, "pieces": cut_frames[Vector2i(frame, slope)],
		"dir": direction, "mirror": mirrored, "slope": slope, "age": 0.0})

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
	for corpse in severed:
		corpse.age += delta
	severed = severed.filter(func(corpse): return corpse.age < 0.42)
	for impact_event in impacts:
		impact_event.age += delta
	impacts = impacts.filter(func(event): return event.age < 0.22)
	for d in dissolves:
		d.age += delta
	dissolves = dissolves.filter(func(d): return d.age < 0.55)
	for b in bits:
		b.pos += b.vel * delta
		b.life -= delta
	bits = bits.filter(func(b): return b.life > 0.0)
	shake = move_toward(shake, 0.0, 30.0 * delta)
	camera.offset = Vector2(randf_range(-shake, shake), randf_range(-shake, shake))
	queue_redraw()

func _draw():
	for corpse in severed:
		var t = clampf(corpse.age / 0.42, 0.0, 1.0)
		var fade = 1.0 - smoothstep(0.38, 1.0, t)
		var axis = Vector2(1, 1) if corpse.slope == 0 else Vector2(1, -1)
		axis = axis.normalized()
		if corpse.mirror:
			axis.x *= -1.0
		for side in 2:
			var sign_value = -1.0 if side == 0 else 1.0
			var offset = axis * sign_value * (18.0 * (1.0 - pow(1.0 - t, 3.0)))
			offset += corpse.dir * 10.0 * t + Vector2(0, 13.0 * t * t)
			draw_set_transform(corpse.pos + offset, sign_value * 0.65 * t, Vector2(-1 if corpse.mirror else 1, 1))
			draw_texture_rect(corpse.pieces[side], Rect2(-16, -16, 32, 32), false, Color(1, 1, 1, fade))
		draw_set_transform(Vector2.ZERO)
		if t < 0.22:
			var tangent = axis.orthogonal()
			var length = 16.0 * (1.0 - t / 0.22)
			draw_line(corpse.pos - tangent * length, corpse.pos + tangent * length, Color(0.8, 1, 1, 1.0 - t / 0.22), 2.0, true)
	for event in impacts:
		var t = clampf(event.age / 0.22, 0.0, 1.0)
		var fade = 1.0 - t
		var pos: Vector2 = event.pos
		var dir: Vector2 = event.dir
		var tangent = dir.orthogonal().rotated(-0.35)
		var flash := pow(1.0 - t, 3.0)
		var extent := 17.0 if event.lethal else 11.0
		# Layered circles create a soft flash even with the compatibility renderer.
		for layer in range(4, 0, -1):
			var radius: float = extent * float(layer) / 4.0 * (0.65 + t * 0.6)
			draw_circle(pos, radius, Color(0.28, 0.86, 1.0, flash * 0.055),
				true, -1.0, true)
		if t < 0.72:
			var ring_t: float = t / 0.72
			var ring_radius := extent * (0.45 + 1.25 * ring_t)
			for arc in range(3):
				var angle := dir.angle() + arc * TAU / 3.0 + ring_t * 0.3
				draw_arc(pos, ring_radius, angle, angle + 0.72, 12,
					Color(0.52, 0.9, 1.0, (1.0 - ring_t) * 0.65), 1.25, true)
		var length = (10.0 if event.lethal else 7.0) * sin(PI * minf(t * 2.0 + 0.25, 1.0))
		draw_line(pos - tangent * length, pos + tangent * length,
			Color(0.35, 0.95, 1.0, fade), 3.0 * fade, true)
		draw_line(pos - tangent * length * 0.8, pos + tangent * length * 0.8,
			Color(1, 1, 0.9, fade), 1.5 * fade, true)
		for i in (7 if event.lethal else 5):
			var ray = dir.rotated(sin(i * 2.4) * 1.1)
			var start = pos + ray * (5.0 + 16.0 * t) * (1.0 + float(i % 2) * 0.3)
			draw_line(start - ray * 3.0 * fade, start + ray * 6.0 * fade,
				Color(0.35, 0.8, 1.0, fade * 0.35), 3.0 * fade, true)
			draw_line(start, start + ray * 7.0 * fade, Color(1.0, 0.83, 0.42, fade), 1.6 * fade, true)
	for d in dissolves:
		draw_dissolve(d)
	for b in bits:
		draw_rect(Rect2(b.pos, Vector2(b.size, b.size)), Color(b.color, minf(b.life * 3.0, 1.0)))

func death_glitch(pos: Vector2, texture: Texture2D, region: Rect2, radius: float):
	if dissolves.size() >= 120:
		return
	dissolves.append({"pos": pos, "texture": texture, "region": region,
		"radius": radius, "age": 0.0, "vertical": randf() < 0.3,
		"split": randf_range(0.42, 0.58), "turn": randf_range(-0.35, 0.35),
		"side": -1.0 if randf() < 0.5 else 1.0, "seed": randf() * 100.0})
	for i in 14:
		if bits.size() < 400:
			bits.append({"pos": pos + Vector2(randf_range(-radius, radius), randf_range(-radius, radius)),
				"vel": Vector2(randf_range(-65, 65), randf_range(-80, 35)),
				"life": randf_range(0.2, 0.5), "size": randf_range(1, 4),
				"color": [Color("80fff2"), Color("bf72ff"), Color.WHITE].pick_random()})

func draw_dissolve(d):
	var t = clampf(d.age / 0.55, 0, 1)
	var alpha = 1.0 - smoothstep(0.25, 1.0, t)
	var extent = (32.0 if d.region.size.x > 32 else 16.0) if d.texture != null else maxf(d.radius, 10.0)
	for side in 2:
		var start = 0.0 if side == 0 else d.split
		var fraction = d.split if side == 0 else 1.0 - d.split
		var sign_value = -1.0 if side == 0 else 1.0
		var axis = Vector2.RIGHT if d.vertical else Vector2.DOWN
		var offset = axis * sign_value * t * 20.0 + axis.orthogonal() * d.side * sign_value * t * 9.0
		offset.y += t * t * 10.0
		draw_set_transform(d.pos + offset, d.turn * sign_value * t)
		var dest = Rect2(-extent, -extent, extent * 2.0, extent * 2.0)
		var src: Rect2 = d.region
		if d.vertical:
			dest.position.x += extent * 2.0 * start
			dest.size.x *= fraction
			src.position.x += src.size.x * start
			src.size.x *= fraction
		else:
			dest.position.y += extent * 2.0 * start
			dest.size.y *= fraction
			src.position.y += src.size.y * start
			src.size.y *= fraction
		if d.texture != null:
			draw_texture_rect_region(d.texture, dest, src, Color(1, 1, 1, alpha))
		else:
			draw_rect(dest, Color(0.65, 0.4, 1.0, alpha))
		var a = dest.position
		var b = a + Vector2(dest.size.x, 0)
		if d.vertical:
			a = dest.position + Vector2(dest.size.x if side == 0 else 0, 0)
			b = a + Vector2(0, dest.size.y)
		elif side == 0:
			a.y += dest.size.y
			b.y += dest.size.y
		draw_line(a, b, Color(0.5, 1, 1, alpha), 1.5)
	draw_set_transform(Vector2.ZERO)
	for j in 4:
		var y = d.pos.y + sin(d.age * 65.0 + j * 8.0 + d.seed) * extent
		var x = d.pos.x + sin(d.age * 43.0 + j * 5.0) * extent
		draw_rect(Rect2(x, y, extent * (1.0 - t), 1.0), Color(0.5, 1, 1, alpha * 0.8))
