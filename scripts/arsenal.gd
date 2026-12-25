extends Node2D

var player: Node2D
var enemies: Node2D
var levels := {"Orbit": 0, "Spark": 0, "Spikes": 0}
var angle := 0.0
var spark_timer := 0.0
var spike_timer := 0.0
var bolts: Array = []
var spike_at = null
var show_time := 0.0

func _process(delta):
	angle += delta * 3.0
	spark_timer -= delta
	spike_timer -= delta
	show_time -= delta
	var p = player.position
	for i in levels.Orbit:
		var pos = p + Vector2.from_angle(angle + TAU * i / levels.Orbit) * 55.0
		for e in enemies.list:
			if e.orb <= 0.0 and e.pos.distance_to(pos) < e.r + 8.0:
				enemies.hit(e, 10.0)
				e.orb = 0.5
	if levels.Spark > 0 and spark_timer <= 0.0:
		spark_timer = 2.2
		var near = enemies.list.filter(func(e): return e.pos.distance_to(p) < 220.0)
		near.shuffle()
		bolts = []
		for e in near.slice(0, levels.Spark + 1):
			enemies.hit(e, 16.0)
			bolts.append(e.pos)
		show_time = 0.15
	if levels.Spikes > 0 and spike_timer <= 0.0 and not enemies.list.is_empty():
		spike_timer = 3.0
		spike_at = enemies.nearest(250.0)
		if spike_at != null:
			spike_at = spike_at.pos
			for e in enemies.list:
				if e.pos.distance_to(spike_at) < 35.0 + 8.0 * levels.Spikes:
					enemies.hit(e, 14.0 + 4.0 * levels.Spikes)
			show_time = 0.15
	enemies.cleanup()
	queue_redraw()

func _draw():
	var p = player.position
	for i in levels.Orbit:
		draw_circle(p + Vector2.from_angle(angle + TAU * i / levels.Orbit) * 55.0, 6.0, Color("3ee6e0"))
	if show_time > 0.0:
		for b in bolts:
			draw_line(p, b, Color("ffe066"), 2.0)
		if spike_at != null:
			draw_circle(spike_at, 35.0 + 8.0 * levels.Spikes, Color(1, 0.23, 0.36, 0.4))
