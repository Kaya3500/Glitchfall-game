extends Node2D
# Sword combat test. All tuning numbers are here or next to where they are used.
const REACH = 90.0
const FREEZE_HIT = 0.05
const FREEZE_PARRY = 0.12

var pos; var aim = Vector2.RIGHT; var hp; var gauge; var kills
var foes = []; var fx = []
var auto_mode = false
var slash_cd = 0.0; var combo = 0; var combo_t = 0.0
var dash_cd = 0.0; var dash_t = 0.0; var dash_dir = Vector2.RIGHT
var parry_t = 0.0; var parry_cd = 0.0
var stiff = 0.0; var inv = 0.0; var freeze = 0.0; var shake = 0.0; var spawn_t = 0.0
var buf = {}; var was = {}
var dashed = []
var leap_t = 0.0; var leap_cd = 0.0; var leap_from = Vector2.ZERO; var leap_to = Vector2.ZERO
var snd = {}
var art = {}

func _ready():
	get_window().content_scale_size = Vector2i(1280, 720)
	for key in ["idle", "run"]:
		var path = find_file("res://", "duelist_" + key + ".png")
		if path != "":
			art[key] = load(path)
	snd = {"swing": make_sound(0.08, 0.0, 0.25), "hit": make_sound(0.09, 140.0, 0.5),
		"parry": make_sound(0.25, 1300.0, 0.4), "kill": make_sound(0.15, 80.0, 0.6)}
	restart()

func find_file(folder, wanted):
	if FileAccess.file_exists(folder.path_join(wanted)) or ResourceLoader.exists(folder.path_join(wanted)):
		return folder.path_join(wanted)
	for sub in DirAccess.get_directories_at(folder):
		if sub.begins_with("."):
			continue
		var found = find_file(folder.path_join(sub), wanted)
		if found != "":
			return found
	return ""

func restart():
	pos = Vector2(640, 360); hp = 10; gauge = 0.0; kills = 0
	foes.clear(); fx.clear(); buf.clear(); dashed.clear()
	leap_t = 0.0; leap_cd = 0.0; dash_t = 0.0
	for i in 6:
		spawn(0)
	spawn(1); spawn(2)

func make_sound(length, tone, vol):
	var rate = 22050
	var n = int(rate * length)
	var data = PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var v = randf_range(-1.0, 1.0)
		if tone > 0.0:
			v = sin(TAU * tone * i / rate) * 0.8 + v * 0.2
		data.encode_s16(i * 2, int(v * vol * (1.0 - float(i) / n) * 32000))
	var s = AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = rate
	s.data = data
	return s

func play(key):
	var p = AudioStreamPlayer.new()
	p.stream = snd[key]
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()

func spawn(type):
	var side = randi() % 4
	var at = Vector2(randf_range(40, 1240), 40 if side == 0 else 680)
	if side > 1:
		at = Vector2(40 if side == 2 else 1240, randf_range(40, 680))
	foes.append({"type": type, "pos": at, "hp": [2, 5, 8][type], "r": [14.0, 22.0, 18.0][type],
		"state": "walk", "t": 1.0, "dir": Vector2.RIGHT, "push": Vector2.ZERO, "flash": 0.0})

func pressed(key, down):
	if down and not was.get(key, false):
		buf[key] = 0.15
	was[key] = down

func take(key):
	if buf.get(key, 0.0) > 0.0:
		buf[key] = 0.0
		return true
	return false

func _process(delta):
	for k in buf:
		buf[k] -= delta
	pressed("dash", Input.is_physical_key_pressed(KEY_SPACE))
	pressed("parry", Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT))
	pressed("thrust", Input.is_physical_key_pressed(KEY_Q))
	pressed("sweep", Input.is_physical_key_pressed(KEY_E))
	pressed("leap", Input.is_physical_key_pressed(KEY_SHIFT))
	pressed("mode", Input.is_physical_key_pressed(KEY_TAB))
	pressed("restart", Input.is_physical_key_pressed(KEY_R))
	if take("mode"):
		auto_mode = not auto_mode
	if take("restart"):
		restart()
	queue_redraw()
	if hp <= 0:
		shake = 0.0
		return
	if freeze > 0.0:
		freeze -= delta
		return
	slash_cd -= delta; combo_t -= delta; dash_cd -= delta; dash_t -= delta
	parry_t -= delta; parry_cd -= delta; stiff -= delta; inv -= delta
	leap_cd -= delta
	shake = max(0.0, shake - delta * 30.0)
	update_player(delta)
	update_foes(delta)
	for f in fx:
		f.t -= delta
		if f.has("vel"):
			f.pos += f.vel * delta
			f.vel *= 0.9
	fx = fx.filter(func(f): return f.t > 0.0)
	spawn_t -= delta
	if spawn_t <= 0.0 and foes.size() < 25:
		spawn_t = 0.7
		var roll = randf()
		spawn(2 if roll < 0.08 else (1 if roll < 0.18 else 0))

