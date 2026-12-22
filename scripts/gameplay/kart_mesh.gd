class_name CPKartMesh
extends Node3D

# Expressive toy-block clockwork courier kart with:
# - Visual drift slip yaw kick + body roll + squash-and-stretch on hop/landing
# - Real world-space multi-segment curving ground drift ribbons behind BOTH rear wheels!
# - Continuous colored tire-spark fountain & white snow-dust puffs!
# - Animated brass wind-up key, knitted scarf, leather mail satchel, rosy cheeks & eye glints!

var body_pivot: Node3D
var wind_key: Node3D
var scarf_tail: MeshInstance3D
var wheels_front: Array[Node3D] = []
var wheels_rear: Array[Node3D] = []
var aura_light: OmniLight3D
var sparks_l: CPUParticles3D
var sparks_r: CPUParticles3D
var dust_puffs: CPUParticles3D
var _spark_mat: StandardMaterial3D

# World-space curving ribbon history
var _ribbon_mi: MeshInstance3D
var _ribbon_mesh: ImmediateMesh
var _ribbon_mat: StandardMaterial3D
var _trail_l: Array[Vector3] = []
var _trail_r: Array[Vector3] = []
var _trail_cols: Array[Color] = []
var _trail_timer: float = 0.0

var _squash: float = 1.0
var _slip_yaw: float = 0.0

