class_name VectorCar
extends Node3D

signal telemetry_updated(state: CarPhysics)
signal physics_advanced(state: CarPhysics, braking: bool)
signal smoke_requested(origin: Vector3, intensity: float, handbrake: bool)
signal surface_entered(zone: SurfaceZoneData)

var physics := CarPhysics.new()
var active := false
var squeal: AudioStreamPlayer
var smoke_emitters: Array[Marker3D] = []
var smoke_particles: Array[CPUParticles3D] = []
var visual_root: Node3D
var visual_materials: Array[StandardMaterial3D] = []
var fall_tween: Tween
var wheel_spinners: Array[Node3D] = []
var front_steering: Array[Node3D] = []
var brake_lights: StandardMaterial3D
var body_anchor: Node3D
var fall_meshes: Array[MeshInstance3D] = []
var using_imported_model := false
var vehicle_index := 0
var surface_query: Callable
var plan: PlanningPlan
var touch_drive: TouchDrive
var plan_tick := 0
var last_surface: SurfaceZoneData
var active_pad: SurfaceZoneData
var pad_remaining := 0.0

func _ready() -> void:
	visual_root = Node3D.new()
	add_child(visual_root)
	_build_car_visual()
	for axle in [-0.24, 0.22]:
		for side in [-1.0, 1.0]:
			var emitter := Marker3D.new()
			emitter.position = Vector3(side * 0.15, 0.055, axle)
			add_child(emitter)
			smoke_emitters.append(emitter)
			var smoke := CPUParticles3D.new()
			smoke.amount = 10
			smoke.lifetime = 0.48
			smoke.direction = Vector3.UP
			smoke.spread = 65.0
			smoke.initial_velocity_min = 0.35
			smoke.initial_velocity_max = 0.9
			smoke.gravity = Vector3(0.0, 0.45, 0.0)
			smoke.local_coords = false
			smoke.emitting = false
			var puff := SphereMesh.new()
			puff.radius = 0.045
			puff.height = 0.09
			var puff_material := StandardMaterial3D.new()
			puff_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			puff_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			puff_material.albedo_color = Color(0.86, 0.91, 0.97, 0.58)
			puff.material = puff_material
			smoke.mesh = puff
			emitter.add_child(smoke)
			smoke_particles.append(smoke)
	_build_squeal()
	visible = false

func _build_car_visual() -> void:
	using_imported_model = _build_imported_model()
	if not using_imported_model:
		_build_low_poly_visual()
	_build_lights()
	_collect_fall_meshes(visual_root)

func set_vehicle(index: int) -> void:
	if index == vehicle_index:
		return
	vehicle_index = index
	if fall_tween != null and fall_tween.is_running():
		fall_tween.kill()
	for child in visual_root.get_children():
		visual_root.remove_child(child)
		child.queue_free()
	wheel_spinners.clear()
	front_steering.clear()
	visual_materials.clear()
	fall_meshes.clear()
	_build_car_visual()

func _build_imported_model() -> bool:
	var model := CarCatalog.instantiate(vehicle_index)
	if model == null:
		return false
	var wheels: Array[Node3D] = []
	for wheel_name in ["wheel-front-left", "wheel-front-right", "wheel-back-left", "wheel-back-right"]:
		var wheel := model.find_child(wheel_name, true, false) as Node3D
		if wheel == null:
			model.free()
			return false
		wheels.append(wheel)
	model.scale = Vector3.ONE * CarCatalog.race_scale(vehicle_index)
	model.rotation.y = PI
	visual_root.add_child(model)
	for i in range(wheels.size()):
		var wheel := wheels[i]
		var parent := wheel.get_parent()
		var location := wheel.position
		parent.remove_child(wheel)
		var steering_pivot := Node3D.new()
		steering_pivot.position = location
		parent.add_child(steering_pivot)
		if i < 2:
			front_steering.append(steering_pivot)
		var rolling := Node3D.new()
		steering_pivot.add_child(rolling)
		wheel.position = Vector3.ZERO
		rolling.add_child(wheel)
		wheel_spinners.append(rolling)
	body_anchor = model.find_child("body", true, false) as Node3D
	if body_anchor == null:
		body_anchor = model
	return true

