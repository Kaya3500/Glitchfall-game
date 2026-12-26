extends Node2D
# Player abilities shared with the main scene.

var player
var enemies
var fx
var weapon
var auto_mode := false
var gauge := 0.0
var dash_t := 0.0
var dash_cd := 0.0
var dash_dir := Vector2.RIGHT
var leap_t := 0.0
var leap_cd := 0.0
var leap_from := Vector2.ZERO
var leap_to := Vector2.ZERO
var parry_cd := 0.0
var slash_cd := 0.0
var combo := 0
var combo_t := 0.0
var arc_t := 0.0
var arc_dir := Vector2.RIGHT
var arc_reach := 75.0
var cut: Array = []
var was := {}
var trail_from := Vector2.ZERO
var trail_to := Vector2.ZERO
var trail_t := 0.0
var dash_buffer := 0.0
var leap_buffer := 0.0
var dash_ghosts: Array = []
var attack_buffer := 0.0
var swing_t := -1.0
var swing_duration := 0.0
var swing_dir := Vector2.RIGHT
var swing_hit := false
var swing_finisher := false
var swing_reach := 75.0
var parry_buffer := 0.0
var swing_pause := 0.0
var visual_events: Array = []
var parry_sound: AudioStreamWAV
var rift_distance := 260.0
var nova_radius := 160.0
var combo_window := 0.5

func visual_event(kind, at, direction, radius, duration):
	visual_events.append({"kind": kind, "pos": at, "dir": direction,
		"radius": radius, "age": 0.0, "duration": duration,
		"seed": randf() * TAU})
	if visual_events.size() > 32:
		visual_events.pop_front()

func _input(event):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		attack_buffer = 0.18
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		parry_buffer = 0.12
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_SPACE:
			dash_buffer = 0.12
		elif event.physical_keycode == KEY_SHIFT:
			leap_buffer = 0.12

func _ready():
	enemies.enemy_hit.connect(on_hit)
	enemies.parried.connect(on_parry)
	weapon.enabled = auto_mode
	parry_sound = make_parry_sound()

func on_hit():
	gauge = minf(100.0, gauge + 6.0)

func on_parry():
	gauge = minf(100.0, gauge + 30.0)
	visual_event("parry", player.position, Vector2.RIGHT, 58.0, 0.35)
	fx.shake = 5.0
	enemies.hitstop()
	var sound = AudioStreamPlayer.new()
	sound.stream = parry_sound
	add_child(sound)
	sound.finished.connect(sound.queue_free)
	sound.play()

func make_parry_sound() -> AudioStreamWAV:
	var rate := 22050
	var count := int(rate * 0.14)
	var bytes = PackedByteArray()
	bytes.resize(count * 2)
	for i in count:
		var t = float(i) / rate
		var envelope = pow(1.0 - float(i) / count, 2.0)
		var wave = sin(TAU * (950.0 * t + 3800.0 * t * t))
		bytes.encode_s16(i * 2, int(wave * envelope * 12000.0))
	var stream = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = bytes
	return stream

func pressed(key, down) -> bool:
	var now = down and not was.get(key, false)
	was[key] = down
	return now

