extends Node3D

class MobileTouchOverlay extends Control:
	var move_active := false
	var move_origin := Vector2.ZERO
	var move_offset := Vector2.ZERO
	var look_active := false
	var look_origin := Vector2.ZERO
	var look_offset := Vector2.ZERO

	func _draw() -> void:
		var radius := minf(size.x, size.y) * 0.11
		if move_active:
			_draw_stick(move_origin, move_offset, radius, Color("#55b9ae"))
		if look_active:
			_draw_stick(look_origin, look_offset, radius, Color("#f0c75e"))

	func _draw_stick(center: Vector2, offset: Vector2, radius: float, accent: Color) -> void:
		draw_circle(center, radius, Color(0.035, 0.065, 0.085, 0.42))
		draw_arc(center, radius, 0.0, TAU, 48, Color(0.8, 0.86, 0.88, 0.58), 2.0)
		draw_circle(center + offset.limit_length(radius) * 0.68, radius * 0.31, Color(accent, 0.82))
		draw_arc(center + offset.limit_length(radius) * 0.68, radius * 0.31, 0.0, TAU, 40, Color(0.95, 0.97, 0.97, 0.9), 2.0)

	func show_move(origin: Vector2, offset: Vector2) -> void:
		move_active = true
		move_origin = origin
		move_offset = offset
		queue_redraw()

	func hide_move() -> void:
		move_active = false
		queue_redraw()

	func show_look(origin: Vector2, offset: Vector2) -> void:
		look_active = true
		look_origin = origin
		look_offset = offset
		queue_redraw()

	func hide_look() -> void:
		look_active = false
		queue_redraw()

	func clear_sticks() -> void:
		move_active = false
		look_active = false
		queue_redraw()

const ROUND_TIME := 100.0
const PLAYER_SPEED := 6.5
const TEAM_COLORS := {"T": Color("#d98243"), "CT": Color("#4aa3ff")}
const TEAM_NAMES := {"T": "ТЕРРОРИСТЫ", "CT": "СПЕЦНАЗ"}
const ARENA_HALF := Vector2(22.0, 15.0)
const SITE_A := Vector3(15.0, 0.0, 0.0)
const SITE_B := Vector3(-15.0, 0.0, 0.0)
const CAPTURE_RADIUS := 4.2
const CAPTURE_TIME := 12.0
const GITHUB_API := "https://api.github.com/repos/%s/releases/latest"
const WEAPONS := {
	"pistol": {"name": "ПИСТОЛЕТ", "damage": 26, "cooldown": 0.20, "mag": 12, "reserve": 48, "reload": 1.2, "pellets": 1, "spread": 0.006, "range": 80.0, "price": 0, "auto": false, "kick": 0.011, "color": Color("#3a4046")},
	"smg": {"name": "ПП «ВИТЯЗЬ»", "damage": 22, "cooldown": 0.095, "mag": 30, "reserve": 120, "reload": 1.7, "pellets": 1, "spread": 0.02, "range": 60.0, "price": 1400, "auto": true, "kick": 0.004, "color": Color("#4a545c")},
	"shotgun": {"name": "ДРОБОВИК", "damage": 12, "cooldown": 0.85, "mag": 6, "reserve": 24, "reload": 2.9, "pellets": 8, "spread": 0.055, "range": 26.0, "price": 1100, "auto": false, "kick": 0.024, "color": Color("#5d4a33")},
	"rifle": {"name": "АК-74М", "damage": 33, "cooldown": 0.115, "mag": 30, "reserve": 90, "reload": 2.2, "pellets": 1, "spread": 0.009, "range": 95.0, "price": 2700, "auto": true, "kick": 0.007, "color": Color("#37424c")},
	"sniper": {"name": "СВД", "damage": 115, "cooldown": 1.45, "mag": 5, "reserve": 15, "reload": 3.1, "pellets": 1, "spread": 0.001, "range": 170.0, "price": 4750, "auto": false, "kick": 0.032, "color": Color("#2e3a46")},
}
const SHOP_WEAPONS := ["smg", "shotgun", "rifle", "sniper"]
const WEAPON_GLB := {
	"pistol": {"scale": 0.8, "pos": Vector3(0.02, -0.05, -0.2), "mz": -0.3},
	"smg": {"scale": 0.65, "pos": Vector3(0.0, -0.02, -0.28), "mz": -0.55},
	"shotgun": {"scale": 0.55, "pos": Vector3(0.0, -0.02, -0.25), "mz": -0.55},
	"rifle": {"scale": 0.6, "pos": Vector3(0.0, -0.02, -0.17), "mz": -0.5},
	"sniper": {"scale": 0.5, "pos": Vector3(0.0, -0.02, -0.225), "mz": -0.55},
}
const WEAPON_3P := {
	"pistol": [0.45, Vector3(0.23, 1.0, -0.25)],
	"smg": [0.5, Vector3(0.23, 1.02, -0.35)],
	"shotgun": [0.5, Vector3(0.23, 1.02, -0.4)],
	"rifle": [0.6, Vector3(0.23, 1.02, -0.4)],
	"sniper": [0.45, Vector3(0.23, 1.05, -0.45)],
}
const MATCH_TARGET := 13
const QUALITY_LEVELS := {"auto": "АВТО", "low": "НИЗКОЕ", "medium": "СРЕДНЕЕ", "high": "ВЫСОКОЕ"}
const GRENADE_TYPES := {
	"he": {"name": "ОСКОЛОЧНАЯ", "price": 300, "color": Color("#b3452f")},
	"flash": {"name": "ФЛЕШКА", "price": 300, "color": Color("#e8e4d8")},
	"smoke": {"name": "ДЫМОВАЯ", "price": 300, "color": Color("#8b939a")},
}
const MAPS := {
	"dust": {
		"name": "ПЫЛЬНЫЙ ФОРТ",
		"sky_top": Color("#3d6a96"), "sky_horizon": Color("#b9c9cf"),
		"ground_bottom": Color("#4a4239"), "ground_horizon": Color("#8d8577"),
		"fog": Color("#a9bfc9"), "fog_density": 0.006, "fog_sky": 0.4,
		"sun_color": Color("#fff1d6"), "sun_energy": 1.35, "fill_energy": 0.28,
		"ambient": 0.55, "ground": Color("#293238"), "wall": Color("#59666a"),
		"accent": Color("#58635c"), "crate": Color("#8a6b45"), "hill": Color("#42524a"),
		"lamp": Color("#ffc98a"), "site_a": Color("#d5934b"), "site_b": Color("#4aa3ff"),
		"lamp_count": 2,
	},
	"night": {
		"name": "НОЧНОЙ РЕЙД",
		"sky_top": Color("#0a0f22"), "sky_horizon": Color("#1b2a45"),
		"ground_bottom": Color("#10151b"), "ground_horizon": Color("#27313c"),
		"fog": Color("#131c2a"), "fog_density": 0.009, "fog_sky": 0.5,
		"sun_color": Color("#8fb0e8"), "sun_energy": 0.5, "fill_energy": 0.12,
		"ambient": 0.3, "ground": Color("#1c242b"), "wall": Color("#3d4854"),
		"accent": Color("#37434e"), "crate": Color("#5f6a72"), "hill": Color("#232f36"),
		"lamp": Color("#a8d4ff"), "site_a": Color("#e0a35c"), "site_b": Color("#6ab0ff"),
		"lamp_count": 4,
	},
	"yard": {
		"name": "ЗАВОДСКОЙ ДВОР",
		"sky_top": Color("#3f6f96"), "sky_horizon": Color("#c4cdb9"),
		"ground_bottom": Color("#37341f"), "ground_horizon": Color("#7a745c"),
		"fog": Color("#aab8a4"), "fog_density": 0.005, "fog_sky": 0.35,
		"sun_color": Color("#ffe9c4"), "sun_energy": 1.15, "fill_energy": 0.3,
		"ambient": 0.5, "ground": Color("#2f2c26"), "wall": Color("#5f584c"),
		"accent": Color("#54503f"), "crate": Color("#7a6244"), "hill": Color("#3c4534"),
		"lamp": Color("#ffd9a0"), "site_a": Color("#cf8f45"), "site_b": Color("#4f9fe0"),
		"lamp_count": 3,
	},
	"city": {
		"name": "ПОСЛЕВОЕННЫЙ ГОРОД",
		"sky_top": Color("#5f7186"), "sky_horizon": Color("#d9c49a"),
		"ground_bottom": Color("#5c4f3d"), "ground_horizon": Color("#9c8a6d"),
		"fog": Color("#c2ac8c"), "fog_density": 0.005, "fog_sky": 0.5,
		"sun_color": Color("#ffe7c0"), "sun_energy": 1.25, "fill_energy": 0.3,
		"ambient": 0.6, "ground": Color("#4c4234"), "wall": Color("#6a6257"),
		"accent": Color("#5a5348"), "crate": Color("#7a6244"), "hill": Color("#4c5240"),
		"lamp": Color("#ffd9a0"), "site_a": Color("#e0a35c"), "site_b": Color("#6ab0ff"),
		"lamp_count": 0,
		"scene": "res://assets/maps/postwar_city.glb",
		"scene_scale": 0.3,
	},
}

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
var current_weapon := "pistol"
var owned_weapons: Array[String] = ["pistol"]
var weapon_loadouts: Dictionary = {}
var mission_type := "bomb"
var capture_progress := 0.0
var viewmodel: Node3D
var muzzle_flash: MeshInstance3D
var muzzle_light: OmniLight3D
var muzzle_flash_timer := 0.0
var damage_flash: ColorRect
var mobile_ui_touch := -1
var mobile_ui_button: Button
var mobile_buttons: Array[Dictionary] = []
var mobile_jump_queued := false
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
var pause_open := false
var pause_layer: Control
var pause_quality_buttons := {}
var hud_menu_button: Button
var device_name := "Клавиатура + мышь"
var device_kind := "keyboard"
var live_device_kind := ""
var live_device_name := ""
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
var mission_row: HBoxContainer
var mission_buttons: Dictionary = {}
var network_form: VBoxContainer
var network_status: Label
var network_url_input: LineEdit
var room_input: LineEdit
var player_name_input: LineEdit
var hud_layer: CanvasLayer
var hud_label: Label
var center_label: Label
var controls_label: Label
var mobile_controls: Control
var touch_overlay: MobileTouchOverlay
var shop_layer: Control
var shop_status: Label
var result_layer: Control
var result_title: Label
var result_subtitle: Label
var result_stats: Label
var mobile_move := Vector2.ZERO
var mobile_move_touch := -1
var mobile_move_origin := Vector2.ZERO
var mobile_shop_touch := -1
var mobile_fire_touch := -1
var mobile_fire_button: Button
var mobile_look_touch := -1
var mobile_look_origin := Vector2.ZERO
var mobile_look_position := Vector2.ZERO
var mobile_look_distance := 0.0
var mobile_look_time := 0.0
var mobile_objective_hold := false
var sfx_players: Array[AudioStreamPlayer] = []
var sfx_streams: Dictionary = {}
var sfx_player_index := 0
var soldier_fabric_texture: Texture2D
var surface_textures := {}
var update_request: HTTPRequest
var update_label: Label
var update_button: Button
var update_available := false
var update_check_running := false
var latest_release_url := ""
var latest_android_url := ""
var latest_version := ""
var ios_store_url := ""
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
var spectate_index := 0
var crosshair: Label
var low_quality := false
var quality := "auto"
var quality_buttons := {}
var sparks: Array[Dictionary] = []
var arena_root: Node3D
var current_map := "dust"
var map_buttons: Dictionary = {}
var score_t := 0
var score_ct := 0
var player_kills := 0
var player_deaths := 0
var match_winner := ""
var grenade_counts := {"he": 0, "flash": 0, "smoke": 0}
var grenade_type := "he"
var projectiles: Array[Dictionary] = []
var smoke_zones: Array[Dictionary] = []
var scoreboard_label: Label
var scoreboard_panel: PanelContainer
var scoreboard_visible := false
var ads_held := false
var fp_body: Node3D
var step_timer := 0.0
var last_safe_position := Vector3.ZERO
var safe_position_timer := 0.0
var round_spawn_position := Vector3.ZERO
var step_side := 1.0
var capture_tick_timer := 0.0
var prev_ads_active := false
var ads_active := false
var spectate_name := ""
var hitmarker_timer := 0.0
var scope_frame: Control
var map_rng := RandomNumberGenerator.new()
var move_spread := 0.0
var base_fov := 75.0
var shop_weapon_buttons := {}
var shop_grenade_buttons := {}
var shop_armor_button: Button
var shop_ammo_button: Button
var bob_time := 0.0

const LOCAL_BODY_LAYER := 1 << 19

func _ready() -> void:
	get_window().title = "STRIKEZONE: TACTICAL"
	_update_quality_flags()
	live_device_kind = "touch" if _is_touch_platform() else "keyboard"
	live_device_name = "СЕНСОРНЫЙ ЭКРАН" if _is_touch_platform() else "КЛАВИАТУРА + МЫШЬ"
	_setup_input()
	_setup_audio()
	soldier_fabric_texture = _make_fabric_texture()
	arena_root = Node3D.new()
	add_child(arena_root)
	_build_arena()
	_create_menu()
	get_viewport().size_changed.connect(_layout_menu)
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

func _rebuild_arena() -> void:
	if not is_instance_valid(arena_root):
		return
	for child in arena_root.get_children():
		child.queue_free()
	_build_arena()

func _jitter_prop(position: Vector3) -> Vector3:
	return Vector3(
		clampf(position.x + map_rng.randf_range(-1.2, 1.2), -20.6, 20.6),
		position.y,
		clampf(position.z + map_rng.randf_range(-1.2, 1.2), -13.6, 13.6)
	)