func _build_low_poly_visual() -> void:
	var shell := MeshInstance3D.new()
	shell.mesh = _shell_mesh()
	var shell_material := _make_material(Color.WHITE)
	shell_material.vertex_color_use_as_albedo = true
	shell.material_override = shell_material
	visual_root.add_child(shell)
	body_anchor = shell
	var cabin := MeshInstance3D.new()
	cabin.mesh = _cabin_mesh()
	var glass_material := _make_material(Color.WHITE)
	glass_material.vertex_color_use_as_albedo = true
	glass_material.metallic = 0.35
	cabin.material_override = glass_material
	visual_root.add_child(cabin)
	var tire_material := _make_material(Color("151b2c"))
	var hub_material := _make_material(Color("dce8f4"))
	var tire_mesh := CylinderMesh.new()
	tire_mesh.top_radius = 0.095
	tire_mesh.bottom_radius = 0.095
	tire_mesh.height = 0.075
	tire_mesh.radial_segments = 10
	var hub_mesh := CylinderMesh.new()
	hub_mesh.top_radius = 0.044
	hub_mesh.bottom_radius = 0.044
	hub_mesh.height = 0.081
	hub_mesh.radial_segments = 8
	for axle in range(2):
		for side in [-1.0, 1.0]:
			var steering_pivot := Node3D.new()
			steering_pivot.position = Vector3(side * 0.21, 0.105, -0.25 if axle == 0 else 0.25)
			visual_root.add_child(steering_pivot)
			if axle == 0:
				front_steering.append(steering_pivot)
			var rolling := Node3D.new()
			steering_pivot.add_child(rolling)
			wheel_spinners.append(rolling)
			for mesh_and_material in [[tire_mesh, tire_material], [hub_mesh, hub_material]]:
				var wheel := MeshInstance3D.new()
				wheel.mesh = mesh_and_material[0]
				wheel.material_override = mesh_and_material[1]
				wheel.rotation.z = PI * 0.5
				rolling.add_child(wheel)

func _build_lights() -> void:
	var headlights := _make_material(Color("dffaff"), 2.2)
	brake_lights = _make_material(Color("ff3e5d"), 1.1)
	var lamp_mesh := BoxMesh.new()
	var kart := using_imported_model and CarCatalog.is_kart(vehicle_index)
	lamp_mesh.size = Vector3(0.20, 0.08, 0.025) if using_imported_model else Vector3(0.075, 0.035, 0.018)
	if kart:
		lamp_mesh.size = Vector3(0.12, 0.06, 0.025)
	for side in [-1.0, 1.0]:
		for front in [true, false]:
			var lamp := MeshInstance3D.new()
			lamp.mesh = lamp_mesh
			lamp.material_override = headlights if front else brake_lights
			if kart:
				lamp.position = Vector3(side * 0.25, 0.16, 0.78 if front else -0.60)
			elif using_imported_model:
				# El GLB mira hacia +Z antes de la rotación del modelo.
				lamp.position = Vector3(side * 0.40, 0.075, (1.335 if vehicle_index == 1 else 1.285) * (1.0 if front else -1.0))
			else:
				lamp.position = Vector3(side * 0.095, 0.145, -0.407 if front else 0.387)
			body_anchor.add_child(lamp)

func _collect_fall_meshes(node: Node) -> void:
	if node is MeshInstance3D:
		fall_meshes.append(node)
	for child in node.get_children():
		_collect_fall_meshes(child)