func _process(delta):
	queue_redraw()
	player.attack_pose = -1
	for event in visual_events:
		event.age += delta
	visual_events = visual_events.filter(func(event): return event.age < event.duration)
	dash_buffer -= delta
	leap_buffer -= delta
	attack_buffer -= delta
	parry_buffer -= delta
	for ghost in dash_ghosts:
		ghost.life -= delta
	dash_ghosts = dash_ghosts.filter(func(ghost): return ghost.life > 0)
	dash_cd -= delta
	leap_cd -= delta
	parry_cd -= delta
	slash_cd -= delta
	combo_t -= delta
	arc_t -= delta
	trail_t -= delta
	player.inv -= delta
	player.parry -= delta
	var aim = player.position.direction_to(get_global_mouse_position())
	if aim == Vector2.ZERO:
		aim = Vector2.RIGHT
	if pressed("mode", Input.is_physical_key_pressed(KEY_TAB)):
		auto_mode = not auto_mode
		weapon.enabled = auto_mode
		swing_t = -1.0
	if parry_buffer > 0 and parry_cd <= 0:
		parry_buffer = 0
		player.parry = 0.22
		parry_cd = 0.6
		swing_t = -1.0
	if leap_buffer > 0 and leap_cd <= 0 and leap_t <= 0:
		leap_buffer = 0
		start_leap()
	if dash_buffer > 0 and dash_cd <= 0 and leap_t <= 0:
		dash_buffer = 0
		var movement = player.input_direction()
		dash_dir = movement if movement != Vector2.ZERO else aim
		player.face_vector(dash_dir)
		dash_t = 0.15
		dash_cd = 0.8
		player.inv = maxf(player.inv, 0.2)
		cut.clear()
		swing_t = -1.0
		visual_event("dash", player.position, dash_dir, 90.0, 0.28)
	if leap_t > 0:
		leap_t -= delta
		player.position = leap_from.lerp(leap_to, 1.0 - maxf(leap_t, 0.0) / 0.22)
		if leap_t <= 0:
			area_hit(player.position, 70.0, weapon.data.damage * 2.0)
			fx.shake = 7.0
			visual_event("ring", player.position, Vector2.RIGHT, 90.0, 0.4)
	elif dash_t > 0:
		dash_ghosts.append({"pos": player.position, "life": 0.16,
			"frame": player.facing_direction * 4 + player._anim_frame})
		dash_t -= delta
		player.position += dash_dir * 700.0 * delta
		for e in enemies.list:
			if not cut.any(func(c): return is_same(c, e)) and e.pos.distance_to(player.position) < e.r + 24.0:
				cut.append(e)
				enemies.hit(e, weapon.data.damage * 1.5)
				if e.hp <= 0:
					dash_cd = 0
		enemies.cleanup()
	player.locked = leap_t > 0 or dash_t > 0
	player.lift = 24.0 * sin(PI * clampf(1.0 - leap_t / 0.22, 0.0, 1.0)) if leap_t > 0 else 0.0
	if player.locked:
		queue_redraw()
		return
	update_swing(delta)
	if pressed("thrust", Input.is_physical_key_pressed(KEY_Q)) and gauge >= 35:
		gauge -= 35
		trail_from = player.position
		player.position += aim * rift_distance
		trail_to = player.position
		trail_t = 0.2
		visual_event("rift", trail_from, aim, rift_distance, 0.4)
		player.inv = maxf(player.inv, 0.25)
		for e in enemies.list:
			var near = Geometry2D.get_closest_point_to_segment(e.pos, trail_from, trail_to)
			if near.distance_to(e.pos) < 40.0 + e.r:
				enemies.hit(e, weapon.data.damage * 2.0)
		enemies.cleanup()
		fx.shake = 8.0
	elif pressed("sweep", Input.is_physical_key_pressed(KEY_E)) and gauge >= 50:
		gauge -= 50
		area_hit(player.position, nova_radius, weapon.data.damage * 1.5)
		arc_dir = aim
		arc_reach = nova_radius
		arc_t = 0.25
		visual_event("ring", player.position, aim, nova_radius + 10.0, 0.5)
		player.inv = maxf(player.inv, 0.25)
		fx.shake = 8.0
	elif not auto_mode and swing_t < 0 and slash_cd <= 0 and player.parry <= 0 and (attack_buffer > 0 or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)):
		attack_buffer = 0.0
		combo = (combo + 1) % 3 if combo_t > 0 else 0
		combo_t = combo_window
		swing_finisher = combo == 2
		swing_dir = aim
		swing_reach = weapon.data.reach * (1.25 if swing_finisher else 1.0)
		var speed_scale = clampf(1.5 / weapon.data.cooldown, 0.6, 2.5)
		swing_duration = (0.28 if swing_finisher else 0.20) / speed_scale
		swing_t = 0.0
		swing_hit = false
	if swing_t >= 0 and swing_duration > 0:
		player.attack_pose = combo
		player.attack_direction = player.direction_for_vector(swing_dir)
		player.attack_progress = clampf(swing_t / swing_duration, 0.0, 1.0)
	queue_redraw()

func update_swing(delta):
	if swing_t < 0:
		return
	if swing_pause > 0:
		swing_pause -= delta
		return
	swing_t += delta
	if not swing_hit and swing_t >= swing_duration * 0.32:
		swing_hit = true
		var hits = enemies.slash(swing_dir, swing_reach, weapon.data.damage * (2.0 if swing_finisher else 1.0))
		if hits > 0:
			swing_pause = 0.045 if swing_finisher else 0.025
			fx.shake = 4.0 if swing_finisher else 2.0
			visual_event("impact", player.position + swing_dir * swing_reach * 0.65,
				swing_dir, 42.0 if swing_finisher else 25.0, 0.26)
	if swing_t >= swing_duration:
		swing_t = -1.0
		slash_cd = 0.03

func start_leap():
	var mouse = get_global_mouse_position()
	var best = null
	for e in enemies.list:
		if player.position.distance_to(e.pos) < 330.0 and mouse.distance_to(e.pos) < 130.0:
			if best == null or mouse.distance_to(e.pos) < mouse.distance_to(best.pos):
				best = e
	if best == null:
		return
	leap_from = player.position
	leap_to = best.pos
	leap_t = 0.22
	leap_cd = 1.2
	player.inv = maxf(player.inv, 0.4)
	dash_t = 0.0
	swing_t = -1.0

func area_hit(at, radius, damage):
	for e in enemies.list:
		if e.pos.distance_to(at) < radius + e.r:
			enemies.hit(e, damage)
	enemies.cleanup()

