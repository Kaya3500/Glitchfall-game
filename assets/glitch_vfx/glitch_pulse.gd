extends Node2D
## Abstract, reusable holographic pulse. Call play() to restart.

@export var tint := Color(0.12, 0.9, 1.0)
@export var radius := 54.0
@export var duration := 0.65
var age := 1.0
var seed_value := 1
var shards: Array[Vector3] = []

func _ready() -> void:
	play()

func play() -> void:
	age = 0.0
	seed_value += 1
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	shards.clear()
	for i in range(24):
		shards.append(Vector3(rng.randf_range(0, TAU), rng.randf_range(0.55, 1.2), rng.randf_range(1.0, 3.0)))
	queue_redraw()

func _process(delta: float) -> void:
	if age >= duration:
		return
	age += delta
	queue_redraw()

func _draw() -> void:
	var t := clampf(age / maxf(duration, 0.01), 0.0, 1.0)
	if t >= 1.0:
		return
	var fade := (1.0 - t) * (1.0 - t)
	var spread := radius * (0.25 + 0.75 * (1.0 - pow(1.0 - t, 2)))
	for j in range(2):
		var r := spread * (1.0 - j * 0.19)
		for i in range(6):
			var a := i * TAU / 6.0 + t * (0.4 if j == 0 else -0.4)
			var b := a + 0.72
			draw_arc(Vector2.ZERO, r, a, b, 16, Color(tint, fade * 0.15), 7.0, true)
			draw_arc(Vector2.ZERO, r, a, b, 16, Color(tint, fade * 0.8), 1.6, true)
	# Tapered, luminous ribbons sweep across the pulse.
	for j in range(2):
		var base := -1.8 + j * PI + t * 2.0
		for k in range(24):
			var u := float(k) / 24.0
			var a := base + u * 1.8
			var b := base + (u + 1.0 / 24.0) * 1.8
			var width := maxf(0.1, sin((u + 0.5 / 24.0) * PI) * 6.0 * fade)
			draw_line(Vector2.from_angle(a) * spread, Vector2.from_angle(b) * spread,
				Color(tint.lerp(Color.WHITE, 0.35), fade), width, true)
	for s in shards:
		var p := Vector2.from_angle(s.x) * spread * s.y
		draw_rect(Rect2(p.round(), Vector2(s.z, s.z)), Color(tint, fade))

