extends Node2D

const Pulse = preload("res://assets/glitch_vfx/pulse.tscn")
var elapsed := 0.0

func _ready() -> void:
	spawn_pulses()

func spawn_pulses() -> void:
	for pair in [[Vector2(220, 180), Color(0.12, 0.9, 1)], [Vector2(420, 180), Color(0.83, 0.25, 1)]]:
		var pulse = Pulse.instantiate()
		pulse.position = pair[0]
		pulse.tint = pair[1]
		add_child(pulse)

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed > 1.2:
		elapsed = 0.0
		for child in get_children():
			child.queue_free()
		spawn_pulses()

func _draw() -> void:
	draw_rect(Rect2(0, 0, 640, 360), Color(0.045, 0.04, 0.09))
	for x in range(0, 640, 16):
		draw_line(Vector2(x, 0), Vector2(x, 360), Color(0.12, 0.1, 0.2))
	for y in range(0, 360, 16):
		draw_line(Vector2(0, y), Vector2(640, y), Color(0.12, 0.1, 0.2))
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(20, 28), "GLITCHFALL / Holographic effects", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
	draw_string(font, Vector2(190, 275), "CYAN", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.CYAN)
	draw_string(font, Vector2(390, 275), "VIOLET", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.83, 0.25, 1))
