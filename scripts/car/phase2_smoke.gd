extends SceneTree

var smoke_samples := 0

# Ejecutar con: Godot --headless --path . --script res://scripts/car/phase2_smoke.gd
func _initialize() -> void:
	var state := CarPhysics.new()
	state.reset(Vector2.ZERO, 0.0)
	state.step(1.0, 1.0, false, 0.0, false)
	if not _near(state.velocity, Vector2(0, -3)) or not _near(state.position, Vector2(0, -1.5)):
		_fail("La integración de v y p no coincide con aceleración constante")
		return
	state.reset(Vector2.ZERO, 0.0)
	state.velocity = Vector2(0, -4)
	state.step(1.0, 0.0, true, 0.0, false)
	if not _near(state.position, Vector2(0, -1.6)) or not _near(state.velocity, Vector2.ZERO):
		_fail("El frenado no coincide con d = v²/(2a)")
		return
	var normal := CarPhysics.new()
	normal.velocity = Vector2(0, -3)
	normal.step(0.2, 1.0, false, 1.0, false)
	var drift := CarPhysics.new()
	drift.velocity = Vector2(0, -3)
	drift.step(0.2, 1.0, false, 1.0, true)
	var right := Vector2(cos(drift.heading), sin(drift.heading))
	if absf(drift.velocity.dot(right)) <= absf(normal.velocity.dot(right)):
		_fail("El derrape no conserva más velocidad lateral")
		return
	var fast_corner := CarPhysics.new()
	fast_corner.velocity = Vector2(0, -5)
	var automatic_skid := false
	for i in range(20):
		fast_corner.step(1.0 / 60.0, 1.0, false, 1.0, false)
		automatic_skid = automatic_skid or fast_corner.is_skidding
	if not automatic_skid:
		_fail("Una curva rápida no provocó derrape automático")
		return
	var handbrake := CarPhysics.new()
	handbrake.velocity = Vector2(0, -2)
	handbrake.step(1.0 / 60.0, 0.0, false, 0.0, true)
	if not handbrake.is_skidding or not handbrake.handbrake_skid:
		_fail("Espacio no preparó el derrape manual")
		return
	var rolling := CarPhysics.new()
	rolling.velocity = Vector2(0, -3)
	rolling.step(1.0 / 60.0, 0.0, false, 0.0, false)
	if rolling.velocity.length() >= 3.0:
		_fail("La resistencia al rodar no redujo la velocidad")
		return
	var reverse := CarPhysics.new()
	reverse.velocity = Vector2(0, -2)
	var stopped := false
	for i in range(90):
		reverse.step(1.0 / 60.0, 0.0, true, 0.0, false)
		if reverse.velocity == Vector2.ZERO:
			stopped = true
			break
	if not stopped or reverse.reverse_pause_remaining <= 0.0:
		_fail("S no frenó antes de iniciar la pausa")
		return
	for i in range(8):
		reverse.step(1.0 / 60.0, 0.0, true, 0.0, false)
		if reverse.velocity != Vector2.ZERO or reverse.acceleration != Vector2.ZERO or reverse.is_braking:
			_fail("La pausa no mantuvo v = 0 y a = 0")
			return
	for i in range(20):
		reverse.step(1.0 / 60.0, 0.0, true, 0.0, false)
	if reverse.velocity.y <= 0.0 or not reverse.reverse_engaged:
		_fail("Mantener S no inició la reversa")
		return
	var cancelled := CarPhysics.new()
	for i in range(4):
		cancelled.step(1.0 / 60.0, 0.0, true, 0.0, false)
	cancelled.step(1.0 / 60.0, 0.0, false, 0.0, false)
	if cancelled.reverse_pause_remaining > 0.0 or cancelled.reverse_engaged or cancelled.velocity != Vector2.ZERO:
		_fail("Soltar S no canceló la reversa pendiente")
		return
	var scene := load("res://scenes/main.tscn") as PackedScene
	var editor := scene.instantiate()
	root.add_child(editor)
	call_deferred("_check_scene", editor)

func _check_scene(editor: Node) -> void:
	editor.call("_load_track", "res://tracks/primer_tramo.tres")
	editor.call("_start_drive")
	var car := editor.get("race_car") as VectorCar
	if car == null or not car.active:
		_fail("El modo de conducción no se inicia")
		return
	if car.smoke_emitters.size() != 4 or car.squeal.stream == null:
		_fail("Faltan los puntos de humo o el sonido de derrape")
		return
	# El test comprueba la señal sin abrir reproducción de audio en modo headless.
	car.squeal.stream = null
	car.smoke_requested.connect(_on_smoke_requested)
	car.physics.velocity = Vector2(0, -2)
	car.physics.step(1.0 / 60.0, 0.0, false, 0.0, true)
	car.call("_update_skid_feedback")
	if smoke_samples != 4:
		_fail("El derrape no emitió los cuatro eventos de humo de las ruedas")
		return
	editor.call("_exit_drive")
	if car.active:
		_fail("El modo de conducción no termina")
		return
	editor.queue_free()
	await create_timer(0.1).timeout
	print("OK: cinemática, frenado, derrape y entrada/salida del modo de conducción")
	quit(0)

func _near(a: Vector2, b: Vector2) -> bool:
	return a.distance_to(b) < 0.0001

func _on_smoke_requested(_origin: Vector3, _intensity: float, _handbrake: bool) -> void:
	smoke_samples += 1

func _fail(message: String) -> void:
	printerr("FALLO: ", message)
	quit(1)
