class_name CPKartController
extends Node3D

# Clean-room joyful arcade kart controller:
# - True 2D momentum velocity vector + lateral drift grip blending!
# - Snappy 0.22s hop + instant drift feel + real counter-steer arc control!
# - True ski-jump launch airtime + landing squash-and-stretch!
# - Smooth slope pitch alignment + soft bouncy toy-block kart-to-kart collisions!

var track: CPTrackData
var char_cfg: Dictionary = {}
var mesh_node: CPKartMesh
var is_player: bool = false
var is_ai: bool = false
var autopilot_star_run: bool = false

var pos: Vector3 = Vector3.ZERO
var vel: Vector3 = Vector3.ZERO
var heading: float = 0.0
var speed: float = 0.0
var vy: float = 0.0
var grounded: bool = true
var air_time: float = 0.0
var steer_in: float = 0.0
var _road_pitch: float = 0.0

var base_top_speed: float = 26.5 # energetic arcade pace (~95 km/h normal, ~135 km/h boost!)
var boost_time: float = 0.0
var boost_strength: float = 0.0

var drift_active: bool = false
var drift_dir: float = 0.0
var drift_charge: float = 0.0
var drift_tier: int = 0
var _prev_drift_btn: bool = false
var _hop_pending: bool = false
var _hop_dir: float = 0.0

var track_t: float = 0.0
var lateral: float = 0.0
var lap: int = 1
var prev_t: float = 0.0
var on_road: bool = true
var wrong_way: bool = false
var spin_time: float = 0.0
var landing_signal: float = 0.0 # consumed by ChaseCamera
var shake_signal: float = 0.0

var ai_target_lat: float = 0.0
var ai_speed_bias: float = 1.0
var star_lane_idx: int = 1
var _last_pad_t: float = -1.0

var gift_trail_nodes: Array[Node3D] = []
var _pos_history: Array[Vector3] = []
var _hist_timer: float = 0.0

signal hop_started()
signal drift_tier_up(tier: int)
signal drift_released(tier: int, manual: bool)
signal boost_pad_hit()
signal gift_bump_drop()

func setup(track_data: CPTrackData, character: Dictionary, player_flag: bool, ai_flag: bool) -> void:
	track = track_data
	char_cfg = character
	is_player = player_flag
	is_ai = ai_flag
	base_top_speed = 26.5 * float(character.get("speed_mul", 1.0))
	mesh_node = CPKartMesh.new()
	mesh_node.build(character)
	add_child(mesh_node)

func place_on_track(t: float, lat: float) -> void:
	var s := track.sample(t, lat)
	pos = s["pos"]
	heading = float(s["heading"])
	vel = Vector3.ZERO
	track_t = float(s["t"])
	prev_t = track_t
	lateral = lat
	speed = 0.0
	vy = 0.0
	grounded = true
	air_time = 0.0
	drift_active = false
	drift_dir = 0.0
	drift_charge = 0.0
	drift_tier = 0
	steer_in = 0.0
	_road_pitch = 0.0
	_prev_drift_btn = false
	_hop_pending = false
	_hop_dir = 0.0
	_last_pad_t = -1.0
	wrong_way = false
	landing_signal = 0.0
	shake_signal = 0.0
	boost_time = 0.0
	boost_strength = 0.0
	spin_time = 0.0
	_pos_history.clear()
	if mesh_node != null:
		mesh_node.clear_trails()
	position = pos
	rotation = Vector3(0.0, heading, 0.0)

func apply_boost(dur: float, strength: float) -> void:
	if boost_time > 0.0 and strength < boost_strength:
		return
	boost_strength = maxf(boost_strength, strength)
	boost_time = maxf(boost_time, dur)
	var fwd := Vector3(sin(heading), 0.0, cos(heading))
	vel = vel.lerp(fwd * base_top_speed * (1.0 + 0.42 * boost_strength), 0.55)
	if is_player:
		shake_signal = maxf(shake_signal, 0.35 * strength)

