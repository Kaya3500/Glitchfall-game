extends Node2D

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
var hurt_timer := 0.0
var floor_num := 1
var time := 0.0
var boss_spawned := false
var chest = null
var portal = null
var chest_taken := false
const USE_SPRITE := true # false = old purple squares
const SHEET := "res://assets/sprites/fodder_crawler.png"
var sheet: Texture2D
var mask: Texture2D
var anim := 0.0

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
	spawn_timer -= delta
	hurt_timer -= delta
	var scale_hp = 1.0 + 0.6 * (floor_num - 1)
	if spawn_timer <= 0.0 and list.size() < 200:
		spawn_timer = 0.15 if rush() else 0.5
		var fast = time > 90.0 and randf() < 0.3
		add((14.0 if fast else 20.0) * scale_hp, 110.0 if fast else 70.0, 6.0 if fast else 8.0)
	if time >= 180.0 and not boss_spawned:
		boss_spawned = true
		add(600.0 * scale_hp, 85.0, 22.0, true)
	for e in list:
		e.flash -= delta
		e.orb -= delta
		e.rest -= delta
		var d = e.pos.distance_to(player.position)
		if e.boss:
			if e.wind > 0.0:
				e.wind -= delta
				if e.wind <= 0.0:
					if d < 110.0 and player.parry > 0.0:
						hit(e, 60.0)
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
		if d > e.r + 8.0:
			e.pos += e.pos.direction_to(player.position) * e.speed * delta
		if e.pos.distance_to(player.position) <= e.r + 10.0 and hurt_timer <= 0.0:
			if player.parry > 0.0:
				hit(e, 12.0)
			elif player.inv <= 0.0:
				player.hp -= 6.0
			hurt_timer = 0.5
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

func next_floor():
	floor_num += 1
	time = 0.0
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
	e.hp -= damage
	e.flash = 0.1
	fx.number(e.pos, damage)
	if not e.boss:
		e.pos += player.position.direction_to(e.pos) * 12.0

func slash(dir, reach, damage):
	for e in list:
		var to = e.pos - player.position
		if to.length() < reach + e.r and absf(dir.angle_to(to)) < 1.2:
			hit(e, damage)
	cleanup()

func cleanup():
	var alive: Array = []
	for e in list:
		if e.hp > 0.0:
			alive.append(e)
			continue
		kills += 1
		fx.halves(e.pos, player.position.direction_to(e.pos), e.r)
		fx.burst(e.pos, 40 if e.boss else 8)
		if e.boss:
			fx.shake = 10.0
			hitstop()
		for i in (20 if e.boss else 1):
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
