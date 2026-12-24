extends CharacterBody3D
class_name RunnerPlayer

signal collected_coin
signal hit_obstacle

@export var run_speed: float = 12.0
@export var lane_width: float = 3.0
@export var lane_count: int = 3
@export var max_lane_speed: float = 10.0
@export var lateral_acceleration: float = 52.0
@export var jump_velocity: float = 10.2
@export var slide_duration: float = 0.78

var lane_index: int = 1
var gravity: float = 24.0
var is_sliding: bool = false
var slide_timer: float = 0.0
var is_active: bool = true
var standing_height: float = 1.7
var sliding_height: float = 0.9
var run_phase: float = 0.0
var speed_boost_timer: float = 0.0
var helmet_charges: int = 0
var rain_gear_timer: float = 0.0
var was_on_floor: bool = true
var landing_bounce: float = 0.0
var slide_blend: float = 0.0

var visual_root: Node3D
var torso: MeshInstance3D
var head: MeshInstance3D
var left_arm: Node3D
var right_arm: Node3D
var left_leg: Node3D
var right_leg: Node3D
var runner_backpack: MeshInstance3D
var runner_cap: MeshInstance3D

func _ready() -> void:
	_setup_collision()
	_setup_character_visual()
	position.y = 1.0
	_sync_lane_index()

func _setup_collision() -> void:
	var collider := CollisionShape3D.new()
	collider.name = "CollisionShape3D"
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = standing_height
	collider.shape = capsule
	add_child(collider)

func _setup_character_visual() -> void:
	visual_root = Node3D.new()
	visual_root.name = "RunnerVisual"
	add_child(visual_root)

	var outfit := _material(Color(0.12, 0.30, 0.43))
	var trousers := _material(Color(0.12, 0.15, 0.18))
	var skin := _material(Color(0.62, 0.39, 0.25))
	var shoes := _material(Color(0.08, 0.09, 0.10))

	torso = _make_part("Torso", Vector3(0.62, 0.78, 0.34), Vector3(0.0, 0.12, 0.0), outfit)
	head = _make_part("Head", Vector3(0.38, 0.40, 0.38), Vector3(0.0, 0.72, 0.0), skin)
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.20
	head_mesh.height = 0.40
	head.mesh = head_mesh

	# Small outfit details help distinguish the runners without changing gameplay.
	var chest_mark := MeshInstance3D.new()
	chest_mark.name = "ChestMark"
	var chest_mark_mesh := BoxMesh.new()
	chest_mark_mesh.size = Vector3(0.075, 0.48, 0.025)
	chest_mark.mesh = chest_mark_mesh
	chest_mark.position = Vector3(0.0, 0.10, -0.18)
	chest_mark.material_override = _material(Color(0.91, 0.70, 0.31))
	torso.add_child(chest_mark)

	runner_backpack = _make_limb_part(torso, "RunnerBackpack", Vector3(0.42, 0.48, 0.18), Vector3(0.0, 0.08, 0.24), _material(Color(0.10, 0.12, 0.14)))
	runner_backpack.visible = false
	runner_cap = _make_limb_part(head, "RunnerCap", Vector3(0.44, 0.12, 0.44), Vector3(0.0, 0.20, 0.0), _material(Color(0.12, 0.16, 0.20)))
	runner_cap.visible = false

	# Limb meshes are children of shoulder/hip pivots so they swing from joints,
	# rather than rotating around the centre of each box.
	left_arm = _make_limb("LeftArm", Vector3(-0.39, 0.43, 0.0), Vector3(0.19, 0.62, 0.22), skin)
	right_arm = _make_limb("RightArm", Vector3(0.39, 0.43, 0.0), Vector3(0.19, 0.62, 0.22), skin)
	left_leg = _make_limb("LeftLeg", Vector3(-0.17, -0.18, 0.0), Vector3(0.24, 0.62, 0.27), trousers)
	right_leg = _make_limb("RightLeg", Vector3(0.17, -0.18, 0.0), Vector3(0.24, 0.62, 0.27), trousers)

	_make_limb_part(left_leg, "LeftShoe", Vector3(0.27, 0.14, 0.42), Vector3(0.0, -0.57, -0.08), shoes)
	_make_limb_part(right_leg, "RightShoe", Vector3(0.27, 0.14, 0.42), Vector3(0.0, -0.68, -0.08), shoes)

