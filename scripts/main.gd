extends Node3D

const ROUND_TIME := 100.0
const PLAYER_SPEED := 6.5
const TEAM_COLORS := {"T": Color("#d98243"), "CT": Color("#4aa3ff")}
const TEAM_NAMES := {"T": "ТЕРРОРИСТЫ", "CT": "СПЕЦНАЗ"}
const ARENA_HALF := Vector2(22.0, 15.0)
const SITE_A := Vector3(15.0, 0.0, 0.0)
const GITHUB_API := "https://api.github.com/repos/%s/releases/latest"

var player: CharacterBody3D
var camera: Camera3D
var player_team := ""
var enemy_team := ""
var player_yaw := 0.0
var player_pitch := 0.0
var player_health := 100
var armor := 50
var money := 800
var ammo := 20
var reserve_ammo := 60
var weapon_damage := 34
var fire_cooldown := 0.0
var reload_time := 0.0
var round_number := 1
var round_time := ROUND_TIME
var bomb_planted := false
var bomb_timer := 40.0
var objective_progress := 0.0
var game_over := false
var menu_open := true
var buy_open := false
var device_name := "Клавиатура + мышь"
var device_kind := "keyboard"
var status_message := "ВЫБЕРИТЕ СТОРОНУ"
var message_timer := 0.0
var allies: Array[Dictionary] = []
var enemies: Array[Dictionary] = []
var tracers: Array[Dictionary] = []
var menu_layer: CanvasLayer
var menu_panel: PanelContainer
var menu_column: VBoxContainer
var menu_title: Label
var menu_subtitle: Label
var mode_buttons: VBoxContainer
var bot_team_buttons: VBoxContainer
var network_form: VBoxContainer
var network_status: Label
var network_url_input: LineEdit
var room_input: LineEdit
var player_name_input: LineEdit
var hud_layer: CanvasLayer
var hud_label: Label
var center_label: Label
var controls_label: Label
var update_request: HTTPRequest
var update_label: Label
var update_button: Button
var update_available := false
var update_check_running := false
var latest_release_url := ""
var latest_android_url := ""
var latest_version := ""
var ios_store_url := ""
var mobile_actions := {
	"forward": false,
	"back": false,
	"left": false,
	"right": false,
	"fire": false,
	"objective": false
}
var mobile_look_touch := -1
var game_mode := "bots"
var network_peer := WebSocketPeer.new()
var network_connected := false
var network_connecting := false
var network_player_id := ""
var network_player_name := "Игрок"
var network_room := ""
var network_send_timer := 0.0
var remote_players: Dictionary = {}
var network_spawn_position := Vector3.ZERO

func _ready() -> void:
	get_window().title = "STRIKEZONE: TACTICAL"
	_setup_input()
	_build_arena()
	_create_menu()
	_create_hud()
	update_request = HTTPRequest.new()
	update_request.timeout = 10.0
	update_request.max_redirects = 5
	update_request.request_completed.connect(_on_update_request_completed)
	add_child(update_request)
	_check_for_updates()

func _setup_input() -> void:
	for action in ["reload", "buy", "plant", "shoot"]:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
	var reload_event := InputEventKey.new()
	reload_event.keycode = KEY_R
	InputMap.action_add_event("reload", reload_event)
	var buy_event := InputEventKey.new()
	buy_event.keycode = KEY_B
	InputMap.action_add_event("buy", buy_event)
	var plant_event := InputEventKey.new()
	plant_event.keycode = KEY_E
	InputMap.action_add_event("plant", plant_event)
	var shoot_event := InputEventMouseButton.new()
	shoot_event.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("shoot", shoot_event)

func _build_arena() -> void:
	var environment_node := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#101a24")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#a9bac5")
	environment.ambient_light_energy = 0.65
	environment_node.environment = environment
	add_child(environment_node)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -30, 0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	add_child(sun)

	_add_box(Vector3(0, -0.5, 0), Vector3(44, 1, 30), Color("#293238"), true)
	_add_box(Vector3(0, 2, -15.5), Vector3(44, 4, 1), Color("#59666a"), true)
	_add_box(Vector3(0, 2, 15.5), Vector3(44, 4, 1), Color("#59666a"), true)
	_add_box(Vector3(-22.5, 2, 0), Vector3(1, 4, 30), Color("#59666a"), true)
	_add_box(Vector3(22.5, 2, 0), Vector3(1, 4, 30), Color("#59666a"), true)

	for x in range(-20, 22, 4):
		for z in range(-14, 15, 4):
			_add_box(Vector3(x, 0.006, z), Vector3(0.025, 0.01, 30), Color("#344148"), false)
	for z in range(-14, 15, 4):
		_add_box(Vector3(0, 0.007, z), Vector3(44, 0.01, 0.025), Color("#344148"), false)

	_add_box(Vector3(-6, 1.1, -6), Vector3(4.0, 2.2, 1.0), Color("#58635c"), true)
	_add_box(Vector3(1, 1.1, -6), Vector3(4.0, 2.2, 1.0), Color("#58635c"), true)
	_add_box(Vector3(-6, 1.1, 6), Vector3(4.0, 2.2, 1.0), Color("#58635c"), true)
	_add_box(Vector3(1, 1.1, 6), Vector3(4.0, 2.2, 1.0), Color("#58635c"), true)
	_add_box(Vector3(-13, 0.65, 0), Vector3(2.2, 1.3, 2.2), Color("#9b7049"), true)
	_add_box(Vector3(10, 0.65, -7), Vector3(2.2, 1.3, 2.2), Color("#9b7049"), true)
	_add_box(Vector3(10, 0.65, 7), Vector3(2.2, 1.3, 2.2), Color("#9b7049"), true)

	var site := MeshInstance3D.new()
	var site_mesh := CylinderMesh.new()
	site_mesh.top_radius = 4.0
	site_mesh.bottom_radius = 4.0
	site_mesh.height = 0.025
	site.mesh = site_mesh
	site.position = Vector3(SITE_A.x, 0.02, SITE_A.z)
	var site_material := StandardMaterial3D.new()
	site_material.albedo_color = Color("#d5934b", 0.32)
	site_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	site_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	site.mesh.surface_set_material(0, site_material)
	add_child(site)

