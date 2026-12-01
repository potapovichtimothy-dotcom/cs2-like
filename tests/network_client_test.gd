extends SceneTree

func _initialize() -> void:
	call_deferred("_run_test")

func _wait_for_open(peer: WebSocketPeer) -> void:
	for _attempt in range(100):
		peer.poll()
		if peer.get_ready_state() == WebSocketPeer.STATE_OPEN:
			return
		await create_timer(0.02).timeout
	assert(peer.get_ready_state() == WebSocketPeer.STATE_OPEN, "WebSocket should connect")

func _run_test() -> void:
	var scene := load("res://Main.tscn") as PackedScene
	var game := scene.instantiate()
	root.add_child(game)
	await process_frame
	game.network_url_input.text = "ws://127.0.0.1:8765"
	game.room_input.text = "integration-room"
	game.player_name_input.text = "Local"
	game.call("_show_network_form")
	game.call("_connect_network", "T")
	for _attempt in range(100):
		await process_frame
		if game.network_connected and not game.menu_open:
			break
	assert(game.network_connected, "Game client should connect to the Python server")
	assert(game.game_mode == "network")
	assert(game.player_team == "T")

	var guest := WebSocketPeer.new()
	assert(guest.connect_to_url("ws://127.0.0.1:8765") == OK)
	await _wait_for_open(guest)
	guest.send_text(JSON.stringify({
		"type": "join",
		"room": "integration-room",
		"name": "Guest",
		"team": "CT"
	}))
	for _attempt in range(100):
		guest.poll()
		await process_frame
		if game.remote_players.size() == 1:
			break
	assert(game.remote_players.size() == 1, "Game should display the other online player")

	guest.send_text(JSON.stringify({"type": "state", "x": 12.0, "z": 3.0, "yaw": 0.5}))
	for _attempt in range(100):
		guest.poll()
		await process_frame
		var remote: Dictionary = game.remote_players.values()[0]
		if remote.target.distance_to(Vector3(12, 0, 3)) < 0.01:
			break
	var remote: Dictionary = game.remote_players.values()[0]
	assert(remote.target.distance_to(Vector3(12, 0, 3)) < 0.01, "Remote movement should synchronize")

	guest.close()
	game.queue_free()
	print("Godot client networking integration test passed")
	quit(0)
