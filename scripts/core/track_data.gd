class_name CPTrackData
extends RefCounted

# Exciting flowing figure-eight-inspired music-box town circuit (~760-850m, ~35-45s/lap!).
# Sweeps tightly right past the glowing Christmas tree, winds through a cozy cottage alley,
# climbs an elevated viaduct overlooking the village, launches off a true ski-jump ramp,
# and dives gracefully back into the clock-tower square!

const SAMPLES := 520
const ROAD_HALF_WIDTH := 8.8
const OFFROAD_HALF_WIDTH := 12.6

var points: PackedVector3Array = PackedVector3Array()
var tangents: PackedVector3Array = PackedVector3Array()
var rights: PackedVector3Array = PackedVector3Array()
var ups: PackedVector3Array = PackedVector3Array()
var curvatures: PackedFloat32Array = PackedFloat32Array()
var lengths: PackedFloat32Array = PackedFloat32Array()
var total_length: float = 0.0

# Landmark normalized t values (0..1)
const T_START := 0.0
const T_NOTE_ZONES := [0.05, 0.13, 0.23, 0.34, 0.46, 0.59, 0.72, 0.86]
const T_ICE_GATES := [
	{"t": 0.09, "lat": -2.8},
	{"t": 0.21, "lat": 2.9},
	{"t": 0.34, "lat": 0.0},
	{"t": 0.48, "lat": -2.8},
	{"t": 0.61, "lat": 2.6},
	{"t": 0.76, "lat": 0.0},
	{"t": 0.89, "lat": -2.6},
]
const T_GIFT_PLAN := [
	{"t": 0.08, "lat": -2.5, "id": "brass_bell"},
	{"t": 0.19, "lat": 2.4, "id": "walnut_train"},
	{"t": 0.30, "lat": -2.2, "id": "felt_bear"},
	{"t": 0.42, "lat": 2.3, "id": "mint_drum"},
	{"t": 0.53, "lat": -2.2, "id": "pine_lantern"},
	{"t": 0.64, "lat": 0.0, "id": "snow_globe"},
	{"t": 0.75, "lat": 2.3, "id": "velvet_letter"},
	{"t": 0.88, "lat": -1.8, "id": "star_chest"},
]
const T_RAMP := 0.79
const T_BOOST_PADS := [
	{"t": 0.11, "lat": 0.0},
	{"t": 0.31, "lat": -2.0},
	{"t": 0.52, "lat": 2.0},
	{"t": 0.76, "lat": 0.0}, # right into the jump ramp!
]

func _init() -> void:
	# Dynamic twisting circuit framing the giant tree dead-ahead on key straights!
	var ctrl: Array[Vector3] = [
		Vector3(-22.0,  1.6,  84.0),  # 0 Start/Finish straight heading East (+X) facing cottages & tree!
		Vector3( 36.0,  1.6,  78.0),  # 1 Bakery Plaza straight
		Vector3( 82.0,  2.8,  52.0),  # 2 Wide warm east drift sweeper
		Vector3( 66.0,  5.6,  10.0),  # 3 Tight inward sweep framing the GIANT TREE close on left!
		Vector3( 44.0,  9.2, -26.0),  # 4 Tree-hug hairpin past the mini-express & clock tower
		Vector3( 82.0, 14.0, -68.0),  # 5 Climb out into the north alpine overlook
		Vector3( 28.0, 19.8, -96.0),  # 6 High moonlit panoramic bridge
		Vector3(-34.0, 21.4, -84.0),  # 7 Bell Alley crest
		Vector3(-84.0, 16.4, -52.0),  # 8 Swooping downhill S-entry
		Vector3(-56.0, 10.6,  -8.0),  # 9 Exciting inner S-bend pointing back at the tree!
		Vector3(-90.0,  5.8,  34.0),  # 10 Outer drift bowl + boost into jump ramp
		Vector3(-68.0,  2.4,  76.0),  # 11 Homecoming landing bridge into start arch
	]
	_build_from_control(ctrl)

func _build_from_control(ctrl: Array[Vector3]) -> void:
	var n := ctrl.size()
	points.resize(SAMPLES)
	tangents.resize(SAMPLES)
	rights.resize(SAMPLES)
	ups.resize(SAMPLES)
	curvatures.resize(SAMPLES)
	lengths.resize(SAMPLES)

	for i in SAMPLES:
		var u := float(i) / float(SAMPLES) * float(n)
		var seg := int(floorf(u)) % n
		var lt := u - floorf(u)
		var p0 := ctrl[(seg - 1 + n) % n]
		var p1 := ctrl[seg]
		var p2 := ctrl[(seg + 1) % n]
		var p3 := ctrl[(seg + 2) % n]
		points[i] = _catmull_rom(p0, p1, p2, p3, lt)

	total_length = 0.0
	for i in SAMPLES:
		var prev := points[(i - 1 + SAMPLES) % SAMPLES]
		var nxt := points[(i + 1) % SAMPLES]
		var tan := (nxt - prev).normalized()
		tangents[i] = tan
		var flat_tan := Vector3(tan.x, 0.0, tan.z)
		if flat_tan.length_squared() < 0.0001:
			flat_tan = Vector3.RIGHT
		flat_tan = flat_tan.normalized()
		var right := flat_tan.cross(Vector3.UP).normalized()
		rights[i] = right
		ups[i] = right.cross(tan).normalized()
		if i > 0:
			total_length += points[i].distance_to(prev)
		lengths[i] = total_length
	total_length += points[0].distance_to(points[SAMPLES - 1])

	# Estimate signed horizontal curvature for smart turn signs & AI braking/drifting
	for i in SAMPLES:
		var t_prev := tangents[(i - 5 + SAMPLES) % SAMPLES]
		var t_next := tangents[(i + 5) % SAMPLES]
		var a0 := atan2(t_prev.x, t_prev.z)
		var a1 := atan2(t_next.x, t_next.z)
		curvatures[i] = wrapf(a1 - a0, -PI, PI)

