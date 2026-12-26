extends Node2D

const GLITCH_DURATION := 12.0
const GLITCH_INTERVAL := 900.0
const GLITCH_IN := 0.5
const GLITCH_OUT := 0.6
var glitch_elapsed := -1.0
var next_glitch_time := GLITCH_INTERVAL
var glitch_mat := ShaderMaterial.new()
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
var levelup = preload("res://scripts/levelup.gd").new()
var sword = preload("res://scripts/sword.gd").new()
var ability_label := Label.new()
var ability_fill := ColorRect.new()
var gauge_glow := 0.0
var last_gauge := 0.0
var flow_label := Label.new()
var tempo_label := Label.new()
var rush_label := Label.new()
@export var duelist_trial := false

func _ready():
	enemies.trial_mode = duelist_trial
	if duelist_trial:
		var arena = preload("res://scripts/trial_arena.gd").new()
		arena.z_index = -5
		add_child(arena)
	sword.player = player
	sword.enemies = enemies
	sword.fx = fx
	sword.weapon = weapon
	sword.z_index = 6
	add_child(sword)
	enemies.rhythm = sword.rhythm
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
	var glitch_rect := ColorRect.new()
	glitch_mat.shader = preload("res://scripts/glitch_blocks.gdshader")
	glitch_rect.material = glitch_mat
	glitch_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glitch_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	danger_layer.add_child(glitch_rect)
	enemies.player = player
	weapon.player = player
	weapon.rhythm = sword.rhythm
	weapon.enemies = enemies
	enemies.fx = fx
	fx.camera = camera
	fx.z_index = 5
	for node in [enemies, player, weapon, glow, fx]:
		add_child(node)
	player.add_child(camera)
	hp_bar.player = player
	hp_bar.z_index = 20
	player.add_child(hp_bar)
	glow.player = player
	glow.enemies = enemies
	var hud = CanvasLayer.new()
	hud.layer = 2
	add_child(hud)
	var ability_panel = ColorRect.new()
	ability_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	ability_panel.offset_top = -49
	ability_panel.color = Color("191426ee")
	ability_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(ability_panel)
	ability_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	ability_label.offset_left = 8
	ability_label.offset_top = -47
	ability_label.offset_bottom = -21
	ability_label.add_theme_font_size_override("font_size", 11)
	ability_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(ability_label)
	ability_fill.color = Color("3ee6e0")
	ability_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(ability_fill)
	ability_fill.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	ability_fill.offset_left = 8
	ability_fill.offset_top = -7
	ability_fill.offset_bottom = -3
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
	flow_label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	flow_label.offset_left = -130
	flow_label.offset_right = -8
	flow_label.offset_top = 24
	flow_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	flow_label.add_theme_font_size_override("font_size", 15)
	flow_label.add_theme_constant_override("outline_size", 4)
	flow_label.add_theme_color_override("font_outline_color", Color("191426"))
	flow_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(flow_label)
	tempo_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	tempo_label.offset_left = -230
	tempo_label.offset_right = -8
	tempo_label.offset_top = -70
	tempo_label.offset_bottom = -50
	tempo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tempo_label.add_theme_font_size_override("font_size", 12)
	tempo_label.add_theme_constant_override("outline_size", 4)
	tempo_label.add_theme_color_override("font_outline_color", Color("191426"))
	tempo_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(tempo_label)
	rush_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	rush_label.offset_left = -100
	rush_label.offset_right = 100
	rush_label.offset_top = 28
	rush_label.offset_bottom = 52
	rush_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rush_label.text = "RUSH ACTIVE"
	rush_label.add_theme_font_size_override("font_size", 16)
	rush_label.add_theme_color_override("font_color", Color("ffb653"))
	rush_label.add_theme_color_override("font_outline_color", Color("191426"))
	rush_label.add_theme_constant_override("outline_size", 4)
	rush_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rush_label.visible = false
	hud.add_child(rush_label)
	levelup.player = player
	levelup.enemies = enemies
	levelup.weapon = weapon
	levelup.sword = sword
	levelup.layer = 3
	add_child(levelup)
	var art_menu = preload("res://scripts/art_menu.gd").new()
	art_menu.tree = sword.art_tree
	add_child(art_menu)
	art_menu.set_open(true)