func update_player(delta):
	aim = (get_global_mouse_position() - pos).normalized()
	var move = Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))).normalized()
	if leap_t > 0.0:
		leap_t -= delta
		pos = leap_from.lerp(leap_to, 1.0 - max(leap_t, 0.0) / 0.22)
		if leap_t <= 0.0:
			land()
		return
	if leap_cd <= 0.0 and take("leap"):
		start_leap()
	if dash_cd <= 0.0 and take("dash"):
		dashed.clear()
		dash_dir = move if move != Vector2.ZERO else aim
		dash_t = 0.15; dash_cd = 0.8; inv = max(inv, 0.2); stiff = 0.0
	if dash_t > 0.0:
		pos += dash_dir * 900.0 * delta
		dash_cut()
	elif stiff <= 0.0:
		pos += move * 250.0 * delta
	pos = pos.clamp(Vector2(20, 20), Vector2(1260, 700))
	if stiff > 0.0:
		return
	if parry_cd <= 0.0 and take("parry"):
		parry_t = 0.22; parry_cd = 0.5; slash_cd = 0.25
	if gauge >= 35.0 and take("thrust"):
		sword_thrust()
	elif gauge >= 50.0 and take("sweep"):
		sword_sweep()
	elif slash_cd <= 0.0 and parry_t <= 0.0:
		if auto_mode:
			for e in foes:
				if pos.distance_to(e.pos) < REACH + e.r:
					slash((e.pos - pos).normalized(), 0.5, 0.45)
					break
		elif Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			slash(aim, 1.0, 0.22)

func dash_cut():
	for e in foes.duplicate():
		if e in dashed or pos.distance_to(e.pos) > e.r + 30.0:
			continue
		dashed.append(e)
		if e.type == 2 and e.state in ["walk", "windup"] and e.dir.dot(-dash_dir) > 0.3:
			spark(e.pos, Color.GRAY)
			play("parry")
			continue
		fx.append({"kind": "line", "pos": e.pos - dash_dir * 40.0, "to": e.pos + dash_dir * 40.0, "t": 0.12})
		hurt(e, 2.0, dash_dir * 250.0)
		gauge = min(100.0, gauge + 8.0)
		freeze = 0.03
		if e.hp <= 0:
			dash_cd = 0.0

func start_leap():
	var mouse = get_global_mouse_position()
	var best = null
	for e in foes:
		if pos.distance_to(e.pos) < 330.0 and mouse.distance_to(e.pos) < 130.0:
			if best == null or mouse.distance_to(e.pos) < mouse.distance_to(best.pos):
				best = e
	if best == null:
		return
	leap_from = pos
	leap_to = best.pos
	leap_t = 0.22; leap_cd = 1.2; inv = max(inv, 0.4); dash_t = 0.0; stiff = 0.0
	play("swing")

func land():
	fx.append({"kind": "line", "pos": pos + Vector2(-60, -60), "to": pos + Vector2(60, 60), "t": 0.15})
	var killed = false
	for e in foes.duplicate():
		if pos.distance_to(e.pos) < 70.0 + e.r:
			hurt(e, 4.0, (e.pos - leap_from).normalized() * 300.0)
			gauge = min(100.0, gauge + 8.0)
			killed = killed or e.hp <= 0
	if killed:
		leap_cd = 0.0; dash_cd = 0.0
	freeze = 0.08; shake = 9.0
	play("kill")

func shatter(e, push):
	var way = push.normalized()
	var side = way.orthogonal()
	for s2 in [-1.0, 1.0]:
		fx.append({"kind": "half", "pos": e.pos, "vel": side * s2 * 120.0 + way * 60.0, "a": (side * s2).angle(), "r": e.r, "t": 0.45})
	for i in 14:
		var v = Vector2.from_angle(randf() * TAU) * randf_range(60.0, 320.0) + way * 120.0
		fx.append({"kind": "bit", "pos": e.pos, "vel": v, "r": randf_range(3.0, 8.0), "t": randf_range(0.25, 0.6)})