func _build_arena() -> void:
	var theme: Dictionary = MAPS.get(current_map, MAPS["dust"])
	var tier := _quality_tier()
	map_rng.seed = hash(current_map)
	var environment_node := WorldEnvironment.new()
	var environment := Environment.new()
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = theme.sky_top
	sky_material.sky_horizon_color = theme.sky_horizon
	sky_material.ground_bottom_color = theme.ground_bottom
	sky_material.ground_horizon_color = theme.ground_horizon
	sky_material.sun_angle_max = 20.0
	sky.sky_material = sky_material
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = theme.ambient
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	environment.fog_light_color = theme.fog
	environment.fog_density = theme.fog_density
	environment.fog_sky_affect = theme.fog_sky
	environment.glow_enabled = tier != "low"
	if environment.glow_enabled:
		environment.glow_intensity = 0.35
		environment.glow_bloom = 0.08
	environment_node.environment = environment
	arena_root.add_child(environment_node)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -30, 0)
	sun.light_energy = theme.sun_energy
	sun.light_color = theme.sun_color
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = {"low": 45.0, "medium": 70.0, "high": 100.0}[tier]
	arena_root.add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(30, 140, 0)
	fill.light_energy = theme.fill_energy
	fill.light_color = Color("#b9d2e8")
	arena_root.add_child(fill)

	if str(theme.get("scene", "")) != "":
		_build_city_scene(theme)
	else:
		_add_box(Vector3(0, -0.5, 0), Vector3(44, 1, 30), theme.ground, true, "concrete")
		_add_box(Vector3(0, 2, -15.5), Vector3(44, 4, 1), theme.wall, true, "concrete")
		_add_box(Vector3(0, 2, 15.5), Vector3(44, 4, 1), theme.wall, true, "concrete")
		_add_box(Vector3(-22.5, 2, 0), Vector3(1, 4, 30), theme.wall, true, "concrete")
		_add_box(Vector3(22.5, 2, 0), Vector3(1, 4, 30), theme.wall, true, "concrete")
		_add_box(Vector3(0, 4.15, -15.5), Vector3(44.4, 0.3, 1.2), theme.accent, false, "metal")
		_add_box(Vector3(0, 4.15, 15.5), Vector3(44.4, 0.3, 1.2), theme.accent, false, "metal")
		_add_box(Vector3(-22.5, 4.15, 0), Vector3(1.2, 0.3, 30.4), theme.accent, false, "metal")
		_add_box(Vector3(22.5, 4.15, 0), Vector3(1.2, 0.3, 30.4), theme.accent, false, "metal")
		if tier != "low":
			for hill_index in range(12):
				var hill_angle := float(hill_index) * TAU / 12.0 + 0.26
				var hill_radius := 33.0 + float(hill_index % 3) * 2.5
				var hill_position := Vector3(cos(hill_angle) * hill_radius, -1.5, sin(hill_angle) * hill_radius * 0.78)
				_add_box(hill_position, Vector3(9.0 + float(hill_index % 4) * 2.0, 5.0 + float(hill_index % 3) * 1.6, 7.0 + float((hill_index + 1) % 3) * 2.0), theme.hill.darkened(float(hill_index % 4) * 0.06), false)
			for site_light_position in [SITE_A, SITE_B]:
				var site_light := OmniLight3D.new()
				site_light.position = site_light_position + Vector3(0, 3.4, 0)
				site_light.light_color = theme.lamp
				site_light.light_energy = 1.1
				site_light.omni_range = 9.0
				arena_root.add_child(site_light)

		for x in range(-20, 22, 4):
			for z in range(-14, 15, 4):
				_add_box(Vector3(x, 0.006, z), Vector3(0.025, 0.01, 30), theme.accent.darkened(0.3), false)
		for z in range(-14, 15, 4):
			_add_box(Vector3(0, 0.007, z), Vector3(44, 0.01, 0.025), theme.accent.darkened(0.3), false)

		_add_box(Vector3(-6, 1.1, -6), Vector3(4.0, 2.2, 1.0), theme.accent, true, "concrete")
		_add_box(Vector3(1, 1.1, -6), Vector3(4.0, 2.2, 1.0), theme.accent, true, "concrete")
		_add_box(Vector3(-6, 1.1, 6), Vector3(4.0, 2.2, 1.0), theme.accent, true, "concrete")
		_add_box(Vector3(1, 1.1, 6), Vector3(4.0, 2.2, 1.0), theme.accent, true, "concrete")
		_add_box(Vector3(-13, 0.65, 0), Vector3(2.2, 1.3, 2.2), theme.crate, true, "wood")
		_add_box(Vector3(10, 0.65, -7), Vector3(2.2, 1.3, 2.2), theme.crate, true, "wood")
		_add_box(Vector3(10, 0.65, 7), Vector3(2.2, 1.3, 2.2), theme.crate, true, "wood")

		var crate_positions := [
			Vector3(-19, 0.6, -11), Vector3(-19, 1.8, -11), Vector3(-17.4, 0.6, -10.2),
			Vector3(18.5, 0.6, 11), Vector3(18.5, 1.8, 11), Vector3(20, 0.6, 12.4),
			Vector3(-4, 0.55, 12.5), Vector3(4, 0.55, -12.5),
			Vector3(6.5, 0.55, 3.5), Vector3(-8.5, 0.55, -4.0), Vector3(13.5, 0.55, -3.0),
			Vector3(-16.5, 0.55, 6.5), Vector3(2.5, 0.55, 0.5),
		]
		for crate_position in crate_positions:
			_add_box(_jitter_prop(crate_position), Vector3(1.2, 1.2, 1.2), theme.crate.darkened(map_rng.randf() * 0.12), true, "wood")
		var barrel_positions := [
			Vector3(-20.5, 0.65, 4.0), Vector3(-19.8, 0.65, 5.1), Vector3(20.8, 0.65, -4.5),
			Vector3(-2.0, 0.65, -12.8), Vector3(16.8, 0.65, 8.8),
		]
		for barrel_position in barrel_positions:
			_add_barrel(_jitter_prop(barrel_position), Color("#4d5d52") if map_rng.randf() > 0.4 else Color("#7a4a38"))
		var sandbag_positions := [
			Vector3(-11, 0.35, -8.5), Vector3(-9.6, 0.35, -8.5), Vector3(-10.3, 1.0, -8.5),
			Vector3(8, 0.35, 9.5), Vector3(9.4, 0.35, 9.5), Vector3(8.7, 1.0, 9.5),
		]
		for sandbag_position in sandbag_positions:
			_add_box(_jitter_prop(sandbag_position), Vector3(1.5, 0.7, 0.8), Color("#6f6248"), true, "sandbag")
		var lamp_positions := [Vector3(-21.5, 0, -13.5), Vector3(21.5, 0, 13.5)]
		if int(theme.lamp_count) >= 3:
			lamp_positions.append(Vector3(-21.5, 0, 13.5))
		if int(theme.lamp_count) >= 4:
			lamp_positions.append(Vector3(21.5, 0, -13.5))
		for lamp_position in lamp_positions:
			_add_box(lamp_position + Vector3(0, 2.6, 0), Vector3(0.18, 5.2, 0.18), Color("#3c454b"), false, "metal")
			_add_box(lamp_position + Vector3(0, 5.3, 0), Vector3(1.4, 0.18, 0.5), Color("#3c454b"), false, "metal")
			if tier != "low":
				var lamp := OmniLight3D.new()
				lamp.position = lamp_position + Vector3(0, 5.0, 0)
				lamp.light_color = theme.lamp
				lamp.light_energy = 2.4 if current_map == "night" else 1.6
				lamp.omni_range = 14.0 if current_map == "night" else 12.0
				arena_root.add_child(lamp)

	var site := MeshInstance3D.new()
	var site_mesh := CylinderMesh.new()
	site_mesh.top_radius = 4.0
	site_mesh.bottom_radius = 4.0
	site_mesh.height = 0.025
	site.mesh = site_mesh
	site.position = Vector3(SITE_A.x, 0.02, SITE_A.z)
	var site_material := StandardMaterial3D.new()
	site_material.albedo_color = Color(theme.site_a, 0.32)
	site_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	site_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	site.mesh.surface_set_material(0, site_material)
	arena_root.add_child(site)
	var site_b := MeshInstance3D.new()
	site_b.mesh = site_mesh
	site_b.position = Vector3(SITE_B.x, 0.02, SITE_B.z)
	var site_b_material := StandardMaterial3D.new()
	site_b_material.albedo_color = Color(theme.site_b, 0.3)
	site_b_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	site_b_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	site_b.mesh.surface_set_material(0, site_b_material)
	arena_root.add_child(site_b)
	var site_b_ring := MeshInstance3D.new()
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = CAPTURE_RADIUS - 0.15
	ring_mesh.outer_radius = CAPTURE_RADIUS
	ring_mesh.rings = 48
	ring_mesh.ring_segments = 8
	site_b_ring.mesh = ring_mesh
	site_b_ring.position = Vector3(SITE_B.x, 0.06, SITE_B.z)
	site_b_ring.rotation.x = PI / 2.0
	var ring_material := StandardMaterial3D.new()
	ring_material.albedo_color = Color(theme.site_b, 0.55)
	ring_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	site_b_ring.material_override = ring_material
	arena_root.add_child(site_b_ring)

func _build_city_scene(theme: Dictionary) -> void:
	var scene_path := str(theme.get("scene", ""))
	var packed := load(scene_path) as PackedScene if ResourceLoader.exists(scene_path) else null
	if packed == null:
		push_warning("Map scene missing: " + scene_path)
		return
	var city := packed.instantiate()
	var scale_factor := float(theme.get("scene_scale", 1.0))
	city.scale = Vector3.ONE * scale_factor
	arena_root.add_child(city)
	var meshes: Array[MeshInstance3D] = []
	_collect_scene_meshes(city, meshes)
	var combined := AABB()
	var has_bounds := false
	for mi in meshes:
		if _is_city_decor(mi.name):
			continue
		var aabb := mi.global_transform * mi.get_aabb()
		combined = combined.merge(aabb) if has_bounds else aabb
		has_bounds = true
	if has_bounds:
		city.position.x -= combined.get_center().x
		city.position.z -= combined.get_center().z
	for mi in meshes:
		_add_scene_collision(mi, scale_factor)
	_add_invisible_bounds()

func _is_city_decor(node_name: String) -> bool:
	var lower_name := node_name.to_lower()
	for skip in ["alphamasked", "grass", "ivy", "plant", "flower", "bush", "sphere", "sky"]:
		if lower_name.contains(skip):
			return true
	return false

func _collect_scene_meshes(node: Node, out: Array[MeshInstance3D]) -> void:
	for child in node.get_children():
		if child is MeshInstance3D and child.mesh != null and child.mesh.get_surface_count() > 0:
			out.append(child)
		_collect_scene_meshes(child, out)

func _add_scene_collision(mi: MeshInstance3D, scale_factor: float) -> void:
	if _is_city_decor(mi.name):
		return
	var aabb := mi.get_aabb()
	if maxf(aabb.size.x, maxf(aabb.size.y, aabb.size.z)) * scale_factor > 120.0:
		return
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var collision := CollisionShape3D.new()
	collision.shape = mi.mesh.create_trimesh_shape()
	body.add_child(collision)
	arena_root.add_child(body)
	body.global_transform = mi.global_transform

func _city_spawn_point(position: Vector3) -> Vector3:
	var adjusted := position
	adjusted.x = clampf(adjusted.x, -19.5, 19.5)
	adjusted.z = clampf(adjusted.z, -13.5, 13.5)
	var query := PhysicsRayQueryParameters3D.create(adjusted + Vector3(0, 40, 0), adjusted + Vector3(0, -40, 0))
	query.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		adjusted.y = hit.position.y + 0.15
	return adjusted

func _add_invisible_bounds() -> void:
	for spec in [
		[Vector3(0, 2, -15.5), Vector3(44, 4, 1)],
		[Vector3(0, 2, 15.5), Vector3(44, 4, 1)],
		[Vector3(-22.5, 2, 0), Vector3(1, 4, 30)],
		[Vector3(22.5, 2, 0), Vector3(1, 4, 30)],
	]:
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = spec[1]
		collision.shape = shape
		body.add_child(collision)
		body.position = spec[0]
		arena_root.add_child(body)

func _add_barrel(position: Vector3, color: Color) -> void:
	var barrel := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.34
	mesh.bottom_radius = 0.34
	mesh.height = 1.3
	barrel.mesh = mesh
	barrel.position = position
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.6
	material.metallic = 0.35
	barrel.material_override = material
	var barrel_texture := _surface_texture("metal", color)
	material.albedo_texture = barrel_texture
	material.uv1_scale = Vector3(3.0, 1.0, 3.0)
	material.albedo_color = Color.WHITE
	arena_root.add_child(barrel)
	var body := StaticBody3D.new()
	body.position = position
	var collision := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.36
	shape.height = 1.3
	collision.shape = shape
	body.add_child(collision)
	arena_root.add_child(body)

func _add_box(position: Vector3, size: Vector3, color: Color, solid: bool, texture_kind := "") -> void:
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.position = position
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	if texture_kind != "":
		material.albedo_texture = _surface_texture(texture_kind, color)
		material.uv1_scale = Vector3.ONE * maxf(maxf(size.x, size.y), size.z) / 3.0
		material.albedo_color = Color.WHITE
	mesh.material = material
	arena_root.add_child(mesh_instance)
	if solid:
		var body := StaticBody3D.new()
		body.position = position
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		collision.shape = shape
		body.add_child(collision)
		arena_root.add_child(body)

func _create_menu() -> void:
	menu_layer = CanvasLayer.new()
	add_child(menu_layer)
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.025, 0.04, 0.055, 0.88)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_layer.add_child(backdrop)
	menu_panel = PanelContainer.new()
	menu_panel.custom_minimum_size = Vector2.ZERO
	menu_layer.add_child(menu_panel)
	_apply_menu_theme()
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#111c26")
	panel_style.border_color = Color("#344b58")
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(20)
	panel_style.set_content_margin_all(24)
	panel_style.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	panel_style.shadow_size = 18
	menu_panel.add_theme_stylebox_override("panel", panel_style)
	var menu_scroll := ScrollContainer.new()
	menu_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	menu_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	menu_panel.add_child(menu_scroll)
	menu_column = VBoxContainer.new()
	menu_column.alignment = BoxContainer.ALIGNMENT_CENTER
	menu_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_column.add_theme_constant_override("separation", 12)
	menu_scroll.add_child(menu_column)
	menu_title = Label.new()
	menu_title.text = "STRIKEZONE  /  TACTICAL"
	menu_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_title.add_theme_font_size_override("font_size", 32)
	menu_title.add_theme_color_override("font_color", Color("#f0c75e"))
	menu_column.add_child(menu_title)
	menu_subtitle = Label.new()
	menu_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_subtitle.add_theme_font_size_override("font_size", 14)
	menu_subtitle.add_theme_color_override("font_color", Color("#a9bac5"))
	menu_column.add_child(menu_subtitle)
	mode_buttons = VBoxContainer.new()
	mode_buttons.add_theme_constant_override("separation", 10)
	menu_column.add_child(mode_buttons)
	var bot_mode_button := Button.new()
	bot_mode_button.text = "ИГРАТЬ С БОТАМИ"
	bot_mode_button.custom_minimum_size = Vector2(0, 54)
	bot_mode_button.pressed.connect(_show_bot_team_selection)
	mode_buttons.add_child(bot_mode_button)
	var network_mode_button := Button.new()
	network_mode_button.text = "СЕТЕВАЯ ИГРА"
	network_mode_button.custom_minimum_size = Vector2(0, 54)
	network_mode_button.pressed.connect(_show_network_form)
	mode_buttons.add_child(network_mode_button)
	var graphics_label := Label.new()
	graphics_label.text = "ГРАФИКА"
	graphics_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	graphics_label.add_theme_color_override("font_color", Color("#a9bac5"))
	mode_buttons.add_child(graphics_label)
	var graphics_row := HBoxContainer.new()
	graphics_row.alignment = BoxContainer.ALIGNMENT_CENTER
	graphics_row.add_theme_constant_override("separation", 10)
	mode_buttons.add_child(graphics_row)
	for quality_kind in QUALITY_LEVELS:
		var quality_button := Button.new()
		quality_button.text = QUALITY_LEVELS[quality_kind]
		quality_button.custom_minimum_size = Vector2(0, 46)
		quality_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		quality_button.pressed.connect(_set_quality.bind(quality_kind))
		graphics_row.add_child(quality_button)
		quality_buttons[quality_kind] = quality_button
	_refresh_quality_buttons()
	bot_team_buttons = VBoxContainer.new()
	bot_team_buttons.add_theme_constant_override("separation", 10)
	menu_column.add_child(bot_team_buttons)
	var t_button := Button.new()
	t_button.text = "ТЕРРОРИСТЫ"
	t_button.custom_minimum_size = Vector2(0, 54)
	t_button.pressed.connect(_select_team.bind("T"))
	bot_team_buttons.add_child(t_button)
	var ct_button := Button.new()
	ct_button.text = "СПЕЦНАЗ"
	ct_button.custom_minimum_size = Vector2(0, 54)
	ct_button.pressed.connect(_select_team.bind("CT"))
	bot_team_buttons.add_child(ct_button)
	var mission_label := Label.new()
	mission_label.text = "ТИП МИССИИ"
	mission_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mission_label.add_theme_color_override("font_color", Color("#a9bac5"))
	bot_team_buttons.add_child(mission_label)
	mission_row = HBoxContainer.new()
	mission_row.alignment = BoxContainer.ALIGNMENT_CENTER
	mission_row.add_theme_constant_override("separation", 10)
	bot_team_buttons.add_child(mission_row)
	var bomb_mission_button := Button.new()
	bomb_mission_button.text = "УСТАНОВКА БОМБЫ"
	bomb_mission_button.custom_minimum_size = Vector2(0, 48)
	bomb_mission_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bomb_mission_button.pressed.connect(_set_mission.bind("bomb"))
	mission_row.add_child(bomb_mission_button)
	mission_buttons["bomb"] = bomb_mission_button
	var capture_mission_button := Button.new()
	capture_mission_button.text = "ЗАХВАТ ТОЧКИ B"
	capture_mission_button.custom_minimum_size = Vector2(0, 48)
	capture_mission_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	capture_mission_button.pressed.connect(_set_mission.bind("capture"))
	mission_row.add_child(capture_mission_button)
	mission_buttons["capture"] = capture_mission_button
	_refresh_mission_buttons()
	var map_label := Label.new()
	map_label.text = "КАРТА"
	map_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	map_label.add_theme_color_override("font_color", Color("#a9bac5"))
	bot_team_buttons.add_child(map_label)
	var map_row := HBoxContainer.new()
	map_row.alignment = BoxContainer.ALIGNMENT_CENTER
	map_row.add_theme_constant_override("separation", 10)
	bot_team_buttons.add_child(map_row)
	for map_id in MAPS:
		var map_button := Button.new()
		map_button.text = MAPS[map_id].name
		map_button.custom_minimum_size = Vector2(0, 46)
		map_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		map_button.pressed.connect(_set_map.bind(map_id))
		map_row.add_child(map_button)
		map_buttons[map_id] = map_button
	_refresh_map_buttons()
	var bot_back := Button.new()
	bot_back.text = "НАЗАД К ВЫБОРУ РЕЖИМА"
	bot_back.custom_minimum_size = Vector2(0, 48)
	bot_back.pressed.connect(_show_mode_selection)
	bot_team_buttons.add_child(bot_back)
	network_form = VBoxContainer.new()
	network_form.add_theme_constant_override("separation", 8)
	menu_column.add_child(network_form)
	network_url_input = LineEdit.new()
	network_url_input.placeholder_text = "wss://адрес-сервера"
	network_url_input.text = str(ProjectSettings.get_setting("network/server_url", ""))
	network_url_input.custom_minimum_size.y = 48
	network_form.add_child(network_url_input)
	room_input = LineEdit.new()
	room_input.placeholder_text = "Код комнаты, например arena-1"
	room_input.text = "arena-1"
	room_input.custom_minimum_size.y = 48
	network_form.add_child(room_input)
	player_name_input = LineEdit.new()
	player_name_input.placeholder_text = "Имя игрока"
	player_name_input.text = "Игрок"
	player_name_input.custom_minimum_size.y = 48
	network_form.add_child(player_name_input)
	var network_team_row := HBoxContainer.new()
	network_form.add_child(network_team_row)
	var network_t_button := Button.new()
	network_t_button.text = "ТЕРРОРИСТЫ"
	network_t_button.custom_minimum_size.y = 48
	network_t_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	network_t_button.pressed.connect(_connect_network.bind("T"))
	network_team_row.add_child(network_t_button)
	var network_ct_button := Button.new()
	network_ct_button.text = "СПЕЦНАЗ"
	network_ct_button.custom_minimum_size.y = 48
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
	network_back.custom_minimum_size.y = 48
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
	_connect_button_sounds(menu_layer)
	_focus_first_button(menu_layer)
	_layout_menu()
	_show_mode_selection()

