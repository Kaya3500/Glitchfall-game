extends Node2D

signal enemy_hit
signal parried

var player: Node2D
var fx: Node2D
var last_hp := 100.0
var list: Array = []
var gems: Array = []
var kills := 0
var xp := 0.0
var magnet := 75.0
var xp_gain := 1.0
var spawn_timer := 0.0
var rush_active := false
var hurt_timer := 0.0
var floor_num := 1
var time := 0.0
var boss_spawned := false
var chest = null
var portal = null
var chest_taken := false
const USE_SPRITE := true # false = old purple squares
const CRAWLER_WIND := 0.20
const CRAWLER_STRIKE := 0.10
const CRAWLER_RECOVER := 0.30
const SHEET := "res://assets/sprites/fodder_crawler.png"
var sheet: Texture2D
var mask: Texture2D
var anim := 0.0
var trial_mode := false
var trial_started := false
var trial_completed := false
var trial_active := false
const DUELIST_IDLE: Texture2D = preload("res://assets/sprites/duelist_v2_idle.png")
const DUELIST_RUN: Texture2D = preload("res://assets/sprites/duelist_v2_run.png")

func _ready():
	if not USE_SPRITE or not ResourceLoader.exists(SHEET):
		return
	sheet = load(SHEET)
	var img = sheet.get_image()
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.5:
				img.set_pixel(x, y, Color.WHITE)
	mask = ImageTexture.create_from_image(img)

# White mask gives the outline and the hit flash. Negative width mirrors.
func draw_sprite(e, i):
	var frame = (int(anim * 8.0) + i) % 4
	var src = Rect2(frame * 32, 0, 32, 32)
	var size = Vector2(-32 if player.position.x < e.pos.x else 32, 32)
	var at = e.pos - Vector2(16, 16)
	var phase = e.get("attack_phase", "idle")
	if phase != "idle":
		var direction: Vector2 = e.attack_dir
		var progress := 1.0
		var squash := Vector2.ONE
		var offset := Vector2.ZERO
		match phase:
			"wind":
				progress = clampf(1.0 - e.attack_timer / CRAWLER_WIND, 0.0, 1.0)
				offset = -direction * 3.0 * progress
				squash = Vector2(1.0 + 0.15 * progress, 1.0 - 0.22 * progress)
			"strike":
				progress = clampf(1.0 - e.attack_timer / CRAWLER_STRIKE, 0.0, 1.0)
				offset = direction * (5.0 * sin(progress * PI))
				squash = Vector2(1.16, 0.9)
			"recover":
				progress = clampf(e.attack_timer / CRAWLER_RECOVER, 0.0, 1.0)
				squash = Vector2(1.0, 1.0 - 0.12 * progress)
		var center = e.pos + offset
		size *= squash
		at = center - Vector2(16, 16) * squash
		if phase == "wind":
			draw_arc(e.pos, e.r + 3.0, -PI / 2, -PI / 2 + TAU * progress, 16, Color("ffb653"), 2.0, true)
		elif phase == "strike":
			draw_arc(center, e.r + 5.0, direction.angle() - 0.9, direction.angle() + 0.9, 12, Color("ff586d"), 2.0, true)
	for o in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		draw_texture_rect_region(mask, Rect2(at + o, size), src, Color("0b0612"))
	draw_texture_rect_region(mask if e.flash > 0.0 else sheet, Rect2(at, size), src)

func rush() -> bool:
	return (time > 60.0 and time < 80.0) or (time > 130.0 and time < 155.0)

func add(hp, speed, radius, boss := false):
	var pos = player.position + Vector2.from_angle(randf() * TAU) * maxf(390.0, get_viewport_rect().size.length() * 0.5 + 20.0)
	list.append({"pos": pos, "hp": hp, "speed": speed, "r": radius, "boss": boss,
		"flash": 0.0, "orb": 0.0, "wind": 0.0, "rest": 0.0})

