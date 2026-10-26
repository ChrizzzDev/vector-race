class_name VectorCar
extends Node3D

signal telemetry_updated(state: CarPhysics)
signal physics_advanced(state: CarPhysics, braking: bool)
signal smoke_requested(origin: Vector3, intensity: float, handbrake: bool)

var physics := CarPhysics.new()
var active := false
var squeal: AudioStreamPlayer
var smoke_emitters: Array[Marker3D] = []
var smoke_particles: Array[CPUParticles3D] = []

func _ready() -> void:
	var body := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.38, 0.22, 0.56)
	body.mesh = box
	body.position.y = 0.19
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("67e5ff")
	body.material_override = material
	add_child(body)
	var nose := MeshInstance3D.new()
	var nose_box := BoxMesh.new()
	nose_box.size = Vector3(0.2, 0.08, 0.1)
	nose.mesh = nose_box
	nose.position = Vector3(0.0, 0.2, -0.29)
	add_child(nose)
	for side in [-1.0, 1.0]:
		var emitter := Marker3D.new()
		emitter.position = Vector3(side * 0.15, 0.055, 0.22)
		add_child(emitter)
		smoke_emitters.append(emitter)
		var smoke := CPUParticles3D.new()
		smoke.amount = 12
		smoke.lifetime = 0.35
		smoke.direction = Vector3.UP
		smoke.spread = 55.0
		smoke.initial_velocity_min = 0.25
		smoke.initial_velocity_max = 0.65
		smoke.gravity = Vector3(0.0, 0.55, 0.0)
		smoke.local_coords = false
		smoke.emitting = false
		var puff := SphereMesh.new()
		puff.radius = 0.035
		puff.height = 0.07
		var puff_material := StandardMaterial3D.new()
		puff_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		puff_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		puff_material.albedo_color = Color(0.82, 0.89, 0.94, 0.45)
		puff.material = puff_material
		smoke.mesh = puff
		emitter.add_child(smoke)
		smoke_particles.append(smoke)
	_build_squeal()
	visible = false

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
	squeal.stop()
	squeal.volume_db = -45.0
	active = true
	visible = true
	_update_pose()
	telemetry_updated.emit(physics)

func end_drive() -> void:
	active = false
	squeal.stop()
	for smoke in smoke_particles:
		smoke.emitting = false
	visible = false

func _physics_process(delta: float) -> void:
	if not active:
		return
	var throttle := Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)
	var brake := Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
	var steering := float(int(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - int(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)))
	var drifting := Input.is_key_pressed(KEY_SPACE)
	physics.step(delta, float(throttle), brake, steering, drifting)
	_update_pose()
	_update_skid_feedback()
	telemetry_updated.emit(physics)
	physics_advanced.emit(physics, physics.is_braking)

func _update_skid_feedback() -> void:
	if physics.is_skidding:
		for smoke in smoke_particles:
			smoke.emitting = true
		if not squeal.playing:
			squeal.play()
		var target_volume := lerpf(-29.0, -15.0, physics.skid_intensity)
		squeal.volume_db = lerpf(squeal.volume_db, target_volume, 0.2)
		squeal.pitch_scale = lerpf(0.78, 1.25, physics.skid_intensity)
		# Dos puntos de emisión listos para un futuro sistema de humo.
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