func _apply_menu_theme() -> void:
	var theme := Theme.new()
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("#1b2b36")
	normal.border_color = Color("#354c59")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(12)
	normal.set_content_margin_all(12)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#243946")
	hover.border_color = Color("#5d8791")
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color("#28535a")
	pressed.border_color = Color("#64b3ad")
	theme.set_stylebox("normal", "Button", normal)
	theme.set_stylebox("hover", "Button", hover)
	theme.set_stylebox("pressed", "Button", pressed)
	theme.set_stylebox("focus", "Button", hover)
	theme.set_color("font_color", "Button", Color("#edf2f2"))
	theme.set_color("font_hover_color", "Button", Color("#ffffff"))
	var field_style := StyleBoxFlat.new()
	field_style.bg_color = Color("#0c151d")
	field_style.border_color = Color("#344b58")
	field_style.set_border_width_all(1)
	field_style.set_corner_radius_all(9)
	field_style.set_content_margin_all(12)
	theme.set_stylebox("normal", "LineEdit", field_style)
	theme.set_stylebox("focus", "LineEdit", hover)
	theme.set_color("font_color", "LineEdit", Color("#edf2f2"))
	theme.set_color("font_placeholder_color", "LineEdit", Color("#8c9da7"))
	menu_panel.theme = theme

func _layout_menu(viewport_size: Vector2 = Vector2.ZERO) -> void:
	if not is_instance_valid(menu_panel):
		return
	if viewport_size == Vector2.ZERO:
		viewport_size = get_viewport().get_visible_rect().size
	var panel_size := Vector2(
		minf(620.0, maxf(0.0, viewport_size.x - 32.0)),
		minf(650.0, maxf(0.0, viewport_size.y - 24.0))
	)
	menu_panel.position = (viewport_size - panel_size) * 0.5
	menu_panel.size = panel_size

func _show_mode_selection() -> void:
	menu_subtitle.text = "ТАКТИЧЕСКИЙ ШУТЕР • ВЫБЕРИТЕ РЕЖИМ"
	mode_buttons.visible = true
	bot_team_buttons.visible = false
	network_form.visible = false

func _show_bot_team_selection() -> void:
	game_mode = "bots"
	mission_type = "bomb"
	_refresh_mission_buttons()
	menu_subtitle.text = "ИГРА С БОТАМИ • ВЫБЕРИТЕ СТОРОНУ"
	mode_buttons.visible = false
	bot_team_buttons.visible = true
	network_form.visible = false

func _set_mission(kind: String) -> void:
	mission_type = kind
	_refresh_mission_buttons()
	_play_sfx("ui")

func _quality_tier() -> String:
	if low_quality:
		return "low"
	return "medium" if quality == "medium" else "high"

func _update_quality_flags() -> void:
	low_quality = quality == "low" or (quality == "auto" and _is_touch_platform())
	var scale := 1.0
	if low_quality:
		scale = 0.75
	elif quality == "medium":
		scale = 0.85
	get_viewport().scaling_3d_scale = scale

func _set_quality(kind: String) -> void:
	if not QUALITY_LEVELS.has(kind):
		return
	quality = kind
	_update_quality_flags()
	_refresh_quality_buttons()
	if is_instance_valid(arena_root):
		_rebuild_arena()
	_play_sfx("ui")

func _refresh_quality_buttons() -> void:
	for kind in quality_buttons:
		var button: Button = quality_buttons[kind]
		button.disabled = kind == quality
	for kind in pause_quality_buttons:
		var pause_button: Button = pause_quality_buttons[kind]
		pause_button.disabled = kind == quality

func _set_map(map_id: String) -> void:
	if not MAPS.has(map_id):
		return
	current_map = map_id
	_refresh_map_buttons()
	if menu_open:
		_rebuild_arena()
	_play_sfx("ui")

func _refresh_map_buttons() -> void:
	for map_id in map_buttons:
		var button: Button = map_buttons[map_id]
		button.disabled = map_id == current_map

func _refresh_mission_buttons() -> void:
	for kind in mission_buttons:
		var button: Button = mission_buttons[kind]
		button.disabled = kind == mission_type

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
			_update_cursor_mode()
			_start_round()
		"state":
			var previously_planted := bomb_planted
			bomb_planted = bool(message.get("bomb_planted", bomb_planted))
			bomb_timer = float(message.get("bomb_timer", bomb_timer))
			if bomb_planted and not previously_planted:
				_play_sfx("bomb_arm")
			var round_result := str(message.get("round_result", ""))
			if round_result == "defused" and not game_over:
				_play_sfx("bomb_defuse")
				_end_round(player_team == "CT")
				status_message = "БОМБА ОБЕЗВРЕЖЕНА • ПОБЕДА СПЕЦНАЗА" if player_team == "CT" else "БОМБА ОБЕЗВРЕЖЕНА"
			elif round_result == "exploded" and not game_over:
				_play_sfx("explosion")
				_end_round(player_team == "T")
				status_message = "БОМБА ВЗОРВАЛАСЬ • ПОБЕДА ТЕРРОРИСТОВ" if player_team == "T" else "БОМБА ВЗОРВАЛАСЬ"
			for remote_id in remote_players.keys():
				remote_players[remote_id].seen = false
			for remote in message.get("players", []):
				if typeof(remote) == TYPE_DICTIONARY:
					if str(remote.get("id", "")) == network_player_id:
						var reported_health := int(remote.get("health", player_health))
						var was_alive := player_health > 0
						player_health = reported_health
						if was_alive and player_health <= 0:
							_begin_spectate()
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
		var remote_body := _make_actor(target, TEAM_COLORS[side], "rifle", not low_quality)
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
	controls_label.offset_left = 16
	controls_label.offset_right = -16
	controls_label.offset_top = -42
	controls_label.offset_bottom = -12
	controls_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	controls_label.add_theme_font_size_override("font_size", 15)
	controls_label.add_theme_color_override("font_color", Color("#e0e5e8"))
	controls_label.text = "WASD — движение   мышь — обзор   ЛКМ — огонь   R — перезарядка   B — магазин   E — цель   ПРОБЕЛ — прыжок   1-5 — оружие   колесо — смена"
	root.add_child(controls_label)
	crosshair = Label.new()
	crosshair.text = "+"
	crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	crosshair.offset_left = -18
	crosshair.offset_top = -22
	crosshair.offset_right = 18
	crosshair.offset_bottom = 14
	crosshair.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	crosshair.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crosshair.add_theme_font_size_override("font_size", 28)
	crosshair.add_theme_color_override("font_color", Color(0.96, 0.97, 0.95, 0.9))
	crosshair.visible = false
	root.add_child(crosshair)
	damage_flash = ColorRect.new()
	damage_flash.color = Color(0.75, 0.08, 0.05, 0.0)
	damage_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	damage_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(damage_flash)
	scope_frame = Control.new()
	scope_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scope_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scope_frame.visible = false
	root.add_child(scope_frame)
	var scope_color := Color(0.0, 0.0, 0.0, 0.94)
	for bar in [
		{"anchor": Rect2(0, 0, 1, 0.32)},
		{"anchor": Rect2(0, 0.68, 1, 0.32)},
		{"anchor": Rect2(0, 0.32, 0.18, 0.36)},
		{"anchor": Rect2(0.82, 0.32, 0.18, 0.36)},
	]:
		var scope_bar := ColorRect.new()
		scope_bar.color = scope_color
		scope_bar.anchor_left = bar.anchor.position.x
		scope_bar.anchor_top = bar.anchor.position.y
		scope_bar.anchor_right = bar.anchor.position.x + bar.anchor.size.x
		scope_bar.anchor_bottom = bar.anchor.position.y + bar.anchor.size.y
		scope_bar.offset_left = 0
		scope_bar.offset_top = 0
		scope_bar.offset_right = 0
		scope_bar.offset_bottom = 0
		scope_frame.add_child(scope_bar)
	var board := PanelContainer.new()
	board.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	board.offset_left = -330
	board.offset_right = 330
	board.offset_top = -270
	board.offset_bottom = 270
	var board_style := StyleBoxFlat.new()
	board_style.bg_color = Color(0.03, 0.05, 0.07, 0.93)
	board_style.border_color = Color("#5d8791")
	board_style.set_border_width_all(1)
	board_style.set_corner_radius_all(12)
	board_style.set_content_margin_all(18)
	board.add_theme_stylebox_override("panel", board_style)
	board.visible = false
	root.add_child(board)
	scoreboard_panel = board
	scoreboard_label = Label.new()
	scoreboard_label.add_theme_font_size_override("font_size", 16)
	scoreboard_label.add_theme_color_override("font_color", Color("#e8eef0"))
	board.add_child(scoreboard_label)
	hud_menu_button = Button.new()
	hud_menu_button.text = "МЕНЮ"
	hud_menu_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	hud_menu_button.offset_left = -140
	hud_menu_button.offset_top = 10
	hud_menu_button.offset_right = -12
	hud_menu_button.offset_bottom = 50
	hud_menu_button.add_theme_font_size_override("font_size", 15)
	hud_menu_button.add_theme_color_override("font_color", Color("#f4f5f6"))
	var hud_menu_style := StyleBoxFlat.new()
	hud_menu_style.bg_color = Color(0.05, 0.09, 0.12, 0.6)
	hud_menu_style.border_color = Color("#5d8791")
	hud_menu_style.set_border_width_all(2)
	hud_menu_style.set_corner_radius_all(10)
	hud_menu_style.set_content_margin_all(8)
	hud_menu_button.add_theme_stylebox_override("normal", hud_menu_style)
	hud_menu_button.add_theme_stylebox_override("hover", hud_menu_style)
	hud_menu_button.add_theme_stylebox_override("pressed", hud_menu_style)
	hud_menu_button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	hud_menu_button.pressed.connect(_open_pause)
	hud_menu_button.visible = false
	root.add_child(hud_menu_button)
	_create_mobile_controls(root)
	_create_shop_screen(root)
	_create_result_screen(root)
	_create_pause_screen(root)

func _create_shop_screen(root: Control) -> void:
	shop_layer = Control.new()
	shop_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shop_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	shop_layer.visible = false
	shop_layer.theme = menu_panel.theme
	root.add_child(shop_layer)
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.025, 0.04, 0.055, 0.97)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shop_layer.add_child(backdrop)
	var content := VBoxContainer.new()
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.offset_left = 48
	content.offset_right = -48
	content.offset_top = 30
	content.offset_bottom = -30
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 12)
	shop_layer.add_child(content)
	var heading := Label.new()
	heading.text = "ТАКТИЧЕСКОЕ СНАРЯЖЕНИЕ"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 32)
	heading.add_theme_color_override("font_color", Color("#f0c75e"))
	content.add_child(heading)
	var hint := Label.new()
	hint.text = "Выберите комплект для следующего боя  •  B / Esc — закрыть"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_color_override("font_color", Color("#a9bac5"))
	content.add_child(hint)
	var weapons_grid := GridContainer.new()
	weapons_grid.columns = 3
	weapons_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	weapons_grid.add_theme_constant_override("h_separation", 12)
	weapons_grid.add_theme_constant_override("v_separation", 12)
	content.add_child(weapons_grid)
	for weapon_id in SHOP_WEAPONS:
		var weapon: Dictionary = WEAPONS[weapon_id]
		var weapon_button := Button.new()
		weapon_button.text = "%s\n\nУрон: %d  •  %s  •  $%d" % [
			weapon.name, weapon.damage, "АВТО" if weapon.auto else "ОЧЕРЕДЬ", weapon.price
		]
		weapon_button.custom_minimum_size = Vector2(0, 96)
		weapon_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		weapon_button.pressed.connect(_buy_item.bind(weapon_id))
		_connect_button_sound(weapon_button)
		weapons_grid.add_child(weapon_button)
		shop_weapon_buttons[weapon_id] = weapon_button
	var grenade_label := Label.new()
	grenade_label.text = "ГРАНАТЫ"
	grenade_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	grenade_label.add_theme_color_override("font_color", Color("#a9bac5"))
	content.add_child(grenade_label)
	var grenade_row := HBoxContainer.new()
	grenade_row.alignment = BoxContainer.ALIGNMENT_CENTER
	grenade_row.add_theme_constant_override("separation", 16)
	content.add_child(grenade_row)
	for grenade_id in GRENADE_TYPES:
		var grenade_info: Dictionary = GRENADE_TYPES[grenade_id]
		var grenade_button := Button.new()
		grenade_button.custom_minimum_size = Vector2(0, 84)
		grenade_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grenade_button.pressed.connect(_buy_item.bind("grenade_" + grenade_id))
		_connect_button_sound(grenade_button)
		grenade_row.add_child(grenade_button)
		shop_grenade_buttons[grenade_id] = grenade_button
	var support_row := HBoxContainer.new()
	support_row.alignment = BoxContainer.ALIGNMENT_CENTER
	support_row.add_theme_constant_override("separation", 16)
	content.add_child(support_row)
	var armor_button := Button.new()
	armor_button.text = "БРОНЕЖИЛЕТ\n\nБроня: 100  •  Цена: $650"
	armor_button.custom_minimum_size = Vector2(280, 110)
	armor_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	armor_button.pressed.connect(_buy_item.bind("armor"))
	_connect_button_sound(armor_button)
	support_row.add_child(armor_button)
	shop_armor_button = armor_button
	var ammo_button := Button.new()
	ammo_button.text = "ПОПОЛНЕНИЕ ПАТРОНОВ\n\nЗапас: максимум  •  Цена: $300"
	ammo_button.custom_minimum_size = Vector2(280, 110)
	ammo_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ammo_button.pressed.connect(_buy_item.bind("ammo"))
	_connect_button_sound(ammo_button)
	support_row.add_child(ammo_button)
	shop_ammo_button = ammo_button
	shop_status = Label.new()
	shop_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shop_status.add_theme_font_size_override("font_size", 18)
	shop_status.add_theme_color_override("font_color", Color("#dce6e8"))
	content.add_child(shop_status)
	var close_button := Button.new()
	close_button.text = "ВЕРНУТЬСЯ В БОЙ"
	close_button.custom_minimum_size = Vector2(0, 52)
	close_button.pressed.connect(_close_shop)
	_connect_button_sound(close_button)
	content.add_child(close_button)