func step(dt: float, controls: Dictionary, allow_drive: bool) -> void:
	if dt <= 0.0:
		return
	var throttle := float(controls.get("throttle", 0.0)) if allow_drive else 0.0
	var brake := float(controls.get("brake", 0.0)) if allow_drive else 0.0
	var steer := float(controls.get("steer", 0.0)) if allow_drive else 0.0
	var drift_btn := bool(controls.get("drift", false)) if allow_drive else false

	# Ultra-responsive steering ramp (snappy turn-in, clean release)
	var ramp := (1.0 / 0.052) if absf(steer) > absf(steer_in) else (1.0 / 0.036)
	steer_in = move_toward(steer_in, steer, ramp * dt)

	if boost_time > 0.0:
		boost_time -= dt
		if boost_time <= 0.0:
			boost_time = 0.0
			boost_strength = 0.0

	if spin_time > 0.0:
		spin_time = maxf(0.0, spin_time - dt)

	# Snappy arcade hop + instant drift engagement!
	if drift_btn and not _prev_drift_btn and grounded and speed > 7.4 and not drift_active:
		vy = 3.15
		grounded = false
		air_time = 0.0
		if mesh_node != null:
			mesh_node.trigger_squash(1.22)
		if is_player:
			hop_started.emit()
		if absf(steer) > 0.12:
			_hop_pending = true
			_hop_dir = signf(steer)
			# Start visual lean & spark feedback immediately for crisp zero-lag feel!
			drift_active = true
			drift_dir = _hop_dir
			drift_charge = 0.0
			drift_tier = 0

	# Active drift charge & release
	if drift_active:
		if not drift_btn or speed < 6.0:
			var manual := (not drift_btn and speed >= 6.0)
			var rel_tier := drift_tier
			drift_active = false
			drift_charge = 0.0
			drift_tier = 0
			drift_dir = 0.0
			_hop_pending = false
			if manual and rel_tier >= 1:
				var d_mul: float = float(char_cfg.get("drift_mul", 1.0))
				apply_boost(float(CPConstants.DRIFT_BOOST_DUR[rel_tier - 1]) * d_mul, float(CPConstants.DRIFT_BOOST_STR[rel_tier - 1]))
				if mesh_node != null:
					mesh_node.trigger_squash(0.86)
			if is_player:
				drift_released.emit(rel_tier, manual)
		else:
			# Counter-steer widens arc smoothly while keeping momentum & charging cleanly
			var charge_rate := 1.56 if (steer_in * drift_dir >= 0.0) else 0.92
			drift_charge += charge_rate * dt
			var new_tier := 0
			if drift_charge >= float(CPConstants.DRIFT_TIERS[2]):
				new_tier = 3
			elif drift_charge >= float(CPConstants.DRIFT_TIERS[1]):
				new_tier = 2
			elif drift_charge >= float(CPConstants.DRIFT_TIERS[0]):
				new_tier = 1
			if new_tier > drift_tier:
				drift_tier = new_tier
				if mesh_node != null:
					mesh_node.trigger_squash(1.12)
				if is_player:
					shake_signal = maxf(shake_signal, 0.16 + new_tier * 0.08)
					drift_tier_up.emit(new_tier)

	_prev_drift_btn = drift_btn

	# Steering yaw — juicy counter-steer arc control during drift!
	if drift_active:
		var p := steer_in * drift_dir
		var yaw_rate := lerpf(0.86, 1.72, p) if p >= 0.0 else lerpf(0.86, 0.18, -p)
		heading -= drift_dir * yaw_rate * dt
	else:
		var speed_fac := clampf(absf(speed) / 5.5, 0.0, 1.0)
		var high_fac := clampf(absf(speed) / base_top_speed, 0.0, 1.0)
		var yaw_mag := lerpf(2.35, 1.24, high_fac) * speed_fac
		heading -= steer_in * yaw_mag * dt

	# True 2D momentum velocity vector + lateral grip blending!
	var fwd := Vector3(sin(heading), 0.0, cos(heading))
	var accel_mul: float = float(char_cfg.get("accel_mul", 1.0))
	var top := base_top_speed * (ai_speed_bias if is_ai else 1.0)
	var cur_fwd_spd := vel.dot(fwd)
	if boost_time > 0.0:
		top = base_top_speed * (1.0 + 0.42 * boost_strength)
		cur_fwd_spd = move_toward(cur_fwd_spd, top, (base_top_speed / 0.16) * dt)
	elif not on_road:
		top *= 0.72
		cur_fwd_spd = move_toward(cur_fwd_spd, top * maxf(0.0, throttle), 13.0 * dt)
	elif throttle > 0.1:
		cur_fwd_spd = move_toward(cur_fwd_spd, top * throttle, (base_top_speed / 1.18) * accel_mul * dt)
	elif brake > 0.1:
		if cur_fwd_spd > 0.5:
			cur_fwd_spd = maxf(0.0, cur_fwd_spd - 22.0 * brake * dt)
		else:
			cur_fwd_spd = maxf(-7.5, cur_fwd_spd - 10.0 * brake * dt)
	else:
		cur_fwd_spd = move_toward(cur_fwd_spd, 0.0, 8.8 * dt)

	var desired_vel := fwd * cur_fwd_spd
	var grip := 3.2 if drift_active else (11.0 if on_road else 6.0)
	vel = vel.lerp(desired_vel, minf(1.0, grip * dt))
	speed = vel.length() * (1.0 if vel.dot(fwd) >= -0.2 else -1.0)
	pos += Vector3(vel.x, 0.0, vel.z) * dt

	# Project onto spline & resolve road bounds cleanly with silky guardrail slide
	var info := track.nearest_t(pos, track_t)
	prev_t = track_t
	track_t = float(info["t"])
	lateral = float(info["lateral"])
	on_road = bool(info["on_road"])

	var wall_limit := CPTrackData.OFFROAD_HALF_WIDTH - 0.85
	var road_tan: Vector3 = info["tan"]
	var flat_tan := Vector3(road_tan.x, 0.0, road_tan.z).normalized()
	if absf(lateral) > wall_limit:
		var sign_l := signf(lateral)
		var right_v: Vector3 = info["right"]
		pos -= right_v * (lateral - sign_l * wall_limit)
		lateral = sign_l * wall_limit
		var out_v := vel.dot(right_v * sign_l)
		if out_v > 0.0:
			vel -= right_v * sign_l * out_v * 1.15
			vel *= (1.0 - minf(0.25, out_v * 0.025))
			var wall_h := atan2(flat_tan.x, flat_tan.z)
			if absf(speed) > 2.0 and fwd.dot(flat_tan) >= 0.0:
				heading = lerp_angle(heading, wall_h, clampf(dt * 4.2, 0.0, 0.25))
			if is_player and absf(speed) > 10.0 and out_v > 4.2 and not gift_trail_nodes.is_empty():
				gift_bump_drop.emit()

	wrong_way = (speed > 2.5 and fwd.dot(flat_tan) < -0.35)

	# Ground height, true ski-jump ramp launch & crisp gravity!
	var gy := float(info["ground_y"])
	if grounded:
		pos.y = gy
		vy = 0.0
		if track.is_ramp_lip(track_t) and speed > 14.0:
			grounded = false
			vy = 11.2 + clampf((speed - 14.0) * 0.28, 0.0, 4.5)
			air_time = 0.0
			if mesh_node != null:
				mesh_node.trigger_squash(1.24)
			if is_player:
				shake_signal = maxf(shake_signal, 0.28)
	else:
		air_time += dt
		vy -= 26.0 * dt
		pos.y += vy * dt
		if pos.y <= gy:
			pos.y = gy
			vy = 0.0
			grounded = true
			if mesh_node != null:
				mesh_node.trigger_squash(0.76 if air_time > 0.45 else 0.86)
			if air_time > 0.20 and is_player:
				landing_signal = 1.0 if air_time > 0.45 else 0.42
				shake_signal = maxf(shake_signal, 0.45 if air_time > 0.45 else 0.14)
			if _hop_pending:
				_hop_pending = false
				if not drift_btn or speed < 6.0:
					drift_active = false
					drift_dir = 0.0
			air_time = 0.0

	# Check boost pads
	for pad in CPTrackData.T_BOOST_PADS:
		var pt: float = float(pad["t"])
		var d_t := absf(track.wrap_t(track_t - pt))
		if d_t > 0.5:
			d_t = 1.0 - d_t
		if d_t < 0.009 and absf(lateral - float(pad["lat"])) < 2.8:
			if absf(pt - _last_pad_t) > 0.02:
				_last_pad_t = pt
				apply_boost(0.90, 0.96)
				if is_player:
					boost_pad_hit.emit()
		elif absf(pt - _last_pad_t) > 0.05:
			_last_pad_t = -1.0

	# Smooth road pitch alignment so climbs/descents feel thrilling!
	var target_pitch := -atan2(road_tan.y, Vector2(road_tan.x, road_tan.z).length()) if grounded else clampf(-vy * 0.032, -0.28, 0.26)
	_road_pitch = lerpf(_road_pitch, target_pitch, minf(1.0, dt * 8.5))

	position = pos
	rotation = Vector3(_road_pitch, heading, 0.0)
	if mesh_node != null:
		mesh_node.update_visuals(dt, speed, steer_in, drift_active, drift_dir, drift_tier, boost_time, false, grounded)

	if not gift_trail_nodes.is_empty():
		_hist_timer += dt
		if _hist_timer >= 0.024 or _pos_history.is_empty():
			_hist_timer = 0.0
			_pos_history.push_front(pos + Vector3.UP * 1.15)
			if _pos_history.size() > 80:
				_pos_history.pop_back()
		for i in gift_trail_nodes.size():
			var idx := mini(_pos_history.size() - 1, (i + 1) * 5)
			if idx >= 0:
				var off_lat := (-0.42 if i % 2 == 0 else 0.42) * minf(1.0, float(i) * 0.65)
				gift_trail_nodes[i].position = _pos_history[idx] + Vector3(cos(heading) * off_lat, 0.14 * sin(Time.get_ticks_msec() * 0.005 + float(i)), -sin(heading) * off_lat)
				gift_trail_nodes[i].rotation.y += dt * 1.6

