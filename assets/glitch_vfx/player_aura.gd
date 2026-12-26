extends Node2D
## Decorative holographic pulses around the player. No collision or game state.

const Pulse = preload("res://assets/glitch_vfx/pulse.tscn")
var cyan: Node2D
var violet: Node2D
var phase := 0.0
var violet_started := false

func _ready() -> void:
	position = Vector2(0, 10)
	z_index = -1
	cyan = make_pulse(Color(0.12, 0.9, 1), 30.0, 1.1, 0.48)
	violet = make_pulse(Color(0.83, 0.25, 1), 25.0, 0.85, 0.32)
	violet.hide()

func make_pulse(color: Color, size: float, seconds: float, opacity: float) -> Node2D:
	var pulse = Pulse.instantiate()
	pulse.tint = color
	pulse.radius = size
	pulse.duration = seconds
	pulse.modulate.a = opacity
	add_child(pulse)
	return pulse

func _process(delta: float) -> void:
	phase += delta
	if phase >= 3.2:
		phase = fmod(phase, 3.2)
		violet_started = false
		violet.hide()
		cyan.call("play")
	if phase >= 0.36 and not violet_started:
		violet_started = true
		violet.show()
		violet.call("play")