func _create_result_screen(root: Control) -> void:
	result_layer = Control.new()
	result_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	result_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	result_layer.visible = false
	result_layer.theme = menu_panel.theme
	root.add_child(result_layer)
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.025, 0.04, 0.055, 0.98)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	result_layer.add_child(backdrop)
	var content := VBoxContainer.new()
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.offset_left = 48
	content.offset_right = -48
	content.offset_top = 28
	content.offset_bottom = -28
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 16)
	result_layer.add_child(content)
	result_title = Label.new()
	result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_title.add_theme_font_size_override("font_size", 48)
	result_title.add_theme_color_override("font_color", Color("#f0c75e"))
	content.add_child(result_title)
	result_subtitle = Label.new()
	result_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_subtitle.add_theme_font_size_override("font_size", 22)
	result_subtitle.add_theme_color_override("font_color", Color("#dce6e8"))
	content.add_child(result_subtitle)
	result_stats = Label.new()
	result_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_stats.add_theme_font_size_override("font_size", 18)
	result_stats.add_theme_color_override("font_color", Color("#a9bac5"))
	content.add_child(result_stats)
	var next_button := Button.new()
	next_button.text = "СЛЕДУЮЩИЙ РАУНД  •  ENTER"
	next_button.custom_minimum_size = Vector2(0, 58)
	next_button.pressed.connect(_next_round)
	_connect_button_sound(next_button)
	content.add_child(next_button)
	var menu_button := Button.new()
	menu_button.text = "В ГЛАВНОЕ МЕНЮ"
	menu_button.custom_minimum_size = Vector2(0, 52)
	menu_button.pressed.connect(_return_to_menu)
	_connect_button_sound(menu_button)
	content.add_child(menu_button)

func _create_pause_screen(root: Control) -> void:
	pause_layer = Control.new()
	pause_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	pause_layer.visible = false
	pause_layer.theme = menu_panel.theme
	root.add_child(pause_layer)
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.02, 0.035, 0.05, 0.9)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pause_layer.add_child(backdrop)
	var content := VBoxContainer.new()
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.offset_left = 48
	content.offset_right = -48
	content.offset_top = 40
	content.offset_bottom = -40
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 12)
	pause_layer.add_child(content)
	var title := Label.new()
	title.text = "ПАУЗА"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color("#f0c75e"))
	content.add_child(title)
	var resume_button := Button.new()
	resume_button.text = "ПРОДОЛЖИТЬ"
	resume_button.custom_minimum_size = Vector2(0, 54)
	resume_button.pressed.connect(_close_pause)
	_connect_button_sound(resume_button)
	content.add_child(resume_button)
	var graphics_label := Label.new()
	graphics_label.text = "ГРАФИКА"
	graphics_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	graphics_label.add_theme_color_override("font_color", Color("#a9bac5"))
	content.add_child(graphics_label)
	var graphics_row := HBoxContainer.new()
	graphics_row.alignment = BoxContainer.ALIGNMENT_CENTER
	graphics_row.add_theme_constant_override("separation", 10)
	content.add_child(graphics_row)
	for quality_kind in QUALITY_LEVELS:
		var quality_button := Button.new()
		quality_button.text = QUALITY_LEVELS[quality_kind]
		quality_button.custom_minimum_size = Vector2(0, 46)
		quality_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		quality_button.pressed.connect(_set_quality.bind(quality_kind))
		_connect_button_sound(quality_button)
		graphics_row.add_child(quality_button)
		pause_quality_buttons[quality_kind] = quality_button
	var menu_button := Button.new()
	menu_button.text = "В ГЛАВНОЕ МЕНЮ"
	menu_button.custom_minimum_size = Vector2(0, 52)
	menu_button.pressed.connect(_return_to_menu)
	_connect_button_sound(menu_button)
	content.add_child(menu_button)
	var quit_button := Button.new()
	quit_button.text = "ВЫЙТИ ИЗ ИГРЫ"
	quit_button.custom_minimum_size = Vector2(0, 52)
	quit_button.pressed.connect(get_tree().quit)
	_connect_button_sound(quit_button)
	content.add_child(quit_button)
	_refresh_quality_buttons()

func _connect_button_sound(button: Button) -> void:
	button.pressed.connect(_play_sfx.bind("ui"))

func _focus_first_button(node: Node) -> bool:
	for child in node.get_children():
		if child is Button and child.visible:
			child.grab_focus()
			return true
		if _focus_first_button(child):
			return true
	return false

func _connect_button_sounds(node: Node) -> void:
	for child in node.get_children():
		if child is Button:
			_connect_button_sound(child)
		_connect_button_sounds(child)

func _setup_audio() -> void:
	for kind in ["shoot", "reload", "hit", "bomb_arm", "bomb_defuse", "explosion", "ui", "win", "step", "dry", "throw", "cap", "hurt", "scope"]:
		sfx_streams[kind] = _make_sfx_stream(kind)
	for _index in range(8):
		var player_node := AudioStreamPlayer.new()
		player_node.volume_db = -4.0
		add_child(player_node)
		sfx_players.append(player_node)

func _make_sfx_stream(kind: String) -> AudioStreamWAV:
	var sample_rate := 22050
	var duration := 0.12
	match kind:
		"shoot": duration = 0.24
		"reload": duration = 0.52
		"hit": duration = 0.16
		"bomb_arm", "bomb_defuse": duration = 0.48
		"explosion": duration = 0.85
		"win": duration = 0.7
		"step": duration = 0.11
		"dry": duration = 0.06
		"throw": duration = 0.38
		"cap": duration = 0.09
		"hurt": duration = 0.28
		"scope": duration = 0.22
	var sample_count := int(sample_rate * duration)
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	var random := RandomNumberGenerator.new()
	random.seed = hash(kind)
	for index in range(sample_count):
		var time := float(index) / sample_rate
		var sample := 0.0
		match kind:
			"shoot":
				var envelope := exp(-time * 20.0)
				sample = (random.randf_range(-1.0, 1.0) * 0.65 + sin(TAU * (95.0 + 90.0 * exp(-time * 30.0)) * time) * 0.35) * envelope
			"reload":
				var click := 1.0 if (time > 0.12 and time < 0.17) or (time > 0.34 and time < 0.39) else 0.0
				sample = random.randf_range(-1.0, 1.0) * click * exp(-time * 8.0) + sin(TAU * 190.0 * time) * exp(-time * 6.0) * 0.18
			"hit":
				sample = random.randf_range(-1.0, 1.0) * exp(-time * 28.0)
			"bomb_arm":
				sample = sin(TAU * 620.0 * time) * (0.22 + 0.78 * float(int(time * 10.0) % 2)) * exp(-time * 0.35)
			"bomb_defuse":
				sample = sin(TAU * (420.0 + time * 400.0) * time) * exp(-time * 2.8)
			"explosion":
				sample = (random.randf_range(-1.0, 1.0) * 0.78 + sin(TAU * 48.0 * time) * 0.22) * exp(-time * 4.5)
			"win":
				sample = (sin(TAU * 523.25 * time) + sin(TAU * 659.25 * time) * 0.7 + sin(TAU * 783.99 * time) * 0.45) * exp(-time * 3.2) * 0.25
			"step":
				sample = (random.randf_range(-1.0, 1.0) * 0.5 + sin(TAU * 82.0 * time) * 0.5) * exp(-time * 26.0)
			"dry":
				sample = (random.randf_range(-1.0, 1.0) * 0.8 + sin(TAU * 1450.0 * time) * 0.2) * exp(-time * 90.0)
			"throw":
				var whoosh := sin(PI * clampf(time / 0.38, 0.0, 1.0))
				sample = random.randf_range(-1.0, 1.0) * whoosh * 0.5
			"cap":
				sample = sin(TAU * 920.0 * time) * exp(-time * 30.0) * 0.6
			"hurt":
				sample = (random.randf_range(-1.0, 1.0) * 0.55 + sin(TAU * 140.0 * time) * 0.45) * exp(-time * 11.0)
			"scope":
				var beep := 1.0 if (time > 0.05 and time < 0.1) or (time > 0.14 and time < 0.19) else 0.0
				sample = (sin(TAU * 1150.0 * time) * 0.5 + sin(TAU * 760.0 * time) * 0.3) * beep
			_:
				sample = sin(TAU * 740.0 * time) * exp(-time * 17.0)
		var pcm := int(clampf(sample, -1.0, 1.0) * 24000.0) & 0xFFFF
		data[index * 2] = pcm & 0xFF
		data[index * 2 + 1] = (pcm >> 8) & 0xFF
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.data = data
	return stream

func _play_sfx(kind: String, pitch: float = 1.0) -> void:
	if DisplayServer.get_name() == "headless" or not sfx_streams.has(kind) or sfx_players.is_empty():
		return
	var player_node := sfx_players[sfx_player_index]
	sfx_player_index = (sfx_player_index + 1) % sfx_players.size()
	player_node.stream = sfx_streams[kind]
	player_node.pitch_scale = pitch * randf_range(0.96, 1.04)
	player_node.play()

func _update_cursor_mode() -> void:
	if _is_touch_platform() or menu_open or buy_open or game_over or pause_open:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _toggle_shop() -> void:
	if player_health <= 0 and not buy_open:
		return
	buy_open = not buy_open
	shop_layer.visible = buy_open
	if buy_open:
		shop_status.text = "Баланс: $%d  •  B / Esc закрыть" % money
		_refresh_shop()
		_reset_mobile_touches()
		_focus_first_button(shop_layer)
		_play_sfx("ui")
	_update_cursor_mode()

func _close_shop() -> void:
	buy_open = false
	shop_layer.visible = false
	_update_cursor_mode()

func _open_pause() -> void:
	if menu_open or game_over or pause_open:
		return
	pause_open = true
	pause_layer.visible = true
	_reset_mobile_touches()
	_focus_first_button(pause_layer)
	_play_sfx("ui")
	_update_cursor_mode()

func _close_pause() -> void:
	pause_open = false
	pause_layer.visible = false
	_update_cursor_mode()

func _refresh_shop() -> void:
	for weapon_id in shop_weapon_buttons:
		var weapon: Dictionary = WEAPONS[weapon_id]
		var button: Button = shop_weapon_buttons[weapon_id]
		var owned_suffix := "  •  В АРСЕНАЛЕ" if owned_weapons.has(weapon_id) else ""
		button.text = "%s\n\nУрон: %d  •  %s  •  $%d%s" % [
			weapon.name, weapon.damage, "АВТО" if weapon.auto else "ОЧЕРЕДЬ", weapon.price, owned_suffix
		]
		button.disabled = owned_weapons.has(weapon_id)
	for grenade_id in shop_grenade_buttons:
		var grenade_info: Dictionary = GRENADE_TYPES[grenade_id]
		var grenade_button: Button = shop_grenade_buttons[grenade_id]
		grenade_button.text = "%s\n\nЦена: $%d  •  У вас: %d" % [
			grenade_info.name, grenade_info.price, int(grenade_counts[grenade_id])
		]
	if is_instance_valid(shop_armor_button):
		shop_armor_button.text = "БРОНЕЖИЛЕТ\n\nБроня: %d/100  •  Цена: $650" % armor
		shop_armor_button.disabled = armor >= 100 or money < 650
	if is_instance_valid(shop_ammo_button):
		shop_ammo_button.text = "ПОПОЛНЕНИЕ ПАТРОНОВ\n\nЗапас: максимум  •  Цена: $300"
		shop_ammo_button.disabled = money < 300

func _buy_item(item: String) -> void:
	if item.begins_with("grenade_"):
		var grenade_id := item.trim_prefix("grenade_")
		if not GRENADE_TYPES.has(grenade_id):
			return
		var grenade_info: Dictionary = GRENADE_TYPES[grenade_id]
		if int(grenade_counts[grenade_id]) >= 3:
			shop_status.text = "Максимум 3 штуки одного типа."
			return
		if money < int(grenade_info.price):
			shop_status.text = "Недостаточно средств: нужно $%d." % grenade_info.price
			return
		money -= int(grenade_info.price)
		grenade_counts[grenade_id] = int(grenade_counts[grenade_id]) + 1
		grenade_type = grenade_id
		shop_status.text = "%s куплена! Баланс: $%d" % [grenade_info.name, money]
		_refresh_shop()
		_play_sfx("ui")
		return
	if WEAPONS.has(item):
		var weapon: Dictionary = WEAPONS[item]
		if owned_weapons.has(item):
			shop_status.text = "%s уже в вашем арсенале." % weapon.name
			return
		if money < int(weapon.price):
			shop_status.text = "Недостаточно средств: нужно $%d." % weapon.price
			return
		money -= int(weapon.price)
		owned_weapons.append(item)
		_store_weapon_loadout(current_weapon)
		weapon_loadouts[item] = {"ammo": int(weapon.mag), "reserve": int(weapon.reserve)}
		current_weapon = item
		_load_weapon_loadout(item)
		_rebuild_viewmodel()
		shop_status.text = "%s куплен! Баланс: $%d" % [weapon.name, money]
	elif item == "armor":
		if armor >= 100:
			shop_status.text = "Броня уже полностью восстановлена."
			return
		if money < 650:
			shop_status.text = "Недостаточно средств: нужно $650."
			return
		money -= 650
		armor = 100
		shop_status.text = "Броня пополнена. Баланс: $%d" % money
	elif item == "ammo":
		var reserves_empty := true
		for weapon_id in owned_weapons:
			var loadout: Dictionary = weapon_loadouts.get(weapon_id, {})
			if int(loadout.get("reserve", 0)) < int(WEAPONS[weapon_id].reserve):
				reserves_empty = false
		if reserves_empty:
			shop_status.text = "Патроны уже полные."
			return
		if money < 300:
			shop_status.text = "Недостаточно средств: нужно $300."
			return
		money -= 300
		for weapon_id in owned_weapons:
			var weapon: Dictionary = WEAPONS[weapon_id]
			if weapon_id == current_weapon:
				reserve_ammo = int(weapon.reserve)
			else:
				weapon_loadouts[weapon_id]["reserve"] = int(weapon.reserve)
		shop_status.text = "Патроны пополнены. Баланс: $%d" % money
	else:
		push_error("Unknown shop item: %s" % item)
		return
	_refresh_shop()
	_play_sfx("ui")

func _store_weapon_loadout(weapon_id: String) -> void:
	var weapon: Dictionary = WEAPONS[weapon_id]
	weapon_loadouts[weapon_id] = {"ammo": mini(ammo, int(weapon.mag)), "reserve": mini(reserve_ammo, int(weapon.reserve))}

func _load_weapon_loadout(weapon_id: String) -> void:
	var weapon: Dictionary = WEAPONS[weapon_id]
	var loadout: Dictionary = weapon_loadouts.get(weapon_id, {"ammo": int(weapon.mag), "reserve": int(weapon.reserve)})
	ammo = int(loadout.get("ammo", weapon.mag))
	reserve_ammo = int(loadout.get("reserve", weapon.reserve))
	_sync_weapon_vars()

func _sync_weapon_vars() -> void:
	var weapon: Dictionary = WEAPONS[current_weapon]
	weapon_damage = int(weapon.damage)

func _equip_weapon_index(index: int) -> void:
	if index < 0 or index >= owned_weapons.size() or player_health <= 0:
		return
	if owned_weapons[index] == current_weapon:
		return
	_store_weapon_loadout(current_weapon)
	current_weapon = owned_weapons[index]
	_load_weapon_loadout(current_weapon)
	_rebuild_viewmodel()
	status_message = WEAPONS[current_weapon].name
	message_timer = 1.2
	_play_sfx("ui")

func _cycle_weapon(step: int) -> void:
	if owned_weapons.size() < 2 or player_health <= 0:
		return
	_store_weapon_loadout(current_weapon)
	var index := owned_weapons.find(current_weapon)
	index = posmod(index + step, owned_weapons.size())
	current_weapon = owned_weapons[index]
	_load_weapon_loadout(current_weapon)
	_rebuild_viewmodel()
	status_message = WEAPONS[current_weapon].name
	message_timer = 1.2
	_play_sfx("ui")