func _process(delta):
	time += delta
	anim += delta
	if trial_mode and not trial_started:
		trial_started = true
		list.append({"pos": Vector2(90, 0), "hp": 180.0, "speed": 95.0,
			"r": 14.0, "boss": false, "duelist": true, "phase": "approach",
			"timer": 0.6, "dir": Vector2.LEFT, "flash": 0.0, "orb": 0.0,
			"wind": 0.0, "rest": 0.0})
	spawn_timer -= delta
	hurt_timer -= delta
	var scale_hp = 1.0 + 0.6 * (floor_num - 1)
	var rushing := not trial_mode and rush()
	if rushing and not rush_active:
		# Make the start of a Rush visible even when a normal spawn is pending.
		for i in mini(8, maxi(0, 200 - list.size())):
			add(20.0 * scale_hp, 70.0, 8.0)
		spawn_timer = 0.15
	rush_active = rushing
	if not trial_mode and spawn_timer <= 0.0 and list.size() < 200:
		spawn_timer = 0.15 if rush() else 0.5
		var fast = time > 90.0 and randf() < 0.3
		add((14.0 if fast else 20.0) * scale_hp, 110.0 if fast else 70.0, 6.0 if fast else 8.0)
	if not trial_mode and time >= 180.0 and not boss_spawned:
		boss_spawned = true
		add(600.0 * scale_hp, 85.0, 22.0, true)
	for e in list:
		var dot := 0.0
		for effect in ["burn", "bleed"]:
			var timer_key: String = effect + "_t"
			var duration: float = e.get(timer_key, 0.0)
			if duration > 0.0:
				dot += minf(delta, duration) * float(e.get(effect + "_dps", 0.0))
				e[timer_key] = maxf(0.0, duration - delta)
		e.hp -= dot
		e.frost_t = maxf(0.0, float(e.get("frost_t", 0.0)) - delta)
		if e.hp <= 0.0:
			continue
		e.flash -= delta
		e.orb -= delta
		e.rest -= delta
		if e.get("duelist", false):
			update_duelist(e, delta)
			continue
		var d = e.pos.distance_to(player.position)
		if e.boss:
			if e.wind > 0.0:
				e.wind -= delta
				if e.wind <= 0.0:
					if d < 110.0 and player.parry > 0.0:
						hit(e, 60.0)
						parried.emit()
						fx.shake = 8.0
						hitstop()
					elif d < 110.0 and player.inv <= 0.0:
						player.hp -= 28.0
					e.rest = 0.8
				continue
			if e.rest > 0.0:
				continue
			if d < 95.0:
				e.wind = 0.6
				continue
			e.pos += e.pos.direction_to(player.position) * e.speed * slow_factor(e) * delta
			continue
		# Each crawler commits to one short attack. Damage is checked at impact.
		var phase = e.get("attack_phase", "idle")
		if phase != "idle":
			e.attack_timer -= delta
			if e.attack_timer <= 0.0:
				match phase:
					"wind":
						e.attack_phase = "strike"
						e.attack_timer = CRAWLER_STRIKE
						var to_player = e.pos.direction_to(player.position)
						if e.pos.distance_to(player.position) <= e.r + 15.0 and (to_player == Vector2.ZERO or e.attack_dir.dot(to_player) > 0.15):
							if player.parry > 0.0:
								hit(e, 12.0)
								parried.emit()
							elif player.inv <= 0.0 and hurt_timer <= 0.0:
								player.hp -= 6.0
								hurt_timer = 0.5
					"strike":
						e.attack_phase = "recover"
						e.attack_timer = CRAWLER_RECOVER
					"recover":
						e.attack_phase = "idle"
			continue
		if d > e.r + 8.0:
			e.pos += e.pos.direction_to(player.position) * e.speed * slow_factor(e) * delta
		if e.pos.distance_to(player.position) <= e.r + 10.0:
			e.attack_phase = "wind"
			e.attack_timer = CRAWLER_WIND
			e.attack_dir = e.pos.direction_to(player.position)
	cleanup()
	for i in 3:
		separate()
	if player.hp < last_hp:
		fx.shake = 5.0
	last_hp = player.hp
	var left: Array = []
	for g in gems:
		var d = g.distance_to(player.position)
		if d < magnet:
			g = g.move_toward(player.position, 320.0 * delta)
		if d < 12.0:
			xp += xp_gain
		else:
			left.append(g)
	gems = left
	if chest != null and chest.distance_to(player.position) < 20.0:
		chest = null
		chest_taken = true
	if portal != null and portal.distance_to(player.position) < 20.0:
		next_floor()
	queue_redraw()

func slow_factor(e) -> float:
	return float(e.get("frost_slow", 1.0)) if float(e.get("frost_t", 0.0)) > 0.0 else 1.0

