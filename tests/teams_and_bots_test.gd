extends SceneTree

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var scene := load("res://Main.tscn") as PackedScene
	var game := scene.instantiate()
	root.add_child(game)
	await process_frame
	assert(game.get("menu_open"))
	game.call("_show_bot_team_selection")
	assert(game.get("bot_team_buttons").visible)
	assert(not game.get("network_form").visible)
	game.call("_show_network_form")
	assert(game.get("network_form").visible)
	assert(not game.get("bot_team_buttons").visible)
	game.call("_show_bot_team_selection")
	assert(game.call("_is_version_newer", "v0.2.0", "0.1.9"))
	assert(not game.call("_is_version_newer", "v0.1.0", "0.1.0"))
	assert(not game.call("_is_version_newer", "latest", "0.1.0"))

	game.call("_select_team", "T")
	assert(game.get("player_team") == "T")
	assert(game.get("enemy_team") == "CT")
	var allies: Array = game.get("allies")
	var enemies: Array = game.get("enemies")
	var ally_start: Array[Vector3] = []
	var enemy_start: Array[Vector3] = []
	for bot in allies:
		ally_start.append(bot["body"].global_position)
	for bot in enemies:
		enemy_start.append(bot["body"].global_position)

	await create_timer(2.0).timeout
	var ally_moved := false
	var enemy_moved := false
	for index in range(allies.size()):
		if allies[index]["body"].global_position.distance_to(ally_start[index]) > 0.5:
			ally_moved = true
	for index in range(enemies.size()):
		if enemies[index]["body"].global_position.distance_to(enemy_start[index]) > 0.5:
			enemy_moved = true
	assert(ally_moved, "Allied bots should move during a round")
	assert(enemy_moved, "Enemy bots should move during a round")

	game.call("_select_team", "CT")
	assert(game.get("player_team") == "CT")
	assert(game.get("enemy_team") == "T")
	assert(game.get("allies")[0]["side"] == "CT")
	assert(game.get("enemies")[0]["side"] == "T")
	game.set("game_mode", "network")
	game.call("_start_round")
	assert(game.get("allies").is_empty())
	assert(game.get("enemies").is_empty())

	game.queue_free()
	print("Team selection and bot movement test passed")
	quit(0)
