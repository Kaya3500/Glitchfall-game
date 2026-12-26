extends Node2D
## Purely decorative animation overlay. Reads the existing character frames.

const CYAN := Color("42eaff")
const VIOLET := Color("bd55ff")
const ICE := Color("e4ffff")
const CYAN_RIBBON := preload("res://assets/glitch_vfx/ribbon_cyan.png")
const VIOLET_RIBBON := preload("res://assets/glitch_vfx/ribbon_violet.png")
var actor: Node2D

func _ready() -> void:
	actor = get_parent() as Node2D
	z_index = 1

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if actor == null:
		return
	var pose: int = actor.get("attack_pose")
	if pose < 0:
		return
	var progress: float = actor.get("attack_progress")
	var t := clampf((progress - 0.16) / 0.75, 0.0, 1.0)
	var strength := sin(PI * t)
	if strength < 0.015:
		return
	var direction: int = actor.get("attack_direction")
	var directions := [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]
	var forward: Vector2 = directions[clampi(direction, 0, 3)]
	var origin := Vector2(0, -float(actor.get("lift")))
	var sign_value := -1.0 if pose == 1 else 1.0
	var travel := smoothstep(0.0, 1.0, t)
	var angle := forward.angle() + sign_value * lerpf(-2.0, 1.5, travel)
	var radius := 37.0 if pose == 2 else 30.0
	var tint := VIOLET if pose == 1 else CYAN
	var accent := CYAN if pose == 1 else VIOLET
	# A brief, quiet halo makes the effect readable against bright terrain.
	var bloom := sin(PI * t) * sin(PI * t)
	draw_circle(origin, 10.0 + 5.0 * bloom, Color(tint, 0.045 * bloom), true, -1.0, true)
	draw_arc(origin, 14.0 + 4.0 * bloom, forward.angle() - 0.8,
		forward.angle() + 0.8, 24, Color(accent, 0.32 * bloom), 1.2, true)
	# A soft halo surrounds the Blender-rendered, layered ribbon artwork.
	ribbon(origin, radius, angle, sign_value, 1.85, 7.0, Color(tint, strength * 0.12))
	var scale_factor := radius / 179.2
	draw_set_transform(origin, angle, Vector2(scale_factor, scale_factor * sign_value))
	var art := VIOLET_RIBBON if pose == 1 else CYAN_RIBBON
	draw_texture(art, Vector2(-256, -256), Color(1, 1, 1, strength))
	draw_set_transform(Vector2.ZERO)
	# Broken concentric filaments and deterministic pixel motes.
	for j in range(5):
		var a := angle - sign_value * (0.25 + j * 0.32)
		var r := radius + 5.0 + float(j % 2) * 2.0
		var p := origin + Vector2.from_angle(a) * r
		draw_rect(Rect2(p.round(), Vector2(2, 2)), Color(ICE, strength * 0.65))
	for j in range(18):
		var u := float(j) / 18.0
		var a := angle - sign_value * (0.12 + u * 1.8)
		var r := radius + 3.0 + float((j * 7) % 11) * (0.4 + t)
		var p := origin + Vector2.from_angle(a) * r
		var size := 1.0 + float(j % 3) * 0.55
		draw_rect(Rect2(p.round(), Vector2(size, size)), Color(accent.lerp(tint, u), strength * (1.0 - u * 0.65)))
	if pose == 2:
		for j in range(4):
			var a := j * TAU / 4.0 + t
			draw_arc(origin, radius * (0.65 + t * 0.45), a, a + 0.7, 16, Color(accent, strength * 0.4), 1.2, true)
		# A sparse outer ring gives the final effect its own silhouette.
		for j in range(8):
			var a := j * TAU / 8.0 + t * 0.4
			var n := Vector2.from_angle(a)
			var r := radius * (0.85 + 0.55 * t)
			draw_line(origin + n * r, origin + n * (r + 3.5 * strength),
				Color(ICE, 0.55 * strength), 1.4, true)

func ribbon(center: Vector2, radius: float, tip_angle: float, direction: float, length: float, width: float, color: Color) -> void:
	# Short antialiased segments keep the tapered glow stable at small sizes.
	for i in range(24):
		var u0 := float(i) / 24.0
		var u1 := float(i + 1) / 24.0
		var a0 := tip_angle - direction * length * (1.0 - u0)
		var a1 := tip_angle - direction * length * (1.0 - u1)
		var taper := sin(PI * (u0 + u1) * 0.5)
		var start := center + Vector2.from_angle(a0) * radius
		var end := center + Vector2.from_angle(a1) * radius
		draw_line(start, end, Color(color, color.a * taper),
			maxf(0.5, width * 2.0 * taper), true)
