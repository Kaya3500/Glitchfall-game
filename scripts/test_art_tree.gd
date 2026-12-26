extends SceneTree

var failures := 0

func check(condition: bool, label: String):
	if not condition:
		failures += 1
		push_error(label)

func _initialize():
	call_deferred("run")

func run():
	var scene = load("res://scenes/main.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	var tree = scene.sword.art_tree
	var menu = scene.get_child(-1)
	check(paused and menu.opened, "Selection pauses the run")
	check(not tree.unlock("Fire", 1), "No purchases before confirmation")
	check(not scene.sword.art_combat.cast(0, false, Vector2.RIGHT), "No casting before confirmation")
	menu.change_art(0, "Frost")
	check(tree.equipped == ["Frost", "Fire"], "Selection swaps slots")
	menu.change_art(0, "Fire")
	menu.set_open(false)
	check(paused, "Cannot bypass confirmation")
	menu.confirm_pair()
	check(tree.locked and not paused, "Confirmation starts the run")
	tree.equip(0, "Void")
	check(tree.equipped == ["Fire", "Frost"], "Pair stays locked")
	check(not tree.unlock("Void", 1), "Cannot upgrade an unequipped art")
	check(tree.points == 2, "Starting points")
	check(not tree.unlock("Fire", 4), "Ultimate requires prerequisites")
	check(tree.unlock("Fire", 1), "Force purchase")
	check(not tree.unlock("Fire", 3), "Cost enforced")
	tree.points = 100
	check(tree.unlock("Fire", 3), "Technique via Force")
	check(not tree.unlock("Fire", 4), "Ultimate requires Control")
	check(tree.unlock("Fire", 2), "Control purchase")
	check(tree.unlock("Fire", 4), "Ultimate purchase")
	scene.enemies.add(10000.0, 0.0, 8.0)
	var dummy = scene.enemies.list[0]
	dummy.pos = scene.player.position + Vector2(40, 0)
	for a in tree.ARTS:
		for b in tree.ARTS:
			if a == b:
				continue
			var pair_tree = load("res://scripts/art_tree.gd").new()
			pair_tree.equip(0, a)
			pair_tree.equip(1, b)
			pair_tree.confirm_pair()
			scene.sword.art_combat.tree = pair_tree
			check(pair_tree.PAIRS.values().has(pair_tree.pair_name()), "Pair name %s %s" % [a, b])
			scene.sword.gauge = 100
			scene.sword.art_combat.cooldowns = [0.0, 0.0]
			scene.sword.art_combat.resonance_cd = 0
			check(scene.sword.art_combat.cast(0, false, Vector2.RIGHT), "Art cast")
			check(scene.sword.art_combat.resonance(Vector2.RIGHT), "Resonance cast")
	scene.sword.art_combat.tree = tree
	scene.sword.gauge = 100
	scene.sword.art_combat.cooldowns = [0.0, 0.0]
	check(scene.sword.art_combat.cast(0, true, Vector2.RIGHT), "Ultimate cast")
	check(scene.sword.art_combat.echoes.size() > 0, "Art echoes scheduled")
	var previous_hp: float = dummy.hp
	scene.sword.art_combat.tick(0.7)
	check(dummy.hp < previous_hp, "Persistent field ticks")
	menu.set_open(true)
	menu.change_art(0, "Void")
	check(tree.equipped == ["Fire", "Frost"], "Menu cannot change locked pair")
	menu.set_open(false)
	check(scene.sword.rhythm.BPM == 174.0, "Tempo matches track")
	await create_timer(0.8).timeout
	check(scene.sword.rhythm.wait_to_grid(0.2, 4) >= 0.2, "Grid respects minimum delay")
	await create_timer(0.15).timeout
	scene.queue_free()
	await process_frame
	print("Art tree tests: %d failures" % failures)
	quit(1 if failures else 0)