func _mat(col: Color, rough: float = 0.48, metal: float = 0.08, emit_col: Color = Color(0, 0, 0), emit_e: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if emit_e > 0.0:
		m.emission_enabled = true
		m.emission = emit_col
		m.emission_energy_multiplier = emit_e
	return m

func build(char_cfg: Dictionary) -> void:
	var body_col: Color = char_cfg.get("body", CPConstants.COL_CRIMSON)
	var fur_col: Color = char_cfg.get("fur", Color("a45c2f"))
	var acc_col: Color = char_cfg.get("accent", CPConstants.COL_GOLD)
	var hat_col: Color = char_cfg.get("hat", CPConstants.COL_CRIMSON)
	var kind: String = str(char_cfg.get("kind", "squirrel"))

	var body_m := _mat(body_col, 0.28, 0.14)
	body_m.clearcoat_enabled = true
	body_m.clearcoat = 0.44
	var fur_m := _mat(fur_col, 0.72, 0.02)
	var hat_m := _mat(hat_col, 0.62, 0.04)
	var scarf_m := _mat(Color("dc3842"), 0.70, 0.0)
	var leather_m := _mat(Color("7d4626"), 0.54, 0.05)
	var brass_m := CPMaterialFactory.brass_material()
	var dark_m := _mat(Color("1c2026"), 0.80, 0.08)
	var cream_m := _mat(CPConstants.COL_CREAM, 0.65, 0.0)
	var blush_m := _mat(Color("f49398"), 0.72, 0.0)
	var light_m := _mat(Color("fff5cb"), 0.18, 0.0, Color("ffe294"), 2.2)

	body_pivot = Node3D.new()
	add_child(body_pivot)

	# Bold lacquered toy-block chassis + bright accent racing stripe + walnut fender rails
	var chassis := MeshInstance3D.new()
	var chm := BoxMesh.new(); chm.size = Vector3(1.88, 0.58, 2.92)
	chassis.mesh = chm; chassis.material_override = body_m
	chassis.position = Vector3(0.0, 0.66, 0.0)
	body_pivot.add_child(chassis)

	var stripe := MeshInstance3D.new()
	var stm0 := BoxMesh.new(); stm0.size = Vector3(0.56, 0.62, 2.96)
	stripe.mesh = stm0; stripe.material_override = _mat(acc_col, 0.30, 0.28)
	stripe.position = Vector3(0.0, 0.67, 0.0)
	body_pivot.add_child(stripe)

	for side in [-1.0, 1.0]:
		var rail := MeshInstance3D.new()
		var rm := BoxMesh.new(); rm.size = Vector3(0.20, 0.22, 2.68)
		rail.mesh = rm; rail.material_override = brass_m
		rail.position = Vector3(side * 0.98, 0.78, 0.0)
		body_pivot.add_child(rail)

	# Leather courier mail satchel strapped to the left rear fender!
	var bag := MeshInstance3D.new()
	var bagm := BoxMesh.new(); bagm.size = Vector3(0.36, 0.58, 0.82)
	bag.mesh = bagm; bag.material_override = leather_m
	bag.position = Vector3(-1.06, 1.04, -0.45)
	body_pivot.add_child(bag)
	var clasp := MeshInstance3D.new()
	var clm := BoxMesh.new(); clm.size = Vector3(0.40, 0.16, 0.20)
	clasp.mesh = clm; clasp.material_override = brass_m
	clasp.position = Vector3(-1.08, 1.12, -0.45)
	body_pivot.add_child(clasp)

	# Raised wooden cowling hood + brass steering wheel
	var hood := MeshInstance3D.new()
	var hm := BoxMesh.new(); hm.size = Vector3(1.50, 0.44, 1.12)
	hood.mesh = hm; hood.material_override = _mat(acc_col, 0.34, 0.22)
	hood.position = Vector3(0.0, 1.06, 0.76)
	body_pivot.add_child(hood)

	var sw := MeshInstance3D.new()
	var swm := TorusMesh.new(); swm.inner_radius = 0.22; swm.outer_radius = 0.28
	sw.mesh = swm; sw.material_override = dark_m
	sw.position = Vector3(0.0, 1.38, 0.36); sw.rotation_degrees = Vector3(58.0, 0.0, 0.0)
	body_pivot.add_child(sw)

	# Bumpers, warm headlights & glowing tail lanterns
	var bump := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(2.08, 0.24, 0.28)
	bump.mesh = bm; bump.material_override = brass_m
	bump.position = Vector3(0.0, 0.54, 1.54)
	body_pivot.add_child(bump)
	var rbump := MeshInstance3D.new(); rbump.mesh = bm; rbump.material_override = brass_m; rbump.position = Vector3(0.0, 0.56, -1.52); body_pivot.add_child(rbump)
	for side in [-1.0, 1.0]:
		var hl := MeshInstance3D.new()
		var hlm := SphereMesh.new(); hlm.radius = 0.23
		hl.mesh = hlm; hl.material_override = light_m
		hl.position = Vector3(side * 0.58, 0.90, 1.46)
		body_pivot.add_child(hl)
		var tl := MeshInstance3D.new()
		var tlm := SphereMesh.new(); tlm.radius = 0.15
		tl.mesh = tlm; tl.material_override = _mat(Color("ff6c63"), 0.2, 0.0, Color("ff4440"), 1.9)
		tl.position = Vector3(side * 0.68, 0.88, -1.48)
		body_pivot.add_child(tl)

	# Oversized adorable chibi courier silhouette!
	var torso := MeshInstance3D.new()
	var tm := CylinderMesh.new(); tm.top_radius = 0.48; tm.bottom_radius = 0.60; tm.height = 0.90
	torso.mesh = tm; torso.material_override = body_m
	torso.position = Vector3(0.0, 1.34, -0.12)
	body_pivot.add_child(torso)

	var scarf := MeshInstance3D.new()
	var scm := TorusMesh.new(); scm.inner_radius = 0.40; scm.outer_radius = 0.58
	scarf.mesh = scm; scarf.material_override = scarf_m
	scarf.position = Vector3(0.0, 1.68, -0.10)
	body_pivot.add_child(scarf)

	scarf_tail = MeshInstance3D.new()
	var stm := BoxMesh.new(); stm.size = Vector3(0.32, 0.10, 1.08)
	scarf_tail.mesh = stm; scarf_tail.material_override = scarf_m
	scarf_tail.position = Vector3(0.30, 1.70, -0.84)
	scarf_tail.rotation_degrees = Vector3(12.0, -14.0, 0.0)
	body_pivot.add_child(scarf_tail)

	var head := MeshInstance3D.new()
	var hd := SphereMesh.new(); hd.radius = 0.64; hd.height = 1.22
	head.mesh = hd; head.material_override = fur_m
	head.position = Vector3(0.0, 2.12, -0.10)
	body_pivot.add_child(head)

	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new(); var em := SphereMesh.new(); em.radius = 0.095; eye.mesh = em; eye.material_override = dark_m; eye.position = Vector3(side * 0.24, 2.16, 0.46); body_pivot.add_child(eye)
		var glint := MeshInstance3D.new(); var gm := SphereMesh.new(); gm.radius = 0.032; glint.mesh = gm; glint.material_override = cream_m; glint.position = Vector3(side * 0.24 + 0.03, 2.19, 0.53); body_pivot.add_child(glint)
		var cheek := MeshInstance3D.new(); var ckm := SphereMesh.new(); ckm.radius = 0.12; cheek.mesh = ckm; cheek.material_override = blush_m; cheek.position = Vector3(side * 0.37, 2.00, 0.38); body_pivot.add_child(cheek)

	match kind:
		"squirrel":
			var cap := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.48; cm.bottom_radius = 0.64; cm.height = 0.44; cap.mesh = cm; cap.material_override = hat_m; cap.position = Vector3(0.0, 2.66, -0.12); body_pivot.add_child(cap)
			var brim := MeshInstance3D.new(); var brm := BoxMesh.new(); brm.size = Vector3(0.92, 0.08, 0.52); brim.mesh = brm; brim.material_override = dark_m; brim.position = Vector3(0.0, 2.46, 0.34); body_pivot.add_child(brim)
			var badge := MeshInstance3D.new(); var bdm := SphereMesh.new(); bdm.radius = 0.12; badge.mesh = bdm; badge.material_override = brass_m; badge.position = Vector3(0.0, 2.68, 0.40); body_pivot.add_child(badge)
			for side in [-1.0, 1.0]:
				var ear := MeshInstance3D.new(); var eam := SphereMesh.new(); eam.radius = 0.18; eam.height = 0.46; ear.mesh = eam; ear.material_override = fur_m; ear.position = Vector3(side * 0.50, 2.64, -0.22); ear.rotation_degrees = Vector3(-12.0, 0.0, -side * 18.0); body_pivot.add_child(ear)
			var tail := MeshInstance3D.new(); var tlm := SphereMesh.new(); tlm.radius = 0.52; tlm.height = 1.44; tail.mesh = tlm; tail.material_override = fur_m; tail.position = Vector3(0.0, 1.54, -1.08); tail.rotation_degrees = Vector3(-24.0, 0.0, 0.0); body_pivot.add_child(tail)
		"penguin":
			var belly := MeshInstance3D.new(); var blm := SphereMesh.new(); blm.radius = 0.44; belly.mesh = blm; belly.material_override = cream_m; belly.position = Vector3(0.0, 1.34, 0.24); body_pivot.add_child(belly)
			var beak := MeshInstance3D.new(); var bkm := CylinderMesh.new(); bkm.top_radius = 0.03; bkm.bottom_radius = 0.18; bkm.height = 0.30; beak.mesh = bkm; beak.material_override = brass_m; beak.position = Vector3(0.0, 2.02, 0.58); beak.rotation_degrees = Vector3(90.0, 0.0, 0.0); body_pivot.add_child(beak)
			var cap2 := MeshInstance3D.new(); var cm2 := CylinderMesh.new(); cm2.top_radius = 0.14; cm2.bottom_radius = 0.56; cm2.height = 0.60; cap2.mesh = cm2; cap2.material_override = hat_m; cap2.position = Vector3(0.0, 2.74, -0.12); body_pivot.add_child(cap2)
		"bear":
			for side in [-1.0, 1.0]:
				var ear := MeshInstance3D.new(); var erm := SphereMesh.new(); erm.radius = 0.22; ear.mesh = erm; ear.material_override = fur_m; ear.position = Vector3(side * 0.50, 2.62, -0.10); body_pivot.add_child(ear)
		"deer":
			for side in [-1.0, 1.0]:
				var ant := MeshInstance3D.new(); var anm := BoxMesh.new(); anm.size = Vector3(0.12, 0.72, 0.12); ant.mesh = anm; ant.material_override = cream_m; ant.position = Vector3(side * 0.38, 2.82, -0.10); ant.rotation_degrees = Vector3(0.0, 0.0, -side * 22.0); body_pivot.add_child(ant)
		"frog":
			var helmet := MeshInstance3D.new(); var hlm2 := CylinderMesh.new(); hlm2.top_radius = 0.44; hlm2.bottom_radius = 0.70; hlm2.height = 0.38; helmet.mesh = hlm2; helmet.material_override = brass_m; helmet.position = Vector3(0.0, 2.66, -0.10); body_pivot.add_child(helmet)
		_:
			for side in [-1.0, 1.0]:
				var ear := MeshInstance3D.new(); var e2 := PrismMesh.new(); e2.size = Vector3(0.32, 0.44, 0.20); ear.mesh = e2; ear.material_override = fur_m; ear.position = Vector3(side * 0.40, 2.70, -0.10); ear.rotation_degrees = Vector3(0.0, 0.0, -side * 16.0); body_pivot.add_child(ear)

	# Iconic spinning Brass Wind-Up Key at rear
	wind_key = Node3D.new()
	wind_key.position = Vector3(0.0, 1.06, -1.62)
	var k_stem := MeshInstance3D.new()
	var ksm := CylinderMesh.new(); ksm.top_radius = 0.09; ksm.bottom_radius = 0.09; ksm.height = 0.56
	k_stem.mesh = ksm; k_stem.material_override = brass_m
	k_stem.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	wind_key.add_child(k_stem)
	for side in [-1.0, 1.0]:
		var kw := MeshInstance3D.new()
		var kwm := TorusMesh.new(); kwm.inner_radius = 0.17; kwm.outer_radius = 0.32
		kw.mesh = kwm; kw.material_override = brass_m
		kw.position = Vector3(side * 0.32, 0.0, -0.34)
		kw.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		wind_key.add_child(kw)
	body_pivot.add_child(wind_key)

	# Chunky toy wheels with brass hubcaps
	var w_mesh := CylinderMesh.new(); w_mesh.top_radius = 0.50; w_mesh.bottom_radius = 0.50; w_mesh.height = 0.42
	var hub_m := CylinderMesh.new(); hub_m.top_radius = 0.25; hub_m.bottom_radius = 0.25; hub_m.height = 0.46
	for cfg in [
		{"x": -1.06, "z": 0.98, "front": true},
		{"x":  1.06, "z": 0.98, "front": true},
		{"x": -1.12, "z": -0.94, "front": false},
		{"x":  1.12, "z": -0.94, "front": false},
	]:
		var wn := Node3D.new()
		wn.position = Vector3(float(cfg["x"]), 0.50, float(cfg["z"]))
		var tire := MeshInstance3D.new(); tire.mesh = w_mesh; tire.material_override = dark_m; tire.rotation_degrees = Vector3(0.0, 0.0, 90.0); wn.add_child(tire)
		var hub := MeshInstance3D.new(); hub.mesh = hub_m; hub.material_override = brass_m; hub.rotation_degrees = Vector3(0.0, 0.0, 90.0); wn.add_child(hub)
		body_pivot.add_child(wn)
		if bool(cfg["front"]):
			wheels_front.append(wn)
		else:
			wheels_rear.append(wn)

	# Continuous Drift Spark Fountain CPUParticles3D on BOTH rear wheels!
	_spark_mat = StandardMaterial3D.new()
	_spark_mat.albedo_color = CPConstants.DRIFT_COLORS[0]
	_spark_mat.emission_enabled = true
	_spark_mat.emission = CPConstants.DRIFT_COLORS[0]
	_spark_mat.emission_energy_multiplier = 2.4
	_spark_mat.vertex_color_use_as_albedo = false
	var sp_mesh := BoxMesh.new(); sp_mesh.size = Vector3(0.18, 0.18, 0.52)
	for side in [-1.0, 1.0]:
		var sp := CPUParticles3D.new()
		sp.emitting = false
		sp.amount = 22
		sp.lifetime = 0.34
		sp.local_coords = false
		sp.direction = Vector3(side * 0.45, 0.65, -1.0)
		sp.spread = 36.0
		sp.initial_velocity_min = 6.5
		sp.initial_velocity_max = 12.5
		sp.gravity = Vector3(0.0, -18.0, 0.0)
		sp.position = Vector3(side * 1.12, 0.25, -1.05)
		sp.mesh = sp_mesh
		sp.material_override = _spark_mat
		body_pivot.add_child(sp)
		if side < 0.0:
			sparks_l = sp
		else:
			sparks_r = sp

	# Soft white snow dust puffs under rear tires
	dust_puffs = CPUParticles3D.new()
	dust_puffs.emitting = false
	dust_puffs.amount = 18
	dust_puffs.lifetime = 0.45
	dust_puffs.local_coords = false
	dust_puffs.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust_puffs.emission_box_extents = Vector3(1.1, 0.12, 0.25)
	dust_puffs.direction = Vector3(0.0, 0.45, -1.0)
	dust_puffs.spread = 28.0
	dust_puffs.initial_velocity_min = 2.0
	dust_puffs.initial_velocity_max = 4.6
	dust_puffs.gravity = Vector3(0.0, 0.6, 0.0)
	dust_puffs.scale_amount_min = 0.6
	dust_puffs.scale_amount_max = 1.6
	dust_puffs.position = Vector3(0.0, 0.22, -1.2)
	var puff_m := SphereMesh.new(); puff_m.radius = 0.26; puff_m.height = 0.52; puff_m.radial_segments = 6; puff_m.rings = 4
	dust_puffs.mesh = puff_m
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.94, 0.97, 1.0, 0.58)
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.roughness = 1.0
	dust_puffs.material_override = pm
	body_pivot.add_child(dust_puffs)

	# World-space curving ground drift ribbons (ImmediateMesh rendered in world coords!)
	_ribbon_mesh = ImmediateMesh.new()
	_ribbon_mat = StandardMaterial3D.new()
	_ribbon_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ribbon_mat.vertex_color_use_as_albedo = true
	_ribbon_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ribbon_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ribbon_mat.no_depth_test = false
	_ribbon_mi = MeshInstance3D.new()
	_ribbon_mi.top_level = true
	_ribbon_mi.mesh = _ribbon_mesh
	_ribbon_mi.material_override = _ribbon_mat
	add_child(_ribbon_mi)

	aura_light = OmniLight3D.new()
	aura_light.position = Vector3(0.0, 1.4, -1.2)
	aura_light.omni_range = 9.0
	aura_light.light_energy = 0.0
	add_child(aura_light)

