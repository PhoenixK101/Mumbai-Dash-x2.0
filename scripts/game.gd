extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const SEGMENT_LENGTH: float = 40.0
const KEEP_AHEAD: int = 5
const KEEP_BEHIND: int = 2

var player: RunnerPlayer
var camera: Camera3D
var world_root: Node3D
var hud_label: Label
var message_label: Label
var restart_button: Button
var main_menu_button: Button
var achievement_label: Label
var achievement_timer: float = 0.0
var unlocked_achievements: Array[String] = []
var segments: Dictionary = {}
var next_segment_index: int = -2
var distance_m: float = 0.0
var coins: int = 0
var score: int = 0
var high_score: int = 0
var lifetime_coins: int = 0
var game_over: bool = false
var active_segment_index: int = -999
var tutorial_time_left: float = 7.0
var season_name: String = "Mumbai season"
var game_started: bool = false
var game_paused: bool = false
var menu_layer: CanvasLayer
var title_shade: ColorRect
var title_center: CenterContainer
var pause_panel: PanelContainer
var menu_stack: VBoxContainer
var runner_name_label: Label
var challenge_label: Label
var settings_panel: PanelContainer
var achievements_panel: PanelContainer
var selected_runner: int = 0
var run_time: float = 0.0
var challenge_distance_done: bool = false
var challenge_coin_done: bool = false
var challenge_time_done: bool = false
var settings_master_volume: float = 0.8
var settings_camera_fov: float = 60.0
var total_runs: int = 0
var total_distance_m: float = 0.0
var best_coin_run: int = 0
var run_best_distance: float = 0.0
var powerup_status_label: Label
var career_label: Label
var touch_controls: Array[Control] = []
var sfx_player: AudioStreamPlayer
var sfx_streams: Dictionary = {}

func _ready() -> void:
	_load_progress()
	_setup_world()
	_setup_audio()
	_setup_player()
	_setup_camera()
	_setup_hud()
	_setup_input()
	_setup_title_menu()
	_set_master_volume(settings_master_volume)
	player.set_runner_style(selected_runner)
	for index in range(-2, 5):
		_create_segment(index)
	next_segment_index = 5

func _process(delta: float) -> void:
	if player == null:
		return
	if not game_started or game_paused:
		return
	if not game_over:
		distance_m = maxf(distance_m, -player.global_position.z)
		player.run_speed = minf(12.0 + distance_m / 320.0, 18.0)
		score = int(distance_m) + coins * 10
		if tutorial_time_left > 0.0:
			tutorial_time_left -= delta
			if tutorial_time_left <= 0.0:
				message_label.visible = false
		if achievement_timer > 0.0:
			achievement_timer -= delta
			if achievement_timer <= 0.0 and achievement_label != null:
				achievement_label.visible = false
		run_time += delta
		run_best_distance = maxf(run_best_distance, distance_m)
		_update_challenges()
		_check_achievements()
		_update_hud()
		_maintain_segments()
		_update_camera(delta)
		_update_powerup_status()

func _unhandled_input(event: InputEvent) -> void:
	# Ignore operating-system key-repeat events; one press should cause one lane change.
	if event is InputEventKey and event.echo:
		return
	if event.is_action_pressed("ui_cancel") and game_started and not game_over:
		_toggle_pause()
		return
	if not game_started or game_paused:
		return
	if game_over:
		if event.is_action_pressed("ui_accept"):
			get_tree().reload_current_scene()
		return
	if event.is_action_pressed("move_left"):
		player.move_left()
	elif event.is_action_pressed("move_right"):
		player.move_right()
	elif event.is_action_pressed("jump"):
		player.jump()
	elif event.is_action_pressed("slide"):
		player.slide()

func _setup_world() -> void:
	world_root = Node3D.new()
	world_root.name = "World"
	add_child(world_root)

	var month := int(Time.get_date_dict_from_system().get("month", 1))
	season_name = _season_for_month(month)
	var world_environment := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.68, 0.79, 0.84) if season_name == "Monsoon" else Color(0.93, 0.61, 0.43)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.72, 0.79, 0.84) if season_name == "Monsoon" else Color(1.0, 0.78, 0.62)
	environment.ambient_light_energy = 0.8
	world_environment.environment = environment
	add_child(world_environment)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -25.0, 0.0)
	sun.light_energy = 0.82 if season_name == "Monsoon" else 1.1
	sun.shadow_enabled = true
	add_child(sun)

func _season_for_month(month: int) -> String:
	if month == 6 or month == 7 or month == 8 or month == 9:
		return "Monsoon"
	if month == 3 or month == 4 or month == 5:
		return "Summer"
	if month == 10:
		return "Post-monsoon"
	return "Winter"

func _setup_audio() -> void:
	sfx_player = AudioStreamPlayer.new()
	sfx_player.name = "SoundEffects"
	sfx_player.bus = "Master"
	add_child(sfx_player)
	sfx_streams["coin"] = _make_tone(980.0, 0.12, 0.24, 1480.0)
	sfx_streams["powerup"] = _make_tone(460.0, 0.24, 0.26, 1120.0)
	sfx_streams["achievement"] = _make_tone(660.0, 0.30, 0.22, 1320.0)
	sfx_streams["crash"] = _make_noise_burst(0.28, 0.30)

