class_name CPDioramaBuilder
extends Node3D

# Monumental Walnut-and-Brass Music Box diorama + Rounded Toy-Block Winter Village
# with alpine mountain horizon ring, hero Clock Tower, spiral tinsel garlands,
# warm cottage windows on all walls, doors, wreaths, snowmen, and gift piles.

var _wind_key: Node3D
var _gears: Array[Node3D] = []
var _tree_bulbs: Array[MeshInstance3D] = []
var _topper: Node3D
var _moon: Node3D
var _snow: CPUParticles3D
var _stars: Node3D
var _sky_env: WorldEnvironment
var _bulb_mats: Array[StandardMaterial3D] = []
var _win_mat: StandardMaterial3D
var _topper_mat: StandardMaterial3D
var _house_positions: Array[Vector3] = []

func build(night_cfg: Dictionary) -> void:
	_build_environment(night_cfg)
	_build_mountain_ring()
	_build_music_box_base()
	_build_giant_tree()
	_build_village()
	_build_clock_tower()
	_build_pines_and_lamps()
	_build_snowmen_and_gift_piles()
	_build_snow()

func _mat(col: Color, rough: float = 0.72, metal: float = 0.0, emit_col: Color = Color(0, 0, 0), emit_e: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if emit_e > 0.0:
		m.emission_enabled = true
		m.emission = emit_col
		m.emission_energy_multiplier = emit_e
	return m

func _build_environment(night_cfg: Dictionary) -> void:
	var sky_col: Color = night_cfg.get("sky", CPConstants.COL_MIDNIGHT)
	var fog_col: Color = night_cfg.get("fog", CPConstants.COL_HORIZON)

	_sky_env = WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var psky := ProceduralSkyMaterial.new()
	psky.sky_top_color = Color("0d2040")
	psky.sky_horizon_color = Color("315382")
	psky.ground_bottom_color = Color("0a172d")
	psky.ground_horizon_color = Color("244168")
	sky.sky_material = psky
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_color = Color("7ea4cf")
	env.ambient_light_energy = 0.72
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.02
	env.glow_enabled = true
	env.glow_intensity = 0.58
	env.glow_bloom = 0.16
	env.glow_hdr_threshold = 0.90
	env.fog_enabled = true
	env.fog_light_color = Color("244066")
	env.fog_density = 0.0016
	_sky_env.environment = env
	add_child(_sky_env)

	# Crisp cool moonlight key with soft shadows
	var moon_light := DirectionalLight3D.new()
	moon_light.rotation_degrees = Vector3(-40.0, -32.0, 0.0)
	moon_light.light_color = Color("cce2ff")
	moon_light.light_energy = 0.88
	moon_light.shadow_enabled = true
	moon_light.shadow_bias = 0.04
	moon_light.directional_shadow_max_distance = 290.0
	add_child(moon_light)

	# Cozy golden village hearth lights radiating warm amber contrast across the snow & track!
	var warm_fill := OmniLight3D.new()
	warm_fill.position = Vector3(0.0, 32.0, 0.0)
	warm_fill.light_color = Color("ffd082")
	warm_fill.light_energy = 5.4
	warm_fill.omni_range = 190.0
	warm_fill.omni_attenuation = 1.2
	add_child(warm_fill)

	for lp in [Vector3(-18.0, 12.0, 84.0), Vector3(38.0, 14.0, 74.0), Vector3(24.0, 18.0, -52.0)]:
		var pool := OmniLight3D.new()
		pool.position = lp
		pool.light_color = Color("ffd385")
		pool.light_energy = 3.2
		pool.omni_range = 62.0
		pool.omni_attenuation = 1.35
		add_child(pool)

	# Glowing crescent moon with warm aura
	_moon = Node3D.new()
	_moon.position = Vector3(115.0, 114.0, -240.0)
	var m_disc := MeshInstance3D.new()
	var ms := SphereMesh.new(); ms.radius = 22.0; ms.height = 44.0
	m_disc.mesh = ms
	m_disc.material_override = _mat(Color("fff1c2"), 0.9, 0.0, Color("ffe59e"), 1.55)
	_moon.add_child(m_disc)
	add_child(_moon)

	# Starfield scattered across full dome
	_stars = Node3D.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261225
	var s_mesh := SphereMesh.new(); s_mesh.radius = 0.72; s_mesh.height = 1.44
	var s_mat := _mat(Color("fff6db"), 0.4, 0.0, Color("ffeec4"), 2.0)
	for i in 120:
		var ang := rng.randf() * TAU
		var elev := rng.randf_range(0.16, 1.15)
		var dist := rng.randf_range(220.0, 310.0)
		var star := MeshInstance3D.new()
		star.mesh = s_mesh; star.material_override = s_mat
		star.position = Vector3(
			cos(ang) * cos(elev) * dist,
			sin(elev) * dist + 14.0,
			sin(ang) * cos(elev) * dist
		)
		star.scale = Vector3.ONE * rng.randf_range(0.45, 1.45)
		_stars.add_child(star)
	add_child(_stars)

	# Undulating aurora curtains wrapping wide across the horizon sky
	var a_mat := CPMaterialFactory.aurora_shader_material()
	for k in 5:
		var ang := -0.9 + float(k) * 0.85
		var ribbon := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(280.0, 62.0)
		plane.subdivide_width = 18
		ribbon.mesh = plane
		ribbon.material_override = a_mat
		var d := 230.0
		ribbon.position = Vector3(cos(ang) * d, 92.0 + float(k % 2) * 18.0, sin(ang) * d)
		ribbon.look_at_from_position(ribbon.position, Vector3(0.0, 42.0, 0.0), Vector3.UP)
		ribbon.rotate_object_local(Vector3.RIGHT, PI * 0.45)
		add_child(ribbon)

func _build_mountain_ring() -> void:
	# Soft rounded overlapping alpine ridge silhouettes (storybook hills, zero sharp cones!)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var m_dark := _mat(Color("1c3454"), 0.96)
	var m_mid := _mat(Color("284870"), 0.96)
	var cap_m := _mat(Color("8eaecd"), 0.92)
	var count := 24
	for i in count:
		var ang := TAU * float(i) / float(count) + rng.randf_range(-0.08, 0.08)
		var dist := rng.randf_range(184.0, 232.0)
		var w_rad := rng.randf_range(58.0, 88.0)
		var h_sc := rng.randf_range(0.55, 1.05)
		var mound := MeshInstance3D.new()
		var sm := SphereMesh.new(); sm.radius = w_rad; sm.height = w_rad * 1.15; sm.radial_segments = 10; sm.rings = 5
		mound.mesh = sm
		mound.material_override = m_dark if (i % 2 == 0) else m_mid
		mound.position = Vector3(cos(ang) * dist, -20.0 + (h_sc - 0.5) * 16.0, sin(ang) * dist)
		mound.scale = Vector3(1.15, h_sc, 0.85)
		mound.rotation.y = -ang
		add_child(mound)
		# Soft snow dusting crest
		var snow_cap := MeshInstance3D.new()
		var cm := SphereMesh.new(); cm.radius = w_rad * 0.62; cm.height = w_rad * 0.52; cm.radial_segments = 10; cm.rings = 4
		snow_cap.mesh = cm; snow_cap.material_override = cap_m
		snow_cap.position = mound.position + Vector3(0.0, w_rad * 0.40 * h_sc, 0.0)
		snow_cap.scale = Vector3(1.1, h_sc * 0.85, 0.8)
		snow_cap.rotation.y = -ang
		add_child(snow_cap)

func _build_music_box_base() -> void:
	var walnut := CPMaterialFactory.walnut_material(false)
	var walnut_dark := CPMaterialFactory.walnut_material(true)
	var brass := CPMaterialFactory.brass_material()
	var felt_snow := CPMaterialFactory.felt_snow_material()

	var snow_top := MeshInstance3D.new()
	var scyl := CylinderMesh.new()
	scyl.top_radius = 128.0; scyl.bottom_radius = 130.0; scyl.height = 4.0; scyl.radial_segments = 64
	snow_top.mesh = scyl; snow_top.material_override = felt_snow
	snow_top.position = Vector3(0.0, -2.0, 0.0)
	add_child(snow_top)

	var drum := MeshInstance3D.new()
	var dcyl := CylinderMesh.new()
	dcyl.top_radius = 132.0; dcyl.bottom_radius = 136.0; dcyl.height = 24.0; dcyl.radial_segments = 64
	drum.mesh = dcyl; drum.material_override = walnut
	drum.position = Vector3(0.0, -14.0, 0.0)
	add_child(drum)

	for ry in [-3.2, -24.0]:
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 130.5 if ry > -10 else 134.0
		torus.outer_radius = 134.2 if ry > -10 else 138.0
		torus.rings = 64; torus.ring_segments = 12
		ring.mesh = torus; ring.material_override = brass
		ring.position = Vector3(0.0, ry, 0.0)
		add_child(ring)

	var rim := MeshInstance3D.new()
	var rcyl := CylinderMesh.new()
	rcyl.top_radius = 139.0; rcyl.bottom_radius = 142.0; rcyl.height = 5.0; rcyl.radial_segments = 64
	rim.mesh = rcyl; rim.material_override = walnut_dark
	rim.position = Vector3(0.0, -28.0, 0.0)
	add_child(rim)

	# Monumental brass wind-up key jutting proudly out the side!
	_wind_key = Node3D.new()
	_wind_key.position = Vector3(136.0, -12.0, 26.0)
	_wind_key.rotation_degrees = Vector3(0.0, -12.0, 0.0)
	var shaft := MeshInstance3D.new()
	var sh_m := CylinderMesh.new(); sh_m.top_radius = 2.6; sh_m.bottom_radius = 2.6; sh_m.height = 24.0
	shaft.mesh = sh_m; shaft.material_override = brass
	shaft.rotation_degrees = Vector3(0.0, 0.0, 90.0); shaft.position = Vector3(10.0, 0.0, 0.0)
	_wind_key.add_child(shaft)
	for side in [-1.0, 1.0]:
		var wing := MeshInstance3D.new()
		var wt := TorusMesh.new(); wt.inner_radius = 6.2; wt.outer_radius = 11.4; wt.rings = 24; wt.ring_segments = 10
		wing.mesh = wt; wing.material_override = brass
		wing.position = Vector3(24.0, side * 10.5, 0.0); wing.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		_wind_key.add_child(wing)
	add_child(_wind_key)

	# Drifting warm paper sky lanterns rising around the giant spruce
	var lantern_m := CylinderMesh.new(); lantern_m.top_radius = 1.05; lantern_m.bottom_radius = 0.78; lantern_m.height = 1.85
	var lantern_mat := _mat(Color("ffd98c"), 0.5, 0.0, Color("ffbb54"), 1.85)
	var lanterns := Node3D.new()
	for li in 16:
		var ang := TAU * float(li) / 16.0
		var rad := 42.0 + float(li % 4) * 18.0
		var ln := MeshInstance3D.new()
		ln.mesh = lantern_m; ln.material_override = lantern_mat
		ln.position = Vector3(cos(ang) * rad, 24.0 + float(li % 5) * 9.0, sin(ang) * rad)
		lanterns.add_child(ln)
	add_child(lanterns)
	_gears.append(lanterns)

	# Rotating miniature brass music-box train ring circling the tree!
	var t_ring := Node3D.new()
	t_ring.name = "MiniExpress"
	t_ring.position = Vector3(0.0, 1.9, 0.0)
	var rail_m := TorusMesh.new(); rail_m.inner_radius = 27.6; rail_m.outer_radius = 28.4; rail_m.rings = 56
	var rail := MeshInstance3D.new(); rail.mesh = rail_m; rail.material_override = brass; t_ring.add_child(rail)
	var car_box := BoxMesh.new(); car_box.size = Vector3(2.4, 2.2, 4.8)
	var win_box := BoxMesh.new(); win_box.size = Vector3(2.55, 0.92, 1.15)
	var car_colors := [Color("c6383c"), Color("1b6a58"), Color("b88232")]
	for ci in 3:
		var ca := float(ci) * 0.22
		var car := Node3D.new()
		car.position = Vector3(cos(ca) * 28.0, 1.35, sin(ca) * 28.0)
		car.rotation.y = -ca
		var cb := MeshInstance3D.new(); cb.mesh = car_box; cb.material_override = _mat(car_colors[ci], 0.36, 0.14); car.add_child(cb)
		var cw := MeshInstance3D.new(); cw.mesh = win_box; cw.material_override = _mat(Color("ffe89e"), 0.25, 0.0, Color("ffd970"), 2.0); cw.position.y = 0.2; car.add_child(cw)
		var cr := MeshInstance3D.new(); var crm := BoxMesh.new(); crm.size = Vector3(2.6, 0.38, 5.0); cr.mesh = crm; cr.material_override = felt_snow; cr.position.y = 1.25; car.add_child(cr)
		t_ring.add_child(car)
	add_child(t_ring)
	_gears.append(t_ring)

	# Inner visible brass gear ring under the Christmas tree
	for idx in 3:
		var gnode := Node3D.new()
		var r := 24.0 - idx * 5.0
		gnode.position = Vector3(0.0, 0.45 + idx * 0.45, 0.0)
		var base_t := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = r - 1.6; tm.outer_radius = r; tm.rings = 36; tm.ring_segments = 8
		base_t.mesh = tm; base_t.material_override = brass; gnode.add_child(base_t)
		var teeth := 12 + idx * 4
		var tbox := BoxMesh.new(); tbox.size = Vector3(1.6, 0.7, 2.6)
		for ti in teeth:
			var a := TAU * float(ti) / float(teeth)
			var tooth := MeshInstance3D.new()
			tooth.mesh = tbox; tooth.material_override = brass
			tooth.position = Vector3(cos(a) * r, 0.0, sin(a) * r); tooth.rotation.y = -a
			gnode.add_child(tooth)
		add_child(gnode)
		_gears.append(gnode)

func _build_giant_tree() -> void:
	var tree_root := Node3D.new()
	add_child(tree_root)

	var trunk := MeshInstance3D.new()
	var trm := CylinderMesh.new(); trm.top_radius = 4.2; trm.bottom_radius = 5.6; trm.height = 14.0
	trunk.mesh = trm; trunk.material_override = CPMaterialFactory.walnut_material(false)
	trunk.position = Vector3(0.0, 7.0, 0.0)
	tree_root.add_child(trunk)

	var pine_a := CPMaterialFactory.pine_material(false)
	var pine_b := CPMaterialFactory.pine_material(true)
	var snow_cap := _mat(Color("d8e8f4"), 0.88)
	var garland_mat := _mat(Color("ffd970"), 0.25, 0.45, Color("ffbe48"), 1.65)
	var brass_m := CPMaterialFactory.brass_material()

	var tiers := [
		{"y": 17.0, "r": 25.0, "h": 19.0},
		{"y": 29.0, "r": 20.5, "h": 17.0},
		{"y": 40.0, "r": 16.0, "h": 15.0},
		{"y": 49.5, "r": 11.2, "h": 13.0},
		{"y": 57.5, "r": 6.8,  "h": 10.5},
	]
	_bulb_mats = [
		_mat(Color("ffe082"), 0.22, 0.2, Color("ffcb54"), 2.0),
		_mat(Color("78ebff"), 0.22, 0.2, Color("4edcf8"), 1.8),
		_mat(Color("ff7c8a"), 0.22, 0.2, Color("ff5268"), 1.8),
	]
	var bulb_mesh := SphereMesh.new(); bulb_mesh.radius = 0.72; bulb_mesh.height = 1.44
	var fairy_mesh := SphereMesh.new(); fairy_mesh.radius = 0.42; fairy_mesh.height = 0.84

	for ti in tiers.size():
		var cfg: Dictionary = tiers[ti]
		var r_base := float(cfg["r"])
		var h_tier := float(cfg["h"])
		var y_mid := float(cfg["y"])
		# Layered scalloped star-pine cone (two rotated 8-sided bough skirts look hand-carved!)
		for sub in 2:
			var cone := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 1.0
			cm.bottom_radius = r_base * (1.0 if sub == 0 else 0.94)
			cm.height = h_tier
			cm.radial_segments = 12
			cone.mesh = cm
			cone.material_override = pine_a if (ti + sub) % 2 == 0 else pine_b
			cone.position = Vector3(0.0, y_mid + float(sub) * 0.65, 0.0)
			cone.rotation.y = float(sub) * (PI / 12.0) + float(ti) * 0.25
			tree_root.add_child(cone)

		# Draped felt-snow fringe ring
		var cap := MeshInstance3D.new()
		var ctm := TorusMesh.new()
		ctm.inner_radius = r_base * 0.85; ctm.outer_radius = r_base * 0.98
		ctm.rings = 24; ctm.ring_segments = 8
		cap.mesh = ctm; cap.material_override = snow_cap
		cap.position = Vector3(0.0, y_mid - h_tier * 0.44, 0.0)
		tree_root.add_child(cap)

		# Glowing golden beaded tinsel garland draping around each tier!
		var beads := 28 - ti * 4
		for bi in beads:
			var ang := TAU * float(bi) / float(beads) + float(ti) * 0.4
			var drape := sin(ang * 5.0) * 1.15
			var rad := r_base * lerpf(0.86, 0.60, (float(drape + 1.15) / 2.3) * 0.25)
			var fy := y_mid - h_tier * 0.24 + drape
			var fairy := MeshInstance3D.new()
			fairy.mesh = fairy_mesh; fairy.material_override = garland_mat
			fairy.position = Vector3(cos(ang) * rad, fy, sin(ang) * rad)
			tree_root.add_child(fairy)

		# Painted glass ornament baubles
		var count := 14 - ti * 2
		for bi in count:
			var ang := TAU * float(bi) / float(count) + float(ti) * 0.55
			var rad := r_base * 0.92
			var bulb := MeshInstance3D.new()
			bulb.mesh = bulb_mesh; bulb.material_override = _bulb_mats[(bi + ti) % _bulb_mats.size()]
			bulb.position = Vector3(cos(ang) * rad, y_mid - h_tier * 0.36, sin(ang) * rad)
			tree_root.add_child(bulb)
			_tree_bulbs.append(bulb)

	# Glowing Brass 8-point Star Topper with ring halo
	_topper = Node3D.new()
	_topper.position = Vector3(0.0, 66.2, 0.0)
	_topper_mat = _mat(CPConstants.COL_GOLD, 0.16, 0.72, Color("ffdc75"), 2.15)
	for axis in 4:
		var spike := MeshInstance3D.new()
		var bm := BoxMesh.new(); bm.size = Vector3(1.6, 10.2, 1.6)
		spike.mesh = bm; spike.material_override = _topper_mat
		spike.rotation_degrees = Vector3(0.0, 0.0, axis * 45.0)
		_topper.add_child(spike)
	var halo := MeshInstance3D.new()
	var hm := TorusMesh.new(); hm.inner_radius = 4.6; hm.outer_radius = 5.15; hm.rings = 24
	halo.mesh = hm; halo.material_override = brass_m; _topper.add_child(halo)
	tree_root.add_child(_topper)

func _build_village() -> void:
	_win_mat = _mat(CPConstants.COL_WINDOW, 0.28, 0.0, Color("ffda7a"), 1.95)
	var frame_m := _mat(Color("f5ebd6"), 0.7)
	var door_m := CPMaterialFactory.walnut_material(true)
	var wreath_m := _mat(Color("1c6e58"), 0.75)
	var ribbon_m := _mat(CPConstants.COL_CRIMSON, 0.45)
	var roof_snow := _mat(Color("d6e6f2"), 0.90)
	var wall_colors := [Color("ae433e"), Color("2f5b78"), Color("246d62"), Color("b27b42"), Color("87404e")]

	var houses: Array[Vector3] = [
		Vector3(38.0, 0.0, 44.0), Vector3(-38.0, 0.0, 46.0),
		Vector3(50.0, 0.0, 12.0), Vector3(-50.0, 0.0, -8.0),
		Vector3(38.0, 0.0, -42.0), Vector3(-38.0, 0.0, -44.0),
		Vector3(16.0, 0.0, 58.0), Vector3(-18.0, 0.0, 56.0),
		Vector3(58.0, 0.0, -28.0), Vector3(-58.0, 0.0, 32.0),
	]
	_house_positions = houses
	for i in houses.size():
		var h := Node3D.new()
		h.position = houses[i]
		h.look_at_from_position(houses[i], Vector3(0.0, 0.0, 0.0), Vector3.UP)
		var sc := 0.85 + float(i % 3) * 0.20
		h.scale = Vector3.ONE * sc

		var body := MeshInstance3D.new()
		var bm := BoxMesh.new(); bm.size = Vector3(11.0, 9.5, 9.0)
		body.mesh = bm; body.material_override = _mat(wall_colors[i % wall_colors.size()], 0.62)
		body.position = Vector3(0.0, 4.75, 0.0)
		h.add_child(body)

		var roof := MeshInstance3D.new()
		var rm := PrismMesh.new(); rm.size = Vector3(13.2, 6.4, 11.2)
		roof.mesh = rm; roof.material_override = roof_snow
		roof.position = Vector3(0.0, 12.6, 0.0)
		h.add_child(roof)

		# Eave trim board
		var eave := MeshInstance3D.new()
		var em := BoxMesh.new(); em.size = Vector3(13.0, 0.55, 10.8)
		eave.mesh = em; eave.material_override = door_m
		eave.position = Vector3(0.0, 9.45, 0.0)
		h.add_child(eave)

		# Warm mullioned windows on ALL FOUR walls so no blank box ever shows!
		for sz in [-4.56, 4.56]:
			for wx in [-2.7, 2.7]:
				var fr := MeshInstance3D.new()
				var fm := BoxMesh.new(); fm.size = Vector3(2.6, 2.8, 0.22)
				fr.mesh = fm; fr.material_override = frame_m
				fr.position = Vector3(wx, 5.4, sz)
				h.add_child(fr)
				var win := MeshInstance3D.new()
				var wm := BoxMesh.new(); wm.size = Vector3(2.1, 2.3, 0.28)
				win.mesh = wm; win.material_override = _win_mat
				win.position = Vector3(wx, 5.4, sz)
				h.add_child(win)
		for sx in [-5.56, 5.56]:
			var fr2 := MeshInstance3D.new()
			var fm2 := BoxMesh.new(); fm2.size = Vector3(0.22, 2.6, 2.6)
			fr2.mesh = fm2; fr2.material_override = frame_m
			fr2.position = Vector3(sx, 5.4, 0.0)
			h.add_child(fr2)
			var win2 := MeshInstance3D.new()
			var wm2 := BoxMesh.new(); wm2.size = Vector3(0.28, 2.1, 2.1)
			win2.mesh = wm2; win2.material_override = _win_mat
			win2.position = Vector3(sx, 5.4, 0.0)
			h.add_child(win2)

		# Cute front door + holiday wreath
		var door := MeshInstance3D.new()
		var dm := BoxMesh.new(); dm.size = Vector3(2.2, 3.6, 0.30)
		door.mesh = dm; door.material_override = door_m
		door.position = Vector3(0.0, 1.8, -4.58)
		h.add_child(door)
		var wreath := MeshInstance3D.new()
		var wrm := TorusMesh.new(); wrm.inner_radius = 0.45; wrm.outer_radius = 0.72
		wreath.mesh = wrm; wreath.material_override = wreath_m
		wreath.position = Vector3(0.0, 2.55, -4.78); wreath.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		h.add_child(wreath)
		var bow := MeshInstance3D.new()
		var bwm := BoxMesh.new(); bwm.size = Vector3(0.42, 0.28, 0.18)
		bow.mesh = bwm; bow.material_override = ribbon_m
		bow.position = Vector3(0.0, 1.98, -4.82)
		h.add_child(bow)

		var chim := MeshInstance3D.new()
		var chm := BoxMesh.new(); chm.size = Vector3(1.8, 4.2, 1.8)
		chim.mesh = chm; chim.material_override = door_m
		chim.position = Vector3(3.2, 14.0, -1.6)
		h.add_child(chim)
		add_child(h)

func _build_clock_tower() -> void:
	# Iconic Storybook Post-Office Clock Tower landmark rising beside the square!
	var tw := Node3D.new()
	tw.position = Vector3(22.0, 0.0, -54.0)
	var brick := _mat(Color("9d3b38"), 0.58)
	var walnut := CPMaterialFactory.walnut_material(true)
	var brass := CPMaterialFactory.brass_material()
	var face_m := _mat(Color("fff2c4"), 0.3, 0.0, Color("ffe294"), 1.95)
	var spire_m := _mat(Color("1f4260"), 0.45, 0.15)
	var hand_m := _mat(Color("261c14"), 0.7)

	var body := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(10.5, 29.0, 10.5)
	body.mesh = bm; body.material_override = brick; body.position.y = 14.5
	tw.add_child(body)
	var cornice := MeshInstance3D.new()
	var cm := BoxMesh.new(); cm.size = Vector3(12.2, 1.4, 12.2)
	cornice.mesh = cm; cornice.material_override = brass; cornice.position.y = 29.2
	tw.add_child(cornice)
	var spire := MeshInstance3D.new()
	var sm := CylinderMesh.new(); sm.top_radius = 0.6; sm.bottom_radius = 7.4; sm.height = 17.0; sm.radial_segments = 4
	spire.mesh = sm; spire.material_override = spire_m; spire.position.y = 38.2; spire.rotation_degrees.y = 45.0
	tw.add_child(spire)
	var finial := MeshInstance3D.new()
	var fm := SphereMesh.new(); fm.radius = 1.25
	finial.mesh = fm; finial.material_override = brass; finial.position.y = 47.4
	tw.add_child(finial)
	# Illuminated clock face on 4 sides!
	for deg in [0.0, 90.0, 180.0, 270.0]:
		var holder := Node3D.new()
		holder.position = Vector3(0.0, 23.0, 0.0)
		holder.rotation_degrees.y = deg
		var dial := MeshInstance3D.new()
		var dm := CylinderMesh.new(); dm.top_radius = 3.2; dm.bottom_radius = 3.2; dm.height = 0.35
		dial.mesh = dm; dial.material_override = face_m
		dial.rotation_degrees.x = 90.0; dial.position.z = 5.32
		holder.add_child(dial)
		var ring := MeshInstance3D.new()
		var rm := TorusMesh.new(); rm.inner_radius = 3.0; rm.outer_radius = 3.55
		ring.mesh = rm; ring.material_override = brass
		ring.rotation_degrees.x = 90.0; ring.position.z = 5.4
		holder.add_child(ring)
		var h1 := MeshInstance3D.new(); var hm1 := BoxMesh.new(); hm1.size = Vector3(0.32, 2.1, 0.25)
		h1.mesh = hm1; h1.material_override = hand_m; h1.position = Vector3(0.0, 0.85, 5.56); holder.add_child(h1)
		var h2 := MeshInstance3D.new(); var hm2 := BoxMesh.new(); hm2.size = Vector3(1.6, 0.3, 0.25)
		h2.mesh = hm2; h2.material_override = hand_m; h2.position = Vector3(0.7, 0.0, 5.56); holder.add_child(h2)
		tw.add_child(holder)
	add_child(tw)

func _too_close_to_house(p: Vector3, min_d: float) -> bool:
	for hp in _house_positions:
		if Vector2(p.x - hp.x, p.z - hp.z).length() < min_d:
			return true
	return false

func _build_pines_and_lamps() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 8088
	var trunk_mat := _mat(CPConstants.COL_WALNUT, 0.7)
	var pine_mat := CPMaterialFactory.pine_material(false)
	var snow_mat := _mat(Color("d6e6f2"), 0.90)
	var brass := CPMaterialFactory.brass_material()
	var lamp_glow := _mat(Color("ffe8a6"), 0.2, 0.0, Color("ffdc82"), 2.1)

	var t_mesh := CylinderMesh.new(); t_mesh.top_radius = 0.65; t_mesh.bottom_radius = 0.85; t_mesh.height = 3.2
	var c1 := CylinderMesh.new(); c1.top_radius = 1.05; c1.bottom_radius = 4.0; c1.height = 4.8; c1.radial_segments = 12
	var c2 := CylinderMesh.new(); c2.top_radius = 0.70; c2.bottom_radius = 3.1; c2.height = 4.4; c2.radial_segments = 12
	var c3 := CylinderMesh.new(); c3.top_radius = 0.25; c3.bottom_radius = 2.1; c3.height = 3.6; c3.radial_segments = 12
	var snow_tip := CylinderMesh.new(); snow_tip.top_radius = 0.08; snow_tip.bottom_radius = 1.25; snow_tip.height = 1.8; snow_tip.radial_segments = 10

	for ring_r in [Vector2(38.0, 62.0), Vector2(114.0, 124.0)]:
		var count := 20 if ring_r.x < 80.0 else 34
		for i in count:
			var ang := TAU * float(i) / float(count) + rng.randf_range(-0.08, 0.08)
			var rad := rng.randf_range(ring_r.x, ring_r.y)
			var pos := Vector3(cos(ang) * rad, 0.0, sin(ang) * rad)
			if _too_close_to_house(pos, 14.5):
				continue
			var p := Node3D.new()
			p.position = pos
			p.scale = Vector3.ONE * rng.randf_range(0.85, 1.55)
			var tr := MeshInstance3D.new(); tr.mesh = t_mesh; tr.material_override = trunk_mat; tr.position.y = 1.6; p.add_child(tr)
			var b1 := MeshInstance3D.new(); b1.mesh = c1; b1.material_override = pine_mat; b1.position.y = 4.6; p.add_child(b1)
			var b2 := MeshInstance3D.new(); b2.mesh = c2; b2.material_override = pine_mat; b2.position.y = 7.4; p.add_child(b2)
			var b3 := MeshInstance3D.new(); b3.mesh = c3; b3.material_override = pine_mat; b3.position.y = 10.0; p.add_child(b3)
			var tip := MeshInstance3D.new(); tip.mesh = snow_tip; tip.material_override = snow_mat; tip.position.y = 11.4; p.add_child(tip)
			add_child(p)

	var post_m := CylinderMesh.new(); post_m.top_radius = 0.24; post_m.bottom_radius = 0.34; post_m.height = 6.5
	var orb_m := SphereMesh.new(); orb_m.radius = 0.68
	for i in 12:
		var ang := TAU * float(i) / 12.0
		var lp := Node3D.new()
		lp.position = Vector3(cos(ang) * 32.5, 0.0, sin(ang) * 32.5)
		var post := MeshInstance3D.new(); post.mesh = post_m; post.material_override = brass; post.position.y = 3.25; lp.add_child(post)
		var orb := MeshInstance3D.new(); orb.mesh = orb_m; orb.material_override = lamp_glow; orb.position.y = 6.85; lp.add_child(orb)
		add_child(lp)

func _build_snowmen_and_gift_piles() -> void:
	var snow_m := _mat(Color("e6eff5"), 0.88)
	var scarf_m := _mat(CPConstants.COL_CRIMSON, 0.55)
	var nose_m := _mat(Color("e87836"), 0.55)
	var coal_m := _mat(Color("1c2026"), 0.75)
	var spots := [Vector3(24.0, 0.0, 26.0), Vector3(-24.0, 0.0, 24.0), Vector3(12.0, 0.0, -34.0)]
	for sp in spots:
		var sm := Node3D.new()
		sm.position = sp
		sm.look_at_from_position(sp, Vector3(0.0, 0.0, 50.0), Vector3.UP)
		var b1 := MeshInstance3D.new(); var m1 := SphereMesh.new(); m1.radius = 1.65; b1.mesh = m1; b1.material_override = snow_m; b1.position.y = 1.45; sm.add_child(b1)
		var b2 := MeshInstance3D.new(); var m2 := SphereMesh.new(); m2.radius = 1.18; b2.mesh = m2; b2.material_override = snow_m; b2.position.y = 3.45; sm.add_child(b2)
		var b3 := MeshInstance3D.new(); var m3 := SphereMesh.new(); m3.radius = 0.82; b3.mesh = m3; b3.material_override = snow_m; b3.position.y = 4.95; sm.add_child(b3)
		var sc := MeshInstance3D.new(); var scm := TorusMesh.new(); scm.inner_radius = 0.65; scm.outer_radius = 0.92; sc.mesh = scm; sc.material_override = scarf_m; sc.position.y = 4.32; sm.add_child(sc)
		var hat := MeshInstance3D.new(); var hm := CylinderMesh.new(); hm.top_radius = 0.55; hm.bottom_radius = 0.60; hm.height = 1.05; hat.mesh = hm; hat.material_override = coal_m; hat.position.y = 5.95; sm.add_child(hat)
		var nose := MeshInstance3D.new(); var nm := CylinderMesh.new(); nm.top_radius = 0.04; nm.bottom_radius = 0.16; nm.height = 0.72; nose.mesh = nm; nose.material_override = nose_m; nose.position = Vector3(0.0, 4.95, 0.92); nose.rotation_degrees.x = 90.0; sm.add_child(nose)
		add_child(sm)

	# Decorative wrapped toy-block gift crates stacked beside the giant tree!
	var box_cols := [Color("c6383c"), Color("1e6f60"), Color("d8a446"), Color("2f5d78")]
	var rib_m := _mat(Color("ffe28a"), 0.3, 0.55)
	for gi in 12:
		var ang := TAU * float(gi) / 12.0 + 0.15
		var rad := 16.0 + float(gi % 3) * 3.8
		var sz := 2.6 + float(gi % 2) * 1.1
		var gb := MeshInstance3D.new()
		var gbm := BoxMesh.new(); gbm.size = Vector3(sz, sz * 0.9, sz)
		gb.mesh = gbm; gb.material_override = _mat(box_cols[gi % box_cols.size()], 0.38, 0.12)
		gb.position = Vector3(cos(ang) * rad, sz * 0.45, sin(ang) * rad)
		gb.rotation.y = ang * 1.7
		var rb := MeshInstance3D.new()
		var rbm := BoxMesh.new(); rbm.size = Vector3(sz * 1.06, sz * 0.96, 0.34)
		rb.mesh = rbm; rb.material_override = rib_m
		gb.add_child(rb)
		add_child(gb)

func _build_snow() -> void:
	_snow = CPUParticles3D.new()
	_snow.amount = 420
	_snow.lifetime = 8.5
	_snow.preprocess = 4.5
	_snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_snow.emission_box_extents = Vector3(135.0, 8.0, 135.0)
	_snow.position = Vector3(0.0, 74.0, 0.0)
	_snow.direction = Vector3(0.08, -1.0, 0.04)
	_snow.spread = 16.0
	_snow.initial_velocity_min = 6.0
	_snow.initial_velocity_max = 11.0
	_snow.gravity = Vector3(0.0, -0.35, 0.0)
	_snow.scale_amount_min = 0.45
	_snow.scale_amount_max = 1.15
	var sm := SphereMesh.new(); sm.radius = 0.28; sm.height = 0.56; sm.radial_segments = 6; sm.rings = 4
	_snow.mesh = sm
	_snow.material_override = _mat(Color("eef6ff"), 0.85, 0.0, Color("fff3d4"), 0.45)
	add_child(_snow)

func update(dt: float, time: float, fever_active: bool, song_energy: float) -> void:
	if _wind_key != null:
		_wind_key.rotation.x += dt * (0.95 if fever_active else 0.34 + song_energy * 0.25)
	for i in _gears.size():
		var dir := 1.0 if i % 2 == 0 else -1.0
		_gears[i].rotation.y += dt * dir * (0.14 if i == 0 else 0.26 + float(i) * 0.08) * (2.0 if fever_active else 1.0)
	if _topper != null:
		_topper.rotation.y += dt * (1.6 if fever_active else 0.65)
	if _topper_mat != null:
		_topper_mat.emission_energy_multiplier = 1.9 + 1.2 * song_energy + (0.75 * sin(time * 9.0) if fever_active else 0.22 * sin(time * 2.5))
	for i in _bulb_mats.size():
		_bulb_mats[i].emission_energy_multiplier = 1.3 + 1.0 * song_energy + 0.32 * sin(time * 3.8 + float(i) * 2.1)
	if _stars != null:
		_stars.rotation.y += dt * 0.004