func trigger_squash(val: float) -> void:
	_squash = val

func clear_trails() -> void:
	_trail_l.clear()
	_trail_r.clear()
	_trail_cols.clear()
	if _ribbon_mesh != null:
		_ribbon_mesh.clear_surfaces()

func update_visuals(dt: float, speed: float, steer: float, drift_active: bool, drift_dir: float, drift_tier: int, boost_left: float, fever_active: bool, grounded: bool) -> void:
	if wind_key != null:
		wind_key.rotation.z += dt * (1.6 + absf(speed) * 0.28 + (7.5 if boost_left > 0.0 else 0.0))
	if scarf_tail != null:
		scarf_tail.rotation.y = deg_to_rad(-14.0 + steer * 28.0 + (drift_dir * 22.0 if drift_active else 0.0) + sin(Time.get_ticks_msec() * 0.018) * (6.0 + absf(speed) * 0.4))
	for wf in wheels_front:
		wf.rotation.y = -steer * 0.46 + (_slip_yaw * 0.35)
	for wr in wheels_rear:
		wr.rotation.x += dt * speed * 1.45

	# Expressive drift tail swing-out (slip yaw), corner roll, and hop squash-and-stretch!
	var target_slip := (-drift_dir * lerpf(0.28, 0.46, clampf(absf(steer), 0.0, 1.0))) if drift_active else (-steer * 0.05)
	_slip_yaw = lerpf(_slip_yaw, target_slip, minf(1.0, dt * 11.0))
	_squash = lerpf(_squash, 1.0, minf(1.0, dt * 12.0))
	if body_pivot != null:
		body_pivot.rotation.y = _slip_yaw
		var target_roll := steer * 0.09 + (drift_dir * (0.08 + drift_tier * 0.025) if drift_active else 0.0)
		body_pivot.rotation.z = lerpf(body_pivot.rotation.z, target_roll, minf(1.0, dt * 11.0))
		body_pivot.scale = Vector3(1.0 / sqrt(maxf(_squash, 0.5)), _squash, 1.0 / sqrt(maxf(_squash, 0.5)))

	# Particles & curving ground drift ribbons
	var show_sparks := (drift_active or boost_left > 0.0 or fever_active) and absf(speed) > 6.0 and grounded
	var glow_col: Color = Color("ffe17d") if fever_active else (CPConstants.DRIFT_COLORS[clampi(drift_tier, 0, 3)] if drift_active else Color("ffcb57"))
	if sparks_l != null:
		sparks_l.emitting = show_sparks
		sparks_r.emitting = show_sparks
		_spark_mat.albedo_color = glow_col
		_spark_mat.emission = glow_col
		_spark_mat.emission_energy_multiplier = 2.6 if (boost_left > 0.0 or fever_active) else 1.7 + drift_tier * 0.45
	if dust_puffs != null:
		dust_puffs.emitting = grounded and absf(speed) > 9.0

	if aura_light != null:
		aura_light.light_color = glow_col
		aura_light.light_energy = (2.8 if fever_active else (2.2 if boost_left > 0.0 else 1.0 + drift_tier * 0.55)) if show_sparks else 0.0

	# Record & render curving world-space ribbon trails behind BOTH rear wheels!
	if _ribbon_mesh == null or not is_inside_tree() or not body_pivot.is_inside_tree():
		return
	_trail_timer += dt
	if _trail_timer >= 0.018:
		_trail_timer = 0.0
		if show_sparks:
			var t_l := body_pivot.to_global(Vector3(-1.08, 0.14, -1.25))
			var t_r := body_pivot.to_global(Vector3( 1.08, 0.14, -1.25))
			_trail_l.push_front(t_l)
			_trail_r.push_front(t_r)
			_trail_cols.push_front(Color(glow_col.r, glow_col.g, glow_col.b, 0.90 if (boost_left > 0.0 or fever_active) else (0.55 + drift_tier * 0.12)))
		elif not _trail_l.is_empty():
			_trail_l.pop_back()
			_trail_r.pop_back()
			_trail_cols.pop_back()
		while _trail_l.size() > 26:
			_trail_l.pop_back()
			_trail_r.pop_back()
			_trail_cols.pop_back()

	_ribbon_mesh.clear_surfaces()
	var cnt := _trail_l.size()
	if cnt >= 2:
		_ribbon_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for side_idx in 2:
			var arr := _trail_l if side_idx == 0 else _trail_r
			for i in range(cnt - 1):
				var f0 := 1.0 - float(i) / float(cnt)
				var f1 := 1.0 - float(i + 1) / float(cnt)
				var hw0 := (0.20 + drift_tier * 0.06 + (0.10 if boost_left > 0.0 else 0.0)) * f0
				var hw1 := (0.20 + drift_tier * 0.06 + (0.10 if boost_left > 0.0 else 0.0)) * f1
				var p0 := arr[i]
				var p1 := arr[i + 1]
				var seg_dir := (p0 - p1).normalized()
				var side_v := seg_dir.cross(Vector3.UP).normalized()
				var c0 := Color(_trail_cols[i].r, _trail_cols[i].g, _trail_cols[i].b, _trail_cols[i].a * f0)
				var c1 := Color(_trail_cols[i + 1].r, _trail_cols[i + 1].g, _trail_cols[i + 1].b, _trail_cols[i + 1].a * f1)
				_ribbon_mesh.surface_set_color(c0); _ribbon_mesh.surface_add_vertex(p0 - side_v * hw0)
				_ribbon_mesh.surface_set_color(c0); _ribbon_mesh.surface_add_vertex(p0 + side_v * hw0)
				_ribbon_mesh.surface_set_color(c1); _ribbon_mesh.surface_add_vertex(p1 - side_v * hw1)
				_ribbon_mesh.surface_set_color(c0); _ribbon_mesh.surface_add_vertex(p0 + side_v * hw0)
				_ribbon_mesh.surface_set_color(c1); _ribbon_mesh.surface_add_vertex(p1 + side_v * hw1)
				_ribbon_mesh.surface_set_color(c1); _ribbon_mesh.surface_add_vertex(p1 - side_v * hw1)
		_ribbon_mesh.surface_end()