func _make_tone(start_frequency: float, duration: float, amplitude: float, end_frequency: float) -> AudioStreamWAV:
	const SAMPLE_RATE := 22050
	var sample_count := maxi(1, int(SAMPLE_RATE * duration))
	var samples := PackedByteArray()
	samples.resize(sample_count * 2)
	var phase := 0.0
	for index in range(sample_count):
		var progress := float(index) / float(sample_count)
		var frequency := lerpf(start_frequency, end_frequency, progress)
		phase += TAU * frequency / float(SAMPLE_RATE)
		var fade_in := minf(1.0, progress * 28.0)
		var envelope := fade_in * pow(1.0 - progress, 1.8)
		var sample_value := sin(phase) * amplitude * envelope
		samples.encode_s16(index * 2, int(clampf(sample_value, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = samples
	return stream

func _make_noise_burst(duration: float, amplitude: float) -> AudioStreamWAV:
	const SAMPLE_RATE := 22050
	var sample_count := maxi(1, int(SAMPLE_RATE * duration))
	var samples := PackedByteArray()
	samples.resize(sample_count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 82471
	var phase := 0.0
	for index in range(sample_count):
		var progress := float(index) / float(sample_count)
		var frequency := lerpf(170.0, 55.0, progress)
		phase += TAU * frequency / float(SAMPLE_RATE)
		var envelope := pow(1.0 - progress, 2.2)
		var low_tone := sin(phase) * 0.65
		var soft_noise := rng.randf_range(-1.0, 1.0) * 0.18
		var sample_value := (low_tone + soft_noise) * amplitude * envelope
		samples.encode_s16(index * 2, int(clampf(sample_value, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = samples
	return stream

func _play_sfx(effect_name: String) -> void:
	if sfx_player == null or not sfx_streams.has(effect_name):
		return
	sfx_player.stream = sfx_streams[effect_name]
	sfx_player.play()

func _setup_player() -> void:
	player = PLAYER_SCRIPT.new()
	player.name = "Player"
	player.position = Vector3(0.0, 1.0, -3.0)
	player.hit_obstacle.connect(_on_player_hit)
	add_child(player)
	player.is_active = false

func _setup_camera() -> void:
	camera = Camera3D.new()
	camera.name = "FollowCamera"
	camera.position = Vector3(0.0, 3.5, 4.8)
	camera.fov = settings_camera_fov
	camera.rotation_degrees = Vector3(-17.0, 0.0, 0.0)
	camera.current = true
	add_child(camera)

func _setup_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	hud_label = Label.new()
	hud_label.position = Vector2(24, 20)
	hud_label.add_theme_font_size_override("font_size", 22)
	layer.add_child(hud_label)

	achievement_label = Label.new()
	achievement_label.anchor_left = 1.0
	achievement_label.anchor_right = 1.0
	achievement_label.offset_left = -340.0
	achievement_label.offset_right = -24.0
	achievement_label.offset_top = 22.0
	achievement_label.offset_bottom = 62.0
	achievement_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	achievement_label.add_theme_font_size_override("font_size", 18)
	achievement_label.visible = false
	layer.add_child(achievement_label)

	message_label = Label.new()
	message_label.anchor_left = 0.5
	message_label.anchor_top = 0.38
	message_label.anchor_right = 0.5
	message_label.anchor_bottom = 0.62
	message_label.offset_left = -250
	message_label.offset_right = 250
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message_label.add_theme_font_size_override("font_size", 30)
	message_label.text = "A / D or arrows: lanes    SPACE: jump    S: slide"
	layer.add_child(message_label)

	powerup_status_label = Label.new()
	powerup_status_label.position = Vector2(24, 54)
	powerup_status_label.add_theme_font_size_override("font_size", 16)
	powerup_status_label.visible = false
	layer.add_child(powerup_status_label)

	restart_button = Button.new()
	restart_button.text = "RUN AGAIN"
	restart_button.anchor_left = 0.5
	restart_button.anchor_right = 0.5
	restart_button.anchor_top = 0.5
	restart_button.anchor_bottom = 0.5
	restart_button.offset_left = -105.0
	restart_button.offset_right = 105.0
	restart_button.offset_top = 92.0
	restart_button.offset_bottom = 148.0
	restart_button.visible = false
	restart_button.pressed.connect(_restart_run)
	layer.add_child(restart_button)

	main_menu_button = Button.new()
	main_menu_button.text = "MAIN MENU"
	main_menu_button.anchor_left = 0.5
	main_menu_button.anchor_right = 0.5
	main_menu_button.anchor_top = 0.5
	main_menu_button.anchor_bottom = 0.5
	main_menu_button.offset_left = -105.0
	main_menu_button.offset_right = 105.0
	main_menu_button.offset_top = 154.0
	main_menu_button.offset_bottom = 206.0
	main_menu_button.visible = false
	main_menu_button.pressed.connect(_return_to_menu)
	layer.add_child(main_menu_button)

	if OS.has_feature("android") or OS.has_feature("ios"):
		_add_touch_button(layer, "LEFT", -296, player.move_left)
		_add_touch_button(layer, "RIGHT", -220, player.move_right)
		_add_touch_button(layer, "JUMP", -144, player.jump)
		_add_touch_button(layer, "SLIDE", -68, player.slide)
		var pause_button := Button.new()
		pause_button.text = "PAUSE"
		pause_button.anchor_left = 1.0
		pause_button.anchor_right = 1.0
		pause_button.offset_left = -112.0
		pause_button.offset_right = -24.0
		pause_button.offset_top = 24.0
		pause_button.offset_bottom = 68.0
		pause_button.pressed.connect(_toggle_pause)
		pause_button.visible = false
		touch_controls.append(pause_button)
		layer.add_child(pause_button)

func _add_touch_button(layer: CanvasLayer, caption: String, x_offset: float, action: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.anchor_left = 1.0
	button.anchor_right = 1.0
	button.anchor_top = 1.0
	button.anchor_bottom = 1.0
	button.offset_left = x_offset
	button.offset_right = x_offset + 68.0
	button.offset_top = -92.0
	button.offset_bottom = -24.0
	button.add_theme_font_size_override("font_size", 16)
	button.modulate = Color(1.0, 1.0, 1.0, 0.88)
	button.visible = false
	button.pressed.connect(action)
	touch_controls.append(button)
	layer.add_child(button)

func _setup_input() -> void:
	_add_key_action("move_left", KEY_A)
	_add_key_action("move_left", KEY_LEFT)
	_add_key_action("move_right", KEY_D)
	_add_key_action("move_right", KEY_RIGHT)
	_add_key_action("jump", KEY_SPACE)
	_add_key_action("jump", KEY_UP)
	_add_key_action("slide", KEY_S)
	_add_key_action("slide", KEY_DOWN)

func _add_key_action(action: String, key: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var event := InputEventKey.new()
	event.physical_keycode = key
	InputMap.action_add_event(action, event)

func _maintain_segments() -> void:
	var player_segment := int(floor(-player.global_position.z / SEGMENT_LENGTH))
	if player_segment != active_segment_index:
		active_segment_index = player_segment
		player.set_lane_count(_lanes_for_segment(player_segment))
	while next_segment_index <= player_segment + KEEP_AHEAD:
		_create_segment(next_segment_index)
		next_segment_index += 1

	var to_remove: Array[int] = []
	for index in segments.keys():
		if int(index) < player_segment - KEEP_BEHIND:
			to_remove.append(int(index))
	for index in to_remove:
		var node: Node = segments[index]
		if is_instance_valid(node):
			node.queue_free()
		segments.erase(index)

func _create_segment(index: int) -> void:
	if segments.has(index):
		return
	var segment := Node3D.new()
	segment.name = "RoadSegment_%d" % index
	segment.position.z = -float(index) * SEGMENT_LENGTH - SEGMENT_LENGTH * 0.5
	world_root.add_child(segment)
	segments[index] = segment

	var lane_count := _lanes_for_segment(index)
	var road_width := _road_width_for_segment(index)
	_add_tapered_road(segment, index)
	if lane_count > 1:
		for lane in range(1, lane_count):
			var x := (float(lane) - float(lane_count) * 0.5) * 3.0
			_add_box(segment, Vector3(0.045, 0.025, SEGMENT_LENGTH - 1.0), Vector3(x, 0.0, 0), Color(0.82, 0.72, 0.57), "LaneMark")
	_add_street_props(segment, road_width, index)
	_add_segment_items(segment, lane_count, index)

func _road_width_for_lane_count(value: int) -> float:
	return float(value) * 3.0 + 1.4

func _road_width_for_segment(index: int) -> float:
	return _road_width_for_lane_count(_lanes_for_segment(index))

func _add_tapered_road(segment: Node3D, index: int) -> void:
	# Adjacent segments share the same edge width, creating a continuous taper.
	var center_width := _road_width_for_segment(index)
	var rear_width := lerpf(_road_width_for_segment(index - 1), center_width, 0.5)
	var forward_width := lerpf(center_width, _road_width_for_segment(index + 1), 0.5)
	var road_color := Color(0.25, 0.28, 0.29) if season_name == "Monsoon" else Color(0.34, 0.25, 0.21)
	var kerb_color := Color(0.88, 0.72, 0.48)
	var sections := 12
	for section in range(sections):
		var t0 := float(section) / float(sections)
		var t1 := float(section + 1) / float(sections)
		var width0 := lerpf(rear_width, forward_width, t0)
		var width1 := lerpf(rear_width, forward_width, t1)
		var section_width := (width0 + width1) * 0.5
		var section_z := SEGMENT_LENGTH * (0.5 - (float(section) + 0.5) / float(sections))
		var section_length := SEGMENT_LENGTH / float(sections) + 0.04
		_add_box(segment, Vector3(section_width, 0.35, section_length), Vector3(0, -0.2, section_z), road_color, "RoadSection")

		var road_body := StaticBody3D.new()
		road_body.name = "RoadCollisionSection"
		var shape_node := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(section_width, 0.35, section_length)
		shape_node.shape = shape
		shape_node.position = Vector3(0, -0.2, 0)
		road_body.position = Vector3(0, 0, section_z)
		road_body.add_child(shape_node)
		segment.add_child(road_body)

		for side in [-1.0, 1.0]:
			var kerb_x: float = float(side) * (section_width * 0.5)
			_add_box(segment, Vector3(0.18, 0.08, section_length), Vector3(kerb_x, 0.02, section_z), kerb_color, "KerbSection")

func _lanes_for_segment(index: int) -> int:
	# Keep lane counts stable for several segments, then change at a clear road transition.
	# This avoids constant road-width changes and gives players time to read the route.
	var route_pattern := [3, 3, 3, 2, 2, 3, 4, 4, 3, 5, 4, 3, 2, 1, 2]
	var route_block := posmod(floori(float(index) / 3.0), route_pattern.size())
	return route_pattern[route_block]

func _add_segment_items(segment: Node3D, lane_count: int, index: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = abs(hash("mumbai_dash_segment_%d" % index))
	var previous_hazard_lane := -1
	for row in range(1, 4):
		var local_z := -float(row) * 9.0
		var hazard_lane := -1
		if lane_count > 1:
			hazard_lane = rng.randi_range(0, lane_count - 1)
			if hazard_lane == previous_hazard_lane:
				hazard_lane = (hazard_lane + 1) % lane_count
			previous_hazard_lane = hazard_lane
		for lane in range(lane_count):
			var x := (float(lane) - float(lane_count - 1) * 0.5) * 3.0
			if lane == hazard_lane:
				var obstacle_kind := 3 if rng.randf() < 0.16 else rng.randi_range(0, 2)
				_add_obstacle(segment, Vector3(x, 0.75, local_z), obstacle_kind)
			elif lane_count == 1:
				if rng.randf() < 0.75:
					_add_coin(segment, Vector3(x, 1.15, local_z))
			elif row == 2 and rng.randf() < 0.035:
				_add_powerup(segment, Vector3(x, 1.25, local_z), rng.randi_range(0, 2))
			elif rng.randf() < 0.72:
				_add_coin(segment, Vector3(x, 1.15, local_z))

func _add_obstacle(parent: Node3D, at: Vector3, kind: int) -> void:
	var obstacle := StaticBody3D.new()
	obstacle.name = "StreetObstacle"
	obstacle.add_to_group("hazards")
	var size := Vector3(1.25, 1.5, 0.9)
	var color := Color(0.75, 0.32, 0.12)
	if kind == 1:
		size = Vector3(1.7, 0.8, 0.8)
		color = Color(0.84, 0.68, 0.28)
	elif kind == 2:
		size = Vector3(1.0, 2.0, 0.8)
		color = Color(0.28, 0.38, 0.43)
	elif kind == 3:
		# A simple low-clearance underpass beam: slide beneath it.
		size = Vector3(2.75, 0.42, 0.65)
		at.y = 1.48
		color = Color(0.82, 0.57, 0.18)
	obstacle.position = at
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	shape_node.shape = shape
	obstacle.add_child(shape_node)
	if kind == 3:
		_add_underpass_visual(obstacle, size)
	else:
		var mesh_instance := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = size
		mesh_instance.mesh = mesh
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.9
		mesh_instance.material_override = material
		obstacle.add_child(mesh_instance)
	parent.add_child(obstacle)

func _add_underpass_visual(parent: Node3D, beam_size: Vector3) -> void:
	var beam := MeshInstance3D.new()
	var beam_mesh := BoxMesh.new()
	beam_mesh.size = beam_size
	beam.mesh = beam_mesh
	var beam_material := StandardMaterial3D.new()
	beam_material.albedo_color = Color(0.82, 0.57, 0.18)
	beam_material.roughness = 0.88
	beam.material_override = beam_material
	parent.add_child(beam)
	var support_material := StandardMaterial3D.new()
	support_material.albedo_color = Color(0.35, 0.36, 0.34)
	for side in [-1.0, 1.0]:
		var support := MeshInstance3D.new()
		var support_mesh := BoxMesh.new()
		support_mesh.size = Vector3(0.16, 1.25, 0.22)
		support.mesh = support_mesh
		support.position = Vector3(side * 1.38, -0.85, 0.0)
		support.material_override = support_material
		parent.add_child(support)

func _add_coin(parent: Node3D, at: Vector3) -> void:
	var coin := Area3D.new()
	coin.name = "Coin"
	coin.position = at
	coin.body_entered.connect(_on_coin_body_entered.bind(coin))
	var shape_node := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.65
	shape_node.shape = sphere
	coin.add_child(shape_node)
	var visual := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.32
	cylinder.bottom_radius = 0.32
	cylinder.height = 0.12
	visual.mesh = cylinder
	visual.rotation_degrees.x = 90.0
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.72, 0.12)
	material.metallic = 0.65
	visual.material_override = material
	coin.add_child(visual)
	parent.add_child(coin)

func _add_powerup(parent: Node3D, at: Vector3, kind: int) -> void:
	var pickup := Area3D.new()
	pickup.name = "PowerUp"
	pickup.position = at
	pickup.body_entered.connect(_on_powerup_body_entered.bind(pickup, kind))
	var shape_node := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.72
	shape_node.shape = sphere
	pickup.add_child(shape_node)
	var visual := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.42
	mesh.height = 0.84
	visual.mesh = mesh
	var material := StandardMaterial3D.new()
	if kind == 0:
		material.albedo_color = Color(0.22, 0.72, 0.88)
		pickup.name = "RunningShoes"
	elif kind == 1:
		material.albedo_color = Color(0.95, 0.68, 0.16)
		pickup.name = "SafetyHelmet"
	else:
		material.albedo_color = Color(0.25, 0.62, 0.42)
		pickup.name = "MonsoonGear"
	material.metallic = 0.18
	visual.material_override = material
	pickup.add_child(visual)
	parent.add_child(pickup)

func _on_powerup_body_entered(body: Node3D, pickup: Area3D, kind: int) -> void:
	if body != player or not is_instance_valid(pickup):
		return
	_play_sfx("powerup")
	match kind:
		0:
			player.activate_shoes()
		1:
			player.activate_helmet()
		_:
			player.activate_rain_gear()
	pickup.queue_free()

func _on_coin_body_entered(body: Node3D, coin: Area3D) -> void:
	if body == player and is_instance_valid(coin):
		_play_sfx("coin")
		coins += 1
		lifetime_coins += 1
		coin.queue_free()
		_save_progress()
		_update_hud()

func _add_street_props(segment: Node3D, road_width: float, index: int) -> void:
	var side_x := road_width * 0.5 + 2.4
	var district := posmod(floori(float(index) / 6.0), 4)
	var palettes := [
		[Color(0.68, 0.43, 0.29), Color(0.82, 0.62, 0.42)],
		[Color(0.48, 0.55, 0.53), Color(0.78, 0.70, 0.54)],
		[Color(0.62, 0.48, 0.38), Color(0.72, 0.60, 0.49)],
		[Color(0.48, 0.50, 0.53), Color(0.70, 0.66, 0.58)]
	]
	for side in [-1.0, 1.0]:
		var side_index := 0 if side < 0.0 else 1
		var building_height := 5.2 + float(posmod(index + side_index, 3)) * 1.5
		var building_color: Color = palettes[district][side_index]
		_add_box(segment, Vector3(3.4, building_height, SEGMENT_LENGTH), Vector3(side * side_x, building_height * 0.5 - 0.1, 0), building_color, "StreetBuilding")
		_add_box(segment, Vector3(1.0, 1.1, 0.14), Vector3(side * side_x, 1.55, -8.0), Color(0.12, 0.28, 0.31), "ShopWindow")
		_add_box(segment, Vector3(0.82, 0.92, 0.12), Vector3(side * side_x, 1.55, 3.0), Color(0.15, 0.30, 0.32), "ShopWindow")
		_add_box(segment, Vector3(0.82, 0.92, 0.12), Vector3(side * side_x, 1.55, -16.0), Color(0.15, 0.30, 0.32), "ShopWindow")
		var awning_color := Color(0.72, 0.28, 0.16) if posmod(index + side_index, 2) == 0 else Color(0.18, 0.42, 0.39)
		_add_box(segment, Vector3(0.72, 0.14, 1.45), Vector3(side * (side_x - 1.72), 2.22, -8.0), awning_color, "ShopAwning")
		if posmod(index, 3) == 0:
			_add_box(segment, Vector3(0.85, 0.55, 0.85), Vector3(side * side_x, building_height + 0.22, 11.0), Color(0.42, 0.45, 0.43), "RooftopWaterTank")
		if posmod(index + side_index, 2) == 0:
			_add_box(segment, Vector3(1.7, 0.34, 0.18), Vector3(side * side_x, 2.55, -8.0), Color(0.82, 0.25, 0.12), "LocalShopSign")
			_add_box(segment, Vector3(0.12, 2.4, 0.12), Vector3(side * (road_width * 0.5 + 0.75), 1.2, -15.0), Color(0.22, 0.23, 0.22), "StreetLightPole")
			_add_box(segment, Vector3(0.75, 0.12, 0.22), Vector3(side * (road_width * 0.5 + 0.75), 2.38, -15.0), Color(0.92, 0.82, 0.58), "StreetLight")
		else:
			_add_box(segment, Vector3(0.55, 1.4, 0.55), Vector3(side * (road_width * 0.5 + 1.2), 0.7, -15.0), Color(0.20, 0.39, 0.25), "RoadsidePlanter")
			_add_box(segment, Vector3(0.9, 0.18, 0.9), Vector3(side * (road_width * 0.5 + 1.2), 1.42, -15.0), Color(0.16, 0.34, 0.20), "RoadsideTreeCanopy")

	# Four repeating Mumbai-inspired streetscape zones, each lasting several segments.
	var zone := posmod(floori(float(index) / 6.0), 4)
	if zone == 1:
		# Railway-side stretch: platform edge markings and station-side structures.
		for side in [-1.0, 1.0]:
			_add_box(segment, Vector3(0.22, 0.12, SEGMENT_LENGTH), Vector3(side * (road_width * 0.5 + 0.28), 0.08, 0), Color(0.88, 0.72, 0.28), "PlatformEdge")
			_add_box(segment, Vector3(1.2, 1.0, 0.16), Vector3(side * side_x, 3.0, -13.0), Color(0.13, 0.38, 0.36), "StationSign")
		_add_local_train_carriage(segment, road_width)
	elif zone == 2:
		# Flyover stretch: concrete guard rails and support columns.
		for side in [-1.0, 1.0]:
			_add_box(segment, Vector3(0.3, 0.9, SEGMENT_LENGTH), Vector3(side * (road_width * 0.5 + 0.25), 0.42, 0), Color(0.52, 0.53, 0.51), "FlyoverGuardRail")
			for pillar_z in [-14.0, 14.0]:
				_add_box(segment, Vector3(0.65, 3.8, 0.65), Vector3(side * (road_width * 0.5 + 2.0), -2.0, pillar_z), Color(0.48, 0.49, 0.47), "FlyoverPillar")
	elif zone == 3:
		# Coastal stretch: low sea-facing parapets and distant blue backdrop panels.
		for side in [-1.0, 1.0]:
			_add_box(segment, Vector3(0.25, 0.8, SEGMENT_LENGTH), Vector3(side * (road_width * 0.5 + 0.35), 0.35, 0), Color(0.76, 0.72, 0.61), "CoastalParapet")
			_add_box(segment, Vector3(2.0, 4.0, SEGMENT_LENGTH), Vector3(side * (road_width * 0.5 + 5.0), 1.0, 0), Color(0.34, 0.58, 0.68), "SeaBackdrop")

func _add_local_train_carriage(segment: Node3D, road_width: float) -> void:
	# A Mumbai suburban-train-inspired carriage running alongside the road.
	var train_x := road_width * 0.5 + 6.2
	_add_box(segment, Vector3(2.7, 2.7, SEGMENT_LENGTH + 0.2), Vector3(train_x, 1.75, 0.0), Color(0.57, 0.64, 0.66), "LocalTrainCarriage")
	_add_box(segment, Vector3(0.08, 0.18, SEGMENT_LENGTH - 0.4), Vector3(train_x - 1.38, 0.92, 0.0), Color(0.43, 0.16, 0.20), "TrainLowerStripe")
	_add_box(segment, Vector3(0.08, 0.12, SEGMENT_LENGTH - 0.4), Vector3(train_x - 1.38, 2.82, 0.0), Color(0.78, 0.82, 0.80), "TrainUpperTrim")
	for window_index in range(6):
		var window_z := -16.0 + float(window_index) * 6.4
		_add_box(segment, Vector3(0.07, 0.78, 1.72), Vector3(train_x - 1.39, 2.12, window_z), Color(0.10, 0.19, 0.24), "TrainWindow")
	for door_z in [-9.0, 10.0]:
		_add_box(segment, Vector3(0.075, 1.55, 1.05), Vector3(train_x - 1.40, 1.65, door_z), Color(0.42, 0.49, 0.51), "TrainDoor")
	for rail_offset in [-0.78, 0.78]:
		_add_box(segment, Vector3(0.12, 0.12, SEGMENT_LENGTH), Vector3(train_x + rail_offset, 0.08, 0.0), Color(0.28, 0.30, 0.31), "TrainRail")
	for sleeper_index in range(15):
		var sleeper_z := -18.0 + float(sleeper_index) * 2.55
		_add_box(segment, Vector3(2.15, 0.10, 0.24), Vector3(train_x, 0.015, sleeper_z), Color(0.32, 0.25, 0.20), "TrackSleeper")
	for bogie_z in [-13.0, 13.0]:
		_add_box(segment, Vector3(2.35, 0.28, 2.6), Vector3(train_x, 0.38, bogie_z), Color(0.20, 0.22, 0.23), "TrainBogie")

func _add_box(parent: Node3D, size: Vector3, at: Vector3, color: Color, node_name: String) -> void:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.position = at
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	instance.material_override = material
	parent.add_child(instance)

func _restart_run() -> void:
	get_tree().reload_current_scene()

func _return_to_menu() -> void:
	get_tree().reload_current_scene()

func _update_camera(delta: float) -> void:
	# Closer, narrower follow camera, kept centered on the road to avoid sideways camera sway.
	var follow_weight := 1.0 - exp(-5.5 * delta)
	var target := Vector3(
		0.0,
		player.global_position.y + 3.5,
		player.global_position.z + 4.8
	)
	camera.global_position = camera.global_position.lerp(target, follow_weight)
	camera.look_at(Vector3(0.0, player.global_position.y + 0.9, player.global_position.z - 4.0), Vector3.UP)

func _check_achievements() -> void:
	if total_runs >= 1:
		_unlock_achievement("first_run", "Achievement unlocked: First Run")
	if lifetime_coins >= 100:
		_unlock_achievement("century_coins", "Achievement unlocked: 100 Lifetime Coins")
	if distance_m >= 100.0:
		_unlock_achievement("first_100", "Achievement unlocked: First 100m")
	if distance_m >= 500.0:
		_unlock_achievement("street_explorer", "Achievement unlocked: Street Explorer")
	if distance_m >= 1000.0:
		_unlock_achievement("distance_runner", "Achievement unlocked: Distance Runner")
	if coins >= 25:
		_unlock_achievement("coin_collector", "Achievement unlocked: Coin Collector")
	if posmod(floori(float(active_segment_index) / 6.0), 4) == 1 and distance_m >= 250.0:
		_unlock_achievement("railway_explorer", "Achievement unlocked: Railway Explorer")
	if season_name == "Monsoon" and distance_m >= 250.0:
		_unlock_achievement("monsoon_runner", "Achievement unlocked: Monsoon Runner")
	if season_name == "Winter" and distance_m >= 250.0:
		_unlock_achievement("winter_runner", "Achievement unlocked: Winter Runner")
	if season_name == "Summer" and distance_m >= 250.0:
		_unlock_achievement("summer_runner", "Achievement unlocked: Summer Runner")
	if season_name == "Post-monsoon" and distance_m >= 250.0:
		_unlock_achievement("post_monsoon_runner", "Achievement unlocked: Post-monsoon Explorer")

func _unlock_achievement(achievement_id: String, display_text: String) -> void:
	if unlocked_achievements.has(achievement_id):
		return
	_play_sfx("achievement")
	unlocked_achievements.append(achievement_id)
	if achievement_label != null:
		achievement_label.text = display_text
		achievement_label.visible = true
		achievement_timer = 3.5
	_save_progress()

func _load_progress() -> void:
	var save_data := ConfigFile.new()
	var load_error := save_data.load("user://mumbai_dash.cfg")
	if load_error != OK:
		settings_camera_fov = 60.0
		return

	high_score = maxi(0, int(save_data.get_value("progress", "high_score", 0)))
	selected_runner = clampi(int(save_data.get_value("progress", "selected_runner", 0)), 0, 3)
	settings_master_volume = clampf(float(save_data.get_value("settings", "master_volume", 0.8)), 0.0, 1.0)
	settings_camera_fov = clampf(float(save_data.get_value("settings", "camera_fov", 60.0)), 50.0, 68.0)
	lifetime_coins = maxi(0, int(save_data.get_value("progress", "lifetime_coins", 0)))
	total_runs = maxi(0, int(save_data.get_value("stats", "total_runs", 0)))
	total_distance_m = maxf(0.0, float(save_data.get_value("stats", "total_distance_m", 0.0)))
	best_coin_run = maxi(0, int(save_data.get_value("stats", "best_coin_run", 0)))
	var saved_achievements: Variant = save_data.get_value("progress", "achievements", [])
	if saved_achievements is Array:
		for achievement_id in saved_achievements:
			var safe_id := str(achievement_id)
			if not unlocked_achievements.has(safe_id):
				unlocked_achievements.append(safe_id)

func _save_progress() -> void:
	var save_data := ConfigFile.new()
	save_data.set_value("progress", "high_score", high_score)
	save_data.set_value("progress", "selected_runner", selected_runner)
	save_data.set_value("progress", "lifetime_coins", lifetime_coins)
	save_data.set_value("progress", "achievements", unlocked_achievements)
	save_data.set_value("settings", "master_volume", settings_master_volume)
	save_data.set_value("settings", "camera_fov", settings_camera_fov)
	save_data.set_value("stats", "total_runs", total_runs)
	save_data.set_value("stats", "total_distance_m", total_distance_m)
	save_data.set_value("stats", "best_coin_run", best_coin_run)
	var save_error := save_data.save("user://mumbai_dash.cfg")
	if save_error != OK:
		push_warning("Mumbai Dash could not save progress. Error: %s" % save_error)

func _career_stats_text() -> String:
	return "CAREER  •  RUNS %d  •  TOTAL DISTANCE %dm\nLIFETIME COINS %d  •  BEST COINS IN A RUN %d\nACHIEVEMENTS %d/11" % [total_runs, int(total_distance_m), lifetime_coins, best_coin_run, unlocked_achievements.size()]

func _update_hud() -> void:
	if hud_label == null:
		return
	var current_speed := int(round(player.run_speed * (1.4 if player.speed_boost_timer > 0.0 else 1.0)))
	hud_label.text = "MUMBAI DASH  •  %s\nDISTANCE %dm   COINS %d   SCORE %d   BEST %d   SPEED %d" % [season_name.to_upper(), int(distance_m), coins, score, high_score, current_speed]

func _on_player_hit() -> void:
	if game_over:
		return
	_play_sfx("crash")
	game_over = true
	player.is_active = false
	game_paused = false
	total_runs += 1
	total_distance_m += distance_m
	best_coin_run = maxi(best_coin_run, coins)
	high_score = maxi(high_score, score)
	_check_achievements()
	_save_progress()
	message_label.visible = true
	message_label.text = "RUN OVER\nDistance: %dm   Coins: %d   Score: %d\nPersonal best: %d\nCareer: %d runs  •  %dm total  •  %d lifetime coins" % [int(distance_m), coins, score, high_score, total_runs, int(total_distance_m), lifetime_coins]
	if powerup_status_label != null:
		powerup_status_label.visible = false
	if restart_button != null:
		restart_button.visible = true
	if main_menu_button != null:
		main_menu_button.visible = true
	for control in touch_controls:
		control.visible = false


func _setup_title_menu() -> void:
	menu_layer = CanvasLayer.new()
	menu_layer.layer = 10
	add_child(menu_layer)

	title_shade = ColorRect.new()
	title_shade.color = Color(0.035, 0.055, 0.075, 0.94)
	title_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_layer.add_child(title_shade)

	title_center = CenterContainer.new()
	title_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_layer.add_child(title_center)

	var panel := PanelContainer.new()
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	panel.custom_minimum_size = Vector2(minf(420.0, maxf(280.0, viewport_size.x - 32.0)), 0.0)
	title_center.add_child(panel)

	menu_stack = VBoxContainer.new()
	menu_stack.add_theme_constant_override("separation", 14)
	panel.add_child(menu_stack)

	var title := Label.new()
	title.text = "MUMBAI DASH"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 42)
	menu_stack.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "THE CITY IS YOUR RUNWAY"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 15)
	menu_stack.add_child(subtitle)

	var details := Label.new()
	details.text = "Run through changing Mumbai streets.\nDodge, jump, slide and collect coins."
	details.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	details.add_theme_font_size_override("font_size", 17)
	menu_stack.add_child(details)

	runner_name_label = Label.new()
	runner_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	runner_name_label.add_theme_font_size_override("font_size", 17)
	menu_stack.add_child(runner_name_label)
	_update_runner_label()

	var runner_button := Button.new()
	runner_button.text = "CHANGE RUNNER"
	runner_button.pressed.connect(_cycle_runner)
	menu_stack.add_child(runner_button)

	var start_button := Button.new()
	start_button.text = "START RUN"
	start_button.custom_minimum_size = Vector2(0, 54)
	start_button.add_theme_font_size_override("font_size", 22)
	start_button.pressed.connect(_start_run)
	menu_stack.add_child(start_button)

	var achievements_button := Button.new()
	achievements_button.text = "ACHIEVEMENTS"
	achievements_button.pressed.connect(_show_achievements)
	menu_stack.add_child(achievements_button)

	var settings_button := Button.new()
	settings_button.text = "SETTINGS"
	settings_button.pressed.connect(_show_settings)
	menu_stack.add_child(settings_button)

	challenge_label = Label.new()
	challenge_label.text = "CHALLENGES  •  300m run  •  15 coins  •  60 seconds"
	challenge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	challenge_label.add_theme_font_size_override("font_size", 13)
	menu_stack.add_child(challenge_label)

	var controls := Label.new()
	controls.text = "A / D or ← / →  Move     SPACE / ↑  Jump\nS / ↓  Slide     ESC  Pause"
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls.add_theme_font_size_override("font_size", 14)
	menu_stack.add_child(controls)

	var record := Label.new()
	record.text = "PERSONAL BEST  %d" % high_score
	record.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	record.add_theme_font_size_override("font_size", 15)
	menu_stack.add_child(record)

	career_label = Label.new()
	career_label.text = _career_stats_text()
	career_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	career_label.add_theme_font_size_override("font_size", 13)
	menu_stack.add_child(career_label)

func _start_run() -> void:
	if game_started:
		return
	game_started = true
	game_paused = false
	game_over = false
	player.is_active = true
	if restart_button != null:
		restart_button.visible = false
	if main_menu_button != null:
		main_menu_button.visible = false
	for control in touch_controls:
		control.visible = true
	title_shade.visible = false
	title_center.visible = false
	message_label.visible = true
	message_label.text = "A / D: lanes    SPACE: jump    S: slide"
	tutorial_time_left = 5.0
	_update_hud()

func _toggle_pause() -> void:
	if not game_started or game_over:
		return
	game_paused = not game_paused
	player.is_active = not game_paused
	if game_paused:
		_show_pause_panel()
	elif pause_panel != null:
		pause_panel.visible = false

func _show_pause_panel() -> void:
	if pause_panel == null:
		pause_panel = PanelContainer.new()
		pause_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		var pause_size := Vector2(minf(380.0, maxf(280.0, get_viewport().get_visible_rect().size.x - 32.0)), minf(300.0, maxf(240.0, get_viewport().get_visible_rect().size.y - 32.0)))
		pause_panel.custom_minimum_size = pause_size
		pause_panel.position = -pause_size * 0.5
		menu_layer.add_child(pause_panel)

		var stack := VBoxContainer.new()
		stack.add_theme_constant_override("separation", 12)
		pause_panel.add_child(stack)

		var title := Label.new()
		title.text = "RUN PAUSED"
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_font_size_override("font_size", 30)
		stack.add_child(title)

		var resume_button := Button.new()
		resume_button.text = "RESUME"
		resume_button.custom_minimum_size.y = 48
		resume_button.pressed.connect(_toggle_pause)
		stack.add_child(resume_button)

		var restart := Button.new()
		restart.text = "RESTART RUN"
		restart.custom_minimum_size.y = 48
		restart.pressed.connect(_restart_run)
		stack.add_child(restart)

		var main_menu := Button.new()
		main_menu.text = "MAIN MENU"
		main_menu.custom_minimum_size.y = 48
		main_menu.pressed.connect(func(): get_tree().reload_current_scene())
		stack.add_child(main_menu)
	pause_panel.visible = true

func _cycle_runner() -> void:
	selected_runner = posmod(selected_runner + 1, 4)
	player.set_runner_style(selected_runner)
	_update_runner_label()
	_save_progress()

func _update_runner_label() -> void:
	if runner_name_label == null:
		return
	var names := ["COMMUTER", "STREET PHOTOGRAPHER", "CRICKET FAN", "DELIVERY RIDER"]
	runner_name_label.text = "RUNNER: " + names[selected_runner]

func _show_achievements() -> void:
	if achievements_panel == null:
		achievements_panel = PanelContainer.new()
		achievements_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		var achievement_size := Vector2(minf(500.0, maxf(280.0, get_viewport().get_visible_rect().size.x - 32.0)), minf(570.0, maxf(360.0, get_viewport().get_visible_rect().size.y - 32.0)))
		achievements_panel.custom_minimum_size = achievement_size
		achievements_panel.position = -achievement_size * 0.5
		menu_layer.add_child(achievements_panel)

		var stack := VBoxContainer.new()
		stack.add_theme_constant_override("separation", 10)
		achievements_panel.add_child(stack)

		var heading := Label.new()
		heading.text = "ACHIEVEMENTS"
		heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		heading.add_theme_font_size_override("font_size", 28)
		stack.add_child(heading)

		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(achievement_size.x - 40.0, achievement_size.y - 120.0)
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		stack.add_child(scroll)

		var details := Label.new()
		details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		details.add_theme_font_size_override("font_size", 16)
		var catalog: Array[Dictionary] = [
			{"id": "first_run", "name": "First Run", "detail": "Finish your first run."},
			{"id": "first_100", "name": "First 100m", "detail": "Reach 100 metres in one run."},
			{"id": "street_explorer", "name": "Street Explorer", "detail": "Reach 500 metres in one run."},
			{"id": "distance_runner", "name": "Distance Runner", "detail": "Reach 1,000 metres in one run."},
			{"id": "coin_collector", "name": "Coin Collector", "detail": "Collect 25 coins in one run."},
			{"id": "century_coins", "name": "Century Coins", "detail": "Collect 100 coins across all runs."},
			{"id": "railway_explorer", "name": "Railway Explorer", "detail": "Explore a railway-side stretch."},
			{"id": "monsoon_runner", "name": "Monsoon Runner", "detail": "Run 250 metres during monsoon season."},
			{"id": "winter_runner", "name": "Winter Runner", "detail": "Run 250 metres during winter."},
			{"id": "summer_runner", "name": "Summer Runner", "detail": "Run 250 metres during summer."},
			{"id": "post_monsoon_runner", "name": "Post-monsoon Explorer", "detail": "Run 250 metres after monsoon."}
		]
		var details_text := ""
		for item in catalog:
			var is_unlocked := unlocked_achievements.has(str(item["id"]))
			var state_text := "UNLOCKED" if is_unlocked else "LOCKED"
			details_text += "%s  %s\n%s\n\n" % [state_text, str(item["name"]), str(item["detail"])]
		details.text = details_text
		scroll.add_child(details)

		var back_button := Button.new()
		back_button.text = "BACK"
		back_button.custom_minimum_size.y = 44
		back_button.pressed.connect(_close_achievements)
		stack.add_child(back_button)

	achievements_panel.visible = true
	title_shade.visible = false
	title_center.visible = false

func _close_achievements() -> void:
	if achievements_panel != null:
		achievements_panel.visible = false
	title_shade.visible = true
	title_center.visible = true

func _show_settings() -> void:
	if settings_panel == null:
		settings_panel = PanelContainer.new()
		settings_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		var settings_size := Vector2(minf(420.0, maxf(280.0, get_viewport().get_visible_rect().size.x - 32.0)), minf(330.0, maxf(260.0, get_viewport().get_visible_rect().size.y - 32.0)))
		settings_panel.custom_minimum_size = settings_size
		settings_panel.position = -settings_size * 0.5
		menu_layer.add_child(settings_panel)
		var settings_stack := VBoxContainer.new()
		settings_stack.add_theme_constant_override("separation", 14)
		settings_panel.add_child(settings_stack)

		var heading := Label.new()
		heading.text = "SETTINGS"
		heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		heading.add_theme_font_size_override("font_size", 28)
		settings_stack.add_child(heading)

		var volume_label := Label.new()
		volume_label.text = "MASTER VOLUME"
		settings_stack.add_child(volume_label)

		var volume_slider := HSlider.new()
		volume_slider.min_value = 0.0
		volume_slider.max_value = 1.0
		volume_slider.step = 0.05
		volume_slider.value = settings_master_volume
		volume_slider.value_changed.connect(_set_master_volume)
		settings_stack.add_child(volume_slider)

		var fov_label := Label.new()
		fov_label.text = "CAMERA FIELD OF VIEW"
		settings_stack.add_child(fov_label)

		var fov_slider := HSlider.new()
		fov_slider.min_value = 50.0
		fov_slider.max_value = 68.0
		fov_slider.step = 1.0
		fov_slider.value = settings_camera_fov
		fov_slider.value_changed.connect(_set_camera_fov)
		settings_stack.add_child(fov_slider)

		var close_button := Button.new()
		close_button.text = "BACK"
		close_button.pressed.connect(_close_settings)
		settings_stack.add_child(close_button)
	settings_panel.visible = true
	title_shade.visible = false
	title_center.visible = false

func _set_master_volume(value: float) -> void:
	settings_master_volume = value
	var bus_index := AudioServer.get_bus_index("Master")
	if bus_index >= 0:
		AudioServer.set_bus_volume_db(bus_index, linear_to_db(maxf(value, 0.001)))
	_save_progress()

func _set_camera_fov(value: float) -> void:
	settings_camera_fov = value
	camera.fov = value
	_save_progress()

func _update_challenges() -> void:
	if not challenge_distance_done and distance_m >= 300.0:
		challenge_distance_done = true
		_show_challenge_complete("300m DISTANCE")
	if not challenge_coin_done and coins >= 15:
		challenge_coin_done = true
		_show_challenge_complete("15 COINS")
	if not challenge_time_done and run_time >= 60.0:
		challenge_time_done = true
		_show_challenge_complete("60 SECOND SURVIVAL")
	if challenge_label != null:
		challenge_label.text = "RUN GOALS  •  300m %s  •  15 coins %s  •  60s %s" % [
			"✓" if challenge_distance_done else "○",
			"✓" if challenge_coin_done else "○",
			"✓" if challenge_time_done else "○"
		]

func _update_powerup_status() -> void:
	if powerup_status_label == null:
		return
	var statuses: Array[String] = []
	if player.speed_boost_timer > 0.0:
		statuses.append("SHOES %.1fs" % player.speed_boost_timer)
	if player.helmet_charges > 0:
		statuses.append("HELMET READY")
	if player.rain_gear_timer > 0.0:
		statuses.append("RAIN GEAR %.1fs" % player.rain_gear_timer)
	powerup_status_label.visible = not statuses.is_empty()
	var status_text := "ACTIVE: "
	for index in range(statuses.size()):
		if index > 0:
			status_text += "  •  "
		status_text += statuses[index]
	powerup_status_label.text = status_text

func _show_challenge_complete(challenge_name: String) -> void:
	if achievement_label != null:
		achievement_label.text = "CHALLENGE COMPLETE: " + challenge_name
		achievement_label.visible = true
		achievement_timer = 3.5

func _close_settings() -> void:
	if settings_panel != null:
		settings_panel.visible = false
	title_shade.visible = true
	title_center.visible = true