func _catmull_rom(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * (
		(2.0 * p1)
		+ (-p0 + p2) * t
		+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
		+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
	)

func wrap_t(t: float) -> float:
	var r := fmod(t, 1.0)
	return r + 1.0 if r < 0.0 else r

func sample(t_raw: float, lateral: float = 0.0) -> Dictionary:
	var t := wrap_t(t_raw)
	var f := t * float(SAMPLES)
	var i0 := int(floorf(f)) % SAMPLES
	var i1 := (i0 + 1) % SAMPLES
	var frac := f - floorf(f)
	var pos := points[i0].lerp(points[i1], frac)
	var tan := tangents[i0].lerp(tangents[i1], frac).normalized()
	var right := rights[i0].lerp(rights[i1], frac).normalized()
	var up := ups[i0].lerp(ups[i1], frac).normalized()
	var curv := lerpf(curvatures[i0], curvatures[i1], frac)
	var ramp_y := ramp_height_at(t)
	var world_pos := pos + right * lateral + Vector3.UP * ramp_y
	var heading := atan2(tan.x, tan.z)
	return {
		"pos": world_pos,
		"center": pos + Vector3.UP * ramp_y,
		"tan": tan,
		"right": right,
		"up": up,
		"heading": heading,
		"curvature": curv,
		"t": t,
		"ramp_y": ramp_y,
	}

func ramp_height_at(t: float) -> float:
	# Asymmetric ski-jump: smooth uphill launch face ending sharply for real airtime!
	var d := wrap_t(t) - T_RAMP
	if d > 0.5:
		d -= 1.0
	if d < -0.5:
		d += 1.0
	if d >= -0.026 and d <= 0.0:
		var u := 1.0 + d / 0.026 # 0 -> 1 climbing to launch lip
		return 3.1 * u * u
	elif d > 0.0 and d < 0.008:
		var v := 1.0 - (d / 0.008)
		return 3.1 * v * v # fast drop-off behind lip
	return 0.0

func is_ramp_lip(t_raw: float) -> bool:
	var d := wrap_t(t_raw) - T_RAMP
	if d > 0.5:
		d -= 1.0
	if d < -0.5:
		d += 1.0
	return d >= -0.004 and d <= 0.004

func nearest_t(pos: Vector3, hint_t: float = -1.0) -> Dictionary:
	var best_idx := 0
	var best_d2 := INF
	if hint_t >= 0.0:
		var center_idx := int(floorf(wrap_t(hint_t) * float(SAMPLES))) % SAMPLES
		var span := 42
		for off in range(-span, span + 1):
			var idx := (center_idx + off + SAMPLES) % SAMPLES
			var dx := pos.x - points[idx].x
			var dz := pos.z - points[idx].z
			var d2 := dx * dx + dz * dz
			if d2 < best_d2:
				best_d2 = d2
				best_idx = idx
	else:
		for idx in SAMPLES:
			var dx := pos.x - points[idx].x
			var dz := pos.z - points[idx].z
			var d2 := dx * dx + dz * dz
			if d2 < best_d2:
				best_d2 = d2
				best_idx = idx
	var p := points[best_idx]
	var tan := tangents[best_idx]
	var rel := pos - p
	var along := rel.dot(Vector3(tan.x, 0.0, tan.z).normalized())
	var seg_len := total_length / float(SAMPLES)
	var t := wrap_t((float(best_idx) + clampf(along / seg_len, -0.5, 0.5)) / float(SAMPLES))
	var s := sample(t, 0.0)
	var lat := (pos - Vector3(s["center"].x, pos.y, s["center"].z)).dot(s["right"])
	return {
		"t": t,
		"lateral": lat,
		"ground_y": float(s["center"].y),
		"heading": float(s["heading"]),
		"right": s["right"],
		"tan": s["tan"],
		"up": s["up"],
		"curvature": float(s["curvature"]),
		"on_road": absf(lat) <= ROAD_HALF_WIDTH,
		"dist_to_edge": ROAD_HALF_WIDTH - absf(lat),
	}
