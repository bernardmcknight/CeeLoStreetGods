extends RigidBody3D
signal roll_finished(result: int)

@export var throw_offset_x: float = 0.0
@export var minimum_throw_power: float = 0.75
@export var maximum_throw_power: float = 1.35

var is_rolling: bool = false
var start_transform: Transform3D

var settle_timer: Timer



func _ready() -> void:
	start_transform = global_transform
	
	sleeping_state_changed.connect(_on_sleeping_state_changed)
	
	settle_timer = Timer.new()
	settle_timer.one_shot = true
	settle_timer.wait_time = 0.5
	add_child(settle_timer)
	
	settle_timer.timeout.connect(_confirm_result)
	
func reset_die() -> void:
	freeze = true
	
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	
	global_transform = start_transform
	
	rotation = Vector3(
		randf_range(0.0, TAU),
		randf_range(0.0, TAU),
		randf_range(0.0, TAU)
	)
	
	freeze = false
	sleeping = true

func roll(throw_power: float = 1.0) -> void:
	reset_die()
	
	is_rolling = true
	settle_timer.stop()
	sleeping = false
	
	var safe_power: float = clamp(
		throw_power,
		minimum_throw_power,
		maximum_throw_power
	)
	
	linear_velocity = Vector3(
		(randf_range(-1.0, 1.0) + throw_offset_x) * safe_power,
		randf_range(3.5, 5.0) * safe_power,
		randf_range(-9.0, -8.5) * safe_power
	)
	
	angular_velocity =  Vector3(
		randf_range(-7.0, 7.0) * safe_power,
		randf_range(-7.0, 7.0) * safe_power,
		randf_range(-7.0, 7.0) * safe_power
	)
	
func _on_sleeping_state_changed() -> void:
	if sleeping and is_rolling:
		settle_timer.start()
	else:
		settle_timer.stop()
		
		
func _confirm_result() -> void:
	if sleeping and is_rolling:
		is_rolling = false
		
		var result: int = get_top_face()
		print("You rolled a ", result)
		
		roll_finished.emit(result)
		
		
		
func get_top_face() -> int:
	
	var directions := {
		1: global_transform.basis.y,
		6: -global_transform.basis.y,
		2: global_transform.basis.x,
		5: -global_transform.basis.x,
		3: global_transform.basis.z,
		4: -global_transform.basis.z
	}
	
	var top_face: int = 1
	var highest_dot: float = -1.0
	
	for face in directions:
		var dot_value: float = directions[face].normalized().dot(Vector3.UP)
		
		if dot_value > highest_dot:
			highest_dot = dot_value
			top_face = face
			
	return top_face
		
