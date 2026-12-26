extends RefCounted

var tree
var combat
var cooldowns := [0.0, 0.0]
var resonance_cd := 0.0
var notice := ""
var notice_t := 0.0
var fields: Array = []
var echoes: Array = []

func tick(delta: float):
	for i in 2:
		cooldowns[i] = maxf(0.0, cooldowns[i] - delta)
	resonance_cd = maxf(0.0, resonance_cd - delta)
	notice_t = maxf(0.0, notice_t - delta)
	var pending: Array = []
	for echo in echoes:
		echo.delay -= delta
		if echo.delay <= 0:
			pulse(echo.art, echo.aim, echo.radius, echo.damage, echo.tier, echo.pos)
		else:
			pending.append(echo)
	echoes = pending
	var active: Array = []
	for field in fields:
		field.life -= delta
		field.next -= delta
		if field.next <= 0:
			field.next = 0.6
			for e in combat.enemies.list:
				if e.hp <= 0 or e.pos.distance_to(field.pos) > field.radius + e.r:
					continue
				combat.enemies.hit(e, field.damage)
				match field.art:
					"Fire":
						e.burn_t = 1.5
						e.burn_dps = field.damage * 0.25
					"Frost":
						e.frost_t = 1.5
						e.frost_slow = 0.4
					"Void":
						if not e.boss and not e.get("duelist", false):
							e.pos = e.pos.move_toward(field.pos, 15.0)
			combat.enemies.cleanup()
		if field.life > 0:
			active.append(field)
	fields = active

func announce(message: String):
	notice = message
	notice_t = 1.5

func cast(slot: int, advanced: bool, aim: Vector2) -> bool:
	if not tree.locked:
		return false
	var art: String = tree.equipped[slot]
	var nodes: Array = tree.unlocked[art]
	var tier := 2 if advanced else (1 if nodes[3] else 0)
	if advanced and not nodes[4]:
		announce("Ultimate locked")
		return false
	var cost: float = [25.0, 35.0, 60.0][tier]
	if cooldowns[slot] > 0 or combat.gauge < cost:
		announce("Wait for cooldown or gather gauge")
		return false
	combat.gauge -= cost
	cooldowns[slot] = [1.4, 2.5, 7.0][tier]
	var info: Dictionary = tree.ARTS[art]
	announce(info[["base", "tech", "ult"][tier]])
	var radius: float = [90.0, 120.0, 190.0][tier] * tree.range_scale(art)
	var damage: float = combat.weapon.data.damage * [1.8, 2.6, 5.0][tier] * tree.damage_scale(art)
	pulse(art, aim, radius, damage, tier)
	if tier > 0:
		# Delayed hits follow eighth- and sixteenth-note divisions.
		var beat: float = combat.rhythm.BEAT
		var count: int = {"Fire": 2, "Frost": 1, "Lightning": 3, "Void": 1}[art]
		if tier == 2:
			count += 1
		for i in count:
			var center: Vector2 = combat.player.position
			if art == "Fire":
				center += aim * radius * 0.35
			echoes.append({"delay": combat.rhythm.wait_to_grid(beat * (i + 1) * (0.25 if art == "Lightning" else 0.5), 4 if art == "Lightning" else 2),
				"art": art, "aim": aim, "radius": radius * 0.8,
				"damage": damage * 0.22, "tier": 2, "pos": center})
	if tier > 0 and art != "Lightning":
		var center: Vector2 = combat.player.position
		if tier == 1:
			center += aim * radius * 0.45
		fields.append({"art": art, "pos": center, "radius": radius * 0.7,
			"damage": damage * 0.23, "life": 3.0 if tier == 2 else 1.8, "next": 0.6})
	return true