func _process(delta):
	if duelist_trial:
		player.position = player.position.limit_length(150.0)
	time += delta
	if not duelist_trial and time >= next_glitch_time:
		next_glitch_time += GLITCH_INTERVAL
		glitch_elapsed = 0.0
	var view = get_viewport_rect().size
	rush_mix = move_toward(rush_mix, 1.0 if enemies.rush() else 0.0, delta * 1.5)
	rush_label.visible = not duelist_trial and enemies.rush()
	floor_rect.size = view
	danger_rect.size = view
	var health = player.hp / player.MAX_HP
	var danger = 0.0 if health >= 0.4 else 0.22 + (0.4 - health) * 0.6
	danger_mat.set_shader_parameter("strength", danger)
	floor_mat.set_shader_parameter("offset", camera.get_screen_center_position())
	floor_mat.set_shader_parameter("size", view)
	floor_mat.set_shader_parameter("rush", rush_mix)
	floor_mat.set_shader_parameter("ruins", clampf((enemies.floor_num - 5.0) / 5.0, 0.0, 1.0))
	var glitch_amount := 0.0
	if glitch_elapsed >= 0.0:
		glitch_elapsed += delta
		if glitch_elapsed >= GLITCH_DURATION:
			glitch_elapsed = -1.0
		else:
			glitch_amount = minf(
				smoothstep(0.0, GLITCH_IN, glitch_elapsed),
				smoothstep(0.0, GLITCH_OUT, GLITCH_DURATION - glitch_elapsed))
	floor_mat.set_shader_parameter("glitch_amount", glitch_amount)
	glitch_mat.set_shader_parameter("viewport_size", view)
	glitch_mat.set_shader_parameter("strength", sin(glitch_amount * PI))
	var energy = clampf(enemies.time / 180.0, 0.0, 1.0)
	energy_bar.size = Vector2(energy * view.x, 13)
	percent.text = "PORTAL OPEN" if enemies.portal != null else ("GUARDIAN" if enemies.boss_spawned else "ENERGY %d%%" % int(energy * 100.0))
	var ratio = minf(enemies.xp / levelup.need, 1.0)
	xp_bar.size = Vector2(ratio * view.x, 4)
	var owned := PackedStringArray()
	for id in levelup.owned:
		owned.append("%s %d" % [id, levelup.owned[id]])
	label.text = "Floor %d   %d:%02d   Lv %d   XP %d%%   Kills %d   %s\n%s" % [enemies.floor_num, int(enemies.time) / 60, int(enemies.time) % 60, levelup.level, int(ratio * 100.0), enemies.kills, "RUSH!" if enemies.rush() else "", "  ".join(owned)]
	ability_label.text = "%s / %s   Gauge %d   |   K Skill tree   C Resonance\nQ/E Arts   Z/X Ultimates   Tab %s   LMB Slash   RMB Parry   Space Dash   Shift Leap" % [sword.art_tree.equipped[0], sword.art_tree.equipped[1], int(sword.gauge), "Auto" if sword.auto_mode else "Manual"]
	var beat_index := int(sword.rhythm.song_time() / sword.rhythm.BEAT) % 4
	var pips := ""
	for i in 4:
		pips += "* " if i == beat_index else ". "
	tempo_label.text = "%s 174 BPM  /  %d%s" % [pips, sword.rhythm.streak, "  SURGE" if sword.surge_t > 0 else " SYNC"]
	tempo_label.modulate = Color("ffe16a") if sword.rhythm.on_beat() else Color("a7b9d6")
	if sword.art_combat.notice_t > 0:
		rush_label.text = sword.art_combat.notice
		rush_label.visible = true
	elif not duelist_trial:
		rush_label.text = "RUSH ACTIVE"

	if duelist_trial:
		if enemies.trial_completed:
			percent.text = "DUELIST DEFEATED   |   R replay   Esc return"
		elif not enemies.trial_active:
			percent.text = "DUELIST TRIAL   |   Move or click to begin"
		else:
			percent.text = "DUELIST TRIAL   |   R replay   Esc return"
	else:
		percent.text += "   |   F duelist trial   G glitch"
	ability_fill.offset_right = 8 + sword.gauge * 2.0
	# The existing gauge brightens briefly when a new threshold is reached.
	var current_gauge: float = sword.gauge
	if (last_gauge < 35.0 and current_gauge >= 35.0) or (last_gauge < 50.0 and current_gauge >= 50.0):
		gauge_glow = 1.0
	gauge_glow = move_toward(gauge_glow, 0.0, delta * 2.8)
	var gauge_tint := Color("bd55ff") if current_gauge >= 50.0 else Color("3ee6e0")
	ability_fill.color = gauge_tint.lerp(Color.WHITE, gauge_glow * 0.8)
	last_gauge = current_gauge
	flow_label.visible = sword.flow > 1
	flow_label.text = "FLOW  %02d" % sword.flow
	flow_label.modulate = Color("ffe18b").lerp(Color("3ee6e0"), clampf(sword.flow / 12.0, 0.0, 1.0))
	flow_label.modulate.a = clampf(sword.flow_t * 4.0, 0.0, 1.0)
	if player.hp <= 0.0:
		get_tree().reload_current_scene()

func _unhandled_key_input(event):
	if not event.pressed or event.echo:
		return
	if duelist_trial and event.physical_keycode == KEY_R:
		get_tree().reload_current_scene()
	elif not duelist_trial and event.physical_keycode == KEY_PAGEDOWN and not get_tree().paused:
		enemies.next_floor()
		get_viewport().set_input_as_handled()
	elif duelist_trial and event.physical_keycode == KEY_ESCAPE:
		get_tree().change_scene_to_file("res://scenes/main.tscn")
	elif not duelist_trial and event.physical_keycode == KEY_F and levelup.choices.is_empty():
		get_tree().change_scene_to_file("res://sword_lab/duelist_trial.tscn")
	elif not duelist_trial and event.physical_keycode == KEY_G and levelup.choices.is_empty():
		glitch_elapsed = 0.0

func _input(event):
	if duelist_trial and (event is InputEventMouseButton or event is InputEventKey) and event.pressed:
		enemies.trial_active = true
