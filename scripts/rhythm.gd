extends Node

const BPM := 174.0
const BEAT := 60.0 / BPM
const WINDOW := 0.060

var elapsed := 0.0
var streak := 0
var last_reward := -10.0
var flash := 0.0

func _process(delta):
	elapsed += delta

func song_time() -> float:
	return elapsed

func grid_phase() -> float:
	return fposmod(elapsed, BEAT) / BEAT

func on_beat() -> bool:
	return on_beat_after(0.0)

func on_beat_after(offset: float) -> bool:
	var subdivision := BEAT * 0.5
	var phase := fposmod(elapsed + offset, subdivision)
	return minf(phase, subdivision - phase) <= WINDOW

func wait_to_grid(minimum: float, divisions: int = 2) -> float:
	var subdivision := BEAT / divisions
	var phase := fposmod(elapsed + minimum, subdivision)
	return minimum + fposmod(subdivision - phase, subdivision)

func reward():
	streak = mini(streak + 1, 99)
	last_reward = elapsed
	flash = 0.22

func miss():
	streak = 0

func advance(delta: float):
	flash = maxf(0.0, flash - delta)
	if elapsed - last_reward > BEAT * 4:
		streak = 0