func _add_box(position: Vector3, size: Vector3, color: Color, solid: bool) -> void:
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.position = position
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	add_child(mesh_instance)
	if solid:
		var body := StaticBody3D.new()
		body.position = position
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		collision.shape = shape
		body.add_child(collision)
		add_child(body)

func _create_menu() -> void:
	menu_layer = CanvasLayer.new()
	add_child(menu_layer)
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.025, 0.04, 0.055, 0.88)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_layer.add_child(backdrop)
	menu_panel = PanelContainer.new()
	menu_panel.position = Vector2(300, 75)
	menu_panel.custom_minimum_size = Vector2(680, 570)
	menu_layer.add_child(menu_panel)
	menu_column = VBoxContainer.new()
	menu_column.alignment = BoxContainer.ALIGNMENT_CENTER
	menu_column.add_theme_constant_override("separation", 14)
	menu_panel.add_child(menu_column)
	menu_title = Label.new()
	menu_title.text = "STRIKEZONE"
	menu_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_title.add_theme_font_size_override("font_size", 38)
	menu_title.add_theme_color_override("font_color", Color("#f0c75e"))
	menu_column.add_child(menu_title)
	menu_subtitle = Label.new()
	menu_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_subtitle.add_theme_font_size_override("font_size", 16)
	menu_column.add_child(menu_subtitle)
	mode_buttons = VBoxContainer.new()
	mode_buttons.add_theme_constant_override("separation", 12)
	menu_column.add_child(mode_buttons)
	var bot_mode_button := Button.new()
	bot_mode_button.text = "ИГРАТЬ С БОТАМИ"
	bot_mode_button.custom_minimum_size = Vector2(0, 58)
	bot_mode_button.pressed.connect(_show_bot_team_selection)
	mode_buttons.add_child(bot_mode_button)
	var network_mode_button := Button.new()
	network_mode_button.text = "СЕТЕВАЯ ИГРА"
	network_mode_button.custom_minimum_size = Vector2(0, 58)
	network_mode_button.pressed.connect(_show_network_form)
	mode_buttons.add_child(network_mode_button)
	bot_team_buttons = VBoxContainer.new()
	bot_team_buttons.add_theme_constant_override("separation", 10)
	menu_column.add_child(bot_team_buttons)
	var t_button := Button.new()
	t_button.text = "ТЕРРОРИСТЫ"
	t_button.custom_minimum_size = Vector2(0, 58)
	t_button.pressed.connect(_select_team.bind("T"))
	bot_team_buttons.add_child(t_button)
	var ct_button := Button.new()
	ct_button.text = "СПЕЦНАЗ"
	ct_button.custom_minimum_size = Vector2(0, 58)
	ct_button.pressed.connect(_select_team.bind("CT"))
	bot_team_buttons.add_child(ct_button)
	var bot_back := Button.new()
	bot_back.text = "НАЗАД К ВЫБОРУ РЕЖИМА"
	bot_back.pressed.connect(_show_mode_selection)
	bot_team_buttons.add_child(bot_back)
	network_form = VBoxContainer.new()
	network_form.add_theme_constant_override("separation", 8)
	menu_column.add_child(network_form)
	network_url_input = LineEdit.new()
	network_url_input.placeholder_text = "wss://адрес-сервера"
	network_url_input.text = str(ProjectSettings.get_setting("network/server_url", ""))
	network_form.add_child(network_url_input)
	room_input = LineEdit.new()
	room_input.placeholder_text = "Код комнаты, например arena-1"
	room_input.text = "arena-1"
	network_form.add_child(room_input)
	player_name_input = LineEdit.new()
	player_name_input.placeholder_text = "Имя игрока"
	player_name_input.text = "Игрок"
	network_form.add_child(player_name_input)
	var network_team_row := HBoxContainer.new()
	network_form.add_child(network_team_row)
	var network_t_button := Button.new()
	network_t_button.text = "ТЕРРОРИСТЫ"
	network_t_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	network_t_button.pressed.connect(_connect_network.bind("T"))
	network_team_row.add_child(network_t_button)
	var network_ct_button := Button.new()
	network_ct_button.text = "СПЕЦНАЗ"
	network_ct_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	network_ct_button.pressed.connect(_connect_network.bind("CT"))
	network_team_row.add_child(network_ct_button)
	network_status = Label.new()
	network_status.text = "Все участники вводят одинаковый адрес и код комнаты."
	network_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	network_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	network_form.add_child(network_status)
	var network_back := Button.new()
	network_back.text = "НАЗАД К ВЫБОРУ РЕЖИМА"
	network_back.pressed.connect(_show_mode_selection)
	network_form.add_child(network_back)
	var hint := Label.new()
	hint.text = "Выберите режим игры"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_color_override("font_color", Color("#a9bac5"))
	menu_column.add_child(hint)
	update_label = Label.new()
	update_label.text = "Проверяем обновления…"
	update_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	update_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_column.add_child(update_label)
	update_button = Button.new()
	update_button.text = "ПРОВЕРИТЬ ОБНОВЛЕНИЯ"
	update_button.custom_minimum_size = Vector2(0, 48)
	update_button.pressed.connect(_on_update_button_pressed)
	menu_column.add_child(update_button)
	_show_mode_selection()

func _show_mode_selection() -> void:
	menu_subtitle.text = "ТАКТИЧЕСКИЙ ШУТЕР • ВЫБЕРИТЕ РЕЖИМ"
	mode_buttons.visible = true
	bot_team_buttons.visible = false
	network_form.visible = false

func _show_bot_team_selection() -> void:
	game_mode = "bots"
	menu_subtitle.text = "ИГРА С БОТАМИ • ВЫБЕРИТЕ СТОРОНУ"
	mode_buttons.visible = false
	bot_team_buttons.visible = true
	network_form.visible = false

