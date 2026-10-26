extends SceneTree

func _initialize() -> void:
	var normal := CarPhysics.new()
	normal.reset(Vector2.ZERO, 0.0)
	normal.velocity = Vector2(0.0, -3.0)
	normal.step(0.1, 0.0, true, 0.0, false)
	var oil := CarPhysics.new()
	oil.reset(Vector2.ZERO, 0.0)
	oil.velocity = Vector2(0.0, -3.0)
	oil.set_surface_effect(0.45, 0.55, 0.0, Vector2.ZERO, "Aceite/hielo")
	oil.step(0.1, 0.0, true, 0.0, false)
	assert(oil.acceleration.length() < normal.acceleration.length())
	assert(oil.stopping_distance() > normal.stopping_distance())
	var sand := CarPhysics.new()
	sand.reset(Vector2.ZERO, 0.0)
	sand.velocity = Vector2(0.0, -3.0)
	sand.set_surface_effect(1.0, 1.0, 2.0, Vector2.ZERO, "Arena")
	sand.step(0.1, 0.0, false, 0.0, false)
	assert(sand.acceleration.y > 2.0)
	var pad := CarPhysics.new()
	pad.reset(Vector2.ZERO, 0.0)
	pad.set_surface_effect(1.0, 1.0, 0.0, Vector2(3.0, 0.0), "Pad de impulso")
	pad.step(0.1, 0.0, false, 0.0, false)
	assert(pad.acceleration.is_equal_approx(Vector2(3.0, 0.0)))
	assert(pad.velocity.is_equal_approx(Vector2(0.3, 0.0)))
	var boost_zone := SurfaceZoneData.new(SurfaceZoneData.Kind.BOOST, Vector2i.ZERO)
	boost_zone.pad_duration = 0.6
	var car := VectorCar.new()
	root.add_child(car)
	await process_frame
	car.surface_query = func(_point: Vector2) -> SurfaceZoneData: return boost_zone
	car.begin(PackedVector2Array([Vector2.ZERO, Vector2(0, -1)]))
	for i in range(3):
		car._physics_process(0.2)
	assert(is_zero_approx(car.pad_remaining))
	car._physics_process(0.2)
	assert(car.physics.surface_pad_acceleration == Vector2.ZERO)
	car.queue_free()
	await process_frame
	print("OK: pad vectorial, aceite con menos agarre y arena con frenado fijo")
	quit(0)