func slash(dir, power, cooldown):
	combo = (combo + 1) % 3 if combo_t > 0.0 else 0
	combo_t = 0.6
	var finisher = combo == 2
	slash_cd = cooldown + (0.15 if finisher else 0.0)
	var reach = REACH * (1.25 if finisher else 1.0)
	fx.append({"kind": "arc", "pos": pos, "a": dir.angle(), "r": reach, "w": 1.3, "t": 0.12})
	play("swing")
	var landed = false
	for e in foes.duplicate():
		var to = e.pos - pos
		if to.length() < reach + e.r and abs(dir.angle_to(to)) < 1.3:
			if e.type == 2 and e.state in ["walk", "windup"] and e.dir.dot(-to.normalized()) > 0.3:
				spark(e.pos - e.dir * e.r, Color.GRAY)
				play("parry")
				continue
			hurt(e, power * (2.0 if finisher else 1.0), to.normalized() * (420.0 if finisher else 220.0))
			gauge = min(100.0, gauge + 6.0)
			landed = true
	if landed:
		freeze = FREEZE_HIT
		shake = 6.0 if finisher else 3.0
		dash_cd = 0.0
		play("hit")

func sword_thrust():
	gauge -= 35.0
	var start = pos
	pos = (pos + aim * 260.0).clamp(Vector2(20, 20), Vector2(1260, 700))
	fx.append({"kind": "line", "pos": start, "to": pos, "t": 0.2})
	for e in foes.duplicate():
		var near = Geometry2D.get_closest_point_to_segment(e.pos, start, pos)
		if near.distance_to(e.pos) < 40.0 + e.r:
			hurt(e, 4.0, aim * 350.0)
	art_end()

func sword_sweep():
	gauge -= 50.0
	fx.append({"kind": "arc", "pos": pos, "a": 0.0, "r": 160.0, "w": PI, "t": 0.25})
	for e in foes.duplicate():
		if pos.distance_to(e.pos) < 160.0 + e.r:
			hurt(e, 3.0, (e.pos - pos).normalized() * 600.0)
	art_end()

func art_end():
	stiff = 0.35; inv = 0.25; freeze = 0.09; shake = 9.0
	play("kill")

func spark(at, color):
	fx.append({"kind": "spark", "pos": at, "color": color, "t": 0.18})

func hurt(e, dmg, push):
	e.hp -= dmg
	e.flash = 0.1
	e.push = push
	spark(e.pos, Color.WHITE)
	if e.hp <= 0:
		foes.erase(e)
		kills += 1
		shatter(e, push)
		play("kill")

func attack_player(e, dmg):
	if parry_t > 0.0:
		e.state = "stun"; e.t = 1.5
		e.push = (e.pos - pos).normalized() * 250.0
		gauge = min(100.0, gauge + 30.0)
		freeze = FREEZE_PARRY; shake = 8.0; parry_cd = 0.0
		spark(pos + (e.pos - pos).normalized() * 25.0, Color.YELLOW)
		play("parry")
	elif inv <= 0.0:
		hp -= dmg
		inv = 0.8; shake = 10.0
		play("hit")

func update_foes(delta):
	for e in foes:
		e.flash -= delta
		e.t -= delta
		e.pos += e.push * delta
		e.push = e.push.move_toward(Vector2.ZERO, 1800.0 * delta)
		var to = pos - e.pos
		var d = to.length()
		if e.state == "walk":
			e.dir = to.normalized()
			e.pos += e.dir * [90.0, 70.0, 110.0][e.type] * delta
			if e.type == 0 and d < e.r + 14.0 and inv <= 0.0 and dash_t <= 0.0:
				attack_player(e, 1)
			elif e.type == 1 and d < 320.0 and e.t <= 0.0:
				e.state = "windup"; e.t = 0.7
			elif e.type == 2 and d < 85.0 and e.t <= 0.0:
				e.state = "windup"; e.t = 0.55
		elif e.state == "windup" and e.t <= 0.0:
			e.state = "attack"
			e.t = 0.5 if e.type == 1 else 0.15
			if e.type == 2:
				fx.append({"kind": "arc", "pos": e.pos, "a": e.dir.angle(), "r": 90.0, "w": 1.0, "t": 0.15})
				if d < 105.0 and abs(e.dir.angle_to(to)) < 1.0:
					attack_player(e, 2)
		elif e.state == "attack":
			if e.type == 1:
				e.pos += e.dir * 600.0 * delta
				if e.pos.distance_to(pos) < e.r + 16.0:
					attack_player(e, 2)
					if e.state == "attack":
						e.state = "rest"; e.t = 0.9
			if e.state == "attack" and e.t <= 0.0:
				e.state = "rest"; e.t = 0.9
		elif e.state in ["rest", "stun"] and e.t <= 0.0:
			e.state = "walk"; e.t = 0.8
		e.pos = e.pos.clamp(Vector2(20, 20), Vector2(1260, 700))

