extends SceneTree

func _initialize() -> void:
	var car := VectorCar.new()
	root.add_child(car)
	call_deferred("_check", car)

func _check(car: VectorCar) -> void:
	car.begin(PackedVector2Array([Vector2.ZERO, Vector2(0, -1)]))
	if not car.using_imported_model or car.wheel_spinners.size() != 4 or car.front_steering.size() != 2 or car.fall_meshes.size() < 9:
		_fail("Faltan carrocería, cabina, luces o ruedas")
		return
	var attached_lights := 0
	for child in car.body_anchor.get_children():
		if child is MeshInstance3D and (child as MeshInstance3D).mesh is BoxMesh:
			attached_lights += 1
			if child.position.y > 0.12:
				_fail("Un faro está suspendido sobre la carrocería")
				return
	if attached_lights != 4:
		_fail("Los faros no están anclados a la carrocería")
		return
	car.physics.velocity = Vector2(0, -3)
	car.physics.is_braking = true
	car.physics.lateral_speed = 0.8
	car.call("_update_visuals", 0.1, 1.0, false)
	if is_zero_approx(car.wheel_spinners[0].rotation.x) or is_zero_approx(car.front_steering[0].rotation.y):
		_fail("Las ruedas no giran ni viran")
		return
	if car.brake_lights.emission_energy_multiplier <= 1.1 or is_zero_approx(car.visual_root.rotation.z):
		_fail("Faltan frenada luminosa o inclinación")
		return
	car.physics.is_skidding = true
	car.physics.skid_intensity = 0.8
	car.call("_update_skid_feedback")
	if not car.smoke_particles[0].emitting or not car.smoke_particles[1].emitting:
		_fail("El derrape no produce humo")
		return
	car.end_drive()
	print("OK: modelo GLB, ruedas, inclinación, luces y humo")
	quit(0)

func _fail(message: String) -> void:
	printerr("FALLO: ", message)
	quit(1)