func compute_ai_controls() -> Dictionary:
	var look_s := track.sample(track_t + 0.026, ai_target_lat)
	var to_target: Vector3 = look_s["pos"] - pos
	var desired_h := atan2(to_target.x, to_target.z)
	var diff := wrapf(desired_h - heading, -PI, PI)
	return {
		"throttle": 1.0,
		"brake": 0.0,
		"steer": clampf(-diff * 2.5, -1.0, 1.0),
		"drift": absf(diff) > 0.36 and speed > 16.0
	}

func compute_star_run_controls() -> Dictionary:
	var lanes := [-4.4, 0.0, 4.4]
	var target_lat: float = lanes[clampi(star_lane_idx, 0, 2)]
	var look_s := track.sample(track_t + 0.022, target_lat)
	var to_target: Vector3 = look_s["pos"] - pos
	var desired_h := atan2(to_target.x, to_target.z)
	var diff := wrapf(desired_h - heading, -PI, PI)
	return {
		"throttle": 0.94,
		"brake": 0.0,
		"steer": clampf(-diff * 3.1, -1.0, 1.0),
		"drift": false
	}

func sync_gift_chain(gift_ids: Array[String], builder: CPTrackBuilder) -> void:
	for n in gift_trail_nodes:
		n.queue_free()
	gift_trail_nodes.clear()
	for gid in gift_ids:
		var gm := builder.build_gift_mesh(CPConstants.gift_by_id(gid))
		gm.scale = Vector3.ONE * 0.52
		get_parent().add_child(gm)
		gm.position = pos + Vector3.UP * 1.15
		gift_trail_nodes.append(gm)