func text(at, s, size, color = Color.WHITE):
	draw_string(ThemeDB.fallback_font, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func _draw():
	var off = Vector2(randf_range(-shake, shake), randf_range(-shake, shake))
	draw_set_transform(off)
	draw_rect(Rect2(-20, -20, 1320, 760), Color(0.1, 0.11, 0.14))
	for e in foes:
		var c = [Color(0.45, 0.75, 0.45), Color(0.75, 0.45, 0.3), Color(0.8, 0.3, 0.35)][e.type]
		if e.state == "stun":
			c = Color(0.5, 0.5, 0.9)
		if e.flash > 0.0:
			c = Color.WHITE
		if e.state == "windup":
			if e.type == 1:
				draw_line(e.pos, e.pos + e.dir * 300.0, Color(1, 0.2, 0.2, 0.5), 6.0)
			else:
				draw_circle(e.pos, e.r + 8.0, Color(1, 0.9, 0.2, 0.6))
		if e.type == 2 and art.has("idle") and art.has("run"):
			var sheet = art["run"] if e.state == "walk" else art["idle"]
			var frame = int(Time.get_ticks_msec() / 120) % 4
			var tint = Color(3, 3, 3) if e.flash > 0.0 else (Color(0.6, 0.6, 1.0) if e.state == "stun" else Color.WHITE)
			draw_texture_rect_region(sheet, Rect2(e.pos - Vector2(48, 56), Vector2(96, 96)), Rect2(frame * 64, 0, 64, 64), tint)
		else:
			draw_circle(e.pos, e.r, c)
		if e.type == 2:
			draw_line(e.pos, e.pos + e.dir * 34.0, Color.SILVER, 5.0)
	var body = Color(0.3, 0.6, 1.0)
	if inv > 0.0:
		body.a = 0.5
	var lift = sin(PI * (1.0 - leap_t / 0.22)) if leap_t > 0.0 else 0.0
	if leap_t > 0.0:
		draw_circle(pos, 12.0, Color(0, 0, 0, 0.4))
	draw_circle(pos + Vector2(0, -40.0 * lift), 16.0 * (1.0 + 0.5 * lift), body)
	draw_line(pos, pos + aim * 30.0, Color.WHITE, 4.0)
	if parry_t > 0.0:
		draw_arc(pos, 28.0, aim.angle() - 1.2, aim.angle() + 1.2, 16, Color.YELLOW, 6.0)
	for f in fx:
		if f.kind == "arc":
			draw_arc(f.pos, f.r * 0.8, f.a - f.w, f.a + f.w, 32, Color(0.8, 0.95, 1.0, min(1.0, f.t * 8.0)), f.r * 0.25)
		elif f.kind == "line":
			draw_line(f.pos, f.to, Color(0.6, 0.9, 1.0), 26.0 * f.t * 5.0)
		elif f.kind == "half":
			var pts = PackedVector2Array()
			for i in 9:
				pts.append(f.pos + Vector2.from_angle(f.a - PI / 2 + PI * i / 8.0) * f.r)
			draw_colored_polygon(pts, Color(0.5, 0.85, 1.0, min(1.0, f.t * 3.0)))
		elif f.kind == "bit":
			draw_rect(Rect2(f.pos, Vector2(f.r, f.r)), Color(0.4, 0.9, 1.0, min(1.0, f.t * 3.0)))
		else:
			draw_circle(f.pos, 60.0 * f.t, f.color)
	draw_set_transform(Vector2.ZERO)
	text(Vector2(20, 30), "HP %d   Kills %d   Gauge %d" % [max(hp, 0), kills, int(gauge)], 22)
	draw_rect(Rect2(20, 40, gauge * 2.0, 8), Color.CYAN)
	text(Vector2(20, 72), "MODE: " + ("AUTO slash" if auto_mode else "HOLD left click"), 20, Color.YELLOW)
	text(Vector2(20, 705), "WASD move | Right click parry | Space dash cut | Shift leap at mouse target | Q thrust (35) | E sweep (50) | Tab mode | R restart", 16)
	if hp <= 0:
		text(Vector2(500, 360), "You died. Press R", 36)
