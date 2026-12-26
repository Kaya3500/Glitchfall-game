extends Node2D
# Player abilities shared with the main scene.
const BLADE_POINTS = preload("res://data/nocturne_blade_points.json")

var art_tree = preload("res://scripts/art_tree.gd").new()
var art_combat = preload("res://scripts/art_combat.gd").new()
var rhythm = preload("res://scripts/rhythm.gd").new()
var swing_on_beat := false
var parry_on_beat := false
var surge_t := 0.0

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
var lunge_left := 0.0
var flow := 0
var flow_t := 0.0
var last_hp := 100.0
var visual_events: Array = []
var parry_sound: AudioStreamWAV
var rift_distance := 260.0
var nova_radius := 160.0
var combo_window := 0.5
var hit_slot := 0
var attack_speed := 1.0 # grows with each level

func visual_event(kind, at, direction, radius, duration, tint := Color.WHITE):
	visual_events.append({"kind": kind, "pos": at, "dir": direction,
		"radius": radius, "age": 0.0, "duration": duration,
		"seed": randf() * TAU, "tint": tint})
	if visual_events.size() > 32:
		visual_events.pop_front()

func _input(event):
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		attack_buffer = 0.28
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		parry_buffer = 0.12
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_SPACE:
			dash_buffer = 0.18
		elif event.physical_keycode == KEY_SHIFT:
			leap_buffer = 0.12

func _ready():
	add_child(rhythm)
	art_combat.tree = art_tree
	art_combat.combat = self
	enemies.enemy_hit.connect(on_hit)
	enemies.parried.connect(on_parry)
	weapon.enabled = auto_mode
	weapon.on_sword_hits = on_sword_hits
	parry_sound = make_parry_sound()

func on_hit():
	gauge = minf(100.0, gauge + 6.0)
	flow = mini(flow + 1, 99)
	flow_t = 1.15

func beat_reward():
	rhythm.reward()
	gauge = minf(100.0, gauge + 4.0)
	if rhythm.streak % 4 == 0:
		surge_t = 1.2
		visual_event("element", player.position, Vector2.RIGHT, 65.0, 0.3, Color("ffe16a"))

func on_parry():
	if parry_on_beat:
		beat_reward()
	else:
		rhythm.miss()
	flow = mini(flow + 2, 99)
	flow_t = 1.4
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
	rhythm.advance(delta)
	surge_t = maxf(0.0, surge_t - delta)
	art_combat.tick(delta)
	queue_redraw()
	flow_t -= delta
	if flow_t <= 0 or player.hp < last_hp:
		flow = 0
	last_hp = player.hp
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
		parry_on_beat = rhythm.on_beat()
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
		dash_cd = 0.55 if surge_t > 0 else 0.7
		player.inv = maxf(player.inv, 0.2)
		cut.clear()
		swing_t = -1.0
		lunge_left = 0.0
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
	var cast_used := false
	if pressed("art_left", Input.is_physical_key_pressed(KEY_Q)):
		cast_used = art_combat.cast(0, false, aim)
	elif pressed("art_right", Input.is_physical_key_pressed(KEY_E)):
		cast_used = art_combat.cast(1, false, aim)
	elif pressed("ult_left", Input.is_physical_key_pressed(KEY_Z)):
		cast_used = art_combat.cast(0, true, aim)
	elif pressed("ult_right", Input.is_physical_key_pressed(KEY_X)):
		cast_used = art_combat.cast(1, true, aim)
	elif pressed("resonance", Input.is_physical_key_pressed(KEY_C)):
		cast_used = art_combat.resonance(aim)
	if cast_used:
		if rhythm.on_beat():
			beat_reward()
		else:
			rhythm.miss()
		swing_t = -1.0
	elif not auto_mode and swing_t < 0 and slash_cd <= 0 and player.parry <= 0 and (attack_buffer > 0 or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)):
		attack_buffer = 0.0
		combo = (combo + 1) % 3 if combo_t > 0 else 0
		swing_finisher = combo == 2
		swing_dir = aim
		# Gently correct near-misses toward a nearby target inside the aimed cone.
		var assist = find_lunge_target(aim)
		if assist != null:
			swing_dir = player.position.direction_to(assist.pos)
			lunge_left = minf(22.0 if swing_finisher else 16.0,
				maxf(0.0, player.position.distance_to(assist.pos) - weapon.data.reach * 0.55))
		else:
			lunge_left = 0.0
		player.face_vector(swing_dir)
		swing_reach = weapon.data.reach * (1.25 if swing_finisher else 1.0)
		var speed_scale = clampf(1.5 / weapon.data.cooldown, 0.6, 2.5) * attack_speed * (1.18 if surge_t > 0 else 1.0)
		swing_duration = (0.36 if swing_finisher else 0.25) / speed_scale
		swing_on_beat = rhythm.on_beat_after(swing_duration * 0.45)
		# The chain window starts near the end of the swing.
		combo_t = swing_duration + combo_window - 0.2
		swing_t = 0.0
		swing_hit = false
	if swing_t >= 0 and swing_duration > 0:
		player.attack_pose = combo
		player.attack_direction = player.direction_for_vector(swing_dir)
		player.attack_motion_dir = swing_dir
		player.attack_progress = clampf(swing_t / swing_duration, 0.0, 1.0)
	queue_redraw()