func update_duelist(e, delta):
	if not trial_active:
		return
	e.timer -= delta
	var toward = e.pos.direction_to(player.position)
	match e.phase:
		"approach":
			if toward != Vector2.ZERO:
				e.dir = toward
			if e.pos.distance_to(player.position) > 48.0:
				e.pos += toward * e.speed * slow_factor(e) * delta
			elif e.timer <= 0:
				e.dir = toward
				e.phase = "wind"
				e.timer = 0.65
		"wind":
			if e.timer <= 0:
				e.phase = "strike"
				e.timer = 0.14
				if e.pos.distance_to(player.position) < 72.0 and e.dir.dot(toward) > 0.35:
					if player.parry > 0:
						hit(e, 24.0)
						parried.emit()
						e.phase = "recover"
						e.timer = 1.1
						fx.shake = 5.0
					elif player.inv <= 0:
						player.hp -= 12.0
						player.inv = 0.65
						fx.shake = 5.0
		"strike":
			e.pos += e.dir * 160.0 * delta
			if e.timer <= 0:
				e.phase = "recover"
				e.timer = 0.9
		"recover":
			if e.timer <= 0:
				e.phase = "approach"
				e.timer = 0.2
	e.pos = e.pos.limit_length(150.0)

func next_floor():
	floor_num += 1
	time = 0.0
	rush_active = false
	spawn_timer = 0.0
	boss_spawned = false
	portal = null
	chest = null
	list.clear()
	gems.clear()

func nearest(reach):
	var best = null
	for e in list:
		var d = e.pos.distance_to(player.position)
		if d < reach:
			reach = d
			best = e
	return best

func hit(e, damage):
	enemy_hit.emit()
	e.hp -= damage
	e.cut_dir = player.position.direction_to(e.pos)
	e.flash = 0.1
	fx.impact(e.pos, player.position.direction_to(e.pos), e.hp <= 0.0)
	fx.number(e.pos, damage)
	if not e.boss and not e.get("duelist", false):
		e.pos += player.position.direction_to(e.pos) * 12.0

func slash(dir, reach, damage, on_hits: Callable = Callable()):
	var hits := 0
	var targets: Array = []
	for e in list:
		var to = e.pos - player.position
		if to.length() < reach + e.r and absf(dir.angle_to(to)) < 1.2:
			hit(e, damage)
			hits += 1
			targets.append(e)
	if on_hits.is_valid() and not targets.is_empty():
		on_hits.call(targets)
	cleanup()
	return hits

func cleanup():
	var alive: Array = []
	for e in list:
		if e.hp > 0.0:
			alive.append(e)
			continue
		kills += 1
		if e.get("duelist", false):
			trial_completed = true
		var death_texture: Texture2D = sheet if not e.boss else null
		var death_region = Rect2(((int(anim * 8.0) + list.find(e)) % 4) * 32, 0, 32, 32)
		if e.get("duelist", false):
			death_texture = DUELIST_IDLE
			death_region = Rect2((player.direction_for_vector(e.dir) * 4 + int(anim * 7) % 4) * 128, 0, 128, 128)
		if not e.boss and not e.get("duelist", false) and sheet != null:
			fx.sever(e.pos, int(death_region.position.x / 32.0), e.get("cut_dir", Vector2.RIGHT), player.position.x < e.pos.x)
		else:
			fx.death_glitch(e.pos, death_texture, death_region, e.r)
		fx.burst(e.pos, 40 if e.boss else 8)
		if e.boss:
			fx.shake = 10.0
			hitstop()
		for i in (0 if trial_mode else (20 if e.boss else 1)):
			gems.append(e.pos + Vector2(randf_range(-12, 12), randf_range(-12, 12)))
		if e.boss:
			chest = e.pos
			portal = e.pos + Vector2(90, 0)
	list = alive

func hitstop():
	Engine.time_scale = 0.05
	await get_tree().create_timer(0.08, true, false, true).timeout
	Engine.time_scale = 1.0

# Spatial grid: each enemy only checks its neighbouring cells.
func separate():
	var grid := {}
	for e in list:
		var key = Vector2i((e.pos / 24.0).floor())
		if not grid.has(key):
			grid[key] = []
		grid[key].append(e)
	for e in list:
		if e.boss:
			continue
		var key = Vector2i((e.pos / 24.0).floor())
		var checks := 0
		for x in range(-1, 2):
			for y in range(-1, 2):
				for o in grid.get(key + Vector2i(x, y), []):
					if checks >= 16 or is_same(o, e):
						continue
					checks += 1
					var diff = e.pos - o.pos
					var gap = e.r + o.r + 1.0
					var d2 = diff.length_squared()
					if d2 < gap * gap:
						var d = sqrt(d2)
						var away = diff / d if d > 0.01 else Vector2.from_angle(randf() * TAU)
						e.pos += away * (gap - d) * 0.5

