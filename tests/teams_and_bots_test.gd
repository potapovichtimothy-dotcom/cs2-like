extends SceneTree

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var scene := load("res://Main.tscn") as PackedScene
	var game := scene.instantiate()
	root.add_child(game)
	await process_frame
	assert(game.get("menu_open"))
	game.call("_layout_menu", Vector2(640, 360))
	var menu_panel: Control = game.get("menu_panel")
	assert(menu_panel.position.x >= 0 and menu_panel.position.y >= 0)
	assert(menu_panel.position.x + menu_panel.size.x <= 640)
	assert(menu_panel.position.y + menu_panel.size.y <= 360)
	assert(ProjectSettings.get_setting("display/window/handheld/orientation") == 0)
	assert(ProjectSettings.get_setting("display/window/stretch/aspect") == "ignore")
	var mobile_controls: Control = game.get("mobile_controls")
	assert(mobile_controls.get_child_count() == 7, "Touch overlay, fire button and five action buttons expected")
	var mobile_fire_button: Button = game.get("mobile_fire_button")
	assert(mobile_fire_button.text == "СТРЕЛЯТЬ")
	assert(mobile_controls.visible == game.call("_is_touch_platform"))
	assert(mobile_fire_button.visible == game.call("_is_touch_platform"))
	var shop_layer: Control = game.get("shop_layer")
	game.call("_toggle_shop")
	assert(game.get("buy_open") and shop_layer.visible)
	assert(game.call("_is_touch_platform") == false or Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "Shop should show the cursor on desktop")
	game.set("money", 10000)
	game.call("_buy_item", "rifle")
	assert(game.get("money") == 7300)
	assert(game.get("current_weapon") == "rifle")
	assert(game.get("owned_weapons").has("rifle"))
	assert(game.get("weapon_damage") == 33)
	game.call("_buy_item", "armor")
	assert(game.get("money") == 6650)
	assert(game.get("armor") == 100)
	var loadouts: Dictionary = game.get("weapon_loadouts")
	loadouts["rifle"]["reserve"] = 10
	loadouts["pistol"]["reserve"] = 5
	game.call("_buy_item", "ammo")
	assert(game.get("money") == 6350)
	game.call("_buy_item", "rifle")
	assert(game.get("money") == 6350, "Buying an owned weapon should not charge again")
	game.call("_close_shop")
	assert(not game.get("buy_open") and not shop_layer.visible)
	var sfx_streams: Dictionary = game.get("sfx_streams")
	assert(sfx_streams.has("shoot") and sfx_streams.has("reload") and sfx_streams.has("explosion"))
	var shoot_sound := sfx_streams["shoot"] as AudioStreamWAV
	assert(shoot_sound.data.size() > 0)
	var fabric_texture := game.get("soldier_fabric_texture") as Texture2D
	assert(fabric_texture.get_width() == 128 and fabric_texture.get_height() == 128)
	game.set("money", 800)
	game.set("armor", 50)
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
	assert(game.get("buy_open") and shop_layer.visible, "Buy phase should open the shop at round start")
	game.set("money", 10000)
	game.call("_buy_item", "rifle")
	game.call("_buy_item", "grenade_he")
	assert(int(game.get("grenade_counts")["he"]) == 1)
	game.call("_close_shop")
	game.call("_throw_grenade")
	assert(game.get("projectiles").size() == 1, "Throwing a grenade should spawn a projectile")
	assert(game.get("player").get_child_count() > 15, "Soldier actors should be built from detailed gear meshes")
	var shop_touch := InputEventScreenTouch.new()
	shop_touch.index = 6
	shop_touch.pressed = true
	shop_touch.position = Vector2(100, 70)
	game.call("_handle_mobile_touch", shop_touch, Vector2(1280, 720))
	assert(game.get("mobile_shop_touch") == 6)
	shop_touch.pressed = false
	game.call("_handle_mobile_touch", shop_touch, Vector2(1280, 720))
	assert(game.get("buy_open") and shop_layer.visible, "Upper-left mobile tap should open the shop")
	game.call("_close_shop")
	var fire_touch := InputEventScreenTouch.new()
	fire_touch.index = 7
	fire_touch.pressed = true
	fire_touch.position = Vector2(1180, 650)
	var ammo_before_fire_button: int = game.get("ammo")
	game.call("_handle_mobile_touch", fire_touch, Vector2(1280, 720))
	assert(game.get("mobile_fire_touch") == 7)
	assert(game.get("ammo") == ammo_before_fire_button - 1, "The dedicated fire button should shoot on press")
	fire_touch.pressed = false
	game.call("_handle_mobile_touch", fire_touch, Vector2(1280, 720))
	assert(game.get("mobile_fire_touch") == -1, "Releasing the fire button should stop automatic firing")
	var touch := InputEventScreenTouch.new()
	touch.index = 3
	touch.pressed = true
	touch.position = Vector2(220, 560)
	game.call("_handle_mobile_touch", touch, Vector2(1280, 720))
	assert(game.get("mobile_move_touch") == 3)
	assert(game.get("touch_overlay").move_active)
	var drag := InputEventScreenDrag.new()
	drag.index = 3
	drag.position = Vector2(280, 510)
	drag.relative = Vector2(60, -50)
	game.call("_handle_mobile_touch", drag, Vector2(1280, 720))
	assert(game.get("mobile_move").x > 0.6)
	assert(game.get("mobile_move").y < -0.5)
	touch.pressed = false
	game.call("_handle_mobile_touch", touch, Vector2(1280, 720))
	assert(game.get("mobile_move") == Vector2.ZERO)
	assert(not game.get("touch_overlay").move_active)
	touch.index = 4
	touch.pressed = true
	touch.position = Vector2(900, 520)
	game.call("_handle_mobile_touch", touch, Vector2(1280, 720))
	var yaw_before_look: float = game.get("player_yaw")
	drag.index = 4
	drag.position = Vector2(930, 500)
	drag.relative = Vector2(30, -20)
	game.call("_handle_mobile_touch", drag, Vector2(1280, 720))
	assert(game.get("player_yaw") != yaw_before_look)
	touch.pressed = false
	game.call("_handle_mobile_touch", touch, Vector2(1280, 720))
	touch.index = 5
	touch.pressed = true
	touch.position = Vector2(900, 520)
	game.call("_handle_mobile_touch", touch, Vector2(1280, 720))
	touch.pressed = false
	game.call("_handle_mobile_touch", touch, Vector2(1280, 720))
	assert(game.get("ammo") == 29, "A right-side tap should fire once (rifle mag 30, fire cooldown blocks the instant second shot)")
	var body_mesh: MeshInstance3D
	for child in game.get("player").get_children():
		if child is MeshInstance3D:
			body_mesh = child
			break
	assert(body_mesh.layers == 1 << 19, "The local body should be hidden from the first-person camera")
	var player_camera: Camera3D = game.get("camera")
	assert((player_camera.cull_mask & (1 << 19)) == 0)
	assert(player_camera.get_node_or_null("Viewmodel") != null)
	assert(game.get("crosshair") != null)
	game.set("player_health", 0)
	game.call("_begin_spectate")
	game.call("_update_bots", 0.05)
	assert(not game.get("game_over"), "Player death should leave the round running while allies live")
	game.call("_update_spectate")
	var spectate_ally: Dictionary = game.get("allies")[0]
	assert(player_camera.global_position.distance_to(spectate_ally["body"].global_position) < 3.0)
	game.set("player_health", 100)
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
	game.set("player_health", 0)
	for bot in allies:
		bot["alive"] = false
	game.call("_update_bots", 0.05)
	assert(game.get("game_over"), "Round should end when the whole team is eliminated")

	game.call("_select_team", "CT")
	assert(game.get("player_team") == "CT")
	assert(game.get("enemy_team") == "T")
	assert(game.get("allies")[0]["side"] == "CT")
	assert(game.get("enemies")[0]["side"] == "T")
	game.set("game_mode", "network")
	game.call("_start_round")
	assert(game.get("allies").is_empty())
	assert(game.get("enemies").is_empty())
	var money_before_round_end: int = game.get("money")
	game.call("_end_round", true)
	assert(game.get("game_over") and game.get("result_layer").visible)
	assert(game.get("money") == money_before_round_end + 3250)
	game.call("_end_round", false)
	assert(game.get("money") == money_before_round_end + 3250, "Round rewards should only be granted once")
	game.call("_next_round")
	assert(not game.get("game_over") and not game.get("result_layer").visible)
	assert(game.get("round_number") == 2)

	game.call("_set_mission", "capture")
	game.call("_select_team", "T")
	assert(game.get("mission_type") == "capture")
	var capture_player: CharacterBody3D = game.get("player")
	capture_player.global_position = Vector3(-15.0, 0.0, 0.0)
	game.call("_update_capture", 0.1)
	assert(game.get("capture_progress") > 0.0, "Standing on site B should raise capture progress")
	game.set("capture_progress", 100.0)
	game.call("_update_capture", 0.1)
	assert(game.get("game_over"), "Full capture progress should end the round")

	game.queue_free()
	await process_frame
	shoot_sound = null
	sfx_streams.clear()
	fabric_texture = null
	print("Team selection and bot movement test passed")
	quit(0)