func on_sword_hits(targets: Array, slot: int = -1, timed: bool = false):
	if targets.is_empty():
		return
	if slot < 0 and auto_mode and rhythm.on_beat():
		timed = true
		beat_reward()
	var active_slot := hit_slot if slot < 0 else slot
	var art: String = art_tree.equipped[active_slot]
	hit_slot = 1 - active_slot
	for e in targets:
		if timed and not e.boss and not e.get("duelist", false):
			e.stagger_t = 0.12
		match art:
			"Fire":
				e.burn_t = maxf(float(e.get("burn_t", 0)), 1.5)
				e.burn_dps = weapon.data.damage * 0.22
			"Frost":
				e.frost_t = 1.8
				e.frost_slow = 0.68
			"Void":
				if not e.boss and not e.get("duelist", false):
					e.pos = e.pos.move_toward(player.position, 12.0)
			"Lightning":
				pass
	if art == "Lightning":
		var source = targets[0]
		var nearest = null
		var distance := 100.0
		for e in enemies.list:
			if not targets.has(e) and e.hp > 0 and e.pos.distance_to(source.pos) < distance:
				nearest = e
				distance = e.pos.distance_to(source.pos)
		if nearest != null:
			visual_event("lightning", source.pos, source.pos.direction_to(nearest.pos), distance, 0.25)
			enemies.hit(nearest, weapon.data.damage * 0.35)

func update_swing(delta):
	if swing_t < 0:
		return
	if swing_pause > 0:
		swing_pause -= delta
		return
	var previous := swing_t
	swing_t += delta
	# Travel during the opening of the cut, so each hit carries into the next.
	var advance := clampf((minf(swing_t, swing_duration * 0.40) - minf(previous, swing_duration * 0.40)) / maxf(swing_duration * 0.40, 0.001), 0.0, 1.0)
	var step := minf(lunge_left, 40.0 * advance)
	player.position += swing_dir * step
	lunge_left -= step
	if not swing_hit and swing_t >= swing_duration * 0.45:
		swing_hit = true
		var hits = enemies.slash(swing_dir, swing_reach, weapon.data.damage * (2.0 if swing_finisher else 1.0), on_sword_hits.bind(combo % 2, swing_on_beat))
		if hits > 0:
			if swing_on_beat:
				beat_reward()
			else:
				rhythm.miss()
			swing_pause = 0.045 if swing_finisher else 0.025
			fx.shake = 4.0 if swing_finisher else 2.0
	if swing_t >= swing_duration:
		swing_t = -1.0
		slash_cd = 0.03

func find_lunge_target(aim: Vector2):
	var best = null
	var best_score := INF
	for e in enemies.list:
		var offset: Vector2 = e.pos - player.position
		var distance := offset.length()
		if distance <= 0.01 or distance > weapon.data.reach + 20.0:
			continue
		var angle := absf(aim.angle_to(offset))
		if angle > 0.40:
			continue
		var score := distance + angle * 35.0
		if score < best_score:
			best_score = score
			best = e
	return best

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
	lunge_left = 0.0

func area_hit(at, radius, damage):
	for e in enemies.list:
		if e.pos.distance_to(at) < radius + e.r:
			enemies.hit(e, damage)
	enemies.cleanup()

