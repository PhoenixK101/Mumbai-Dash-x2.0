extends CharacterBody3D
class_name RunnerPlayer

signal collected_coin
signal hit_obstacle

@export var run_speed: float = 12.0
@export var lane_width: float = 3.0
@export var lane_count: int = 3
@export var max_lane_speed: float = 10.0
@export var lane_change_gain: float = 9.0
@export var lateral_acceleration: float = 48.0
@export var jump_velocity: float = 10.2
@export var slide_duration: float = 0.65

var lane_index: int = 1
var gravity: float = 24.0
var is_sliding: bool = false
var slide_timer: float = 0.0
var is_active: bool = true

var standing_height: float = 1.7
var sliding_height: float = 0.9

func _ready() -> void:
	_setup_visuals()
	position.y = 1.0
	_sync_lane_index()

func _setup_visuals() -> void:
	var collider := CollisionShape3D.new()
	collider.name = "CollisionShape3D"
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.42
	capsule.height = standing_height
	collider.shape = capsule
	add_child(collider)

	var body_mesh := MeshInstance3D.new()
	body_mesh.name = "RunnerVisual"
	var capsule_mesh := CapsuleMesh.new()
	capsule_mesh.radius = 0.42
	capsule_mesh.height = standing_height
	body_mesh.mesh = capsule_mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.16, 0.35, 0.55)
	material.roughness = 0.85
	body_mesh.material_override = material
	add_child(body_mesh)

func _physics_process(delta: float) -> void:
	if not is_active:
		return

	if not is_on_floor():
		velocity.y -= gravity * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0

	velocity.z = -run_speed
	var target_x := _lane_to_x(lane_index)
	var difference := target_x - position.x
	var desired_lateral_speed := signf(difference) * minf(absf(difference) * lane_change_gain, max_lane_speed)
	velocity.x = move_toward(velocity.x, desired_lateral_speed, lateral_acceleration * delta)

	if absf(difference) < 0.025 and absf(velocity.x) < 0.12:
		position.x = target_x
		velocity.x = 0.0

	if slide_timer > 0.0:
		slide_timer -= delta
		if slide_timer <= 0.0:
			_end_slide()

	move_and_slide()

	for index in get_slide_collision_count():
		var collision := get_slide_collision(index)
		if collision.get_collider().is_in_group("hazards"):
			hit_obstacle.emit()
			is_active = false
			break

func set_lane_count(value: int) -> void:
	var new_count := clampi(value, 1, 5)
	if new_count == lane_count:
		return

	# Keep the runner near their current world-space position when a road changes width.
	var current_x := position.x
	lane_count = new_count
	lane_index = clampi(roundi(current_x / lane_width + float(lane_count - 1) * 0.5), 0, lane_count - 1)

func move_left() -> void:
	if is_active:
		lane_index = maxi(0, lane_index - 1)

func move_right() -> void:
	if is_active:
		lane_index = mini(lane_count - 1, lane_index + 1)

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

func _set_capsule_height(value: float) -> void:
	var collider := get_node_or_null("CollisionShape3D") as CollisionShape3D
	var visual := get_node_or_null("RunnerVisual") as MeshInstance3D
	if collider and collider.shape is CapsuleShape3D:
		var shape := collider.shape as CapsuleShape3D
		shape.height = value
		collider.position.y = -(standing_height - value) * 0.5
	if visual and visual.mesh is CapsuleMesh:
		var mesh := visual.mesh as CapsuleMesh
		mesh.height = value
		visual.position.y = -(standing_height - value) * 0.5

func _sync_lane_index() -> void:
	lane_index = clampi(lane_index, 0, lane_count - 1)

func _lane_to_x(index: int) -> float:
	return (float(index) - float(lane_count - 1) * 0.5) * lane_width