func _draw():
	for e in list:
		if float(e.get("burn_t", 0.0)) > 0.0:
			draw_arc(e.pos, e.r + 3.0, 0.0, PI, 16, Color("ff843d"), 2.0, true)
		if float(e.get("bleed_t", 0.0)) > 0.0:
			draw_circle(e.pos + Vector2(0, -e.r - 4.0), 2.5, Color("d82e55"))
		if float(e.get("frost_t", 0.0)) > 0.0:
			draw_arc(e.pos, e.r + 5.0, PI, TAU, 16, Color("74dbff"), 2.0, true)
	for g in gems:
		var pts = PackedVector2Array([g + Vector2(0, -5), g + Vector2(3.5, 0), g + Vector2(0, 5), g + Vector2(-3.5, 0)])
		draw_colored_polygon(pts, Color("4dff9a"))
		draw_rect(Rect2(g - Vector2(1, 2), Vector2(2, 2)), Color.WHITE)
	for e in list:
		if e.boss and e.wind > 0.0:
			draw_circle(e.pos, 110.0, Color(1, 0.23, 0.36, 0.3))
		draw_set_transform(e.pos + Vector2(0, e.r + 1.0), 0.0, Vector2(1.0, 0.4))
		draw_circle(Vector2.ZERO, e.r * 1.1, Color(0, 0, 0, 0.45))
	draw_set_transform(Vector2.ZERO)
	for i in list.size():
		var e = list[i]
		if e.get("duelist", false):
			draw_duelist(e)
			continue
		if sheet != null and not e.boss:
			draw_sprite(e, i)
			continue
		var half = Vector2(e.r, e.r)
		var color = Color.WHITE if e.flash > 0.0 else Color("5a5a72" if e.boss else "a34bd6")
		draw_rect(Rect2(e.pos - half - Vector2.ONE * 1.5, half * 2.0 + Vector2.ONE * 3.0), Color("1a0826"))
		draw_rect(Rect2(e.pos - half, half * 2.0), color)
		var eye = e.pos + e.pos.direction_to(player.position) * e.r * 0.35
		var s = maxf(3.0, e.r * 0.35)
		draw_rect(Rect2(eye - Vector2(s, s) * 0.5, Vector2(s, s)), Color("ff2d4f"))
	if chest != null:
		draw_rect(Rect2(chest - Vector2(10, 8), Vector2(20, 16)), Color("ffc94a"))
	if portal != null:
		draw_arc(portal, 18.0, 0, TAU, 24, Color("3ee6e0"), 5.0)

func draw_duelist(e):
	if e.phase == "wind" or e.phase == "strike":
		var angle = e.dir.angle()
		var points = PackedVector2Array([e.pos])
		for i in 25:
			points.append(e.pos + Vector2.from_angle(angle - 1.2 + 2.4 * i / 24.0) * 72.0)
		draw_colored_polygon(points, Color(1, 0.25, 0.34, 0.20 if e.phase == "wind" else 0.5))
		draw_arc(e.pos, 72, angle - 1.2, angle + 1.2, 32, Color("ff586d"), 2.0, true)
	draw_circle(e.pos + Vector2(0, 10), 12, Color(0, 0, 0, 0.4))
	draw_set_transform(e.pos)
	var sheet = DUELIST_RUN if e.phase == "approach" else DUELIST_IDLE
	var tint = Color(3, 1, 1) if e.flash > 0 else Color(1.0, 0.55, 0.7)
	draw_texture_rect_region(sheet, Rect2(-32, -32, 64, 64),
		Rect2((player.direction_for_vector(e.dir) * 4 + int(anim * 7) % 4) * 128, 0, 128, 128), tint)
	draw_set_transform(Vector2.ZERO)
	var bar = e.pos + Vector2(-19, -29)
	draw_rect(Rect2(bar, Vector2(38, 4)), Color("32152c"))
	draw_rect(Rect2(bar, Vector2(38 * clampf(e.hp / 180.0, 0, 1), 4)), Color("ff586d"))
	draw_string(ThemeDB.fallback_font, e.pos + Vector2(-25, -33), "DUELIST",
		HORIZONTAL_ALIGNMENT_CENTER, 50, 9, Color("ff9ab0"))
	if e.phase == "wind":
		draw_arc(e.pos, 19, -PI / 2, -PI / 2 + TAU * clampf(1.0 - e.timer / 0.65, 0, 1), 32, Color("ffb653"), 3.0, true)