func _show_network_form() -> void:
	game_mode = "network"
	menu_subtitle.text = "СЕТЕВАЯ ИГРА • ПОДКЛЮЧИТЕСЬ К КОМНАТЕ"
	mode_buttons.visible = false
	bot_team_buttons.visible = false
	network_form.visible = true
	network_status.text = "Введите адрес WebSocket-сервера и общий код комнаты."

func _connect_network(side: String) -> void:
	var server_url := network_url_input.text.strip_edges()
	if not server_url.begins_with("wss://") and not server_url.begins_with("ws://"):
		network_status.text = "Адрес должен начинаться с wss:// (или ws:// для тестов)."
		return
	network_room = room_input.text.strip_edges()
	if network_room.length() < 3 or network_room.length() > 32 or not network_room.is_valid_filename():
		network_status.text = "Код комнаты: 3–32 символа, только буквы, цифры, _ и -."
		return
	var player_name := player_name_input.text.strip_edges()
	if player_name.is_empty():
		player_name = "Игрок"
	network_player_name = player_name.substr(0, 20)
	player_team = side
	enemy_team = "CT" if side == "T" else "T"
	network_peer = WebSocketPeer.new()
	network_connecting = true
	network_connected = false
	network_status.text = "Подключаемся к серверу…"
	var error := network_peer.connect_to_url(server_url)
	if error != OK:
		network_connecting = false
		network_status.text = "Не удалось подключиться (код %d)." % error
		return

func _poll_network(delta: float) -> void:
	if not network_connecting and not network_connected:
		return
	network_peer.poll()
	var state := network_peer.get_ready_state()
	if state == WebSocketPeer.STATE_OPEN:
		if network_connecting:
			network_connecting = false
			network_connected = true
			var join_message := {
				"type": "join",
				"room": network_room,
				"name": network_player_name,
				"team": player_team
			}
			network_peer.send_text(JSON.stringify(join_message))
		while network_peer.get_available_packet_count() > 0:
			var parsed: Variant = JSON.parse_string(network_peer.get_packet().get_string_from_utf8())
			if typeof(parsed) == TYPE_DICTIONARY:
				_handle_network_message(parsed)
	elif state == WebSocketPeer.STATE_CLOSED:
		if network_connected or network_connecting:
			network_status.text = "Соединение с сервером потеряно."
			network_connected = false
			network_connecting = false
			network_player_id = ""
			if game_mode == "network" and not menu_open:
				_end_round(false)
		return
	if network_connected and not menu_open and not game_over:
		network_send_timer -= delta
		if network_send_timer <= 0.0:
			network_send_timer = 0.05
			_send_network_state()
		_update_remote_players(delta)

func _handle_network_message(message: Dictionary) -> void:
	match str(message.get("type", "")):
		"welcome":
			network_player_id = str(message.get("id", ""))
			bomb_planted = bool(message.get("bomb_planted", false))
			bomb_timer = float(message.get("bomb_timer", 40.0))
			network_status.text = "В комнате %s. Игроков: %d" % [network_room, message.get("players", []).size()]
			for remote in message.get("players", []):
				if typeof(remote) == TYPE_DICTIONARY:
					if str(remote.get("id", "")) == network_player_id:
						network_spawn_position = Vector3(float(remote.get("x", 0.0)), 0.0, float(remote.get("z", 0.0)))
					_apply_remote_state(remote)
			menu_open = false
			menu_layer.visible = false
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if OS.get_name() == "Android" else Input.MOUSE_MODE_CAPTURED
			_start_round()
		"state":
			bomb_planted = bool(message.get("bomb_planted", bomb_planted))
			bomb_timer = float(message.get("bomb_timer", bomb_timer))
			var round_result := str(message.get("round_result", ""))
			if round_result == "defused" and not game_over:
				_end_round(player_team == "CT")
				status_message = "БОМБА ОБЕЗВРЕЖЕНА • ПОБЕДА СПЕЦНАЗА" if player_team == "CT" else "БОМБА ОБЕЗВРЕЖЕНА"
			elif round_result == "exploded" and not game_over:
				_end_round(player_team == "T")
				status_message = "БОМБА ВЗОРВАЛАСЬ • ПОБЕДА ТЕРРОРИСТОВ" if player_team == "T" else "БОМБА ВЗОРВАЛАСЬ"
			for remote_id in remote_players.keys():
				remote_players[remote_id].seen = false
			for remote in message.get("players", []):
				if typeof(remote) == TYPE_DICTIONARY:
					if str(remote.get("id", "")) == network_player_id:
						player_health = int(remote.get("health", player_health))
					else:
						_apply_remote_state(remote)
			for remote_id in remote_players.keys():
				if not remote_players[remote_id].seen:
					remote_players[remote_id].body.queue_free()
					remote_players.erase(remote_id)
			_check_network_round_winner()
		"error":
			network_status.text = str(message.get("message", "Ошибка сетевой комнаты."))
			network_connected = false
			network_peer.close()

func _apply_remote_state(state: Dictionary) -> void:
	var remote_id := str(state.get("id", ""))
	if remote_id.is_empty() or remote_id == network_player_id:
		return
	var side := str(state.get("team", "CT"))
	if not TEAM_COLORS.has(side):
		side = "CT"
	var target := Vector3(
		clampf(float(state.get("x", 0.0)), -21.2, 21.2),
		0.0,
		clampf(float(state.get("z", 0.0)), -14.2, 14.2)
	)
	if not remote_players.has(remote_id):
		var remote_body := _make_actor(target, TEAM_COLORS[side])
		remote_body.set_meta("team", side)
		remote_players[remote_id] = {"body": remote_body, "target": target, "yaw": 0.0, "name": str(state.get("name", "Игрок")), "seen": true}
	var remote: Dictionary = remote_players[remote_id]
	remote.target = target
	remote.yaw = float(state.get("yaw", 0.0))
	remote.name = str(state.get("name", "Игрок"))
	remote.seen = true
	remote.body.visible = int(state.get("health", 100)) > 0
	remote.body.set_meta("health", int(state.get("health", 100)))

