class_name CPTrackBuilder
extends Node3D

# Builds the frosted cobblestone wooden-bridge road with proper UVs & outward normals,
# candy-cane curbs, wooden guardrails, warm overhead festoon string lights,
# brass start arch, glowing boost chevrons, Lap 1 beacon notes, Lap 2 faceted ice-crystal gates,
# Lap 3 handcrafted gift boxes, and Star Run collectible lane stars.

var track: CPTrackData
var note_items: Array[Dictionary] = []
var ice_items: Array[Dictionary] = []
var gift_items: Array[Dictionary] = []
var star_items: Array[Dictionary] = []
var boost_pads: Array[Dictionary] = []

var _ice_mat: StandardMaterial3D
var _note_mat: StandardMaterial3D

func build(track_data: CPTrackData) -> void:
	track = track_data
	_build_road_mesh()
	_build_trackside_props()
	_build_festoon_lights()
	_build_start_arch()
	_build_boost_pads()
	_build_notes()
	_build_ice_gates()
	_build_gifts()
	_build_star_run_lane()

func _mat(col: Color, rough: float = 0.65, metal: float = 0.0, emit_col: Color = Color(0, 0, 0), emit_e: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	if emit_e > 0.0:
		m.emission_enabled = true
		m.emission = emit_col
		m.emission_energy_multiplier = emit_e
	return m

func _build_road_mesh() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := CPTrackData.ROAD_HALF_WIDTH
	var n := CPTrackData.SAMPLES
	var v_tile := 52.0
	for i in n:
		var t0 := float(i) / float(n)
		var t1 := float(i + 1) / float(n)
		var v0 := t0 * v_tile
		var v1 := t1 * v_tile
		var s0 := track.sample(t0, 0.0)
		var s1 := track.sample(t1, 0.0)
		var l0: Vector3 = s0["center"] - s0["right"] * hw
		var r0: Vector3 = s0["center"] + s0["right"] * hw
		var l1: Vector3 = s1["center"] - s1["right"] * hw
		var r1: Vector3 = s1["center"] + s1["right"] * hw
		var up0: Vector3 = s0["up"]
		var up1: Vector3 = s1["up"]
		# Correct CCW winding facing +Y so Forward+ moonlight illuminates the road properly!
		st.set_uv(Vector2(0.0, v0)); st.set_normal(up0); st.add_vertex(l0)
		st.set_uv(Vector2(0.0, v1)); st.set_normal(up1); st.add_vertex(l1)
		st.set_uv(Vector2(1.0, v0)); st.set_normal(up0); st.add_vertex(r0)

		st.set_uv(Vector2(1.0, v0)); st.set_normal(up0); st.add_vertex(r0)
		st.set_uv(Vector2(0.0, v1)); st.set_normal(up1); st.add_vertex(l1)
		st.set_uv(Vector2(1.0, v1)); st.set_normal(up1); st.add_vertex(r1)
	var road_mi := MeshInstance3D.new()
	road_mi.mesh = st.commit()
	road_mi.material_override = CPMaterialFactory.road_material()
	add_child(road_mi)

	# Underside walnut deck plank under elevated sections so bridges never look paper-thin!
	var deck_st := SurfaceTool.new()
	deck_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var t0 := float(i) / float(n)
		var t1 := float(i + 1) / float(n)
		var s0 := track.sample(t0, 0.0)
		var s1 := track.sample(t1, 0.0)
		var dl0: Vector3 = s0["center"] - s0["right"] * (hw + 0.6) - Vector3.UP * 0.72
		var dr0: Vector3 = s0["center"] + s0["right"] * (hw + 0.6) - Vector3.UP * 0.72
		var dl1: Vector3 = s1["center"] - s1["right"] * (hw + 0.6) - Vector3.UP * 0.72
		var dr1: Vector3 = s1["center"] + s1["right"] * (hw + 0.6) - Vector3.UP * 0.72
		var dn := Vector3.DOWN
		deck_st.set_uv(Vector2(0.0, t0 * 40.0)); deck_st.set_normal(dn); deck_st.add_vertex(dl0)
		deck_st.set_uv(Vector2(1.0, t0 * 40.0)); deck_st.set_normal(dn); deck_st.add_vertex(dr0)
		deck_st.set_uv(Vector2(0.0, t1 * 40.0)); deck_st.set_normal(dn); deck_st.add_vertex(dl1)
		deck_st.set_uv(Vector2(1.0, t0 * 40.0)); deck_st.set_normal(dn); deck_st.add_vertex(dr0)
		deck_st.set_uv(Vector2(1.0, t1 * 40.0)); deck_st.set_normal(dn); deck_st.add_vertex(dr1)
		deck_st.set_uv(Vector2(0.0, t1 * 40.0)); deck_st.set_normal(dn); deck_st.add_vertex(dl1)
	var deck_mi := MeshInstance3D.new()
	deck_mi.mesh = deck_st.commit()
	deck_mi.material_override = CPMaterialFactory.walnut_material(true)
	add_child(deck_mi)

	# Toy-block crimson & cream curbs, warm brass center dashes, side timber skirt, and viaduct pillars
	var red_m := _mat(Color("d63f42"), 0.40, 0.08)
	var cream_m := _mat(Color("faf2df"), 0.62)
	var gold_m := _mat(Color("f0c45e"), 0.34, 0.36)
	var walnut_m := CPMaterialFactory.walnut_material(false)
	var brass_m := CPMaterialFactory.brass_material()
	var dash_m := _mat(Color("ffe8a8"), 0.32, 0.0, Color("ffd46b"), 1.05)

	var curb_box := BoxMesh.new()
	curb_box.size = Vector3(1.18, 0.50, 3.45)
	var skirt_box := BoxMesh.new()
	skirt_box.size = Vector3(0.45, 0.80, 4.05)
	var dash_box := BoxMesh.new()
	dash_box.size = Vector3(0.38, 0.12, 2.35)
	var rail_post_m := BoxMesh.new()
	rail_post_m.size = Vector3(0.32, 1.35, 0.32)
	var rail_bar_m := BoxMesh.new()
	rail_bar_m.size = Vector3(0.24, 0.26, 4.2)

	var step_count := 176
	for i in step_count:
		var t := float(i) / float(step_count)
		var s := track.sample(t, 0.0)
		var pos: Vector3 = s["center"]
		var h: float = float(s["heading"])
		var elevated := (pos.y > 2.6)
		for side in [-1.0, 1.0]:
			var curb := MeshInstance3D.new()
			curb.mesh = curb_box
			curb.material_override = red_m if (i % 3 == 0) else (gold_m if (i % 3 == 1) else cream_m)
			curb.position = pos + s["right"] * (side * (hw + 0.54)) + Vector3.UP * 0.16
			curb.rotation.y = h
			add_child(curb)
			if elevated:
				var skirt := MeshInstance3D.new()
				skirt.mesh = skirt_box
				skirt.material_override = walnut_m
				skirt.position = pos + s["right"] * (side * (hw + 0.92)) - Vector3.UP * 0.36
				skirt.rotation.y = h
				add_child(skirt)
				if i % 2 == 0:
					var rp := MeshInstance3D.new()
					rp.mesh = rail_post_m
					rp.material_override = walnut_m
					rp.position = pos + s["right"] * (side * (hw + 1.02)) + Vector3.UP * 0.96
					rp.rotation.y = h
					add_child(rp)
				var rb := MeshInstance3D.new()
				rb.mesh = rail_bar_m
				rb.material_override = brass_m if (i % 4 == 0) else red_m
				rb.position = pos + s["right"] * (side * (hw + 1.02)) + Vector3.UP * 1.48
				rb.rotation.y = h
				add_child(rb)
		if i % 2 == 0:
			var dash := MeshInstance3D.new()
			dash.mesh = dash_box
			dash.material_override = dash_m
			dash.position = pos + Vector3.UP * 0.07
			dash.rotation.y = h
			add_child(dash)
		# Walnut viaduct pillars under raised sections
		if i % 8 == 0 and pos.y > 2.2:
			for side in [-1.0, 1.0]:
				var pil := MeshInstance3D.new()
				var pm := CylinderMesh.new()
				pm.top_radius = 0.68
				pm.bottom_radius = 0.94
				pm.height = pos.y
				pil.mesh = pm
				pil.material_override = walnut_m
				pil.position = pos + s["right"] * (side * (hw - 0.9)) - Vector3.UP * (pos.y * 0.5)
				add_child(pil)
				var collar := MeshInstance3D.new()
				var cm := CylinderMesh.new(); cm.top_radius = 0.92; cm.bottom_radius = 0.92; cm.height = 0.45
				collar.mesh = cm; collar.material_override = brass_m
				collar.position = pos + s["right"] * (side * (hw - 0.9)) - Vector3.UP * 1.0
				add_child(collar)

func _build_trackside_props() -> void:
	# Lush festive roadside storytelling props hugging BOTH sides of the track!
	# Christmas market stalls, cheering snowmen, wrapped gift stacks, candy-cane lanterns, and turn chevrons.
	var hw := CPTrackData.ROAD_HALF_WIDTH
	var red_m := _mat(Color("c6383c"), 0.48)
	var cream_m := _mat(Color("faf2df"), 0.72)
	var snow_m := _mat(Color("e8f1f8"), 0.88)
	var walnut_m := CPMaterialFactory.walnut_material(false)
	var pine_m := CPMaterialFactory.pine_material(false)
	var gold_m := _mat(Color("ffe285"), 0.24, 0.35, Color("ffcf54"), 1.6)
	var nose_m := _mat(Color("eb7a34"), 0.55)
	var dark_m := _mat(Color("1c2026"), 0.75)

	# 1. Cozy Christmas market stalls with striped awnings along key straights!
	var stall_ts := [0.03, 0.14, 0.26, 0.38, 0.56, 0.69, 0.87, 0.94]
	for si in stall_ts.size():
		var t: float = float(stall_ts[si])
		var side := 1.0 if si % 2 == 0 else -1.0
		var s := track.sample(t, side * (hw + 6.0))
		var st_pos: Vector3 = s["pos"]
		if st_pos.y > 11.0:
			continue # keep elevated viaduct sightlines clean
		var node := Node3D.new()
		node.position = Vector3(st_pos.x, maxf(0.0, st_pos.y - 1.6), st_pos.z)
		node.rotation.y = float(s["heading"]) + (PI * 0.5 if side > 0 else -PI * 0.5)
		var base := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(5.6, 3.2, 3.6); base.mesh = bm; base.material_override = red_m if si % 2 == 0 else _mat(Color("24685e"), 0.55); base.position.y = 1.6; node.add_child(base)
		var win := MeshInstance3D.new(); var wm := BoxMesh.new(); wm.size = Vector3(4.0, 1.5, 0.25); win.mesh = wm; win.material_override = gold_m; win.position = Vector3(0.0, 2.0, 1.82); node.add_child(win)
		for k in 5:
			var aw := MeshInstance3D.new(); var awm := BoxMesh.new(); awm.size = Vector3(1.2, 0.35, 4.4); aw.mesh = awm; aw.material_override = red_m if k % 2 == 0 else cream_m; aw.position = Vector3(-2.4 + float(k) * 1.2, 3.6, 0.2); aw.rotation_degrees.x = 18.0; node.add_child(aw)
		# Cute snowman clerk beside the stall!
		var sm := Node3D.new(); sm.position = Vector3(3.8, 0.0, 1.2)
		var b1 := MeshInstance3D.new(); var m1 := SphereMesh.new(); m1.radius = 0.95; b1.mesh = m1; b1.material_override = snow_m; b1.position.y = 0.85; sm.add_child(b1)
		var b2 := MeshInstance3D.new(); var m2 := SphereMesh.new(); m2.radius = 0.65; b2.mesh = m2; b2.material_override = snow_m; b2.position.y = 2.05; sm.add_child(b2)
		var sc := MeshInstance3D.new(); var scm := TorusMesh.new(); scm.inner_radius = 0.42; scm.outer_radius = 0.58; sc.mesh = scm; sc.material_override = red_m; sc.position.y = 1.65; sm.add_child(sc)
		var nose := MeshInstance3D.new(); var nm := CylinderMesh.new(); nm.top_radius = 0.03; nm.bottom_radius = 0.12; nm.height = 0.55; nose.mesh = nm; nose.material_override = nose_m; nose.position = Vector3(0.0, 2.05, 0.68); nose.rotation_degrees.x = 90.0; sm.add_child(nose)
		var hat := MeshInstance3D.new(); var hm := CylinderMesh.new(); hm.top_radius = 0.38; hm.bottom_radius = 0.42; hm.height = 0.72; hat.mesh = hm; hat.material_override = dark_m; hat.position.y = 2.72; sm.add_child(hat)
		node.add_child(sm)
		add_child(node)

	# 2. Cute trackside pine clusters & candy-cane lanterns & glowing turn chevron boards!
	var pine_c1 := CylinderMesh.new(); pine_c1.top_radius = 0.6; pine_c1.bottom_radius = 2.6; pine_c1.height = 3.8; pine_c1.radial_segments = 10
	var pine_c2 := CylinderMesh.new(); pine_c2.top_radius = 0.2; pine_c2.bottom_radius = 1.8; pine_c2.height = 3.2; pine_c2.radial_segments = 10
	var post_m := CylinderMesh.new(); post_m.top_radius = 0.18; post_m.bottom_radius = 0.22; post_m.height = 4.6
	var orb_m := SphereMesh.new(); orb_m.radius = 0.46
	var sign_m := BoxMesh.new(); sign_m.size = Vector3(1.8, 1.5, 0.24)
	var chev_m := BoxMesh.new(); chev_m.size = Vector3(0.9, 0.26, 0.28)
	var gift_cols := [Color("d63b43"), Color("227a66"), Color("e8b64c"), Color("386ea8")]

	for idx in 28:
		var t := float(idx) / 28.0
		var s := track.sample(t, 0.0)
		var side := 1.0 if idx % 2 == 0 else -1.0
		var pos_side: Vector3 = s["center"] + s["right"] * (side * (hw + 3.4))
		# Candy-cane roadside warm lantern
		var lp := Node3D.new(); lp.position = pos_side
		var po := MeshInstance3D.new(); po.mesh = post_m; po.material_override = red_m if idx % 2 == 0 else walnut_m; po.position.y = 2.3; lp.add_child(po)
		var ob := MeshInstance3D.new(); ob.mesh = orb_m; ob.material_override = gold_m; ob.position.y = 4.85; lp.add_child(ob)
		add_child(lp)
		# Small decorative gift boxes near the lamp base on ground level
		if pos_side.y < 6.0 and idx % 2 == 0:
			var g := MeshInstance3D.new(); var gm := BoxMesh.new(); gm.size = Vector3(1.5, 1.3, 1.5)
			g.mesh = gm; g.material_override = _mat(gift_cols[idx % gift_cols.size()], 0.36, 0.14)
			g.position = pos_side + s["right"] * (side * 1.4) + Vector3.UP * 0.65; g.rotation.y = float(idx) * 0.9
			add_child(g)
		# Pine framing outside on lower segments
		if pos_side.y < 10.0 and idx % 3 == 1:
			var pn := Node3D.new(); pn.position = pos_side + s["right"] * (side * 3.8)
			pn.position.y = maxf(0.0, pn.position.y - 1.6)
			var b1 := MeshInstance3D.new(); b1.mesh = pine_c1; b1.material_override = pine_m; b1.position.y = 2.6; pn.add_child(b1)
			var b2 := MeshInstance3D.new(); b2.mesh = pine_c2; b2.material_override = pine_m; b2.position.y = 4.9; pn.add_child(b2)
			add_child(pn)
		# Wooden golden chevron warning signs on sharp bends!
		var curv: float = float(s["curvature"])
		if absf(curv) > 0.22:
			var warn_side := -1.0 if curv > 0.0 else 1.0 # outside of turn
			var wp: Vector3 = s["center"] + s["right"] * (warn_side * (hw + 2.2))
			var sn := Node3D.new(); sn.position = wp; sn.rotation.y = float(s["heading"])
			var bd := MeshInstance3D.new(); bd.mesh = sign_m; bd.material_override = walnut_m; bd.position.y = 2.4; sn.add_child(bd)
			for dy in [-0.24, 0.24]:
				var cv := MeshInstance3D.new(); cv.mesh = chev_m; cv.material_override = gold_m
				cv.position = Vector3(0.0, 2.4 + dy, -0.10)
				cv.rotation.z = (0.48 if curv > 0.0 else -0.48) * (1.0 if dy > 0 else -1.0)
				sn.add_child(cv)
			add_child(sn)

func _build_festoon_lights() -> void:
	# Overhead warm Christmas-market string lights arcing across the road!
	var walnut_m := CPMaterialFactory.walnut_material(false)
	var wire_m := _mat(Color("2c221b"), 0.8)
	var bulb_cols := [Color("ffe38a"), Color("ff9e7d"), Color("8ef0ff"), Color("ffeaa8")]
	var bulb_mats: Array[StandardMaterial3D] = []
	for c in bulb_cols:
		bulb_mats.append(_mat(c, 0.2, 0.0, c, 2.25))
	var post_m := CylinderMesh.new(); post_m.top_radius = 0.22; post_m.bottom_radius = 0.32; post_m.height = 10.6
	var bulb_m := SphereMesh.new(); bulb_m.radius = 0.26; bulb_m.height = 0.52
	var star_m := BoxMesh.new(); star_m.size = Vector3(0.62, 0.62, 0.18)
	var wire_seg := BoxMesh.new(); wire_seg.size = Vector3(2.2, 0.08, 0.08)
	var hw := CPTrackData.ROAD_HALF_WIDTH + 1.35

	for idx in 16:
		var t := float(idx) / 16.0
		if t < 0.025 or t > 0.975:
			continue
		var s := track.sample(t, 0.0)
		var gnode := Node3D.new()
		gnode.position = s["center"]
		gnode.rotation.y = float(s["heading"])
		for side in [-1.0, 1.0]:
			var p := MeshInstance3D.new()
			p.mesh = post_m; p.material_override = walnut_m
			p.position = Vector3(side * hw, 5.3, 0.0)
			gnode.add_child(p)
			var finial := MeshInstance3D.new()
			finial.mesh = bulb_m; finial.material_override = bulb_mats[0]
			finial.position = Vector3(side * hw, 10.85, 0.0)
			gnode.add_child(finial)
		var steps := 11
		for k in steps:
			var frac := float(k) / float(steps - 1)
			var lx := lerpf(-hw, hw, frac)
			var sag := -1.8 * (1.0 - pow(frac * 2.0 - 1.0, 2.0))
			var ly := 10.45 + sag
			var b := MeshInstance3D.new()
			b.mesh = bulb_m if k != 5 else star_m
			b.material_override = bulb_mats[(idx + k) % bulb_mats.size()]
			b.position = Vector3(lx, ly, 0.0)
			if k == 5:
				b.rotation.z = PI * 0.25
			gnode.add_child(b)
			if k < steps - 1:
				var nf := float(k + 1) / float(steps - 1)
				var nx := lerpf(-hw, hw, nf)
				var ny := 10.45 - 1.8 * (1.0 - pow(nf * 2.0 - 1.0, 2.0))
				var ws := MeshInstance3D.new()
				ws.mesh = wire_seg; ws.material_override = wire_m
				ws.position = Vector3((lx + nx) * 0.5, (ly + ny) * 0.5 + 0.14, 0.0)
				ws.rotation.z = atan2(ny - ly, nx - lx)
				gnode.add_child(ws)
		add_child(gnode)

func _build_start_arch() -> void:
	var s := track.sample(0.0, 0.0)
	var arch := Node3D.new()
	arch.position = s["center"]
	arch.rotation.y = float(s["heading"])
	var walnut := CPMaterialFactory.walnut_material(false)
	var brass := CPMaterialFactory.brass_material()
	var red_m := _mat(CPConstants.COL_CRIMSON, 0.38, 0.14)
	var glow_gold := _mat(CPConstants.COL_GOLD, 0.18, 0.1, Color("ffd970"), 2.3)
	var white_m := _mat(CPConstants.COL_CREAM, 0.68)
	var dark_m := _mat(Color("1c2836"), 0.72)

	var post_m := BoxMesh.new(); post_m.size = Vector3(1.5, 12.2, 1.5)
	for side in [-1.0, 1.0]:
		var p := MeshInstance3D.new()
		p.mesh = post_m; p.material_override = walnut
		p.position = Vector3(side * 10.0, 6.1, 0.0)
		arch.add_child(p)
		var cap := MeshInstance3D.new()
		var cm := SphereMesh.new(); cm.radius = 1.15
		cap.mesh = cm; cap.material_override = brass
		cap.position = Vector3(side * 10.0, 12.8, 0.0)
		arch.add_child(cap)
	var beam := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(22.2, 2.4, 1.9)
	beam.mesh = bm; beam.material_override = red_m
	beam.position = Vector3(0.0, 11.2, 0.0)
	arch.add_child(beam)
	var trim := MeshInstance3D.new()
	var tm := BoxMesh.new(); tm.size = Vector3(22.6, 0.45, 2.2)
	trim.mesh = tm; trim.material_override = brass
	trim.position = Vector3(0.0, 10.0, 0.0)
	arch.add_child(trim)
	var trim2 := MeshInstance3D.new(); trim2.mesh = tm; trim2.material_override = brass; trim2.position = Vector3(0.0, 12.4, 0.0); arch.add_child(trim2)

	# Clock emblem medallion on top of start arch!
	var med := MeshInstance3D.new()
	var mm := CylinderMesh.new(); mm.top_radius = 2.0; mm.bottom_radius = 2.0; mm.height = 0.55
	med.mesh = mm; med.material_override = brass
	med.rotation_degrees = Vector3(90.0, 0.0, 0.0); med.position = Vector3(0.0, 11.2, 0.95)
	arch.add_child(med)
	var face := MeshInstance3D.new()
	var fm := CylinderMesh.new(); fm.top_radius = 1.55; fm.bottom_radius = 1.55; fm.height = 0.62
	face.mesh = fm; face.material_override = glow_gold
	face.rotation_degrees = Vector3(90.0, 0.0, 0.0); face.position = Vector3(0.0, 11.2, 0.98)
	arch.add_child(face)

	# Checkered finish strip flush on the road
	var sq := BoxMesh.new(); sq.size = Vector3(1.9, 0.12, 1.9)
	for r in 2:
		for c in 9:
			var tile := MeshInstance3D.new()
			tile.mesh = sq
			tile.material_override = white_m if (r + c) % 2 == 0 else dark_m
			tile.position = Vector3(-7.6 + c * 1.9, 0.08, -0.95 + r * 1.9)
			arch.add_child(tile)

	var bm_orb := SphereMesh.new(); bm_orb.radius = 0.45
	for bi in 9:
		var o := MeshInstance3D.new()
		o.mesh = bm_orb; o.material_override = glow_gold
		o.position = Vector3(-8.0 + bi * 2.0, 9.6, 0.0)
		arch.add_child(o)
	add_child(arch)

func _build_boost_pads() -> void:
	var pad_mat := _mat(Color("ffda6b"), 0.22, 0.22, Color("ffbe40"), 1.85)
	var chev_m := BoxMesh.new(); chev_m.size = Vector3(2.8, 0.16, 0.72)
	for cfg in CPTrackData.T_BOOST_PADS:
		var s := track.sample(float(cfg["t"]), float(cfg["lat"]))
		var node := Node3D.new()
		node.position = s["pos"] + Vector3.UP * 0.12
		node.rotation.y = float(s["heading"])
		for k in 3:
			for side in [-1.0, 1.0]:
				var bar := MeshInstance3D.new()
				bar.mesh = chev_m; bar.material_override = pad_mat
				bar.position = Vector3(side * 1.05, 0.0, -2.0 + k * 2.0)
				bar.rotation.y = side * -0.52
				node.add_child(bar)
		add_child(node)
		boost_pads.append({"t": float(cfg["t"]), "lat": float(cfg["lat"]), "pos": s["pos"]})

func _build_notes() -> void:
	_note_mat = _mat(Color("ffe680"), 0.20, 0.36, Color("ffd14d"), 1.85)
	var beam_mat := _mat(Color("ffe89c"), 0.5, 0.0, Color("ffd45e"), 0.65)
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.albedo_color.a = 0.075
	var head_m := SphereMesh.new(); head_m.radius = 0.88; head_m.height = 1.48
	var stem_m := BoxMesh.new(); stem_m.size = Vector3(0.24, 2.35, 0.24)
	var flag_m := BoxMesh.new(); flag_m.size = Vector3(1.12, 0.34, 0.22)
	var ring_m := TorusMesh.new(); ring_m.inner_radius = 1.38; ring_m.outer_radius = 1.66
	var pillar_m := CylinderMesh.new(); pillar_m.top_radius = 0.42; pillar_m.bottom_radius = 1.15; pillar_m.height = 5.4

	for zi in CPTrackData.T_NOTE_ZONES.size():
		var base_t: float = float(CPTrackData.T_NOTE_ZONES[zi])
		var lane_lat := -2.8 if zi % 3 == 0 else (2.8 if zi % 3 == 1 else 0.0)
		for k in 3:
			var t := track.wrap_t(base_t + float(k) * 0.011)
			var s := track.sample(t, lane_lat)
			var root := Node3D.new()
			root.position = s["pos"] + Vector3.UP * 1.45
			var h := MeshInstance3D.new(); h.mesh = head_m; h.material_override = _note_mat; root.add_child(h)
			var st := MeshInstance3D.new(); st.mesh = stem_m; st.material_override = _note_mat; st.position = Vector3(0.72, 1.18, 0.0); root.add_child(st)
			var fl := MeshInstance3D.new(); fl.mesh = flag_m; fl.material_override = _note_mat; fl.position = Vector3(1.20, 2.24, 0.0); fl.rotation.z = -0.22; root.add_child(fl)
			var rg := MeshInstance3D.new(); rg.mesh = ring_m; rg.material_override = _note_mat; rg.position = Vector3(0.0, -1.25, 0.0); root.add_child(rg)
			var beam := MeshInstance3D.new(); beam.mesh = pillar_m; beam.material_override = beam_mat; beam.position = Vector3(0.0, 1.85, 0.0); root.add_child(beam)
			add_child(root)
			note_items.append({
				"node": root,
				"pos": s["pos"],
				"t": t,
				"lat": lane_lat,
				"active": true,
				"respawn": 0.0,
			})

func _build_ice_gates() -> void:
	_ice_mat = _mat(Color("78f0ff"), 0.12, 0.30, Color("4edcff"), 1.65)
	_ice_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ice_mat.albedo_color.a = 0.85
	var rim_mat := _mat(Color("d8faff"), 0.15, 0.45, Color("99f4ff"), 1.9)
	var post_m := CylinderMesh.new(); post_m.top_radius = 0.34; post_m.bottom_radius = 0.56; post_m.height = 6.4; post_m.radial_segments = 6
	var icicle_m := CylinderMesh.new(); icicle_m.top_radius = 0.24; icicle_m.bottom_radius = 0.02; icicle_m.height = 1.25; icicle_m.radial_segments = 6
	var arch_m := TorusMesh.new(); arch_m.inner_radius = 2.85; arch_m.outer_radius = 3.55; arch_m.rings = 24; arch_m.ring_segments = 6
	var gem_m := CylinderMesh.new(); gem_m.top_radius = 0.0; gem_m.bottom_radius = 0.9; gem_m.height = 1.6; gem_m.radial_segments = 6
	var arrow_m := BoxMesh.new(); arrow_m.size = Vector3(1.85, 0.14, 0.5)

	for cfg in CPTrackData.T_ICE_GATES:
		var t: float = float(cfg["t"])
		var lat: float = float(cfg["lat"])
		var s := track.sample(t, lat)
		var gnode := Node3D.new()
		gnode.position = s["pos"]
		gnode.rotation.y = float(s["heading"])
		for side in [-1.0, 1.0]:
			var p := MeshInstance3D.new()
			p.mesh = post_m; p.material_override = _ice_mat
			p.position = Vector3(side * 3.2, 3.2, 0.0)
			gnode.add_child(p)
			var base_ring := MeshInstance3D.new()
			var br := CylinderMesh.new(); br.top_radius = 0.85; br.bottom_radius = 1.05; br.height = 0.45; br.radial_segments = 6
			base_ring.mesh = br; base_ring.material_override = rim_mat
			base_ring.position = Vector3(side * 3.2, 0.22, 0.0)
			gnode.add_child(base_ring)
		# Upright curved crystal crown arch + hanging icicles + diamond keystone
		var crown := MeshInstance3D.new()
		crown.mesh = arch_m; crown.material_override = _ice_mat
		crown.position = Vector3(0.0, 6.2, 0.0)
		crown.rotation_degrees.x = 90.0
		crown.scale = Vector3(1.02, 0.55, 0.62)
		gnode.add_child(crown)
		for ix in [-2.0, -1.0, 0.0, 1.0, 2.0]:
			var ic := MeshInstance3D.new()
			ic.mesh = icicle_m; ic.material_override = rim_mat
			ic.position = Vector3(ix, 7.1 - absf(ix) * 0.25, 0.0)
			gnode.add_child(ic)
		var gem_top := MeshInstance3D.new(); gem_top.mesh = gem_m; gem_top.material_override = rim_mat; gem_top.position = Vector3(0.0, 8.95, 0.0); gnode.add_child(gem_top)
		var gem_bot := MeshInstance3D.new(); gem_bot.mesh = gem_m; gem_bot.material_override = rim_mat; gem_bot.position = Vector3(0.0, 7.35, 0.0); gem_bot.rotation.z = PI; gnode.add_child(gem_bot)
		# Ground chevron approach arrows
		for ak in 2:
			for side in [-1.0, 1.0]:
				var ar := MeshInstance3D.new()
				ar.mesh = arrow_m; ar.material_override = rim_mat
				ar.position = Vector3(side * 0.72, 0.14, -4.5 - ak * 3.2)
				ar.rotation.y = side * -0.58
				gnode.add_child(ar)
		gnode.visible = false
		add_child(gnode)
		ice_items.append({
			"node": gnode,
			"pos": s["pos"],
			"t": t,
			"lat": lat,
			"crossed": false,
		})

func _build_gifts() -> void:
	for cfg in CPTrackData.T_GIFT_PLAN:
		var gid: String = str(cfg["id"])
		var gd := CPConstants.gift_by_id(gid)
		var t: float = float(cfg["t"])
		var lat: float = float(cfg["lat"])
		var s := track.sample(t, lat)
		var gnode := build_gift_mesh(gd)
		gnode.position = s["pos"] + Vector3.UP * 1.4
		gnode.visible = false
		add_child(gnode)
		gift_items.append({
			"node": gnode,
			"id": gid,
			"name": str(gd.get("name", "")),
			"pos": s["pos"],
			"t": t,
			"lat": lat,
			"picked": false,
		})

func build_gift_mesh(gd: Dictionary) -> Node3D:
	var root := Node3D.new()
	var box_col: Color = gd.get("color", CPConstants.COL_CRIMSON)
	var rib_col: Color = gd.get("ribbon", CPConstants.COL_GOLD)
	var bmat := _mat(box_col, 0.34, 0.16, box_col, 0.25)
	var rmat := _mat(rib_col, 0.24, 0.58, rib_col, 0.65)

	var body := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = Vector3(1.82, 1.38, 1.82)
	body.mesh = bm; body.material_override = bmat
	root.add_child(body)

	var lid := MeshInstance3D.new()
	var lm := BoxMesh.new(); lm.size = Vector3(1.98, 0.34, 1.98)
	lid.mesh = lm; lid.material_override = bmat; lid.position.y = 0.68
	root.add_child(lid)

	var r1 := MeshInstance3D.new()
	var m1 := BoxMesh.new(); m1.size = Vector3(2.04, 1.74, 0.34)
	r1.mesh = m1; r1.material_override = rmat; r1.position.y = 0.04
	root.add_child(r1)
	var r2 := MeshInstance3D.new()
	var m2 := BoxMesh.new(); m2.size = Vector3(0.34, 1.74, 2.04)
	r2.mesh = m2; r2.material_override = rmat; r2.position.y = 0.04
	root.add_child(r2)
	for side in [-1.0, 1.0]:
		var bow := MeshInstance3D.new()
		var bowm := TorusMesh.new(); bowm.inner_radius = 0.20; bowm.outer_radius = 0.44
		bow.mesh = bowm; bow.material_override = rmat
		bow.position = Vector3(side * 0.34, 1.08, 0.0)
		bow.rotation_degrees = Vector3(0.0, 0.0, side * -32.0)
		root.add_child(bow)
	return root

func _build_star_run_lane() -> void:
	var smat := _mat(Color("ffdf6b"), 0.2, 0.48, Color("ffcf47"), 2.1)
	var core_m := BoxMesh.new(); core_m.size = Vector3(1.5, 1.5, 0.55)
	var ring_m := TorusMesh.new(); ring_m.inner_radius = 1.45; ring_m.outer_radius = 1.68
	var lanes := [-4.4, 0.0, 4.4]
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	for i in 24:
		var t := track.wrap_t(0.04 + float(i) * (0.91 / 24.0))
		var lat: float = lanes[rng.randi() % 3]
		var s := track.sample(t, lat)
		var node := Node3D.new()
		node.position = s["pos"] + Vector3.UP * 1.9
		var a := MeshInstance3D.new(); a.mesh = core_m; a.material_override = smat; node.add_child(a)
		var b := MeshInstance3D.new(); b.mesh = core_m; b.material_override = smat; b.rotation.z = PI * 0.25; node.add_child(b)
		var r := MeshInstance3D.new(); r.mesh = ring_m; r.material_override = smat; node.add_child(r)
		node.visible = false
		add_child(node)
		star_items.append({"node": node, "pos": s["pos"], "t": t, "lat": lat, "taken": false})

func reset_items(mode: CPGameState.Mode) -> void:
	var is_star := (mode == CPGameState.Mode.STAR_RUN)
	for it in note_items:
		it["active"] = true
		it["respawn"] = 0.0
		(it["node"] as Node3D).visible = not is_star
	for it in ice_items:
		it["crossed"] = false
		(it["node"] as Node3D).visible = false
	for it in gift_items:
		it["picked"] = false
		(it["node"] as Node3D).visible = false
	for it in star_items:
		it["taken"] = false
		(it["node"] as Node3D).visible = is_star

func update_items(dt: float, time: float, state: CPGameState) -> void:
	# Animate notes
	for it in note_items:
		var n: Node3D = it["node"]
		if not it["active"]:
			it["respawn"] = float(it["respawn"]) - dt
			if float(it["respawn"]) <= 0.0 and state.mode != CPGameState.Mode.STAR_RUN:
				it["active"] = true
				n.visible = true
			continue
		if n.visible:
			n.rotation.y = time * 1.9 + float(it["t"]) * 12.0
			n.position.y = (it["pos"] as Vector3).y + 1.45 + sin(time * 3.5 + float(it["t"]) * 20.0) * 0.24

	# Lap 2 breathing blue ice crystal gates
	var show_ice := (state.mode == CPGameState.Mode.FORMAL and state.lap == 2 and not state.finished)
	var pulse := 1.0 + 0.048 * sin(time * 4.8)
	_ice_mat.albedo_color.a = 0.72 + 0.22 * sin(time * 4.8)
	for it in ice_items:
		var gnode: Node3D = it["node"]
		var vis: bool = show_ice and not bool(it["crossed"])
		gnode.visible = vis
		if vis:
			gnode.scale = Vector3(pulse, pulse, 1.0)

	# Lap 3 gifts (also shown during Scenic tour for joy!)
	var show_gifts := ((state.mode == CPGameState.Mode.FORMAL and state.lap == 3) or state.mode == CPGameState.Mode.SCENIC) and not state.finished
	for it in gift_items:
		var gnode: Node3D = it["node"]
		var vis: bool = show_gifts and not bool(it["picked"])
		gnode.visible = vis
		if vis:
			var is_wish: bool = (str(it["id"]) == state.wish_gift_id and state.wish_gift_id != "")
			var sc := 1.24 if is_wish else 1.0
			gnode.scale = Vector3.ONE * (sc + 0.08 * sin(time * 4.0))
			gnode.rotation.y = time * 1.6 + float(it["t"]) * 10.0
			gnode.position.y = (it["pos"] as Vector3).y + 1.4 + sin(time * 3.2 + float(it["t"]) * 15.0) * 0.24

	# Star run spinning stars
	for it in star_items:
		var snode: Node3D = it["node"]
		if snode.visible:
			snode.rotation.y = time * 2.4 + float(it["t"]) * 9.0
