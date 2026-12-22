class_name CPChaseCamera
extends Camera3D

# Cinematic Mario-Kart-style arcade chase camera:
# - Swings smoothly outward during drift so you see through the apex & appreciate the tail slide!
# - Responsive FOV rush on boost, subtle micro-shake on release/boost/jump landing!
# - Hero foreground composition on Title Screen framing Pip kart + giant tree + clock tower!

var target: CPKartController
var _bank: float = 0.0
var _fov_offset: float = 0.0
var _landing: float = 0.0
var _shake: float = 0.0
var _swing: float = 0.0
var _orbit_angle: float = 0.98
var _base_fov: float = 63.0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 2026

func add_shake(amount: float) -> void:
	_shake = maxf(_shake, clampf(amount, 0.0, 1.0))

func snap_behind() -> void:
	if target == null:
		return
	var back := Vector3(-sin(target.heading), 0.0, -cos(target.heading))
	global_position = target.pos + back * 9.6 + Vector3.UP * 4.5
	look_at(target.pos + Vector3.UP * 2.3 + (-back) * 9.0, Vector3.UP)
	fov = _base_fov
	_swing = 0.0
	_shake = 0.0

func update_title_orbit(dt: float) -> void:
	_orbit_angle += dt * 0.055
	# Elevated storybook diorama angle framing the hero Pip kart, giant tree, clock tower & cottages cleanly!
	var cam_p := Vector3(24.0 + sin(_orbit_angle) * 10.0, 26.0 + sin(_orbit_angle * 0.8) * 1.4, 108.0)
	global_position = cam_p
	look_at(Vector3(-4.0, 17.5, -10.0), Vector3.UP)
	fov = 48.0

func update_finale_orbit(dt: float) -> void:
	_orbit_angle += dt * 0.22
	var r := 68.0
	global_position = Vector3(cos(_orbit_angle) * r, 26.0, sin(_orbit_angle) * r)
	look_at(Vector3(0.0, 20.0, 0.0), Vector3.UP)
	fov = 52.0

func update_race(dt: float) -> void:
	if target == null or dt <= 0.0:
		return
	if target.landing_signal > 0.0:
		_landing = maxf(_landing, target.landing_signal)
		target.landing_signal = 0.0
	if target.shake_signal > 0.0:
		_shake = maxf(_shake, target.shake_signal)
		target.shake_signal = 0.0

	var fwd := Vector3(sin(target.heading), 0.0, cos(target.heading))
	var right := Vector3(cos(target.heading), 0.0, -sin(target.heading))
	# Swing laterally toward outside of drift corner so you see into the apex!
	var target_swing := (-target.drift_dir * 2.15) if target.drift_active else (-target.steer_in * 0.65)
	_swing = lerpf(_swing, target_swing, minf(1.0, dt * 6.5))

	var dist := 9.5 + clampf(target.speed / 28.0, 0.0, 1.0) * 1.65
	var desired_pos := target.pos - fwd * dist + right * _swing + Vector3.UP * (4.45 - _landing * 0.55)
	global_position = global_position.lerp(desired_pos, minf(1.0, dt * 9.5))

	var shake_off := Vector3.ZERO
	if _shake > 0.01:
		shake_off = Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-0.7, 0.7), 0.0) * (_shake * 0.34)
		_shake *= exp(-dt * 12.0)
	else:
		_shake = 0.0

	var look_pt := target.pos + fwd * 10.0 + right * (_swing * 0.25) + Vector3.UP * 2.25
	look_at(look_pt + shake_off, Vector3.UP)

	var load_val := (target.drift_dir * 0.028 + target.steer_in * 0.014) if target.drift_active else target.steer_in * 0.018
	_bank = lerpf(_bank, load_val * clampf(target.speed / 18.0, 0.0, 1.0), minf(1.0, dt * 8.5))
	rotate_object_local(Vector3.BACK, _bank)

	var target_fov_off := 0.0
	if target.boost_time > 0.0:
		target_fov_off = 9.5 * clampf(target.boost_strength, 0.65, 1.2)
	elif target.drift_active:
		target_fov_off = -clampf(target.drift_charge * 2.2, 0.0, 3.0)
	else:
		target_fov_off = clampf((target.speed - 20.0) * 0.35, 0.0, 4.0)
	_fov_offset = lerpf(_fov_offset, target_fov_off, minf(1.0, dt * 9.0))
	fov = _base_fov + _fov_offset

	_landing *= exp(-dt * 10.0)