func _update_remote_players(delta: float) -> void:
	for remote in remote_players.values():
		var body: CharacterBody3D = remote.body
		body.position = body.position.lerp(remote.target, minf(delta * 14.0, 1.0))
		body.rotation.y = float(remote.yaw)

func _check_network_round_winner() -> void:
	if game_over:
		return
	var team_counts := {"T": 0, "CT": 0}
	if player_health > 0:
		team_counts[player_team] += 1
	for remote in remote_players.values():
		if int(remote.body.get_meta("health", 100)) > 0:
			team_counts[str(remote.body.get_meta("team", "CT"))] += 1
	if team_counts["T"] + team_counts["CT"] < 2:
		return
	if team_counts[enemy_team] == 0:
		_end_round(true)
	elif team_counts[player_team] == 0:
		_end_round(false)

func _send_network_state() -> void:
	if network_peer.get_ready_state() != WebSocketPeer.STATE_OPEN or not is_instance_valid(player):
		return
	network_peer.send_text(JSON.stringify({
		"type": "state",
		"x": player.position.x,
		"z": player.position.z,
		"yaw": player_yaw
	}))

func _check_for_updates() -> void:
	var repository := str(ProjectSettings.get_setting("updates/github_repository", "")).strip_edges()
	if repository.is_empty():
		update_label.text = "Чтобы включить обновления, укажите GitHub OWNER/REPO в project.godot."
		update_button.text = "РЕПОЗИТОРИЙ НЕ НАСТРОЕН"
		update_button.disabled = true
		return
	var parts := repository.split("/")
	if parts.size() != 2 or parts[0].is_empty() or parts[1].is_empty():
		update_label.text = "Неверная настройка GitHub: укажите OWNER/REPO."
		update_button.text = "ПОВТОРИТЬ ПРОВЕРКУ"
		update_button.disabled = false
		return
	if update_check_running:
		return
	update_check_running = true
	update_button.disabled = true
	update_button.text = "ПРОВЕРЯЕМ…"
	update_label.text = "Проверяем последнюю версию…"
	var url := GITHUB_API % (parts[0].uri_encode() + "/" + parts[1].uri_encode())
	var error := update_request.request(url, [
		"Accept: application/vnd.github+json",
		"User-Agent: Strikezone-Tactical"
	])
	if error != OK:
		update_check_running = false
		update_label.text = "Не удалось запустить проверку (код %d)." % error
		update_button.text = "ПОВТОРИТЬ ПРОВЕРКУ"
		update_button.disabled = false

func _on_update_request_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	update_check_running = false
	if result != HTTPRequest.RESULT_SUCCESS:
		update_label.text = "Не удалось подключиться к GitHub. Проверьте интернет и повторите."
		update_button.text = "ПОВТОРИТЬ ПРОВЕРКУ"
		update_button.disabled = false
		return
	if response_code != 200:
		update_label.text = "GitHub вернул HTTP %d. Проверьте публичность репозитория и наличие релиза." % response_code
		update_button.text = "ПОВТОРИТЬ ПРОВЕРКУ"
		update_button.disabled = false
		return
	var release: Variant = JSON.parse_string(body.get_string_from_utf8())
	if typeof(release) != TYPE_DICTIONARY:
		update_label.text = "GitHub вернул некорректные данные о версии."
		update_button.text = "ПОВТОРИТЬ ПРОВЕРКУ"
		update_button.disabled = false
		return
	latest_version = str(release.get("tag_name", "")).strip_edges()
	latest_release_url = str(release.get("html_url", "")).strip_edges()
	ios_store_url = str(ProjectSettings.get_setting("updates/ios_app_store_url", "")).strip_edges()
	latest_android_url = ""
	for asset in release.get("assets", []):
		if typeof(asset) == TYPE_DICTIONARY and str(asset.get("name", "")).to_lower().ends_with(".apk"):
			latest_android_url = str(asset.get("browser_download_url", "")).strip_edges()
			break
	var current_version := str(ProjectSettings.get_setting("application/config/version", "0.1.0"))
	if not _is_version_newer(latest_version, current_version):
		update_available = false
		update_label.text = "Установлена последняя версия (%s)." % current_version
		update_button.text = "ПРОВЕРИТЬ ЕЩЁ РАЗ"
		update_button.disabled = false
		return
	update_available = true
	update_label.text = "ДОСТУПНА НОВАЯ ВЕРСИЯ %s" % latest_version
	update_button.text = "ОБНОВИТЬ"
	update_button.disabled = false

func _is_version_newer(latest: String, current: String) -> bool:
	var latest_parts := _version_parts(latest)
	var current_parts := _version_parts(current)
	if latest_parts.is_empty() or current_parts.is_empty():
		return false
	for index in range(maxi(latest_parts.size(), current_parts.size())):
		var latest_part: int = latest_parts[index] if index < latest_parts.size() else 0
		var current_part: int = current_parts[index] if index < current_parts.size() else 0
		if latest_part != current_part:
			return latest_part > current_part
	return false

func _version_parts(version: String) -> Array[int]:
	var normalized := version.trim_prefix("v").trim_prefix("V").split("-")[0]
	var parts: Array[int] = []
	for part in normalized.split("."):
		if not part.is_valid_int():
			return []
		parts.append(int(part))
	return parts

func _on_update_button_pressed() -> void:
	if update_available:
		_open_update_page()
	else:
		_check_for_updates()

