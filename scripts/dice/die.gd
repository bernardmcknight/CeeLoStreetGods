extends RigidBody3D

func roll():
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	
	position = Vector3(0, 5, 0)
	rotation = Vector3.ZERO
	
	apply_impulse(Vector3(
		randf_range(-2.0, 2.0),
		0,
		randf_range(-2.0, 2.0)
	))
	
	apply_torque_impulse(Vector3(
		randf_range(-10.0, 10.0),
		randf_range(-10.0, 10.0),
		randf_range(-10.0, 10.0)
	))
