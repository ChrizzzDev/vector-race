class_name CarPhysics
extends RefCounted

# Unidades: celdas, segundos, celdas/s y celdas/s².
const DRIVE_ACCEL := 3.0
const BRAKE_DECEL := 5.0
const REVERSE_ACCEL := 2.0
const REVERSE_MAX_SPEED := 3.2
const REVERSE_PAUSE := 0.25
const COAST_DECEL := 0.45
const AIR_DRAG := 0.025
const MAX_SPEED := 8.0
const WHEELBASE := 0.55
const MAX_STEER_ANGLE := 0.85
const MAX_YAW_RATE := 5.0
const TIRE_GRIP := 6.0
const SIDE_RESPONSE := 8.0
const HANDBRAKE_SIDE_FACTOR := 0.38

var position := Vector2.ZERO
var velocity := Vector2.ZERO
var acceleration := Vector2.ZERO
var heading := 0.0
var lateral_speed := 0.0
var skid_intensity := 0.0
var is_skidding := false
var handbrake_skid := false
var is_braking := false
var reverse_pause_remaining := 0.0
var reverse_engaged := false
var surface_lateral_factor := 1.0
var surface_brake_factor := 1.0
var surface_sand_deceleration := 0.0
var surface_pad_acceleration := Vector2.ZERO
var surface_sand_acceleration := Vector2.ZERO
var surface_name := "Ninguna"

func reset(start_position: Vector2, start_heading: float) -> void:
	position = start_position
	velocity = Vector2.ZERO
	acceleration = Vector2.ZERO
	heading = start_heading
	lateral_speed = 0.0
	skid_intensity = 0.0
	is_skidding = false
	handbrake_skid = false
	is_braking = false
	reverse_pause_remaining = 0.0
	reverse_engaged = false
	set_surface_effect(1.0, 1.0, 0.0, Vector2.ZERO, "Ninguna")

func set_surface_effect(lateral_factor: float, brake_factor: float, sand_deceleration: float, pad_acceleration: Vector2, name: String) -> void:
	surface_lateral_factor = clampf(lateral_factor, 0.0, 1.0)
	surface_brake_factor = clampf(brake_factor, 0.0, 1.0)
	surface_sand_deceleration = maxf(sand_deceleration, 0.0)
	surface_pad_acceleration = pad_acceleration
	surface_sand_acceleration = Vector2.ZERO
	surface_name = name

func effective_brake_deceleration() -> float:
	return minf(BRAKE_DECEL * surface_brake_factor, TIRE_GRIP * surface_lateral_factor) + surface_sand_deceleration