func _show_result_screen(won: bool) -> void:
	var match_decided := match_winner != ""
	if match_decided:
		result_title.text = "МАТЧ ВЫИГРАН" if match_winner == player_team else "МАТЧ ПРОИГРАН"
	else:
		result_title.text = "ПОБЕДА" if won else "ПОРАЖЕНИЕ"
	result_title.add_theme_color_override("font_color", Color("#f0c75e") if won else Color("#dc7868"))
	result_subtitle.text = "РАУНД %02d  •  %s %d : %d %s" % [
		round_number, TEAM_NAMES["T"], score_t, score_ct, TEAM_NAMES["CT"]
	]
	result_stats.text = "Здоровье: %d    Броня: %d    Баланс: $%d    Убийства: %d    Смерти: %d" % [
		player_health, armor, money, player_kills, player_deaths
	]
	result_layer.visible = true
	_focus_first_button(result_layer)
	_play_sfx("win" if won else "ui")

func _next_round() -> void:
	if network_connected and network_peer.get_ready_state() == WebSocketPeer.STATE_OPEN:
		network_peer.send_text(JSON.stringify({"type": "round_reset"}))
	if match_winner != "":
		score_t = 0
		score_ct = 0
		round_number = 1
		match_winner = ""
		money = 800
		armor = 50
		player_kills = 0
		player_deaths = 0
	else:
		round_number += 1
	_start_round()

func _return_to_menu() -> void:
	network_peer.close()
	network_connected = false
	network_connecting = false
	network_player_id = ""
	for remote in remote_players.values():
		if is_instance_valid(remote.body):
			remote.body.queue_free()
	remote_players.clear()
	menu_open = true
	game_over = false
	buy_open = false
	pause_open = false
	if is_instance_valid(pause_layer):
		pause_layer.visible = false
	result_layer.visible = false
	shop_layer.visible = false
	score_t = 0
	score_ct = 0
	round_number = 1
	match_winner = ""
	money = 800
	player_kills = 0
	player_deaths = 0
	owned_weapons = ["pistol"]
	current_weapon = "pistol"
	grenade_counts = {"he": 0, "flash": 0, "smoke": 0}
	menu_layer.visible = true
	_show_mode_selection()
	_update_cursor_mode()

func _create_mobile_controls(root: Control) -> void:
	mobile_controls = Control.new()
	mobile_controls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mobile_controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mobile_controls.visible = _is_touch_platform()
	root.add_child(mobile_controls)
	touch_overlay = MobileTouchOverlay.new()
	touch_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	touch_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mobile_controls.add_child(touch_overlay)
	mobile_fire_button = Button.new()
	mobile_fire_button.text = "СТРЕЛЯТЬ"
	mobile_fire_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	mobile_fire_button.offset_left = -158
	mobile_fire_button.offset_top = -158
	mobile_fire_button.offset_right = -24
	mobile_fire_button.offset_bottom = -24
	mobile_fire_button.custom_minimum_size = Vector2(134, 134)
	mobile_fire_button.add_theme_font_size_override("font_size", 17)
	mobile_fire_button.add_theme_color_override("font_color", Color("#fff4d6"))
	var fire_style := StyleBoxFlat.new()
	fire_style.bg_color = Color(0.55, 0.16, 0.12, 0.78)
	fire_style.border_color = Color("#f0c75e")
	fire_style.set_border_width_all(3)
	fire_style.set_corner_radius_all(67)
	mobile_fire_button.add_theme_stylebox_override("normal", fire_style)
	var fire_pressed_style := fire_style.duplicate() as StyleBoxFlat
	fire_pressed_style.bg_color = Color(0.78, 0.25, 0.16, 0.95)
	mobile_fire_button.add_theme_stylebox_override("pressed", fire_pressed_style)
	mobile_fire_button.add_theme_stylebox_override("hover", fire_style)
	mobile_fire_button.visible = _is_touch_platform()
	mobile_controls.add_child(mobile_fire_button)
	_add_mobile_button("ПЕРЕЗАРЯДКА", Control.PRESET_BOTTOM_RIGHT, Rect2(-196, -196, 96, 52), _reload)
	_add_mobile_button("ОРУЖИЕ", Control.PRESET_TOP_RIGHT, Rect2(-150, 128, 126, 46), func() -> void: _cycle_weapon(1))
	_add_mobile_button("ГРАНАТА", Control.PRESET_TOP_RIGHT, Rect2(-150, 182, 126, 46), _throw_grenade)
	_add_mobile_button("ПРЫЖОК", Control.PRESET_BOTTOM_LEFT, Rect2(24, -104, 96, 56), func() -> void: mobile_jump_queued = true)
	var action_button := _add_mobile_button("ДЕЙСТВИЕ", Control.PRESET_BOTTOM_RIGHT, Rect2(-330, -100, 124, 60), Callable())
	action_button.button_down.connect(func() -> void: mobile_objective_hold = true)
	action_button.button_up.connect(func() -> void: mobile_objective_hold = false)

func _add_mobile_button(caption: String, preset: Control.LayoutPreset, offsets: Rect2, on_tap: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.set_anchors_and_offsets_preset(preset)
	button.offset_left = offsets.position.x
	button.offset_top = offsets.position.y
	button.offset_right = offsets.position.x + offsets.size.x
	button.offset_bottom = offsets.position.y + offsets.size.y
	button.custom_minimum_size = offsets.size
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", Color("#f4f5f6"))
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.09, 0.12, 0.6)
	style.border_color = Color("#5d8791")
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	button.add_theme_stylebox_override("normal", style)
	var hover_style := style.duplicate() as StyleBoxFlat
	hover_style.bg_color = Color(0.09, 0.16, 0.2, 0.7)
	button.add_theme_stylebox_override("hover", hover_style)
	button.add_theme_stylebox_override("pressed", hover_style)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.visible = _is_touch_platform()
	button.focus_mode = Control.FOCUS_NONE
	if on_tap.is_valid():
		button.pressed.connect(on_tap)
	mobile_controls.add_child(button)
	mobile_buttons.append({"button": button, "preset": preset, "offsets": offsets})
	return button

func _is_touch_platform() -> bool:
	return OS.get_name() == "Android" or OS.get_name() == "iOS"

func _select_team(side: String) -> void:
	game_mode = "bots"
	player_team = side
	enemy_team = "CT" if side == "T" else "T"
	menu_open = false
	menu_layer.visible = false
	_update_cursor_mode()
	_start_round()

func _start_round() -> void:
	_reset_mobile_touches()
	shop_layer.visible = false
	result_layer.visible = false
	round_time = ROUND_TIME
	player_health = 100
	armor = 50
	bomb_planted = false
	bomb_timer = 40.0
	objective_progress = 0.0
	capture_progress = 0.0
	game_over = false
	buy_open = false
	pause_open = false
	if is_instance_valid(pause_layer):
		pause_layer.visible = false
	owned_weapons = ["pistol"]
	current_weapon = "pistol"
	weapon_loadouts.clear()
	grenade_counts = {"he": 0, "flash": 0, "smoke": 0}
	grenade_type = "he"
	armor = max(armor, 50)
	ads_held = false
	move_spread = 0.0
	if game_mode == "network":
		mission_type = "bomb"
	for weapon_id in owned_weapons:
		var weapon: Dictionary = WEAPONS[weapon_id]
		weapon_loadouts[weapon_id] = {"ammo": int(weapon.mag), "reserve": int(weapon.reserve)}
	_load_weapon_loadout(current_weapon)
	for bot in allies + enemies:
		if is_instance_valid(bot.body):
			bot.body.queue_free()
	for tracer in tracers:
		if is_instance_valid(tracer.node):
			tracer.node.queue_free()
	for projectile in projectiles:
		if is_instance_valid(projectile.node):
			projectile.node.queue_free()
	for zone in smoke_zones:
		if is_instance_valid(zone.node):
			zone.node.queue_free()
	allies.clear()
	enemies.clear()
	tracers.clear()
	projectiles.clear()
	smoke_zones.clear()
	if is_instance_valid(player):
		player.queue_free()
	var spawn_x := -18.0 if player_team == "T" else 18.0
	var spawn := Vector3(spawn_x, 0.0, 0.0)
	if game_mode == "network":
		spawn = network_spawn_position
	if current_map == "city":
		spawn = _city_spawn_point(spawn)
	round_spawn_position = spawn
	last_safe_position = spawn
	player = _make_actor(spawn, TEAM_COLORS[player_team], current_weapon, not low_quality)
	for child in player.get_children():
		if child is MeshInstance3D:
			child.layers = LOCAL_BODY_LAYER
	camera = Camera3D.new()
	camera.position = Vector3(0, 1.55, 0)
	camera.fov = base_fov
	camera.cull_mask = 0xFFFFF & ~LOCAL_BODY_LAYER
	camera.current = true
	player.add_child(camera)
	_rebuild_viewmodel()
	spectate_index = 0
	if game_mode == "bots":
		for i in range(4):
			var lane := float(i - 2) * 2.0
			var ally_spawn := Vector3(spawn_x + (2.0 if player_team == "T" else -2.0), 0.0, lane)
			if current_map == "city":
				ally_spawn = _city_spawn_point(ally_spawn)
			allies.append(_make_bot(player_team, ally_spawn))
		var enemy_spawn_x := 18.0 if player_team == "T" else -18.0
		for i in range(5):
			var lane := float(i - 2) * 2.3
			var enemy_spawn := Vector3(enemy_spawn_x, 0.0, lane)
			if current_map == "city":
				enemy_spawn = _city_spawn_point(enemy_spawn)
			enemies.append(_make_bot(enemy_team, enemy_spawn))
	status_message = "РАУНД %d • ВЫ ЗА %s" % [round_number, TEAM_NAMES[player_team]]
	message_timer = 4.0
	if game_mode == "bots":
		buy_open = true
		shop_layer.visible = true
		shop_status.text = "ЗАКУП НА РАУНД • Баланс: $%d  •  B / Esc закрыть" % money
		_refresh_shop()
	_update_cursor_mode()

func _make_actor(position: Vector3, color: Color, weapon_id := "rifle", detail := true) -> CharacterBody3D:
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
	var fabric := _make_soldier_material(color, 0.92)
	fabric.albedo_texture = _surface_texture("camo", color)
	fabric.albedo_color = Color.WHITE
	fabric.uv1_scale = Vector3(3, 3, 3)
	var armor_material := _make_soldier_material(color.darkened(0.27), 0.78)
	armor_material.albedo_texture = _surface_texture("camo", color.darkened(0.27))
	armor_material.albedo_color = Color.WHITE
	armor_material.uv1_scale = Vector3(3, 3, 3)
	var dark_material := _make_soldier_material(Color("#202a30"), 0.82)
	var metal_material := _make_soldier_material(Color("#626a68"), 0.38, 0.62)
	metal_material.albedo_texture = _surface_texture("metal", Color("#626a68"))
	metal_material.albedo_color = Color.WHITE
	metal_material.uv1_scale = Vector3(2, 2, 2)
	var skin_material := _make_soldier_material(Color("#96715b"), 0.9)
	var gear_material := _make_soldier_material(color.lightened(0.12), 0.88)
	gear_material.albedo_texture = _surface_texture("sandbag", color.lightened(0.12))
	gear_material.albedo_color = Color.WHITE
	gear_material.uv1_scale = Vector3(4, 4, 4)

	_add_actor_part(actor, CapsuleMesh.new(), Vector3(0, 1.17, 0), fabric, Vector3(0.32, 0.4, 0.28))
	_add_actor_part(actor, BoxMesh.new(), Vector3(0, 1.2, -0.035), armor_material, Vector3(0.64, 0.62, 0.38))
	_add_actor_part(actor, SphereMesh.new(), Vector3(0, 1.67, -0.015), skin_material, Vector3(0.16, 0.18, 0.15))
	_add_actor_part(actor, SphereMesh.new(), Vector3(0, 1.81, -0.015), dark_material, Vector3(0.2, 0.12, 0.185))
	_add_actor_part(actor, BoxMesh.new(), Vector3(0, 1.76, -0.19), armor_material, Vector3(0.42, 0.065, 0.12))
	_add_actor_part(actor, SphereMesh.new(), Vector3(0, 1.88, -0.01), armor_material, Vector3(0.21, 0.11, 0.2))
	_add_actor_part(actor, BoxMesh.new(), Vector3(0, 1.81, -0.2), dark_material, Vector3(0.3, 0.05, 0.03))
	if detail:
		_add_actor_part(actor, BoxMesh.new(), Vector3(0, 1.22, -0.24), gear_material, Vector3(0.4, 0.29, 0.055))
		_add_actor_part(actor, BoxMesh.new(), Vector3(0, 1.56, 0.23), dark_material, Vector3(0.43, 0.46, 0.22))
		_add_actor_part(actor, BoxMesh.new(), Vector3(0, 0.79, 0.0), dark_material, Vector3(0.53, 0.1, 0.42))
		_add_actor_part(actor, BoxMesh.new(), Vector3(0, 1.45, 0.25), gear_material, Vector3(0.34, 0.4, 0.16))
		_add_actor_part(actor, BoxMesh.new(), Vector3(0.25, 1.45, 0.25), gear_material, Vector3(0.08, 0.34, 0.16))
		_add_actor_part(actor, BoxMesh.new(), Vector3(-0.25, 1.45, 0.25), gear_material, Vector3(0.08, 0.34, 0.16))

	for side in [-1.0, 1.0]:
		_add_actor_part(actor, CapsuleMesh.new(), Vector3(side * 0.43, 1.18, -0.015), fabric, Vector3(0.14, 0.35, 0.14), Vector3(0, 0, side * -0.18))
		_add_actor_part(actor, SphereMesh.new(), Vector3(side * 0.45, 1.42, -0.015), armor_material, Vector3(0.17, 0.1, 0.16))
		_add_actor_part(actor, CapsuleMesh.new(), Vector3(side * 0.19, 0.43, 0.015), fabric, Vector3(0.16, 0.34, 0.18))
		_add_actor_part(actor, BoxMesh.new(), Vector3(side * 0.19, 0.12, -0.07), dark_material, Vector3(0.34, 0.16, 0.48))
		if detail:
			_add_actor_part(actor, BoxMesh.new(), Vector3(side * 0.23, 1.19, -0.27), gear_material, Vector3(0.18, 0.2, 0.13))
			_add_actor_part(actor, BoxMesh.new(), Vector3(side * 0.23, 1.0, -0.27), gear_material, Vector3(0.18, 0.16, 0.13))
			_add_actor_part(actor, BoxMesh.new(), Vector3(side * 0.23, 0.79, -0.04), dark_material, Vector3(0.12, 0.11, 0.14))

	_add_actor_weapon(actor, weapon_id, dark_material, metal_material, gear_material)
	add_child(actor)
	return actor