func _draw():
	var p = player.position
	var beat_glow: float = pow(1.0 - rhythm.grid_phase(), 3.0)
	draw_arc(p + Vector2(0, 10), 14.0 + beat_glow * 3.0, 0, TAU, 32,
		Color(1.0, 0.88, 0.4, 0.12 + beat_glow * 0.28), 1.0, true)
	for field in art_combat.fields:
		var tint := Color(art_tree.ARTS[field.art].color)
		draw_circle(field.pos, field.radius, Color(tint, 0.07))
		draw_arc(field.pos, field.radius, 0, TAU, 48, Color(tint, 0.55), 2.0, true)
	if swing_t >= 0 and swing_duration > 0:
		var progress = clampf(swing_t / swing_duration, 0.0, 1.0)
		var offset: Vector2 = player.attack_visual_offset(progress, combo, swing_dir)
		draw_blade_trail(p + offset, progress)
	for event in visual_events:
		draw_visual_event(event)
	for ghost in dash_ghosts:
		var opacity = ghost.life / 0.16
		draw_set_transform(ghost.pos)
		draw_texture_rect_region(player.DUELIST_RUN, Rect2(-48, -48, 96, 96),
			Rect2(ghost.frame * 256, 0, 256, 256), Color(0.3, 0.95, 1.0, opacity * 0.45))
		draw_set_transform(Vector2.ZERO)
	if player.parry > 0:
		draw_arc(p, 24.0, 0, TAU, 32, Color.YELLOW, 3.0)
	if dash_t > 0:
		draw_line(p - dash_dir * 60.0, p, Color("3ee6e0"), 6.0)
	if arc_t > 0:
		draw_arc(p, arc_reach * 0.8, 0.0, TAU, 64, Color(0.3, 0.95, 1.0, arc_t * 2.5), 3.0, true)
	if trail_t > 0:
		draw_line(trail_from, trail_to, Color("3ee6e0"), 12.0 * trail_t / 0.2)

func blade_at(progress: float) -> Array:
	var direction = player.direction_for_vector(swing_dir)
	var frames = BLADE_POINTS.data[direction][combo]
	var frame: float = player.attack_frame_at(progress)
	var index = mini(int(frame), 6)
	var weight = clampf(frame - index, 0.0, 1.0)
	var heel = Vector2(frames[index][0][0], frames[index][0][1]).lerp(
		Vector2(frames[index + 1][0][0], frames[index + 1][0][1]), weight)
	var tip = Vector2(frames[index][1][0], frames[index][1][1]).lerp(
		Vector2(frames[index + 1][1][0], frames[index + 1][1][1]), weight)
	return [heel, tip]

func draw_blade_trail(origin: Vector2, progress: float):
	var strength = smoothstep(0.30, 0.39, progress) * (1.0 - smoothstep(0.54, 0.69, progress))
	if strength <= 0.01:
		return
	# A tapered wash between the blade's past positions gives the cut a
	# painted edge. It stays attached to the swing and vanishes on recovery.
	var steel := Color("c7c4b5").lerp(Color(art_tree.ARTS[art_tree.equipped[combo % 2]].color), 0.45)
	var history := 0.095 if combo != 2 else 0.11
	var previous = blade_at(maxf(0.0, progress - history))
	var old_edge: Vector2 = origin + previous[1]
	var old_inside := old_edge
	for i in range(1, 17):
		var fraction := float(i) / 16.0
		var pose = blade_at(maxf(0.0, progress - (1.0 - fraction) * history))
		var taper := sin(PI * fraction)
		var edge: Vector2 = origin + pose[1]
		var inside: Vector2 = origin + pose[1].lerp(pose[0], 0.42 * taper)
		var wash := Color(steel, strength * taper * 0.42)
		draw_stroke_triangle(old_edge, edge, inside, wash)
		draw_stroke_triangle(old_edge, inside, old_inside, wash)
		if old_edge.distance_to(edge) > 0.1:
			draw_line(old_edge, edge, Color("eee9d9", strength * taper * 0.8),
				0.6 + taper * 0.7, true)
		old_edge = edge
		old_inside = inside

func draw_stroke_triangle(a: Vector2, b: Vector2, c: Vector2, color: Color):
	if absf((b - a).cross(c - a)) > 0.01:
		draw_colored_polygon(PackedVector2Array([a, b, c]), color)

func draw_visual_event(event):
	var t = clampf(event.age / event.duration, 0.0, 1.0)
	var fade = 1.0 - t
	var origin: Vector2 = event.pos
	var direction: Vector2 = event.dir
	var radius: float = event.radius
	match event.kind:
		"element":
			var tint: Color = event.tint
			var r := radius * (1.0 - pow(1.0 - t, 3.0))
			draw_arc(origin, r, 0, TAU, 64, Color(tint, fade * 0.8), 4.0 * fade + 1.0, true)
			for i in 8:
				var ray := Vector2.from_angle(event.seed + TAU * i / 8.0)
				draw_line(origin + ray * r * 0.7, origin + ray * r, Color(tint, fade), 2.0, true)
		"lightning":
			var side = direction.orthogonal()
			var last := origin
			for i in range(1, 10):
				var point = origin + direction * radius * float(i) / 9.0
				if i < 9:
					point += side * sin(event.seed + i * 2.7) * 12.0 * fade
				draw_line(last, point, Color(0.3, 0.65, 1.0, fade), 6.0 * fade, true)
				draw_line(last, point, Color(0.9, 1.0, 1.0, fade), 2.0 * fade, true)
				last = point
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