func step(dt: float, throttle: float, brake: bool, steering: float, drifting: bool, brake_strength: float = 1.0) -> void:
	if dt <= 0.0:
		return
	throttle = clampf(throttle, 0.0, 1.0)
	steering = clampf(steering, -1.0, 1.0)
	var speed := velocity.length()
	is_braking = false
	if not brake:
		reverse_pause_remaining = 0.0
		reverse_engaged = false
	elif speed > 0.05 and velocity.dot(Vector2(sin(heading), -cos(heading))) < -0.05:
		# Si ya rueda hacia atrás, S continúa acelerando en reversa.
		reverse_engaged = true
		reverse_pause_remaining = 0.0
	elif not reverse_engaged and (reverse_pause_remaining > 0.0 or speed < 0.001):
		# La pausa también ocurre al pulsar S desde reposo.
		if reverse_pause_remaining <= 0.0:
			reverse_pause_remaining = REVERSE_PAUSE
		reverse_pause_remaining = maxf(reverse_pause_remaining - dt, 0.0)
		if reverse_pause_remaining <= 0.0:
			reverse_engaged = true
		velocity = Vector2.ZERO
		acceleration = Vector2.ZERO
		lateral_speed = 0.0
		skid_intensity = 0.0
		is_skidding = false
		handbrake_skid = false
		return
	# Modelo de bicicleta: el ángulo de las ruedas determina el radio de giro.
	var current_forward := Vector2(sin(heading), -cos(heading))
	var yaw_rate := velocity.dot(current_forward) / WHEELBASE * tan(steering * MAX_STEER_ANGLE)
	heading += clampf(yaw_rate, -MAX_YAW_RATE, MAX_YAW_RATE) * dt
	var forward := Vector2(sin(heading), -cos(heading))
	var right := Vector2(-forward.y, forward.x)
	lateral_speed = velocity.dot(right)

	# Motor, freno y resistencia al rodar y al aire.
	var longitudinal := Vector2.ZERO
	is_braking = brake and not reverse_engaged and speed > 0.0
	if is_braking:
		longitudinal = -velocity / speed * BRAKE_DECEL * surface_brake_factor * clampf(brake_strength, 0.0, 1.0)
	elif brake and reverse_engaged:
		var remaining_reverse_speed := maxf(REVERSE_MAX_SPEED + velocity.dot(forward), 0.0)
		longitudinal = -forward * minf(REVERSE_ACCEL, remaining_reverse_speed / dt)
	elif throttle > 0.0:
		var remaining_forward_speed := maxf(MAX_SPEED - velocity.dot(forward), 0.0)
		longitudinal = forward * minf(DRIVE_ACCEL * throttle, remaining_forward_speed / dt)
	elif speed > 0.0:
		longitudinal = -velocity / speed * minf(COAST_DECEL + AIR_DRAG * speed * speed, speed / dt)

	# Círculo de fricción: motor/freno y agarre lateral comparten un límite.
	var grip_limit := TIRE_GRIP * surface_lateral_factor
	var lateral_limit := sqrt(maxf(grip_limit * grip_limit - longitudinal.length_squared(), 0.0))
	if drifting:
		lateral_limit *= HANDBRAKE_SIDE_FACTOR
	var requested_lateral := -lateral_speed * SIDE_RESPONSE
	var lateral_accel := clampf(requested_lateral, -lateral_limit, lateral_limit)
	lateral_accel = clampf(lateral_accel, -absf(lateral_speed) / dt, absf(lateral_speed) / dt)
	acceleration = longitudinal + right * lateral_accel
	if acceleration.length() > grip_limit:
		acceleration = acceleration.normalized() * grip_limit
	# La arena frena en sentido contrario a v; el pad añade su vector propio.
	if speed > 0.0 and surface_sand_deceleration > 0.0:
		surface_sand_acceleration = -velocity / speed * minf(surface_sand_deceleration, speed / dt)
		acceleration += surface_sand_acceleration
	acceleration += surface_pad_acceleration

	# El derrape aparece por exceso de fuerza lateral o al pulsar Espacio.
	handbrake_skid = drifting and speed > 1.0
	var grip_excess := maxf(absf(requested_lateral) - lateral_limit, 0.0)
	var automatic_skid := speed > 1.2 and (grip_excess > 0.3 or absf(lateral_speed) > 0.65)
	is_skidding = handbrake_skid or automatic_skid
	skid_intensity = clampf(maxf(grip_excess / TIRE_GRIP, absf(lateral_speed) / 3.0), 0.0, 1.0) if is_skidding else 0.0
	if handbrake_skid:
		skid_intensity = maxf(skid_intensity, 0.55)

	# Cada tick usa p = p0 + v0·dt + ½a·dt² y v = v0 + a·dt.
	var moving_time := dt
	if speed > 0.0 and (is_braking or surface_sand_deceleration > 0.0) and acceleration.dot(velocity) < 0.0 and (velocity + acceleration * dt).dot(velocity) <= 0.0:
		var deceleration_along_velocity := maxf(-acceleration.dot(velocity / speed), 0.001)
		moving_time = minf(dt, speed / deceleration_along_velocity)
	position += velocity * moving_time + 0.5 * acceleration * moving_time * moving_time
	velocity += acceleration * moving_time
	if moving_time < dt or velocity.length_squared() < 0.000001:
		velocity = Vector2.ZERO
		if is_braking:
			reverse_pause_remaining = REVERSE_PAUSE
			reverse_engaged = false

func stopping_distance() -> float:
	# Estimación en recta: freno de la superficie, arena y proyección del pad sobre v.
	var speed := velocity.length()
	if speed < 0.001:
		return 0.0
	var deceleration := effective_brake_deceleration() - surface_pad_acceleration.dot(velocity / speed)
	if deceleration <= 0.0:
		return INF
	return speed * speed / (2.0 * deceleration)