func _make_material(color: Color, glow: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = 0.35
	if glow > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = glow
	visual_materials.append(material)
	return material

func _shell_mesh() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var upper_left := PackedVector3Array([
		Vector3(-0.12, 0.18, -0.40), Vector3(-0.20, 0.27, -0.27),
		Vector3(-0.21, 0.28, 0.12), Vector3(-0.17, 0.23, 0.38)
	])
	var upper_right := PackedVector3Array([
		Vector3(0.12, 0.18, -0.40), Vector3(0.20, 0.27, -0.27),
		Vector3(0.21, 0.28, 0.12), Vector3(0.17, 0.23, 0.38)
	])
	for i in range(3):
		var top_color := Color("77edff") if i == 0 else Color("54cee8") if i == 1 else Color("479ec9")
		_add_face(tool, PackedVector3Array([upper_left[i], upper_right[i], upper_right[i + 1], upper_left[i + 1]]), top_color)
		_add_face(tool, PackedVector3Array([upper_left[i], upper_left[i + 1], Vector3(upper_left[i + 1].x, 0.10, upper_left[i + 1].z), Vector3(upper_left[i].x, 0.10, upper_left[i].z)]), Color("21638f"))
		_add_face(tool, PackedVector3Array([upper_right[i + 1], upper_right[i], Vector3(upper_right[i].x, 0.10, upper_right[i].z), Vector3(upper_right[i + 1].x, 0.10, upper_right[i + 1].z)]), Color("1c547f"))
	_add_face(tool, PackedVector3Array([upper_left[0], upper_right[0], Vector3(0.12, 0.10, -0.40), Vector3(-0.12, 0.10, -0.40)]), Color("b8f9ff"))
	_add_face(tool, PackedVector3Array([upper_right[3], upper_left[3], Vector3(-0.17, 0.10, 0.38), Vector3(0.17, 0.10, 0.38)]), Color("174d74"))
	tool.generate_normals()
	return tool.commit()

func _cabin_mesh() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var front_left := Vector3(-0.15, 0.275, -0.13)
	var front_right := Vector3(0.15, 0.275, -0.13)
	var back_left := Vector3(-0.15, 0.275, 0.19)
	var back_right := Vector3(0.15, 0.275, 0.19)
	var roof_front_left := Vector3(-0.105, 0.47, -0.02)
	var roof_front_right := Vector3(0.105, 0.47, -0.02)
	var roof_back_left := Vector3(-0.105, 0.45, 0.13)
	var roof_back_right := Vector3(0.105, 0.45, 0.13)
	_add_face(tool, PackedVector3Array([front_left, front_right, roof_front_right, roof_front_left]), Color("173d61"))
	_add_face(tool, PackedVector3Array([back_right, back_left, roof_back_left, roof_back_right]), Color("173451"))
	_add_face(tool, PackedVector3Array([front_left, roof_front_left, roof_back_left, back_left]), Color("245b7c"))
	_add_face(tool, PackedVector3Array([roof_front_right, front_right, back_right, roof_back_right]), Color("245b7c"))
	_add_face(tool, PackedVector3Array([roof_front_left, roof_front_right, roof_back_right, roof_back_left]), Color("b7edee"))
	tool.generate_normals()
	return tool.commit()

func _add_face(tool: SurfaceTool, polygon: PackedVector3Array, color: Color) -> void:
	for i in range(1, polygon.size() - 1):
		for vertex in [polygon[0], polygon[i], polygon[i + 1]]:
			tool.set_color(color)
			tool.add_vertex(vertex)

func _build_squeal() -> void:
	# Chirrido provisional generado en memoria; el bucle evita usar assets externos.
	squeal = AudioStreamPlayer.new()
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = 22050
	sound.loop_mode = AudioStreamWAV.LOOP_FORWARD
	const SAMPLES := 4096
	sound.loop_begin = 0
	sound.loop_end = SAMPLES
	var data := PackedByteArray()
	data.resize(SAMPLES * 2)
	for i in range(SAMPLES):
		var phase := float(i) / SAMPLES
		var wave := 0.45 * sin(TAU * 150.0 * phase) + 0.24 * sin(TAU * 187.0 * phase) + 0.07 * sin(TAU * 1019.0 * phase)
		data.encode_s16(i * 2, int(wave * 15000.0))
	sound.data = data
	squeal.stream = sound
	squeal.volume_db = -45.0
	add_child(squeal)

func begin(points: PackedVector2Array) -> void:
	if points.size() < 2:
		return
	var direction := (points[1] - points[0]).normalized()
	physics.reset(points[0], atan2(direction.x, -direction.y))
	plan_tick = 0
	last_surface = null
	active_pad = null
	pad_remaining = 0.0
	if fall_tween != null and fall_tween.is_running():
		fall_tween.kill()
	visual_root.position = Vector3.ZERO
	visual_root.rotation = Vector3.ZERO
	visual_root.scale = Vector3.ONE
	for wheel in wheel_spinners:
		wheel.rotation = Vector3.ZERO
	for pivot in front_steering:
		pivot.rotation = Vector3.ZERO
	brake_lights.emission_energy_multiplier = 1.1
	for material in visual_materials:
		var color := material.albedo_color
		color.a = 1.0
		material.albedo_color = color
	for mesh in fall_meshes:
		mesh.transparency = 0.0
	squeal.stop()
	squeal.volume_db = -45.0
	active = true
	visible = true
	_update_pose()
	telemetry_updated.emit(physics)

func start_fall() -> void:
	active = false
	squeal.stop()
	for smoke in smoke_particles:
		smoke.emitting = false
	if fall_tween != null and fall_tween.is_running():
		fall_tween.kill()
	fall_tween = create_tween().set_parallel(true)
	fall_tween.tween_property(visual_root, "position:y", -2.8, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall_tween.tween_property(visual_root, "rotation", Vector3(0.3, 0.0, 0.5), 0.5).set_trans(Tween.TRANS_SINE)
	fall_tween.tween_property(visual_root, "scale", Vector3.ONE * 0.08, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	for material in visual_materials:
		fall_tween.tween_property(material, "albedo_color:a", 0.0, 0.5)
	for mesh in fall_meshes:
		fall_tween.tween_property(mesh, "transparency", 1.0, 0.5)

func end_drive() -> void:
	active = false
	squeal.stop()
	for smoke in smoke_particles:
		smoke.emitting = false
	visible = false

func _physics_process(delta: float) -> void:
	if not active:
		return
	if plan != null:
		if plan_tick >= plan.ticks:
			return
		var steering := step_plan()
		_publish_step(plan.dt, steering, int(plan.block_at(plan_tick - 1).kind) == PlanningPlan.ControlKind.ACCELERATE)
		return
	var throttle := Input.get_action_strength("race_accelerate")
	var brake_strength := Input.get_action_strength("race_brake")
	var brake := brake_strength > 0.0
	var steering := Input.get_axis("race_left", "race_right")
	var drifting := Input.is_action_pressed("race_drift")
	if touch_drive != null and touch_drive.visible:
		throttle = 1.0 if touch_drive.pressed(touch_drive.accelerate) else throttle
		if touch_drive.pressed(touch_drive.brake):
			brake = true
			brake_strength = 1.0
		drifting = drifting or touch_drive.pressed(touch_drive.drift)
		if touch_drive.pressed(touch_drive.left) or touch_drive.pressed(touch_drive.right):
			steering = float(int(touch_drive.pressed(touch_drive.right)) - int(touch_drive.pressed(touch_drive.left)))
	_step_controls(delta, throttle, brake, steering, drifting, brake_strength)
	_publish_step(delta, steering, throttle > 0.0)

func start_plan(schedule: PlanningPlan, challenge: PlanningChallenge) -> void:
	plan = schedule
	plan_tick = 0
	var direction := challenge.initial_velocity.normalized()
	physics.reset(challenge.initial_position, atan2(direction.x, -direction.y))
	physics.velocity = challenge.initial_velocity

func step_plan() -> float:
	var block := plan.block_at(plan_tick)
	var throttle := clampf(float(block.acceleration) / CarPhysics.DRIVE_ACCEL, 0.0, 1.0) if block.kind == PlanningPlan.ControlKind.ACCELERATE else 0.0
	var strength := clampf(float(block.acceleration) / CarPhysics.BRAKE_DECEL, 0.0, 1.0)
	var steering := plan.steering_for(physics, block.angular_speed)
	_step_controls(plan.dt, throttle, block.kind == PlanningPlan.ControlKind.BRAKE, steering, false, strength)
	plan_tick += 1
	return steering

func _step_controls(delta: float, throttle: float, brake: bool, steering: float, drifting: bool, brake_strength: float) -> void:
	_update_surface_effect(delta)
	physics.step(delta, throttle, brake, steering, drifting, brake_strength)

func _publish_step(delta: float, steering: float, accelerating: bool) -> void:
	_update_pose()
	_update_visuals(delta, steering, accelerating)
	_update_skid_feedback()
	telemetry_updated.emit(physics)
	physics_advanced.emit(physics, physics.is_braking)

func _update_surface_effect(delta: float) -> void:
	var surface: SurfaceZoneData = surface_query.call(physics.position) as SurfaceZoneData if surface_query.is_valid() else null
	if surface != last_surface and surface != null:
		if surface.kind == SurfaceZoneData.Kind.BOOST:
			active_pad = surface
			pad_remaining = surface.pad_duration
		surface_entered.emit(surface)
	last_surface = surface
	var pad_acceleration := Vector2.ZERO
	if active_pad != null and pad_remaining > 0.0:
		pad_acceleration = active_pad.direction() * active_pad.pad_acceleration
		pad_remaining = maxf(pad_remaining - delta, 0.0)
	elif pad_remaining <= 0.0:
		active_pad = null
	var lateral_factor := 1.0
	var brake_factor := 1.0
	var sand_deceleration := 0.0
	var name := "Ninguna"
	if surface != null:
		match surface.kind:
			SurfaceZoneData.Kind.BOOST: name = "Pad de impulso"
			SurfaceZoneData.Kind.OIL:
				name = "Aceite/hielo"
				lateral_factor = surface.lateral_friction_factor
				brake_factor = surface.brake_friction_factor
			SurfaceZoneData.Kind.SAND:
				name = "Arena"
				sand_deceleration = surface.sand_deceleration
	if pad_acceleration != Vector2.ZERO and surface != active_pad:
		name = "Pad de impulso (activo)" if surface == null else name + " + pad"
	physics.set_surface_effect(lateral_factor, brake_factor, sand_deceleration, pad_acceleration, name)

func surface_squash() -> void:
	if visual_root == null:
		return
	visual_root.scale = Vector3(1.12, 0.78, 1.12)
	create_tween().tween_property(visual_root, "scale", Vector3.ONE, 0.20).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _update_visuals(delta: float, steering: float, throttle: bool) -> void:
	var forward := Vector2(sin(physics.heading), -cos(physics.heading))
	var rolling_speed := physics.velocity.dot(forward)
	for wheel in wheel_spinners:
		wheel.rotation.x += rolling_speed / 0.095 * delta
	var smooth := 1.0 - exp(-10.0 * delta)
	for pivot in front_steering:
		pivot.rotation.y = lerpf(pivot.rotation.y, steering * 0.42, smooth)
	var target_roll := clampf(-physics.lateral_speed * 0.06 - steering * absf(rolling_speed) * 0.018, -0.14, 0.14)
	var target_pitch := -0.085 if physics.is_braking else 0.025 if throttle else 0.0
	visual_root.rotation.z = lerpf(visual_root.rotation.z, target_roll, smooth)
	visual_root.rotation.x = lerpf(visual_root.rotation.x, target_pitch, smooth)
	brake_lights.emission_energy_multiplier = lerpf(brake_lights.emission_energy_multiplier, 4.0 if physics.is_braking else 1.1, smooth)

func _update_skid_feedback() -> void:
	if physics.is_skidding:
		for smoke in smoke_particles:
			smoke.emitting = true
		if not squeal.playing:
			squeal.play()
		var target_volume := lerpf(-29.0, -15.0, physics.skid_intensity)
		squeal.volume_db = lerpf(squeal.volume_db, target_volume, 0.2)
		squeal.pitch_scale = lerpf(0.78, 1.25, physics.skid_intensity)
		# El humo sale de las cuatro ruedas, también con derrape automático.
		for emitter in smoke_emitters:
			smoke_requested.emit(emitter.global_position, physics.skid_intensity, physics.handbrake_skid)
	elif squeal.playing:
		for smoke in smoke_particles:
			smoke.emitting = false
		squeal.volume_db = move_toward(squeal.volume_db, -45.0, 2.5)
		if squeal.volume_db <= -42.0:
			squeal.stop()
	else:
		for smoke in smoke_particles:
			smoke.emitting = false

func _update_pose() -> void:
	position = Vector3(physics.position.x, 0.0, physics.position.y)
	rotation.y = -physics.heading
