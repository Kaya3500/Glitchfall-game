extends SceneTree

func _initialize():
	run_test.call_deferred()

func run_test():
	var game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	Input.parse_input_event(press)
	var poses: Array = []
	for frame in 180:
		await process_frame
		var pose: int = game.player.attack_pose
		if pose >= 0 and (poses.is_empty() or poses.back() != pose):
			poses.append(pose)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	Input.parse_input_event(release)
	for frame in 90:
		await process_frame
	var passed: bool = poses.size() >= 3 and poses[0] == 0 and poses[1] == 1 and poses[2] == 2 and game.player.attack_pose == -1
	print("Attack chain poses: ", poses, " / stopped: ", game.player.attack_pose == -1)
	quit(0 if passed else 1)