func _open_update_page() -> void:
	var platform := OS.get_name()
	var target_url := latest_release_url
	if platform == "Android" and not latest_android_url.is_empty():
		target_url = latest_android_url
	elif platform == "iOS":
		if not ios_store_url.is_empty():
			target_url = ios_store_url
		else:
			update_label.text = "Для iOS задайте ссылку App Store в project.godot."
			return
	if not target_url.begins_with("https://"):
		update_label.text = "У релиза нет безопасной ссылки для этой платформы."
		return
	var error := OS.shell_open(target_url)
	if error != OK:
		update_label.text = "Не удалось открыть страницу загрузки (код %d)." % error
	elif platform == "Android" and latest_android_url.is_empty():
		update_label.text = "APK не приложен к релизу; выберите файл на странице релиза."
	elif platform == "Android":
		update_label.text = "APK скачивается. Подтвердите установку в Android."
	elif platform == "iOS":
		update_label.text = "Откройте страницу приложения в App Store для обновления."
	else:
		update_label.text = "Страница релиза открыта. Скачайте сборку для своей ОС."

func _create_hud() -> void:
	hud_layer = CanvasLayer.new()
	add_child(hud_layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(root)
	hud_label = Label.new()
	hud_label.position = Vector2(22, 18)
	hud_label.add_theme_font_size_override("font_size", 17)
	hud_label.add_theme_color_override("font_color", Color("#f4f5f6"))
	root.add_child(hud_label)
	center_label = Label.new()
	center_label.anchor_left = 0.5
	center_label.anchor_right = 0.5
	center_label.offset_left = -380
	center_label.offset_right = 380
	center_label.offset_top = 90
	center_label.offset_bottom = 140
	center_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center_label.add_theme_font_size_override("font_size", 20)
	center_label.add_theme_color_override("font_color", Color("#f0c75e"))
	root.add_child(center_label)
	controls_label = Label.new()
	controls_label.anchor_left = 0.0
	controls_label.anchor_right = 1.0
	controls_label.anchor_top = 1.0
	controls_label.anchor_bottom = 1.0
	controls_label.offset_left = 0
	controls_label.offset_right = 0
	controls_label.offset_top = -42
	controls_label.offset_bottom = -12
	controls_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls_label.add_theme_font_size_override("font_size", 15)
	controls_label.add_theme_color_override("font_color", Color("#e0e5e8"))
	controls_label.text = "WASD — движение   мышь — обзор   ЛКМ — огонь   R — перезарядка   B — магазин   E — цель"
	root.add_child(controls_label)
	_create_mobile_controls(root)

func _create_mobile_controls(root: Control) -> void:
	var mobile_controls := Control.new()
	mobile_controls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mobile_controls.mouse_filter = Control.MOUSE_FILTER_PASS
	mobile_controls.visible = OS.get_name() == "Android"
	root.add_child(mobile_controls)
	controls_label.visible = OS.get_name() != "Android"
	_add_touch_button(mobile_controls, "▲", Vector2(112, -190), Vector2(64, 56), "forward", false)
	_add_touch_button(mobile_controls, "◀", Vector2(40, -126), Vector2(64, 56), "left", false)
	_add_touch_button(mobile_controls, "▼", Vector2(112, -126), Vector2(64, 56), "back", false)
	_add_touch_button(mobile_controls, "▶", Vector2(184, -126), Vector2(64, 56), "right", false)
	_add_touch_button(mobile_controls, "ОГОНЬ", Vector2(-190, -150), Vector2(130, 66), "fire", true)
	_add_touch_button(mobile_controls, "ЦЕЛЬ", Vector2(-85, -150), Vector2(78, 66), "objective", true)

func _add_touch_button(parent: Control, text: String, position: Vector2, button_size: Vector2, action: String, align_right: bool) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = button_size
	button.size = button_size
	button.add_theme_font_size_override("font_size", 16)
	button.anchor_top = 1.0
	button.anchor_bottom = 1.0
	if align_right:
		button.anchor_left = 1.0
		button.anchor_right = 1.0
	button.position = position
	button.button_down.connect(_set_mobile_action.bind(action, true))
	button.button_up.connect(_set_mobile_action.bind(action, false))
	parent.add_child(button)

func _set_mobile_action(action: String, pressed: bool) -> void:
	mobile_actions[action] = pressed

func _select_team(side: String) -> void:
	game_mode = "bots"
	player_team = side
	enemy_team = "CT" if side == "T" else "T"
	menu_open = false
	menu_layer.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if OS.get_name() == "Android" else Input.MOUSE_MODE_CAPTURED
	_start_round()

func _start_round() -> void:
	round_time = ROUND_TIME
	player_health = 100
	armor = 50
	ammo = 20
	reserve_ammo = 60
	bomb_planted = false
	bomb_timer = 40.0
	objective_progress = 0.0
	game_over = false
	buy_open = false
	for bot in allies + enemies:
		if is_instance_valid(bot.body):
			bot.body.queue_free()
	for tracer in tracers:
		if is_instance_valid(tracer.node):
			tracer.node.queue_free()
	allies.clear()
	enemies.clear()
	tracers.clear()
	if is_instance_valid(player):
		player.queue_free()
	var spawn_x := -18.0 if player_team == "T" else 18.0
	var spawn := Vector3(spawn_x, 0.0, 0.0)
	if game_mode == "network":
		spawn = network_spawn_position
	player = _make_actor(spawn, TEAM_COLORS[player_team])
	camera = Camera3D.new()
	camera.position = Vector3(0, 1.55, 0)
	camera.current = true
	player.add_child(camera)
	if game_mode == "bots":
		for i in range(4):
			var lane := float(i - 2) * 2.0
			allies.append(_make_bot(player_team, Vector3(spawn_x + (2.0 if player_team == "T" else -2.0), 0.0, lane)))
		var enemy_spawn_x := 18.0 if player_team == "T" else -18.0
		for i in range(5):
			var lane := float(i - 2) * 2.3
			enemies.append(_make_bot(enemy_team, Vector3(enemy_spawn_x, 0.0, lane)))
	status_message = "РАУНД %d • ВЫ ЗА %s" % [round_number, TEAM_NAMES[player_team]]
	message_timer = 4.0

func _make_actor(position: Vector3, color: Color) -> CharacterBody3D:
	var actor := CharacterBody3D.new()
	actor.position = position
	actor.collision_layer = 2
	actor.collision_mask = 1
	var collision := CollisionShape3D.new()
	var capsule_shape := CapsuleShape3D.new()
	capsule_shape.radius = 0.36
	capsule_shape.height = 1.8
	collision.shape = capsule_shape
	collision.position.y = 0.9
	actor.add_child(collision)
	var model := MeshInstance3D.new()
	var capsule_mesh := CapsuleMesh.new()
	capsule_mesh.radius = 0.36
	capsule_mesh.height = 1.8
	model.mesh = capsule_mesh
	model.position.y = 0.9
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	model.material_override = material
	actor.add_child(model)
	add_child(actor)
	return actor

func _make_bot(side: String, position: Vector3) -> Dictionary:
	var body := _make_actor(position, TEAM_COLORS[side])
	body.set_meta("team", side)
	return {"body": body, "side": side, "health": 100, "cooldown": randf_range(0.5, 1.5), "alive": true}

func _process(delta: float) -> void:
	_detect_device()
	_poll_network(delta)
	if menu_open:
		if bot_team_buttons.visible and Input.is_key_pressed(KEY_1):
			_select_team("T")
		elif bot_team_buttons.visible and Input.is_key_pressed(KEY_2):
			_select_team("CT")
		else:
			var pads := Input.get_connected_joypads()
			if bot_team_buttons.visible and not pads.is_empty():
				if Input.is_joy_button_pressed(pads[0], JOY_BUTTON_A):
					_select_team("T")
				elif Input.is_joy_button_pressed(pads[0], JOY_BUTTON_B):
					_select_team("CT")
		return
	if game_over:
		_update_hud()
		return
	round_time = maxf(round_time - delta, 0.0)
	fire_cooldown = maxf(fire_cooldown - delta, 0.0)
	message_timer = maxf(message_timer - delta, 0.0)
	_update_player(delta)
	_update_bots(delta)
	_update_tracers(delta)
	_update_objective(delta)
	if round_time <= 0.0 and not bomb_planted:
		_end_round(player_team == "CT")
		if player_team == "T":
			status_message = "ВРЕМЯ ВЫШЛО • ПОБЕДА СПЕЦНАЗА"
	_update_hud()

func _detect_device() -> void:
	var pads := Input.get_connected_joypads()
	if pads.is_empty():
		device_name = "КЛАВИАТУРА + МЫШЬ"
		device_kind = "keyboard"
		return
	var name := Input.get_joy_name(pads[0]).to_lower()
	if "dual sense" in name or "dualsense" in name:
		device_name = "DUALSENSE"
	elif "dualshock" in name or "wireless controller" in name:
		device_name = "DUALSHOCK"
	elif "xbox" in name or "xinput" in name:
		device_name = "XBOX CONTROLLER"
	else:
		device_name = Input.get_joy_name(pads[0]).to_upper()
	device_kind = "controller"

func _update_player(delta: float) -> void:
	var movement := Vector2.ZERO
	if Input.is_key_pressed(KEY_W): movement.y -= 1
	if Input.is_key_pressed(KEY_S): movement.y += 1
	if Input.is_key_pressed(KEY_A): movement.x -= 1
	if Input.is_key_pressed(KEY_D): movement.x += 1
	if mobile_actions.forward: movement.y -= 1
	if mobile_actions.back: movement.y += 1
	if mobile_actions.left: movement.x -= 1
	if mobile_actions.right: movement.x += 1
	var pads := Input.get_connected_joypads()
	if not pads.is_empty():
		var pad := pads[0]
		var stick := Vector2(Input.get_joy_axis(pad, JOY_AXIS_LEFT_X), Input.get_joy_axis(pad, JOY_AXIS_LEFT_Y))
		if stick.length() > 0.18:
			movement = stick
		player_yaw -= Input.get_joy_axis(pad, JOY_AXIS_RIGHT_X) * delta * 2.5
		player_pitch = clampf(player_pitch - Input.get_joy_axis(pad, JOY_AXIS_RIGHT_Y) * delta * 2.0, -1.35, 1.35)
		camera.rotation.x = player_pitch
		if Input.get_joy_axis(pad, JOY_AXIS_TRIGGER_RIGHT) > 0.45:
			_shoot()
	if movement.length() > 1.0:
		movement = movement.normalized()
	var forward := Vector3(-sin(player_yaw), 0, -cos(player_yaw))
	var right := Vector3(cos(player_yaw), 0, -sin(player_yaw))
	var direction := right * movement.x + forward * -movement.y
	player.velocity.x = direction.x * PLAYER_SPEED
	player.velocity.z = direction.z * PLAYER_SPEED
	player.velocity.y -= 20.0 * delta
	player.move_and_slide()
	player.position.x = clampf(player.position.x, -21.2, 21.2)
	player.position.z = clampf(player.position.z, -14.2, 14.2)
	player.rotation.y = player_yaw
	if Input.is_action_pressed("shoot") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_shoot()
	if mobile_actions.fire:
		_shoot()
	if Input.is_action_just_pressed("reload"):
		_reload()
	if Input.is_action_just_pressed("buy"):
		buy_open = not buy_open
		status_message = "B: МАГАЗИН • 1: ПИСТОЛЕТ ($500) • 2: БРОНЯ ($650)" if buy_open else ""
	if buy_open and Input.is_key_pressed(KEY_1) and money >= 500:
		money -= 500
		weapon_damage = 45
		status_message = "УЛУЧШЕННЫЙ ПИСТОЛЕТ КУПЛЕН"
		buy_open = false
	if buy_open and Input.is_key_pressed(KEY_2) and money >= 650:
		money -= 650
		armor = 100
		status_message = "БРОНЯ КУПЛЕНА"
		buy_open = false
	_handle_objective_input(delta)

func _handle_objective_input(delta: float) -> void:
	var action_held: bool = Input.is_key_pressed(KEY_E) or mobile_actions.objective
	var pads := Input.get_connected_joypads()
	if not pads.is_empty():
		action_held = action_held or Input.is_joy_button_pressed(pads[0], JOY_BUTTON_B)
	if not action_held:
		objective_progress = maxf(objective_progress - delta * 2.0, 0.0)
		return
	if player_team == "T" and not bomb_planted and _flat_distance(player.global_position, SITE_A) < 3.4:
		objective_progress += delta
		if objective_progress >= 3.0:
			if game_mode == "network" and network_peer.get_ready_state() == WebSocketPeer.STATE_OPEN:
				network_peer.send_text(JSON.stringify({"type": "objective", "action": "plant"}))
				status_message = "ЗАПРОС НА УСТАНОВКУ БОМБЫ"
			else:
				bomb_planted = true
				bomb_timer = 40.0
				status_message = "БОМБА УСТАНОВЛЕНА • ЗАЩИЩАЙТЕ ТОЧКУ A"
			objective_progress = 0.0
			message_timer = 4.0
	elif player_team == "CT" and bomb_planted and _flat_distance(player.global_position, SITE_A) < 3.4:
		objective_progress += delta
		if objective_progress >= 5.0:
			if game_mode == "network" and network_peer.get_ready_state() == WebSocketPeer.STATE_OPEN:
				network_peer.send_text(JSON.stringify({"type": "objective", "action": "defuse"}))
				status_message = "ЗАПРОС НА ОБЕЗВРЕЖИВАНИЕ"
			else:
				bomb_planted = false
				_end_round(true)
				status_message = "БОМБА ОБЕЗВРЕЖЕНА • ПОБЕДА СПЕЦНАЗА"
	else:
		objective_progress = maxf(objective_progress - delta * 2.0, 0.0)

func _update_objective(delta: float) -> void:
	if not bomb_planted:
		return
	bomb_timer -= delta
	if bomb_timer <= 0:
		_end_round(player_team == "T")
		status_message = "БОМБА ВЗОРВАЛАСЬ • ПОБЕДА ТЕРРОРИСТОВ" if player_team == "T" else "БОМБА ВЗОРВАЛАСЬ • ПОРАЖЕНИЕ"

func _flat_distance(first: Vector3, second: Vector3) -> float:
	var a := Vector2(first.x, first.z)
	var b := Vector2(second.x, second.z)
	return a.distance_to(b)

func _shoot() -> void:
	if fire_cooldown > 0.0 or reload_time > 0.0 or ammo <= 0:
		return
	fire_cooldown = 0.24
	ammo -= 1
	var origin := camera.global_position
	var direction := -camera.global_transform.basis.z
	var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * 80.0)
	query.exclude = [player.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var end := origin + direction * 80.0
	if not hit.is_empty():
		end = hit.position
		var target := _find_bot(hit.collider)
		if not target.is_empty() and target.side != player_team:
			_damage_bot(target, weapon_damage)
		elif game_mode == "network":
			var remote_id := _find_remote_player(hit.collider)
			if not remote_id.is_empty() and network_peer.get_ready_state() == WebSocketPeer.STATE_OPEN:
				network_peer.send_text(JSON.stringify({"type": "hit", "target": remote_id}))
	_add_tracer(origin, end, Color("#f2d48a"))

func _reload() -> void:
	if reload_time <= 0.0 and ammo < 20 and reserve_ammo > 0:
		reload_time = 1.3
		status_message = "ПЕРЕЗАРЯДКА"

func _update_bots(delta: float) -> void:
	if game_mode != "bots":
		if reload_time > 0.0:
			reload_time -= delta
			if reload_time <= 0.0:
				var network_loaded: int = mini(20 - ammo, reserve_ammo)
				ammo += network_loaded
				reserve_ammo -= network_loaded
		return
	_update_bot_team(allies, enemies, delta)
	_update_bot_team(enemies, allies, delta)
	if reload_time > 0.0:
		reload_time -= delta
		if reload_time <= 0.0:
			var loaded: int = mini(20 - ammo, reserve_ammo)
			ammo += loaded
			reserve_ammo -= loaded
	if _living_count(enemies) == 0 and not game_over:
		_end_round(true)
		status_message = "ПРОТИВНИКИ УНИЧТОЖЕНЫ • ПОБЕДА"
	if player_health <= 0 and not game_over:
		_end_round(false)
		status_message = "ВЫ УСТРАНЕНЫ • РАУНД ПРОДОЛЖАЕТСЯ"

func _update_bot_team(team: Array[Dictionary], targets: Array[Dictionary], delta: float) -> void:
	for bot in team:
		if not bot.alive:
			continue
		var body: CharacterBody3D = bot.body
		var target_position := Vector3.ZERO
		var target_bot: Dictionary = {}
		var best_distance := INF
		if player_team != bot.side and player_health > 0:
			target_position = player.global_position
			best_distance = body.global_position.distance_to(target_position)
		for candidate in targets:
			if not candidate.alive:
				continue
			var candidate_body: CharacterBody3D = candidate.body
			var distance := body.global_position.distance_to(candidate_body.global_position)
			if distance < best_distance:
				best_distance = distance
				target_position = candidate_body.global_position
				target_bot = candidate
		if best_distance == INF:
			continue
		var flat_delta := Vector3(target_position.x - body.position.x, 0, target_position.z - body.position.z)
		if best_distance > 5.0:
			var travel := flat_delta.normalized()
			body.velocity.x = travel.x * 3.2
			body.velocity.z = travel.z * 3.2
			body.velocity.y -= 20.0 * delta
			body.move_and_slide()
		else:
			body.velocity.x = move_toward(body.velocity.x, 0.0, 12.0 * delta)
			body.velocity.z = move_toward(body.velocity.z, 0.0, 12.0 * delta)
			body.move_and_slide()
			bot.cooldown -= delta
			if bot.cooldown <= 0.0:
				bot.cooldown = randf_range(0.75, 1.4)
				_bot_fire(bot, target_position + Vector3(0, 1.0, 0), target_bot)
		if flat_delta.length() > 0.1:
			body.rotation.y = atan2(-flat_delta.x, -flat_delta.z)

func _bot_fire(bot: Dictionary, target_position: Vector3, target_bot: Dictionary) -> void:
	var body: CharacterBody3D = bot.body
	var origin := body.global_position + Vector3(0, 1.35, 0)
	var direction := (target_position - origin).normalized()
	var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * 55.0)
	query.exclude = [body.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var end := origin + direction * 55.0
	if not hit.is_empty():
		end = hit.position
		if hit.collider == player and player_team != bot.side:
			_damage_player(12)
		elif not target_bot.is_empty() and hit.collider == target_bot.body:
			_damage_bot(target_bot, 18)
	_add_tracer(origin, end, TEAM_COLORS[bot.side].lightened(0.3))

func _damage_player(amount: int) -> void:
	var absorbed: int = mini(armor, amount / 2)
	armor -= absorbed
	player_health -= amount - absorbed
	if player_health <= 0:
		player_health = 0

func _damage_bot(bot: Dictionary, amount: int) -> void:
	bot.health -= amount
	if bot.health <= 0:
		bot.health = 0
		bot.alive = false
		var body: CharacterBody3D = bot.body
		body.queue_free()
		money += 300

func _find_bot(collider: Object) -> Dictionary:
	for bot in allies + enemies:
		if bot.alive and bot.body == collider:
			return bot
	return {}

func _find_remote_player(collider: Object) -> String:
	for remote_id in remote_players:
		if remote_players[remote_id].body == collider:
			return str(remote_id)
	return ""

func _living_count(team: Array[Dictionary]) -> int:
	var count := 0
	for bot in team:
		if bot.alive:
			count += 1
	return count

func _add_tracer(start: Vector3, finish: Vector3, color: Color) -> void:
	var length := start.distance_to(finish)
	if length < 0.1:
		return
	var tracer := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.018
	mesh.bottom_radius = 0.018
	mesh.height = length
	tracer.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tracer.material_override = material
	tracer.position = (start + finish) * 0.5
	tracer.look_at(finish, Vector3.UP)
	tracer.rotate_object_local(Vector3.RIGHT, PI / 2.0)
	add_child(tracer)
	tracers.append({"node": tracer, "time": 0.09})

func _update_tracers(delta: float) -> void:
	for index in range(tracers.size() - 1, -1, -1):
		tracers[index].time -= delta
		if tracers[index].time <= 0.0:
			tracers[index].node.queue_free()
			tracers.remove_at(index)

func _end_round(won: bool) -> void:
	game_over = true
	buy_open = false
	if won:
		money += 3250
		status_message = "РАУНД ВЫИГРАН • ENTER — СЛЕДУЮЩИЙ"
	else:
		status_message = "РАУНД ПРОИГРАН • ENTER — СЛЕДУЮЩИЙ"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _unhandled_input(event: InputEvent) -> void:
	if menu_open:
		if bot_team_buttons.visible and event is InputEventKey and event.pressed:
			if event.keycode == KEY_1:
				_select_team("T")
			elif event.keycode == KEY_2:
				_select_team("CT")
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_apply_look(event.relative)
	elif event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		elif event.keycode == KEY_ENTER and game_over:
			if network_connected and network_peer.get_ready_state() == WebSocketPeer.STATE_OPEN:
				network_peer.send_text(JSON.stringify({"type": "round_reset"}))
			round_number += 1
			_start_round()
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not game_over:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _exit_tree() -> void:
	if network_peer.get_ready_state() != WebSocketPeer.STATE_CLOSED:
		network_peer.close()

func _input(event: InputEvent) -> void:
	if OS.get_name() != "Android" or menu_open or game_over:
		return
	var viewport_size := get_viewport().get_visible_rect().size
	if event is InputEventScreenTouch:
		if event.pressed and event.position.x > viewport_size.x * 0.38 and event.position.y < viewport_size.y * 0.72:
			mobile_look_touch = event.index
		elif not event.pressed and event.index == mobile_look_touch:
			mobile_look_touch = -1
	elif event is InputEventScreenDrag and event.index == mobile_look_touch:
		_apply_look(event.relative)

func _apply_look(relative: Vector2) -> void:
	player_yaw -= relative.x * 0.0025
	player_pitch = clampf(player_pitch - relative.y * 0.0025, -1.35, 1.35)
	player.rotation.y = player_yaw
	camera.rotation.x = player_pitch

func _update_hud() -> void:
	if menu_open:
		return
	var clock := "%02d:%02d" % [int(round_time) / 60, int(round_time) % 60]
	if bomb_planted:
		clock = "BOMB %02d" % int(bomb_timer)
	var own_count := _living_count(allies) + (1 if player_health > 0 else 0)
	var enemy_count := _living_count(enemies)
	if game_mode == "network":
		own_count = 1 if player_health > 0 else 0
		enemy_count = 0
		for remote in remote_players.values():
			if int(remote.body.get_meta("health", 100)) <= 0 or not remote.body.visible:
				continue
			if str(remote.body.get_meta("team", "")) == player_team:
				own_count += 1
			else:
				enemy_count += 1
	var team_count := "%s %d   VS   %s %d" % [
		TEAM_NAMES[player_team], own_count, TEAM_NAMES[enemy_team], enemy_count
	]
	hud_label.text = "%s     РАУНД %02d     %s\nHP %03d   БРОНЯ %03d     ПАТРОНЫ %02d / %02d     $%04d\n%s     УСТРОЙСТВО: %s" % [
		TEAM_NAMES[player_team], round_number, clock, player_health, armor, ammo, reserve_ammo, money, team_count, device_name
	]
	center_label.text = status_message if message_timer > 0.0 or game_over or buy_open else ""
	if objective_progress > 0.0:
		center_label.text += "\nПРОГРЕСС: %d%%" % int(minf(objective_progress / (5.0 if player_team == "CT" else 3.0), 1.0) * 100.0)