func pulse(art: String, aim: Vector2, radius: float, damage: float, tier: int, at = null):
	var origin: Vector2 = combat.player.position if at == null else at
	var color := Color(tree.ARTS[art].color)
	combat.visual_event("element", origin, aim, radius, 0.45, color)
	for e in combat.enemies.list:
		if e.hp <= 0:
			continue
		var offset: Vector2 = e.pos - origin
		if offset.length() > radius + e.r:
			continue
		if tier == 0 and absf(aim.angle_to(offset)) > 1.25:
			continue
		if tier == 1 and art == "Fire" and offset.distance_to(aim * radius * 0.4) > radius * 0.7 + e.r:
			continue
		if tier == 1 and art == "Lightning" and absf(aim.angle_to(offset)) > 0.85:
			continue
		combat.enemies.hit(e, damage)
		match art:
			"Fire":
				e.burn_t = 2.5
				e.burn_dps = damage * 0.16
			"Frost":
				e.frost_t = 3.0
				e.frost_slow = 0.45
			"Lightning":
				# Relay to nearby targets from the first impact.
				pass
			"Void":
				if not e.boss and not e.get("duelist", false):
					e.pos = e.pos.move_toward(origin, 18.0 + 8.0 * tier)
	if art == "Lightning":
		var near: Array = combat.enemies.list.filter(func(e): return e.hp > 0 and e.pos.distance_to(origin) <= radius * 1.5)
		near.sort_custom(func(a, b): return a.pos.distance_squared_to(origin) < b.pos.distance_squared_to(origin))
		for i in mini(2 + tier * 2, near.size()):
			var e = near[i]
			combat.visual_event("lightning", origin, origin.direction_to(e.pos), origin.distance_to(e.pos), 0.3)
			combat.enemies.hit(e, damage * 0.35)
	combat.enemies.cleanup()
	combat.fx.shake = 3.0 + tier * 2.0

func resonance(aim: Vector2) -> bool:
	if not tree.locked:
		return false
	if resonance_cd > 0 or combat.gauge < 50:
		announce("Resonance needs 50 gauge and its cooldown")
		return false
	combat.gauge -= 50
	resonance_cd = 6.0
	announce(tree.pair_name())
	var pair: Array = tree.equipped.duplicate()
	pair.sort()
	var origin: Vector2 = combat.player.position
	# Each pair combines its two elemental effects with a distinct pattern.
	var radius := 155.0 * maxf(tree.range_scale(pair[0]), tree.range_scale(pair[1]))
	var damage: float = combat.weapon.data.damage * 2.8 * (tree.damage_scale(pair[0]) + tree.damage_scale(pair[1])) * 0.5
	var key := "+".join(pair)
	combat.visual_event("element", origin, aim, radius, 0.6, Color(tree.ARTS[pair[1]].color))
	for e in combat.enemies.list:
		if e.hp <= 0:
			continue
		var offset: Vector2 = e.pos - origin
		if offset.length() > radius + e.r:
			continue
		var multiplier := 1.0
		match key:
			"Fire+Frost":
				# The inner ring detonates harder.
				multiplier = 1.5 if offset.length() < radius * 0.5 else 1.0
			"Fire+Lightning":
				multiplier = 1.4 if absf(aim.angle_to(offset)) < 0.65 else 0.75
			"Fire+Void":
				if not e.boss and not e.get("duelist", false):
					e.pos = e.pos.move_toward(origin, 35.0)
			"Frost+Lightning":
				multiplier = 1.3 if float(e.get("frost_t", 0)) > 0 else 1.0
			"Frost+Void":
				multiplier = 1.35 if offset.length() > radius * 0.65 else 0.85
			"Lightning+Void":
				multiplier = 1.35 if absf(aim.angle_to(offset)) < 0.8 else 0.85
		combat.enemies.hit(e, damage * multiplier)
		if pair.has("Fire"):
			e.burn_t = 2.0
			e.burn_dps = damage * 0.18
		if pair.has("Frost"):
			e.frost_t = 3.0
			e.frost_slow = 0.45
		if pair.has("Void") and key != "Fire+Void" and not e.boss and not e.get("duelist", false):
			e.pos = e.pos.move_toward(origin, 20.0)
	combat.enemies.cleanup()
	# The two selected arts answer the initial hit on successive eighth notes.
	for i in 2:
		echoes.append({"delay": combat.rhythm.wait_to_grid(combat.rhythm.BEAT * (i + 1) * 0.5),
			"art": pair[i], "aim": aim, "radius": radius * 0.75,
			"damage": damage * 0.18, "tier": 2, "pos": origin})
	if pair.has("Lightning"):
		combat.visual_event("lightning", origin, aim, radius, 0.35)
	combat.fx.shake = 8.0
	return true
