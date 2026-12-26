extends SceneTree

func _initialize():
	seed(174)
	var director = preload("res://scripts/enemy_director.gd").new()
	var population: Array = []
	var seen := {}
	for step in 3200:
		var role: String = director.tick(0.1, step * 0.1, 1, population, step > 600 and step < 800)
		if not role.is_empty():
			seen[role] = true
			population.append({"role": role})
		if step % 4 == 0 and not population.is_empty():
			population.pop_front()
	assert(seen.has("crawler"))
	assert(seen.has("rusher"))
	assert(seen.has("spitter"))
	assert(seen.has("conductor"))
	assert(seen.has("elite"))
	print("Director simulation passed: ", seen.keys())
	quit()