func _add_actor_weapon(actor: Node3D, weapon_id: String, dark_material: Material, metal_material: Material, gear_material: Material) -> void:
	var weapon: Dictionary = WEAPONS.get(weapon_id, WEAPONS["rifle"])
	var weapon_color := _make_soldier_material(weapon.color, 0.5, 0.3)
	weapon_color.albedo_texture = _surface_texture("metal", weapon.color)
	weapon_color.albedo_color = Color.WHITE
	weapon_color.uv1_scale = Vector3(3, 1, 3)
	var actor_model: Array = WEAPON_3P.get(weapon_id, [])
	var actor_glb := "res://assets/models/%s.glb" % weapon_id
	if not actor_model.is_empty() and ResourceLoader.exists(actor_glb):
		var weapon_scene := load(actor_glb) as PackedScene
		var model := weapon_scene.instantiate()
		model.position = actor_model[1]
		model.scale = Vector3.ONE * actor_model[0]
		actor.add_child(model)
		return
	match weapon_id:
		"pistol":
			_add_actor_part(actor, BoxMesh.new(), Vector3(0.23, 1.05, -0.3), dark_material, Vector3(0.07, 0.09, 0.2))
			_add_actor_part(actor, BoxMesh.new(), Vector3(0.23, 1.0, -0.42), dark_material, Vector3(0.06, 0.12, 0.07))
		"smg":
			_add_actor_part(actor, BoxMesh.new(), Vector3(0.23, 1.08, -0.34), weapon_color, Vector3(0.07, 0.1, 0.34))
			_add_actor_part(actor, BoxMesh.new(), Vector3(0.23, 1.02, -0.18), dark_material, Vector3(0.06, 0.14, 0.08))
		"shotgun":
			_add_actor_part(actor, BoxMesh.new(), Vector3(0.23, 1.1, -0.4), weapon_color, Vector3(0.08, 0.1, 0.5))
			_add_actor_part(actor, BoxMesh.new(), Vector3(0.23, 1.06, -0.62), metal_material, Vector3(0.05, 0.05, 0.3))
		"sniper":
			_add_actor_part(actor, BoxMesh.new(), Vector3(0.23, 1.12, -0.5), weapon_color, Vector3(0.06, 0.08, 0.7))
			_add_actor_part(actor, BoxMesh.new(), Vector3(0.23, 1.17, -0.35), dark_material, Vector3(0.05, 0.05, 0.14))
		_:
			_add_actor_part(actor, BoxMesh.new(), Vector3(0.23, 1.1, -0.42), weapon_color, Vector3(0.07, 0.09, 0.5))
			_add_actor_part(actor, BoxMesh.new(), Vector3(0.23, 1.1, -0.7), metal_material, Vector3(0.04, 0.04, 0.3))
			_add_actor_part(actor, BoxMesh.new(), Vector3(0.23, 1.02, -0.24), dark_material, Vector3(0.06, 0.13, 0.08))

