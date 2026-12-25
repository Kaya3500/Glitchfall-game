extends Node2D

var player = preload("res://scripts/player.gd").new()
var enemies = preload("res://scripts/enemies.gd").new()
var weapon = preload("res://scripts/weapon.gd").new()
var hp_bar = preload("res://scripts/hp_bar.gd").new()
var glow = preload("res://scripts/glow.gd").new()
var floor_rect := ColorRect.new()
var floor_mat := ShaderMaterial.new()
var camera := Camera2D.new()
var rush_mix := 0.0
var danger_mat := ShaderMaterial.new()
var danger_rect := ColorRect.new()
var energy_bar := ColorRect.new()
var label := Label.new()
var time := 0.0
var percent := Label.new()
var xp_bar := ColorRect.new()
var fx = preload("res://scripts/fx.gd").new()
var arsenal = preload("res://scripts/arsenal.gd").new()
var levelup = preload("res://scripts/levelup.gd").new()

func _ready():
	var sword = preload("res://scripts/sword.gd").new()
	sword.player = player
	sword.enemies = enemies
	sword.fx = fx
	sword.z_index = 6
	add_child(sword)
	var back_layer = CanvasLayer.new()
	back_layer.layer = -10
	add_child(back_layer)
	floor_mat.shader = preload("res://scripts/floor.gdshader")
	floor_rect.material = floor_mat
	floor_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	floor_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back_layer.add_child(floor_rect)
	var danger_layer = CanvasLayer.new()
	danger_layer.layer = 1
	add_child(danger_layer)
	danger_mat.shader = preload("res://scripts/danger.gdshader")
	danger_rect.material = danger_mat
	danger_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	danger_layer.add_child(danger_rect)
	enemies.player = player
	weapon.player = player
	weapon.enemies = enemies
	arsenal.player = player
	arsenal.enemies = enemies
	enemies.fx = fx
	fx.camera = camera
	fx.z_index = 5
	for node in [enemies, player, weapon, arsenal, glow, fx]:
		add_child(node)
	player.add_child(camera)
	hp_bar.player = player
	hp_bar.z_index = 20
	player.add_child(hp_bar)
	glow.player = player
	glow.enemies = enemies
	glow.arsenal = arsenal
	var hud = CanvasLayer.new()
	hud.layer = 2
	add_child(hud)
	var fade = Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.8, 1.0])
	fade.colors = PackedColorArray([Color(0.03, 0.02, 0.06, 0.85), Color(0.03, 0.02, 0.06, 0.72), Color(0.03, 0.02, 0.06, 0.0)])
	var fade_tex = GradientTexture2D.new()
	fade_tex.gradient = fade
	fade_tex.fill_to = Vector2(0, 1)
	var panel = TextureRect.new()
	panel.texture = fade_tex
	panel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	panel.offset_bottom = 68
	hud.add_child(panel)
	for bar in [[energy_bar, 0, 13, "8a4dff"], [xp_bar, 15, 4, "4dff9a"]]:
		var back = ColorRect.new()
		back.set_anchors_preset(Control.PRESET_TOP_WIDE)
		back.offset_top = bar[1]
		back.offset_bottom = bar[1] + bar[2]
		back.color = Color("2a2542")
		hud.add_child(back)
		bar[0].position = Vector2(0, bar[1])
		bar[0].color = Color(bar[3])
		hud.add_child(bar[0])
	percent.set_anchors_preset(Control.PRESET_TOP_WIDE)
	percent.offset_top = -2
	percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	percent.add_theme_font_size_override("font_size", 10)
	percent.add_theme_color_override("font_outline_color", Color.BLACK)
	percent.add_theme_constant_override("outline_size", 4)
	hud.add_child(percent)
	label.position = Vector2(8, 22)
	label.add_theme_font_size_override("font_size", 12)
	hud.add_child(label)
	levelup.player = player
	levelup.enemies = enemies
	levelup.weapon = weapon
	levelup.arsenal = arsenal
	levelup.layer = 3
	add_child(levelup)

func _process(delta):
	time += delta
	var view = get_viewport_rect().size
	rush_mix = move_toward(rush_mix, 1.0 if enemies.rush() else 0.0, delta * 1.5)
	floor_rect.size = view
	danger_rect.size = view
	var health = player.hp / player.MAX_HP
	var danger = 0.0 if health >= 0.4 else 0.22 + (0.4 - health) * 0.6
	danger_mat.set_shader_parameter("strength", danger)
	floor_mat.set_shader_parameter("offset", camera.get_screen_center_position())
	floor_mat.set_shader_parameter("size", view)
	floor_mat.set_shader_parameter("rush", rush_mix)
	var energy = clampf(enemies.time / 180.0, 0.0, 1.0)
	energy_bar.size = Vector2(energy * view.x, 13)
	percent.text = "PORTAL OPEN" if enemies.portal != null else ("GUARDIAN" if enemies.boss_spawned else "ENERGY %d%%" % int(energy * 100.0))
	var ratio = minf(enemies.xp / levelup.need, 1.0)
	xp_bar.size = Vector2(ratio * view.x, 4)
	var owned := PackedStringArray()
	for id in levelup.owned:
		owned.append("%s %d" % [id, levelup.owned[id]])
	label.text = "Floor %d   %d:%02d   Lv %d   XP %d%%   Kills %d   %s\n%s" % [enemies.floor_num, int(enemies.time) / 60, int(enemies.time) % 60, levelup.level, int(ratio * 100.0), enemies.kills, "RUSH!" if enemies.rush() else "", "  ".join(owned)]
	if player.hp <= 0.0:
		get_tree().reload_current_scene()