func _make_part(part_name: String, size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = part_name
	var mesh := BoxMesh.new()
	mesh.size = size
	part.mesh = mesh
	part.position = at
	part.material_override = material
	visual_root.add_child(part)
	return part

func _make_limb(part_name: String, pivot_at: Vector3, size: Vector3, material: Material) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = part_name + "Pivot"
	pivot.position = pivot_at
	visual_root.add_child(pivot)
	_make_limb_part(pivot, part_name, size, Vector3(0.0, -size.y * 0.5, 0.0), material)
	return pivot

func _make_limb_part(parent: Node3D, part_name: String, size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = part_name
	var mesh := BoxMesh.new()
	mesh.size = size
	part.mesh = mesh
	part.position = at
	part.material_override = material
	parent.add_child(part)
	return part

func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.82
	return material

func _physics_process(delta: float) -> void:
	if not is_active:
		return

	if not is_on_floor():
		velocity.y -= gravity * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0

	if speed_boost_timer > 0.0:
		speed_boost_timer = maxf(0.0, speed_boost_timer - delta)
	if rain_gear_timer > 0.0:
		rain_gear_timer = maxf(0.0, rain_gear_timer - delta)

	velocity.z = -run_speed * (1.4 if speed_boost_timer > 0.0 else 1.0)
	var target_x := _lane_to_x(lane_index)
	var difference := target_x - position.x
	var desired_lateral_speed := signf(difference) * minf(absf(difference) * 11.0, max_lane_speed)
	velocity.x = move_toward(velocity.x, desired_lateral_speed, lateral_acceleration * delta)
	if absf(difference) < 0.02 and absf(velocity.x) < 0.10:
		position.x = target_x
		velocity.x = 0.0

	if slide_timer > 0.0:
		slide_timer -= delta
		if slide_timer <= 0.0:
			_end_slide()

	move_and_slide()

	if not was_on_floor and is_on_floor():
		landing_bounce = 1.0
	was_on_floor = is_on_floor()
	_update_run_animation(delta)

	for index in get_slide_collision_count():
		var collision := get_slide_collision(index)
		var collider := collision.get_collider()
		if collider != null and collider.is_in_group("hazards"):
			if helmet_charges > 0:
				helmet_charges -= 1
				collider.queue_free()
				continue
			if rain_gear_timer > 0.0:
				rain_gear_timer = 0.0
				collider.queue_free()
				continue
			hit_obstacle.emit()
			is_active = false
			break

func _update_run_animation(delta: float) -> void:
	if visual_root == null:
		return

	landing_bounce = move_toward(landing_bounce, 0.0, delta * 5.5)
	slide_blend = move_toward(slide_blend, 1.0 if is_sliding else 0.0, delta * 9.0)

	var lane_lean := clampf(-velocity.x / max_lane_speed, -1.0, 1.0) * 0.10
	var run_root_y := 0.0
	var run_root_pitch := 0.0
	var run_torso_pitch := -0.035
	var run_head_pitch := 0.025
	var run_left_arm := 0.0
	var run_right_arm := 0.0
	var run_left_leg := 0.0
	var run_right_leg := 0.0

	if is_on_floor():
		run_phase += delta * 9.8
		var stride := sin(run_phase)
		var opposite_stride := sin(run_phase + PI)
		# Slightly stronger foot lift and counter-swing make the run easier to read.
		run_left_leg = stride * 0.56
		run_right_leg = opposite_stride * 0.56
		run_left_arm = opposite_stride * 0.40
		run_right_arm = stride * 0.40
		run_root_y = absf(sin(run_phase * 2.0)) * 0.028 - landing_bounce * 0.07
		run_root_pitch = -0.025 + landing_bounce * 0.045
	else:
		var jump_amount := clampf(velocity.y / jump_velocity, -1.0, 1.0)
		run_left_arm = lerpf(-0.85, -0.35, maxf(jump_amount, 0.0))
		run_right_arm = run_left_arm
		run_left_leg = -0.38
		run_right_leg = -0.18
		run_root_y = 0.015
		run_root_pitch = -0.08
		run_torso_pitch = -0.06
		run_head_pitch = 0.02

	# A low forward dive with tucked knees and arms swept back.
	# Blend into and out of the pose instead of snapping between animations.
	var dive_arm_swing := sin(run_phase * 2.0) * 0.08
	var dive_root_y := -0.24
	var dive_root_pitch := -0.18
	var dive_torso_pitch := -0.08
	var dive_head_pitch := 0.03
	var dive_left_arm := -0.72 + dive_arm_swing * 0.4
	var dive_right_arm := -0.68 - dive_arm_swing * 0.4
	var dive_left_leg := -0.34
	var dive_right_leg := -0.22

	visual_root.position.y = lerpf(run_root_y, dive_root_y, slide_blend)
	visual_root.rotation.x = lerpf(run_root_pitch, dive_root_pitch, slide_blend)
	visual_root.rotation.z = lerpf(lane_lean, 0.0, slide_blend)
	torso.rotation.x = lerpf(run_torso_pitch, dive_torso_pitch, slide_blend)
	head.rotation.x = lerpf(run_head_pitch, dive_head_pitch, slide_blend)
	left_arm.rotation.x = lerpf(run_left_arm, dive_left_arm, slide_blend)
	right_arm.rotation.x = lerpf(run_right_arm, dive_right_arm, slide_blend)
	left_arm.rotation.z = lerpf(0.0, -0.12, slide_blend)
	right_arm.rotation.z = lerpf(0.0, 0.12, slide_blend)
	left_leg.rotation.x = lerpf(run_left_leg, dive_left_leg, slide_blend)
	right_leg.rotation.x = lerpf(run_right_leg, dive_right_leg, slide_blend)

func set_lane_count(value: int) -> void:
	var new_count := clampi(value, 1, 5)
	if new_count == lane_count:
		return
	var current_x := position.x
	lane_count = new_count
	var best_lane := 0
	var best_distance := INF
	for candidate in range(lane_count):
		var candidate_distance := absf(_lane_to_x(candidate) - current_x)
		if candidate_distance < best_distance:
			best_distance = candidate_distance
			best_lane = candidate
	lane_index = best_lane

func move_left() -> void:
	if is_active:
		lane_index = maxi(0, lane_index - 1)

func move_right() -> void:
	if is_active:
		lane_index = mini(lane_count - 1, lane_index + 1)

func activate_shoes() -> void:
	speed_boost_timer = 5.0

func activate_helmet() -> void:
	helmet_charges = 1

func activate_rain_gear() -> void:
	rain_gear_timer = 8.0

func jump() -> void:
	if is_active and is_on_floor() and not is_sliding:
		velocity.y = jump_velocity

func slide() -> void:
	if is_active and is_on_floor() and not is_sliding:
		is_sliding = true
		slide_timer = slide_duration
		_set_capsule_height(sliding_height)

func _end_slide() -> void:
	is_sliding = false
	_set_capsule_height(standing_height)
	if visual_root:
		visual_root.position.y = 0.0
		visual_root.rotation.x = 0.0

func _set_capsule_height(value: float) -> void:
	var collider := get_node_or_null("CollisionShape3D") as CollisionShape3D
	if collider and collider.shape is CapsuleShape3D:
		var shape := collider.shape as CapsuleShape3D
		shape.height = value
		collider.position.y = -(standing_height - value) * 0.5

func _sync_lane_index() -> void:
	lane_index = clampi(lane_index, 0, lane_count - 1)

func _lane_to_x(index: int) -> float:
	return (float(index) - float(lane_count - 1) * 0.5) * lane_width

func set_runner_style(style_index: int) -> void:
	var safe_style := posmod(style_index, 4)
	var outfit_colors := [
		Color(0.12, 0.30, 0.43),
		Color(0.24, 0.35, 0.27),
		Color(0.58, 0.24, 0.12),
		Color(0.22, 0.24, 0.29)
	]
	var chosen_color: Color = outfit_colors[safe_style]
	var outfit_material := _material(chosen_color)
	if torso != null:
		torso.material_override = outfit_material
	if runner_backpack != null:
		runner_backpack.visible = safe_style == 3
	if runner_cap != null:
		runner_cap.visible = safe_style == 1 or safe_style == 2