func _make_soldier_material(color: Color, roughness: float, metallic: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material

func _surface_texture(kind: String, tint: Color) -> Texture2D:
	var cache_key := kind + ":" + tint.to_html()
	if surface_textures.has(cache_key):
		return surface_textures[cache_key]
	var size := 256
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = hash(kind)
	noise.frequency = 0.045
	noise.fractal_octaves = 5
	var noise2 := FastNoiseLite.new()
	noise2.seed = hash(kind) + 7919
	noise2.frequency = 0.11
	noise2.fractal_octaves = 3
	var noise3 := FastNoiseLite.new()
	noise3.seed = hash(kind) + 104729
	noise3.frequency = 0.42
	noise3.fractal_octaves = 2
	for y in range(size):
		for x in range(size):
			var n := noise.get_noise_2d(float(x), float(y))
			var n2 := noise2.get_noise_2d(float(x), float(y))
			var n3 := noise3.get_noise_2d(float(x), float(y))
			var shade := clampf(0.78 + n * 0.2 + n2 * 0.07 + n3 * 0.06, 0.35, 1.18)
			var pixel := Color(tint.r * shade, tint.g * shade, tint.b * shade)
			match kind:
				"concrete":
					if x % 64 == 0 or y % 64 == 0:
						pixel = pixel.darkened(0.18)
					elif n < -0.28:
						pixel = pixel.darkened(0.14)
					elif n2 > 0.42:
						pixel = pixel.darkened(0.09)
					if n3 > 0.62:
						pixel = pixel.lightened(0.06)
				"metal":
					if y % 3 == 0:
						pixel = pixel.darkened(0.06 + maxf(n2, 0.0) * 0.1)
					if x < 3 or y < 3 or x > size - 4 or y > size - 4:
						pixel = pixel.darkened(0.32)
					elif n3 > 0.66:
						pixel = pixel.lightened(0.1)
				"wood":
					if x % 48 == 0:
						pixel = pixel.darkened(0.4)
					else:
						var grain := 0.88 + n2 * 0.24
						pixel = Color(pixel.r * grain, pixel.g * grain * 0.95, pixel.b * grain * 0.86)
				"sandbag":
					if (x + y) % 24 < 4 or (x - y + 512) % 24 < 4:
						pixel = pixel.darkened(0.22)
					elif n2 > 0.4:
						pixel = pixel.lightened(0.07)
				_:
					if kind.begins_with("camo"):
						var blob := noise.get_noise_2d(float(x) * 0.4 + 40.0, float(y) * 0.4)
						if blob > 0.22:
							pixel = pixel.lightened(0.18)
						elif blob < -0.3:
							pixel = pixel.darkened(0.26)
						if (x + y) % 5 == 0:
							pixel = pixel.darkened(0.05)
			image.set_pixel(x, y, pixel)
	var texture := ImageTexture.create_from_image(image)
	surface_textures[cache_key] = texture
	return texture

func _make_fabric_texture() -> Texture2D:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.045
	noise.fractal_octaves = 3
	var image := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y in range(128):
		for x in range(128):
			var value := noise.get_noise_2d(float(x), float(y))
			var tone := 0.57 if value < -0.22 else 0.76 if value < 0.16 else 0.96
			image.set_pixel(x, y, Color(tone, tone, tone, 1.0))
	return ImageTexture.create_from_image(image)

func _add_actor_part(actor: Node3D, mesh: Mesh, position: Vector3, material: Material, scale: Vector3, rotation: Vector3 = Vector3.ZERO) -> void:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = position
	part.scale = scale
	part.rotation = rotation
	part.material_override = material
	part.visibility_range_end = 70.0
	actor.add_child(part)

func _rebuild_viewmodel() -> void:
	if not is_instance_valid(camera):
		return
	var existing := camera.get_node_or_null("Viewmodel")
	if existing:
		existing.queue_free()
	viewmodel = Node3D.new()
	viewmodel.name = "Viewmodel"
	viewmodel.position = Vector3(0.28, -0.32, -0.55)
	camera.add_child(viewmodel)
	var weapon: Dictionary = WEAPONS[current_weapon]
	var grip := _make_soldier_material(Color("#2a3034"), 0.45, 0.35)
	var body_mat := _make_soldier_material(weapon.color, 0.5, 0.3)
	body_mat.albedo_texture = _surface_texture("metal", weapon.color)
	body_mat.albedo_color = Color.WHITE
	body_mat.uv1_scale = Vector3(3, 1, 3)
	var accent := _make_soldier_material(TEAM_COLORS[player_team].darkened(0.1), 0.5, 0.25)
	var length := 0.3
	match current_weapon:
		"pistol": length = 0.18
		"smg": length = 0.34
		"shotgun": length = 0.5
		"sniper": length = 0.72
		_: length = 0.48
	var model_info: Dictionary = WEAPON_GLB.get(current_weapon, {})
	var glb_path := "res://assets/models/%s.glb" % current_weapon
	var flash_z := -length - 0.06
	if not model_info.is_empty() and ResourceLoader.exists(glb_path):
		var weapon_scene := load(glb_path) as PackedScene
		var model := weapon_scene.instantiate()
		model.position = model_info.pos
		model.scale = Vector3.ONE * model_info.scale
		viewmodel.add_child(model)
		flash_z = model_info.mz - 0.05
	else:
		_add_actor_part(viewmodel, BoxMesh.new(), Vector3(0, 0, 0.1), grip, Vector3(0.08, 0.1, 0.26))
		_add_actor_part(viewmodel, BoxMesh.new(), Vector3(0, 0.045, -length * 0.35), body_mat, Vector3(0.045, 0.05, length))
		_add_actor_part(viewmodel, BoxMesh.new(), Vector3(0, -0.02, 0.26), grip, Vector3(0.07, 0.11, 0.1))
		if current_weapon == "sniper":
			_add_actor_part(viewmodel, BoxMesh.new(), Vector3(0, 0.095, -length * 0.3), grip, Vector3(0.04, 0.04, 0.16))
	muzzle_flash = MeshInstance3D.new()
	var flash_mesh := SphereMesh.new()
	flash_mesh.radius = 0.05
	flash_mesh.height = 0.1
	muzzle_flash.mesh = flash_mesh
	var flash_material := StandardMaterial3D.new()
	flash_material.albedo_color = Color("#ffd77a")
	flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flash_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	muzzle_flash.material_override = flash_material
	muzzle_flash.position = Vector3(0, 0.02, flash_z)
	muzzle_flash.visible = false
	viewmodel.add_child(muzzle_flash)
	if not low_quality:
		muzzle_light = OmniLight3D.new()
		muzzle_light.position = Vector3(0, 0.05, flash_z - 0.04)
		muzzle_light.light_color = Color("#ffc46b")
		muzzle_light.light_energy = 0.0
		muzzle_light.omni_range = 4.0
		viewmodel.add_child(muzzle_light)
	var sleeve := _make_soldier_material(TEAM_COLORS[player_team], 0.9)
	sleeve.albedo_texture = _surface_texture("camo", TEAM_COLORS[player_team])
	sleeve.albedo_color = Color.WHITE
	sleeve.uv1_scale = Vector3(3, 3, 3)
	var glove_mat := _make_soldier_material(Color("#1d2124"), 0.6, 0.1)
	_add_actor_part(viewmodel, BoxMesh.new(), Vector3(0.15, -0.14, -0.12), sleeve, Vector3(0.1, 0.1, 0.52), Vector3(-0.32, 0, -0.12))
	_add_actor_part(viewmodel, SphereMesh.new(), Vector3(0.05, -0.03, -0.33), glove_mat, Vector3(0.09, 0.07, 0.11))
	_add_actor_part(viewmodel, BoxMesh.new(), Vector3(-0.14, -0.19, -0.3), sleeve, Vector3(0.095, 0.095, 0.46), Vector3(-0.5, 0, 0.15))
	_add_actor_part(viewmodel, SphereMesh.new(), Vector3(-0.05, -0.05, -0.5), glove_mat, Vector3(0.085, 0.065, 0.1))
	_build_fp_body(camera)

func _build_fp_body(parent: Node3D) -> void:
	var existing_body := parent.get_node_or_null("FPBody")
	if existing_body:
		existing_body.queue_free()
	fp_body = Node3D.new()
	fp_body.name = "FPBody"
	fp_body.visible = false
	var fabric := _make_soldier_material(TEAM_COLORS[player_team], 0.92)
	fabric.albedo_texture = _surface_texture("camo", TEAM_COLORS[player_team])
	fabric.albedo_color = Color.WHITE
	fabric.uv1_scale = Vector3(3, 3, 3)
	var armor_mat := _make_soldier_material(TEAM_COLORS[player_team].darkened(0.3), 0.75)
	armor_mat.albedo_texture = _surface_texture("camo", TEAM_COLORS[player_team].darkened(0.3))
	armor_mat.albedo_color = Color.WHITE
	var dark_mat := _make_soldier_material(Color("#1c2126"), 0.7)
	_add_actor_part(fp_body, CapsuleMesh.new(), Vector3(0, -0.36, -0.02), fabric, Vector3(0.36, 0.4, 0.32))
	_add_actor_part(fp_body, BoxMesh.new(), Vector3(0, -0.3, -0.06), armor_mat, Vector3(0.52, 0.34, 0.3))
	_add_actor_part(fp_body, BoxMesh.new(), Vector3(0, -0.68, 0.0), dark_mat, Vector3(0.44, 0.16, 0.3))
	for side in [-1.0, 1.0]:
		_add_actor_part(fp_body, CapsuleMesh.new(), Vector3(side * 0.18, -1.02, 0.03), fabric, Vector3(0.17, 0.38, 0.19))
		_add_actor_part(fp_body, BoxMesh.new(), Vector3(side * 0.18, -1.38, -0.06), dark_mat, Vector3(0.19, 0.13, 0.32))
	parent.add_child(fp_body)

func _show_muzzle_flash() -> void:
	if is_instance_valid(muzzle_flash):
		muzzle_flash.visible = true
		muzzle_flash.scale = Vector3.ONE * randf_range(0.8, 1.4)
	if is_instance_valid(muzzle_light):
		muzzle_light.light_energy = 2.4
	muzzle_flash_timer = 0.05

func _make_bot(side: String, position: Vector3) -> Dictionary:
	var weapon_id := "pistol"
	var roll := randf()
	if roll < 0.18:
		weapon_id = "pistol"
	elif roll < 0.42:
		weapon_id = "smg"
	elif roll < 0.62:
		weapon_id = "shotgun"
	elif roll < 0.88:
		weapon_id = "rifle"
	else:
		weapon_id = "sniper"
	var body := _make_actor(position, TEAM_COLORS[side], weapon_id, not low_quality)
	body.set_meta("team", side)
	var jitter := Vector3(randf_range(-2.2, 2.2), 0.0, randf_range(-2.2, 2.2))
	var label := "%s БОТ %d" % [side, randi_range(10, 99)]
	body.set_meta("label", label)
	return {
		"body": body, "side": side, "health": 100,
		"cooldown": randf_range(0.5, 1.5), "alive": true,
		"weapon": weapon_id, "site_offset": jitter,
		"label": label, "kills": 0, "deaths": 0,
		"flash_timer": 0.0, "smoke_timer": 0.0,
	}

func _process(delta: float) -> void:
	_detect_device()
	_poll_network(delta)
	var menu_pads := Input.get_connected_joypads()
	scoreboard_visible = Input.is_key_pressed(KEY_TAB) or (
		not menu_pads.is_empty() and Input.is_joy_button_pressed(menu_pads[0], JOY_BUTTON_BACK)
	)
	if mobile_look_touch != -1 and not mobile_objective_hold:
		mobile_look_time += delta
		if mobile_look_time >= 0.55 and mobile_look_distance < 18.0:
			mobile_objective_hold = true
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
	if buy_open:
		_update_hud()
		return
	if pause_open:
		_update_hud()
		return
	if mobile_fire_touch != -1 and player_health > 0:
		_shoot()
	round_time = maxf(round_time - delta, 0.0)
	fire_cooldown = maxf(fire_cooldown - delta, 0.0)
	message_timer = maxf(message_timer - delta, 0.0)
	if player_health > 0:
		_update_player(delta)
	else:
		_update_spectate()
	_update_bots(delta)
	_update_tracers(delta)
	_update_sparks(delta)
	_update_projectiles(delta)
	_update_smoke_zones(delta)
	if hitmarker_timer > 0.0:
		hitmarker_timer -= delta
	_update_objective(delta)
	_update_capture(delta)
	if muzzle_flash_timer > 0.0:
		muzzle_flash_timer -= delta
		if muzzle_flash_timer <= 0.0:
			if is_instance_valid(muzzle_flash):
				muzzle_flash.visible = false
			if is_instance_valid(muzzle_light):
				muzzle_light.light_energy = 0.0
	if is_instance_valid(damage_flash) and damage_flash.color.a > 0.0:
		damage_flash.color.a = maxf(damage_flash.color.a - delta * 1.6, 0.0)
	if round_time <= 0.0 and not bomb_planted:
		_end_round(player_team == "CT")
		if player_team == "T":
			status_message = "ВРЕМЯ ВЫШЛО • ПОБЕДА СПЕЦНАЗА"
	_update_hud()

func _pad_device_name(index: int) -> String:
	var name := Input.get_joy_name(index).to_lower()
	if "dual sense" in name or "dualsense" in name or "playstation 5" in name:
		return "DUALSENSE (PS5)"
	if "dualshock" in name or "duala shock" in name or "playstation" in name or "sony" in name:
		return "DUALSHOCK (PS)"
	if "xbox" in name or "xinput" in name or "controller" in name or "gamepad" in name:
		return "XBOX"
	return Input.get_joy_name(index).to_upper()

func _detect_device() -> void:
	var pads := Input.get_connected_joypads()
	if pads.is_empty():
		if _is_touch_platform():
			device_name = "СЕНСОРНЫЙ ЭКРАН"
			device_kind = "touch"
		else:
			device_name = "КЛАВИАТУРА + МЫШЬ"
			device_kind = "keyboard"
		return
	device_name = _pad_device_name(pads[0])
	device_kind = "controller"

func _update_player(delta: float) -> void:
	var movement := Vector2.ZERO
	if Input.is_key_pressed(KEY_W): movement.y -= 1
	if Input.is_key_pressed(KEY_S): movement.y += 1
	if Input.is_key_pressed(KEY_A): movement.x -= 1
	if Input.is_key_pressed(KEY_D): movement.x += 1
	movement += mobile_move
	var pads := Input.get_connected_joypads()
	var pad_ads := false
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
		pad_ads = Input.get_joy_axis(pad, JOY_AXIS_TRIGGER_LEFT) < -0.45
		if Input.is_joy_button_pressed(pad, JOY_BUTTON_A):
			mobile_jump_queued = true
	if movement.length() > 1.0:
		movement = movement.normalized()
	ads_active = ads_held or pad_ads
	move_spread = movement.length() * (0.006 if ads_active else 0.02)
	var forward := Vector3(-sin(player_yaw), 0, -cos(player_yaw))
	var right := Vector3(cos(player_yaw), 0, -sin(player_yaw))
	var direction := right * movement.x + forward * -movement.y
	var speed_mult := 0.55 if ads_active else 1.0
	player.velocity.x = direction.x * PLAYER_SPEED * speed_mult
	player.velocity.z = direction.z * PLAYER_SPEED * speed_mult
	player.velocity.y -= 20.0 * delta
	if player.is_on_floor() and (mobile_jump_queued or Input.is_key_pressed(KEY_SPACE)):
		player.velocity.y = 7.4
	mobile_jump_queued = false
	player.move_and_slide()
	player.position.x = clampf(player.position.x, -21.2, 21.2)
	player.position.z = clampf(player.position.z, -14.2, 14.2)
	player.rotation.y = player_yaw
	if player.is_on_floor() and player.global_position.y > -1.0:
		safe_position_timer -= delta
		if safe_position_timer <= 0.0:
			safe_position_timer = 0.5
			last_safe_position = player.global_position
	elif player.global_position.y < -3.0:
		var back := last_safe_position if last_safe_position != Vector3.ZERO else round_spawn_position
		player.global_position = back
		player.velocity = Vector3.ZERO
		status_message = "ВОЗВРАТ НА БЕЗОПАСНУЮ ПОЗИЦИЮ"
		message_timer = 2.0
	var bob_factor := minf(movement.length(), 1.0) if player.is_on_floor() else 0.0
	bob_time += delta * 9.0 * bob_factor
	camera.position.y = 1.55 + sin(bob_time) * 0.028 * bob_factor
	if is_instance_valid(fp_body):
		fp_body.visible = player_pitch < -0.55 and bob_factor > 0.05 and player_health > 0
	if bob_factor > 0.1:
		step_timer -= delta
		if step_timer <= 0.0:
			step_timer = 0.37
			step_side = -step_side
			_play_sfx("step", 0.9 if step_side > 0.0 else 1.1)
	else:
		step_timer = minf(step_timer, 0.12)
	var target_fov := base_fov * (0.42 if current_weapon == "sniper" and ads_active else (0.55 if ads_active else 1.0))
	camera.fov = lerpf(camera.fov, target_fov, minf(delta * 10.0, 1.0))
	if ads_active and not prev_ads_active and current_weapon == "sniper":
		_play_sfx("scope")
	prev_ads_active = ads_active
	if Input.is_action_pressed("shoot") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_shoot()
	if Input.is_action_just_pressed("reload"):
		_reload()
	if Input.is_action_just_pressed("buy"):
		_toggle_shop()
	_handle_objective_input(delta)

func _handle_objective_input(delta: float) -> void:
	if mission_type == "capture":
		objective_progress = maxf(objective_progress - delta * 2.0, 0.0)
		return
	var action_held: bool = Input.is_key_pressed(KEY_E) or mobile_objective_hold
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
				_play_sfx("bomb_arm")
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
				_play_sfx("bomb_defuse")
	else:
		objective_progress = maxf(objective_progress - delta * 2.0, 0.0)

func _update_objective(delta: float) -> void:
	if game_mode == "network" or not bomb_planted:
		return
	bomb_timer -= delta
	if bomb_timer <= 0:
		_play_sfx("explosion")
		_end_round(player_team == "T")
		status_message = "БОМБА ВЗОРВАЛАСЬ • ПОБЕДА ТЕРРОРИСТОВ" if player_team == "T" else "БОМБА ВЗОРВАЛАСЬ • ПОРАЖЕНИЕ"

func _update_capture(delta: float) -> void:
	if game_mode != "bots" or mission_type != "capture" or game_over:
		return
	var t_inside := 0
	var ct_inside := 0
	if player_health > 0 and _flat_distance(player.global_position, SITE_B) < CAPTURE_RADIUS:
		if player_team == "T":
			t_inside += 1
		else:
			ct_inside += 1
	for bot in allies + enemies:
		if not bot.alive or _flat_distance(bot.body.global_position, SITE_B) >= CAPTURE_RADIUS:
			continue
		if bot.side == "T":
			t_inside += 1
		else:
			ct_inside += 1
	if t_inside > 0:
		capture_progress += delta / CAPTURE_TIME * 100.0 * (0.35 if ct_inside > 0 else 1.0)
		capture_tick_timer -= delta
		if capture_tick_timer <= 0.0:
			capture_tick_timer = 0.16
			_play_sfx("cap")
	elif ct_inside > 0:
		capture_progress -= delta / CAPTURE_TIME * 70.0
	else:
		capture_progress -= delta / CAPTURE_TIME * 25.0
	capture_progress = clampf(capture_progress, 0.0, 100.0)
	if capture_progress >= 100.0:
		_end_round(player_team == "T")
		status_message = "ТОЧКА B ЗАХВАЧЕНА • ПОБЕДА ТЕРРОРИСТОВ" if player_team == "T" else "ТОЧКА B ЗАХВАЧЕНА • ПОРАЖЕНИЕ"
		_play_sfx("win" if player_team == "T" else "ui")

func _flat_distance(first: Vector3, second: Vector3) -> float:
	var a := Vector2(first.x, first.z)
	var b := Vector2(second.x, second.z)
	return a.distance_to(b)

func _shoot() -> void:
	if player_health <= 0 or game_over:
		return
	if ammo <= 0:
		if reload_time <= 0.0 and fire_cooldown <= 0.0:
			fire_cooldown = 0.3
			_play_sfx("dry")
		return
	if fire_cooldown > 0.0 or reload_time > 0.0:
		return
	var weapon: Dictionary = WEAPONS[current_weapon]
	fire_cooldown = float(weapon.cooldown)
	ammo -= 1
	_play_sfx("shoot")
	_show_muzzle_flash()
	var origin := camera.global_position
	var base_direction := -camera.global_transform.basis.z
	var pellets := int(weapon.pellets)
	var range := float(weapon.range)
	var spread := float(weapon.spread)
	if ads_active:
		spread *= 0.35
	spread += move_spread
	for pellet in range(pellets):
		var direction := base_direction
		if spread > 0.0:
			var offset := Vector2(randf_range(-spread, spread), randf_range(-spread, spread))
			direction = (base_direction + camera.global_transform.basis.x * offset.x + camera.global_transform.basis.y * offset.y).normalized()
		var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * range)
		query.exclude = [player.get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		var end := origin + direction * range
		if not hit.is_empty():
			end = hit.position
			var target := _find_bot(hit.collider)
			if not target.is_empty() and target.side != player_team:
				_damage_bot(target, weapon_damage, "player")
				hitmarker_timer = 0.18
				_add_spark(end)
			elif game_mode == "network":
				var remote_id := _find_remote_player(hit.collider)
				if not remote_id.is_empty() and network_peer.get_ready_state() == WebSocketPeer.STATE_OPEN:
					network_peer.send_text(JSON.stringify({"type": "hit", "target": remote_id}))
		if pellet == 0 or pellets <= 3:
			_add_tracer(origin, end, Color("#f2d48a"))
	player_pitch = clampf(player_pitch + float(weapon.get("kick", 0.006)), -1.35, 1.35)
	camera.rotation.x = player_pitch

func _reload() -> void:
	var weapon: Dictionary = WEAPONS[current_weapon]
	if reload_time <= 0.0 and ammo < int(weapon.mag) and reserve_ammo > 0:
		reload_time = float(weapon.reload)
		status_message = "ПЕРЕЗАРЯДКА"
		_play_sfx("reload")

func _update_bots(delta: float) -> void:
	if game_mode != "bots":
		if reload_time > 0.0:
			reload_time -= delta
			if reload_time <= 0.0:
				var network_loaded: int = mini(int(WEAPONS[current_weapon].mag) - ammo, reserve_ammo)
				ammo += network_loaded
				reserve_ammo -= network_loaded
		return
	_update_bot_team(allies, enemies, delta)
	_update_bot_team(enemies, allies, delta)
	if reload_time > 0.0:
		reload_time -= delta
		if reload_time <= 0.0:
			var loaded: int = mini(int(WEAPONS[current_weapon].mag) - ammo, reserve_ammo)
			ammo += loaded
			reserve_ammo -= loaded
	if _living_count(enemies) == 0 and not game_over:
		_end_round(true)
		status_message = "ПРОТИВНИКИ УНИЧТОЖЕНЫ • ПОБЕДА"
	elif player_health <= 0 and _living_count(allies) == 0 and not game_over:
		_end_round(false)
		status_message = "КОМАНДА УНИЧТОЖЕНА • ПОРАЖЕНИЕ"
	elif player_health <= 0 and not game_over and message_timer <= 0.0:
		status_message = "ВЫ УСТРАНЕНЫ • РАУНД ПРОДОЛЖАЕТСЯ"

func _update_bot_team(team: Array[Dictionary], targets: Array[Dictionary], delta: float) -> void:
	for bot in team:
		if not bot.alive:
			continue
		var body: CharacterBody3D = bot.body
		bot.flash_timer = maxf(float(bot.get("flash_timer", 0.0)) - delta, 0.0)
		bot.smoke_timer = maxf(float(bot.get("smoke_timer", 0.0)) - delta, 0.0)
		for zone in smoke_zones:
			if _flat_distance(body.global_position, zone.position) < float(zone.radius):
				bot.smoke_timer = 0.5
				break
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
		if mission_type == "capture" and game_mode == "bots" and best_distance > 10.0:
			target_position = SITE_B + bot.site_offset
			target_bot = {}
			best_distance = body.global_position.distance_to(target_position)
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
			bot.cooldown -= delta * (0.45 if bot.smoke_timer > 0.0 else 1.0)
			if bot.cooldown <= 0.0 and bot.flash_timer <= 0.0 and bot.smoke_timer <= 0.0:
				bot.cooldown = float(WEAPONS[bot.weapon].cooldown) * randf_range(4.0, 7.0)
				_bot_fire(bot, target_position + Vector3(0, 1.0, 0), target_bot)
		if flat_delta.length() > 0.1:
			body.rotation.y = atan2(-flat_delta.x, -flat_delta.z)

func _bot_fire(bot: Dictionary, target_position: Vector3, target_bot: Dictionary) -> void:
	var body: CharacterBody3D = bot.body
	var origin := body.global_position + Vector3(0, 1.35, 0)
	var direction := (target_position - origin).normalized()
	_play_sfx("shoot")
	var weapon: Dictionary = WEAPONS.get(bot.weapon, WEAPONS["rifle"])
	var bot_damage := int(weapon.damage * 0.5)
	var bot_range := float(weapon.range) * 0.75
	var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * bot_range)
	query.exclude = [body.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var end := origin + direction * bot_range
	if not hit.is_empty():
		end = hit.position
		_add_spark(end)
		if hit.collider == player and player_team != bot.side:
			_damage_player(bot_damage)
		elif not target_bot.is_empty() and hit.collider == target_bot.body:
			_damage_bot(target_bot, bot_damage, bot)
	_add_tracer(origin, end, TEAM_COLORS[bot.side].lightened(0.3))

func _damage_player(amount: int) -> void:
	if player_health <= 0:
		return
	var absorbed: int = mini(armor, amount / 2)
	armor -= absorbed
	player_health -= amount - absorbed
	_play_sfx("hurt")
	if is_instance_valid(damage_flash):
		damage_flash.color.a = 0.38
	if player_health <= 0:
		player_health = 0
		player_deaths += 1
		_begin_spectate()

func _begin_spectate() -> void:
	spectate_index = 0
	status_message = "ВЫ УСТРАНЕНЫ • РАУНД ПРОДОЛЖАЕТСЯ" if _living_count(allies) > 0 else "КОМАНДА УНИЧТОЖЕНА • ПОРАЖЕНИЕ"
	message_timer = 4.0
	var viewmodel := camera.get_node_or_null("Viewmodel") if is_instance_valid(camera) else null
	if viewmodel:
		viewmodel.visible = false

func _update_spectate() -> void:
	if not is_instance_valid(camera):
		return
	var anchors: Array[Node3D] = []
	if game_mode == "bots":
		for bot in allies:
			if bot.alive and is_instance_valid(bot.body):
				anchors.append(bot.body)
	else:
		for remote in remote_players.values():
			var remote_body: CharacterBody3D = remote.body
			if (
				is_instance_valid(remote_body)
				and remote_body.visible
				and str(remote_body.get_meta("team", "")) == player_team
				and int(remote_body.get_meta("health", 0)) > 0
			):
				anchors.append(remote_body)
	if anchors.is_empty():
		spectate_name = ""
		return
	spectate_index = posmod(spectate_index, anchors.size())
	var body := anchors[spectate_index]
	spectate_name = str(body.get_meta("label", "СОЮЗНИК"))
	var look := Basis.from_euler(Vector3(player_pitch, player_yaw, 0.0))
	camera.global_transform = Transform3D(look, body.global_position + Vector3(0.0, 1.72, 0.0))

func _damage_bot(bot: Dictionary, amount: int, killer = null) -> void:
	bot.health -= amount
	_play_sfx("hit")
	if bot.health <= 0:
		bot.health = 0
		bot.alive = false
		bot.deaths = int(bot.get("deaths", 0)) + 1
		var body: CharacterBody3D = bot.body
		body.queue_free()
		money += 300
		if killer == "player":
			player_kills += 1
		elif killer is Dictionary:
			killer.kills = int(killer.get("kills", 0)) + 1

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

func _add_spark(position: Vector3) -> void:
	var spark := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.045
	mesh.height = 0.09
	spark.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#ffbe62")
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spark.material_override = material
	spark.position = position
	add_child(spark)
	sparks.append({
		"node": spark,
		"time": 0.14,
		"velocity": Vector3(randf_range(-1.4, 1.4), randf_range(0.4, 2.2), randf_range(-1.4, 1.4))
	})

func _update_sparks(delta: float) -> void:
	for index in range(sparks.size() - 1, -1, -1):
		var spark: Dictionary = sparks[index]
		spark.time -= delta
		var node: MeshInstance3D = spark.node
		if spark.time <= 0.0 or not is_instance_valid(node):
			if is_instance_valid(node):
				node.queue_free()
			sparks.remove_at(index)
			continue
		node.position += spark.velocity * delta
		spark.velocity.y -= 9.0 * delta
		node.scale = Vector3.ONE * maxf(spark.time / 0.14, 0.05)

func _first_grenade_owned() -> String:
	for kind in GRENADE_TYPES:
		if int(grenade_counts.get(kind, 0)) > 0:
			return kind
	return ""

func _cycle_grenade_type() -> void:
	var kinds := GRENADE_TYPES.keys()
	var index := kinds.find(grenade_type)
	for step in range(1, kinds.size() + 1):
		var candidate: String = kinds[posmod(index + step, kinds.size())]
		if int(grenade_counts.get(candidate, 0)) > 0:
			grenade_type = candidate
			status_message = "ГРАНАТА: %s" % GRENADE_TYPES[grenade_type].name
			message_timer = 1.4
			_play_sfx("ui")
			return
	status_message = "НЕТ ГРАНАТ В ИНВЕНТАРЕ"
	message_timer = 1.6
	_play_sfx("ui")

func _throw_grenade() -> void:
	if player_health <= 0 or game_over or buy_open or menu_open:
		return
	var kind := grenade_type
	if int(grenade_counts.get(kind, 0)) <= 0:
		kind = _first_grenade_owned()
		if kind == "":
			status_message = "НЕТ ГРАНАТ — КУПИТЕ В МАГАЗИНЕ (B)"
			message_timer = 2.0
			return
		grenade_type = kind
	grenade_counts[kind] = int(grenade_counts[kind]) - 1
	var mesh := SphereMesh.new()
	mesh.radius = 0.09
	mesh.height = 0.18
	var node := MeshInstance3D.new()
	node.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = GRENADE_TYPES[kind].color
	material.roughness = 0.55
	node.material_override = material
	var origin := camera.global_position - camera.global_transform.basis.z * 0.6 + Vector3(0, -0.15, 0)
	node.position = origin
	add_child(node)
	var velocity := -camera.global_transform.basis.z * 13.0 + Vector3(0, 4.4, 0)
	projectiles.append({"node": node, "kind": kind, "velocity": velocity, "time": 6.0})
	status_message = "ГРАНАТА: %s  •  осталось %d" % [GRENADE_TYPES[kind].name, int(grenade_counts[kind])]
	message_timer = 1.2
	if _is_touch_platform():
		_cycle_grenade_type()
	_play_sfx("throw")

func _update_projectiles(delta: float) -> void:
	for index in range(projectiles.size() - 1, -1, -1):
		var projectile: Dictionary = projectiles[index]
		projectile.time -= delta
		var node: MeshInstance3D = projectile.node
		if projectile.time <= 0.0 or not is_instance_valid(node):
			if is_instance_valid(node):
				node.queue_free()
			projectiles.remove_at(index)
			continue
		var previous := node.position
		projectile.velocity.y -= 18.0 * delta
		node.position += projectile.velocity * delta
		var query := PhysicsRayQueryParameters3D.create(previous, node.position)
		if is_instance_valid(player):
			query.exclude = [player.get_rid()]
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if node.position.y <= 0.12 or not hit.is_empty():
			_detonate_grenade(str(projectile.kind), node.position)
			node.queue_free()
			projectiles.remove_at(index)

func _detonate_grenade(kind: String, position: Vector3) -> void:
	match kind:
		"he":
			_play_sfx("explosion")
			for _i in range(12):
				_add_spark(position + Vector3(randf_range(-1.2, 1.2), randf_range(0.0, 1.2), randf_range(-1.2, 1.2)))
			for bot in allies + enemies:
				if not bot.alive or bot.side == player_team:
					continue
				var distance := _flat_distance(bot.body.global_position, position)
				if distance < 6.5:
					_damage_bot(bot, int(140.0 * (1.0 - distance / 6.5)), "player")
			if player_health > 0 and _flat_distance(player.global_position, position) < 4.0:
				_damage_player(30)
		"flash":
			_play_sfx("bomb_arm")
			for bot in allies + enemies:
				if bot.alive and bot.side != player_team and _flat_distance(bot.body.global_position, position) < 13.0:
					bot.flash_timer = 3.5
			_add_spark(position + Vector3(0, 0.6, 0))
		"smoke":
			_play_sfx("ui")
			_add_smoke_zone(position)
		_:
			pass

func _add_smoke_zone(position: Vector3) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 4.5
	mesh.height = 9.0
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = position + Vector3(0, 1.4, 0)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.72, 0.75, 0.78, 0.5)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	node.material_override = material
	add_child(node)
	smoke_zones.append({"node": node, "position": position, "time": 14.0, "radius": 4.5})