func _draw():
	var p = player.position
	if swing_t >= 0 and swing_duration > 0:
		var progress = clampf(swing_t / swing_duration, 0.0, 1.0)
		var direction = -1.0 if combo == 1 else 1.0
		var angle = swing_dir.angle() + lerpf(-1.25, 1.25, smoothstep(0.0, 1.0, progress)) * direction
		var alpha = sin(progress * PI)
		var width = 17.0 if swing_finisher else 10.0
		for i in 18:
			var a = float(i) / 18.0
			var b = float(i + 1) / 18.0
			var aa = angle - direction * (1.0 - a) * 1.35
			var ab = angle - direction * (1.0 - b) * 1.35
			var r = swing_reach * 0.9
			var pts = PackedVector2Array([
				p + Vector2.from_angle(aa) * (r - width * a),
				p + Vector2.from_angle(aa) * r,
				p + Vector2.from_angle(ab) * r,
				p + Vector2.from_angle(ab) * (r - width * b)])
			draw_colored_polygon(pts, Color(0.25, 0.9, 1.0, alpha * b * 0.85))
			draw_line(pts[1], pts[2], Color(0.85, 1.0, 1.0, alpha * b), 2.0)
	for event in visual_events:
		draw_visual_event(event)
	for ghost in dash_ghosts:
		var opacity = ghost.life / 0.16
		draw_set_transform(ghost.pos)
		draw_texture_rect_region(player.DUELIST_RUN, Rect2(-32, -32, 64, 64),
			Rect2(ghost.frame * 128, 0, 128, 128), Color(0.3, 0.95, 1.0, opacity * 0.45))
		draw_set_transform(Vector2.ZERO)
	# The attack sprites hold their own sword, so hide this one while swinging.
	if not auto_mode and swing_t < 0:
		var aim = p.direction_to(get_global_mouse_position())
		if aim == Vector2.ZERO:
			aim = Vector2.RIGHT
		if swing_t >= 0 and swing_duration > 0:
			var progress = clampf(swing_t / swing_duration, 0.0, 1.0)
			var direction = -1.0 if combo == 1 else 1.0
			aim = swing_dir.rotated(lerpf(-1.25, 1.25, smoothstep(0.0, 1.0, progress)) * direction)
		var side = aim.orthogonal()
		var base = p + aim * 14.0
		var tip = p + aim * 43.0
		var mid = p + aim * 24.0
		draw_colored_polygon(PackedVector2Array([base, mid + side * 5.0, tip, mid - side * 5.0]), Color("3ee6e0"))
		draw_line(base, tip, Color.WHITE, 2.0)
		draw_line(mid - side * 8.0, mid + side * 8.0, Color("ff3b5c"), 3.0)
	if player.parry > 0:
		draw_arc(p, 24.0, 0, TAU, 32, Color.YELLOW, 3.0)
	if dash_t > 0:
		draw_line(p - dash_dir * 60.0, p, Color("3ee6e0"), 6.0)
	if arc_t > 0:
		draw_arc(p, arc_reach * 0.8, 0.0, TAU, 64, Color(0.3, 0.95, 1.0, arc_t * 2.5), 3.0, true)
	if trail_t > 0:
		draw_line(trail_from, trail_to, Color("3ee6e0"), 12.0 * trail_t / 0.2)

func draw_visual_event(event):
	var t = clampf(event.age / event.duration, 0.0, 1.0)
	var fade = 1.0 - t
	var origin: Vector2 = event.pos
	var direction: Vector2 = event.dir
	var radius: float = event.radius
	match event.kind:
		"parry":
			var r = radius * (1.0 - pow(1.0 - t, 3.0))
			draw_arc(origin, r, 0, TAU, 48, Color(1, 0.85, 0.35, fade), 5.0 * fade, true)
			draw_line(origin - Vector2(r, 0), origin + Vector2(r, 0), Color(1, 1, 0.8, fade), 3.0 * fade, true)
			draw_line(origin - Vector2(0, r), origin + Vector2(0, r), Color(1, 1, 0.8, fade), 3.0 * fade, true)
		"ring":
			var r = radius * (1.0 - pow(1.0 - t, 3.0))
			for i in 8:
				var a = event.seed + TAU * i / 8.0 + t * 0.3
				draw_arc(origin, r, a, a + 0.62, 18, Color(0.3, 0.9, 1.0, fade), 7.0 * fade + 1.0, true)
				draw_arc(origin, r * 0.88, a, a + 0.4, 14, Color(0.85, 0.7, 1.0, fade), 2.0, true)
		"rift":
			var end = origin + direction * radius
			var side = direction.orthogonal()
			draw_line(origin, end, Color(0.2, 0.8, 1.0, fade * 0.3), 26.0 * fade, true)
			draw_line(origin, end, Color(0.8, 1.0, 1.0, fade), 4.0 * fade, true)
			for i in 7:
				var offset = side * sin(event.seed + i * 2.4) * 25.0 * fade
				var start = origin.lerp(end, float(i) / 10.0) + offset
				draw_line(start, start + direction * 45.0 * fade, Color(0.4, 0.9, 1.0, fade), 2.0, true)
		"dash", "impact":
			for i in 12:
				var angle = event.seed + TAU * i / 12.0
				var ray = Vector2.from_angle(angle)
				if event.kind == "dash":
					ray = (-direction + direction.orthogonal() * sin(angle) * 0.7).normalized()
				var at = origin + ray * radius * t
				draw_line(at, at + ray * (8.0 + 12.0 * fade) * fade, Color(0.45, 0.95, 1.0, fade), 2.5 * fade + 0.5, true)