func _update_smoke_zones(delta: float) -> void:
	for index in range(smoke_zones.size() - 1, -1, -1):
		var zone: Dictionary = smoke_zones[index]
		zone.time -= delta
		var node: MeshInstance3D = zone.node
		if zone.time <= 0.0 or not is_instance_valid(node):
			if is_instance_valid(node):
				node.queue_free()
			smoke_zones.remove_at(index)
			continue
		var fade := clampf(zone.time / 2.0, 0.0, 1.0)
		var material := node.material_override as StandardMaterial3D
		if material:
			material.albedo_color.a = 0.5 * fade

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
	add_child(tracer)
	tracer.look_at(finish, Vector3.UP)
	tracer.rotate_object_local(Vector3.RIGHT, PI / 2.0)
	tracers.append({"node": tracer, "time": 0.09})

func _update_tracers(delta: float) -> void:
	for index in range(tracers.size() - 1, -1, -1):
		tracers[index].time -= delta
		if tracers[index].time <= 0.0:
			tracers[index].node.queue_free()
			tracers.remove_at(index)

func _end_round(won: bool) -> void:
	if game_over:
		return
	_reset_mobile_touches()
	game_over = true
	buy_open = false
	shop_layer.visible = false
	if won:
		money += 3250
		if player_team == "T":
			score_t += 1
		else:
			score_ct += 1
		status_message = "РАУНД ВЫИГРАН"
	else:
		money += 1400
		if player_team == "T":
			score_ct += 1
		else:
			score_t += 1
		status_message = "РАУНД ПРОИГРАН"
	if score_t >= MATCH_TARGET:
		match_winner = "T"
	elif score_ct >= MATCH_TARGET:
		match_winner = "CT"
	_show_result_screen(won)
	_update_cursor_mode()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		if event.device >= 0:
			live_device_kind = "controller"
			live_device_name = _pad_device_name(event.device)
	elif event is InputEventKey or event is InputEventMouseButton or event is InputEventMouseMotion:
		if not _is_touch_platform():
			live_device_kind = "keyboard"
			live_device_name = "КЛАВИАТУРА + МЫШЬ"
	if menu_open:
		if bot_team_buttons.visible and event is InputEventKey and event.pressed:
			if event.keycode == KEY_1:
				_select_team("T")
			elif event.keycode == KEY_2:
				_select_team("CT")
		return
	if buy_open:
		if event is InputEventKey and event.pressed:
			if event.keycode == KEY_ESCAPE or event.keycode == KEY_B:
				_close_shop()
		return
	if pause_open:
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
			_close_pause()
		elif event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START:
			_close_pause()
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_apply_look(event.relative)
	elif event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_X:
				_reload()
			JOY_BUTTON_Y:
				_toggle_shop()
			JOY_BUTTON_LEFT_SHOULDER:
				_cycle_weapon(-1)
			JOY_BUTTON_RIGHT_SHOULDER:
				_cycle_weapon(1)
			JOY_BUTTON_START:
				if game_over:
					_next_round()
				else:
					_open_pause()
			JOY_BUTTON_RIGHT_STICK:
				mobile_jump_queued = true
			JOY_BUTTON_DPAD_RIGHT:
				_throw_grenade()
			JOY_BUTTON_DPAD_LEFT:
				_cycle_grenade_type()
			JOY_BUTTON_DPAD_DOWN:
				if player_health <= 0 and not game_over:
					spectate_index += 1
	elif event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE and game_over:
			_return_to_menu()
		elif event.keycode == KEY_ESCAPE:
			_open_pause()
		elif event.keycode == KEY_ENTER and game_over:
			_next_round()
		elif event.keycode >= KEY_1 and event.keycode <= KEY_5 and not game_over:
			_equip_weapon_index(event.keycode - KEY_1)
		elif event.keycode == KEY_G and not game_over:
			_throw_grenade()
		elif event.keycode == KEY_T and not game_over:
			_cycle_grenade_type()
		elif event.keycode == KEY_Q and player_health <= 0 and not game_over:
			spectate_index -= 1
		elif event.keycode == KEY_E and player_health <= 0 and not game_over:
			spectate_index += 1
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			ads_held = event.pressed
		elif event.pressed:
			if event.button_index == MOUSE_BUTTON_WHEEL_UP:
				if player_health <= 0 and not game_over:
					spectate_index -= 1
				else:
					_cycle_weapon(-1)
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				if player_health <= 0 and not game_over:
					spectate_index += 1
				else:
					_cycle_weapon(1)
			elif Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not game_over:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _exit_tree() -> void:
	for player_node in sfx_players:
		player_node.stop()
		player_node.stream = null
	if network_peer.get_ready_state() != WebSocketPeer.STATE_CLOSED:
		network_peer.close()

func _input(event: InputEvent) -> void:
	if not _is_touch_platform() or menu_open or game_over or buy_open or pause_open:
		return
	_handle_mobile_touch(event, get_viewport().get_visible_rect().size)

func _handle_mobile_touch(event: InputEvent, viewport_size: Vector2) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			for entry in mobile_buttons:
				if _mobile_button_screen_rect(entry, viewport_size).has_point(event.position):
					mobile_ui_touch = event.index
					mobile_ui_button = entry.button
					return
			if _is_mobile_fire_position(event.position, viewport_size) and mobile_fire_touch == -1:
				mobile_fire_touch = event.index
				_shoot()
			elif event.position.x < viewport_size.x * 0.2 and event.position.y < viewport_size.y * 0.2 and mobile_shop_touch == -1:
				mobile_shop_touch = event.index
			elif event.position.x < viewport_size.x * 0.5 and mobile_move_touch == -1:
				mobile_move_touch = event.index
				mobile_move_origin = event.position
				mobile_move = Vector2.ZERO
				touch_overlay.show_move(mobile_move_origin, Vector2.ZERO)
			elif event.position.x >= viewport_size.x * 0.5 and mobile_look_touch == -1:
				mobile_look_touch = event.index
				mobile_look_origin = event.position
				mobile_look_position = event.position
				mobile_look_distance = 0.0
				mobile_look_time = 0.0
				mobile_objective_hold = false
				touch_overlay.show_look(mobile_look_origin, Vector2.ZERO)
		else:
			if event.index == mobile_ui_touch:
				mobile_ui_touch = -1
				mobile_ui_button = null
			if event.index == mobile_fire_touch:
				mobile_fire_touch = -1
			elif event.index == mobile_shop_touch:
				mobile_shop_touch = -1
				_toggle_shop()
			elif event.index == mobile_move_touch:
				mobile_move_touch = -1
				mobile_move = Vector2.ZERO
				touch_overlay.hide_move()
			if event.index == mobile_look_touch:
				if not mobile_objective_hold and mobile_look_distance < 18.0 and mobile_look_time < 0.55:
					_shoot()
				mobile_look_touch = -1
				mobile_objective_hold = false
				touch_overlay.hide_look()
	elif event is InputEventScreenDrag:
		if event.index == mobile_move_touch:
			var offset: Vector2 = event.position - mobile_move_origin
			mobile_move = (offset / _mobile_stick_radius(viewport_size)).limit_length(1.0)
			touch_overlay.show_move(mobile_move_origin, offset)
		elif event.index == mobile_look_touch:
			mobile_look_position = event.position
			mobile_look_distance += event.relative.length()
			if mobile_look_distance >= 18.0:
				mobile_objective_hold = false
			touch_overlay.show_look(mobile_look_origin, mobile_look_position - mobile_look_origin)
			_apply_look(event.relative)

func _mobile_button_screen_rect(entry: Dictionary, viewport_size: Vector2) -> Rect2:
	var offsets: Rect2 = entry.offsets
	var preset: int = entry.preset
	var right_anchor := preset == Control.PRESET_TOP_RIGHT or preset == Control.PRESET_BOTTOM_RIGHT
	var bottom_anchor := preset == Control.PRESET_BOTTOM_RIGHT or preset == Control.PRESET_BOTTOM_LEFT
	var begin := Vector2(
		viewport_size.x + offsets.position.x if right_anchor else offsets.position.x,
		viewport_size.y + offsets.position.y if bottom_anchor else offsets.position.y
	)
	var end := Vector2(
		viewport_size.x + offsets.end.x if right_anchor else offsets.end.x,
		viewport_size.y + offsets.end.y if bottom_anchor else offsets.end.y
	)
	return Rect2(begin, end - begin)

func _mobile_stick_radius(viewport_size: Vector2) -> float:
	return maxf(minf(viewport_size.x, viewport_size.y) * 0.11, 48.0)

func _is_mobile_fire_position(position: Vector2, viewport_size: Vector2) -> bool:
	return position.x >= viewport_size.x - 158.0 and position.y >= viewport_size.y - 158.0

func _reset_mobile_touches() -> void:
	mobile_move_touch = -1
	mobile_shop_touch = -1
	mobile_fire_touch = -1
	mobile_look_touch = -1
	mobile_ui_touch = -1
	mobile_ui_button = null
	mobile_move = Vector2.ZERO
	mobile_objective_hold = false
	mobile_jump_queued = false
	if is_instance_valid(touch_overlay):
		touch_overlay.clear_sticks()

func _apply_look(relative: Vector2) -> void:
	player_yaw -= relative.x * 0.0025
	player_pitch = clampf(player_pitch - relative.y * 0.0025, -1.35, 1.35)
	player.rotation.y = player_yaw
	camera.rotation.x = player_pitch

func _update_hud() -> void:
	if menu_open:
		if is_instance_valid(scoreboard_panel):
			scoreboard_panel.visible = false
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
	var shown_kind := device_kind
	var shown_name := device_name
	if _is_touch_platform():
		shown_kind = "touch"
		shown_name = "СЕНСОРНЫЙ ЭКРАН"
	elif live_device_kind != "":
		shown_kind = live_device_kind
		shown_name = live_device_name
	hud_label.text = "%s  СЧЁТ %d:%d  РАУНД %02d  %s\n%s  HP %03d   БРОНЯ %03d     ПАТРОНЫ %02d / %02d     $%04d\n%s  ГРАНАТА: %s ×%d     УСТРОЙСТВО: %s" % [
		TEAM_NAMES[player_team], score_t, score_ct, round_number, clock,
		WEAPONS[current_weapon].name, player_health, armor, ammo, reserve_ammo, money,
		team_count, GRENADE_TYPES[grenade_type].name, int(grenade_counts.get(grenade_type, 0)), shown_name
	]
	if player_health <= 0 and not game_over:
		center_label.text = "ВЫ УСТРАНЫ • НАБЛЮДЕНИЕ: %s • Q/E — смена цели" % (spectate_name if spectate_name != "" else "—")
	else:
		center_label.text = status_message if message_timer > 0.0 or game_over or player_health <= 0 else ""
	if is_instance_valid(crosshair):
		crosshair.visible = player_health > 0 and not buy_open and not game_over
		crosshair.text = "✕" if hitmarker_timer > 0.0 else "+"
		crosshair.add_theme_color_override("font_color", Color("#ff5f4a") if hitmarker_timer > 0.0 else Color(0.96, 0.97, 0.95, 0.9))
	if is_instance_valid(scope_frame):
		scope_frame.visible = current_weapon == "sniper" and ads_active and player_health > 0 and not buy_open and not game_over
	match shown_kind:
		"controller":
			controls_label.text = "%s   ЛСТИК — движение   ПРАВЫЙ СТИК — обзор   RT — огонь   LT — прицел   RB/LB — оружие   X — перезарядка   Y — магазин   A — прыжок   B — действие   D-PAD ←/→ — граната   START — дальше" % shown_name
		"touch":
			controls_label.text = "СЕНСОРНОЕ УПРАВЛЕНИЕ   ЛЕВЫЙ СТИК — движение   ПРАВЫЙ СТИК — обзор   КНОПКИ СПРАВА — огонь, перезарядка, действие, прыжок, оружие, граната"
		_:
			controls_label.text = "WASD — движение   мышь — обзор   ЛКМ — огонь   ПКМ — прицел   R — перезарядка   B — магазин   G — граната   T — тип   E — цель   ПРОБЕЛ — прыжок   1-5 — оружие   TAB — счёт"
	if is_instance_valid(hud_menu_button):
		hud_menu_button.visible = not menu_open and not game_over and not buy_open
	if is_instance_valid(scoreboard_panel):
		scoreboard_panel.visible = scoreboard_visible and not menu_open and not buy_open
		if scoreboard_panel.visible:
			var lines: Array[String] = [
				"ТАБЛИЦА СЧЁТА",
				"",
				"%s  %d : %d  %s   (матч до %d)" % [TEAM_NAMES["T"], score_t, score_ct, TEAM_NAMES["CT"], MATCH_TARGET],
				"",
				"ВЫ (%s)    Убийства: %d    Смерти: %d    $%d" % [TEAM_NAMES[player_team], player_kills, player_deaths, money],
			]
			for bot in allies:
				lines.append("  союзник %-12s У:%d С:%d" % [bot.label, bot.kills, bot.deaths])
			for bot in enemies:
				lines.append("  враг    %-12s У:%d С:%d" % [bot.label, bot.kills, bot.deaths])
			scoreboard_label.text = "\n".join(lines)
	if mission_type == "capture" and game_mode == "bots":
		center_label.text += "\nЗАХВАТ ТОЧКИ B: %d%%" % int(capture_progress)
	elif objective_progress > 0.0:
		center_label.text += "\nПРОГРЕСС: %d%%" % int(minf(objective_progress / (5.0 if player_team == "CT" else 3.0), 1.0) * 100.0)

