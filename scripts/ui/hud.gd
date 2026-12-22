class_name CPHUD
extends Control

# Razor-clean Three-Lap Ritual HUD — properly anchored across the full CanvasLayer viewport!
# - Left ritual card: Score + Fever [F] + slim ♪ music bar + gift pips + [♪ 唤乐] [❄ 冰门] [🎁 送礼]
# - Top center: Strict 4-tier single caption banner (starts on GO!)
# - Top right: Lap + Timer + Pause button
# - Bottom center: Speedometer + synced 3-tier drift bar (cyan -> amber -> rose)
# - Right side (Lap 3 only): Wish gift radar!
# - Bottom left: Accurate parchment minimap matching track spline bounds!
# - Bottom right: Place card

var _score_lbl: Label
var _combo_lbl: Label
var _fever_btn: Button
var _fever_bar: ColorRect
var _fever_lbl: Label
var _song_bar: ColorRect
var _steps_row: HBoxContainer
var _step_boxes: Array[PanelContainer] = []
var _step_progs: Array[Label] = []
var _gift_row: HBoxContainer
var _top_caption: Label
var _top_pill: PanelContainer
var _lap_lbl: Label
var _time_lbl: Label
var _place_card: PanelContainer
var _place_lbl: Label
var _speed_panel: PanelContainer
var _speed_lbl: Label
var _drift_pill: PanelContainer
var _drift_lbl: Label
var _drift_bar: ColorRect
var _wish_panel: PanelContainer
var _wish_lbl: Label
var _pop_panel: PanelContainer
var _pop_lbl: Label
var _countdown_lbl: Label
var _minimap: Control
var _speed_lines: Control

signal fever_pressed()
signal pause_pressed()

var _track_pts: PackedVector2Array = PackedVector2Array()
var _map_min: Vector2 = Vector2(-105.0, -105.0)
var _map_span: float = 210.0
var _map_ox: float = 10.0
var _map_oy: float = 10.0
var _map_draw_sz: float = 98.0
var _player_map_pos: Vector2 = Vector2.ZERO
var _ai_map_pos: Array[Vector2] = []

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_speed_lines = _SpeedLinesOverlay.new()
	_speed_lines.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_speed_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_speed_lines)
	_build_left_card()
	_build_top_caption()
	_build_top_right()
	_build_wish_radar()
	_build_speedometer()
	_build_pop_and_countdown()
	_build_minimap()

func _build_left_card() -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", CPMaterialFactory.panel_style(Color(0.035, 0.10, 0.16, 0.88), Color("d9b264", 0.65), 14, 2, 12))
	card.position = Vector2(20, 18)
	card.custom_minimum_size = Vector2(226, 0)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 7)
	card.add_child(vb)

	var head := HBoxContainer.new()
	_score_lbl = Label.new()
	_score_lbl.text = "0"
	_score_lbl.add_theme_font_size_override("font_size", 24)
	_score_lbl.add_theme_color_override("font_color", Color("ffe394"))
	head.add_child(_score_lbl)
	_combo_lbl = Label.new()
	_combo_lbl.text = ""
	_combo_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_combo_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_combo_lbl.add_theme_font_size_override("font_size", 13)
	_combo_lbl.add_theme_color_override("font_color", Color("72f7ea"))
	head.add_child(_combo_lbl)
	vb.add_child(head)

	# Fever trigger bar
	_fever_btn = Button.new()
	_fever_btn.custom_minimum_size = Vector2(200, 28)
	_fever_btn.focus_mode = Control.FOCUS_NONE
	_fever_btn.add_theme_stylebox_override("normal", CPMaterialFactory.button_style(Color(1, 1, 1, 0.08), Color("e6bd6b", 0.6), 999, 1))
	_fever_btn.add_theme_stylebox_override("hover", CPMaterialFactory.button_style(Color(1, 0.88, 0.45, 0.24), Color("ffe496"), 999, 1))
	_fever_btn.pressed.connect(func(): fever_pressed.emit())
	var fbg := Control.new()
	fbg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fbg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fever_bar = ColorRect.new()
	_fever_bar.color = Color("f0bd55", 0.72)
	_fever_bar.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	_fever_bar.anchor_right = 0.0
	fbg.add_child(_fever_bar)
	_fever_lbl = Label.new()
	_fever_lbl.text = "发条蓄力 0% · F"
	_fever_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fever_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fever_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_fever_lbl.add_theme_font_size_override("font_size", 11)
	_fever_lbl.add_theme_color_override("font_color", Color("fff6db"))
	fbg.add_child(_fever_lbl)
	_fever_btn.add_child(fbg)
	vb.add_child(_fever_btn)

	# Slim visual music-box energy bar
	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 6)
	var sn := Label.new()
	sn.text = "♪"
	sn.add_theme_font_size_override("font_size", 13)
	sn.add_theme_color_override("font_color", Color("ffe69e"))
	srow.add_child(sn)
	var sbg := ColorRect.new()
	sbg.color = Color(1, 1, 1, 0.14)
	sbg.custom_minimum_size = Vector2(174, 5)
	sbg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_song_bar = ColorRect.new()
	_song_bar.color = Color("76ffd8")
	_song_bar.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	_song_bar.anchor_right = 0.32
	sbg.add_child(_song_bar)
	srow.add_child(sbg)
	vb.add_child(srow)

	# Gift icon row (only visible on Lap 3 once >= 1 gift picked!)
	_gift_row = HBoxContainer.new()
	_gift_row.visible = false
	_gift_row.add_theme_constant_override("separation", 5)
	vb.add_child(_gift_row)

	# Three-step glowing ritual strip (avoiding emoji boxes by using crisp glyphs!)
	_steps_row = HBoxContainer.new()
	_steps_row.add_theme_constant_override("separation", 5)
	var titles := ["♪ 唤乐", "✦ 冰门", "★ 送礼"]
	var progs := ["0/6", "0/3", "带1件"]
	for i in 3:
		var box := PanelContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var svb := VBoxContainer.new()
		svb.add_theme_constant_override("separation", 0)
		var t := Label.new()
		t.text = titles[i]
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t.add_theme_font_size_override("font_size", 11)
		t.add_theme_color_override("font_color", Color("fff4d6"))
		var p := Label.new()
		p.text = progs[i]
		p.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		p.add_theme_font_size_override("font_size", 10)
		p.add_theme_color_override("font_color", Color("d2e3ee"))
		svb.add_child(t); svb.add_child(p)
		box.add_child(svb)
		_steps_row.add_child(box)
		_step_boxes.append(box)
		_step_progs.append(p)
	vb.add_child(_steps_row)
	add_child(card)

func _build_top_caption() -> void:
	_top_pill = PanelContainer.new()
	_top_pill.add_theme_stylebox_override("panel", CPMaterialFactory.panel_style(Color(0.035, 0.10, 0.16, 0.88), Color("f0ca78", 0.72), 999, 1, 14))
	_top_pill.anchor_left = 0.5; _top_pill.anchor_right = 0.5
	_top_pill.anchor_top = 0.0; _top_pill.anchor_bottom = 0.0
	_top_pill.offset_left = -225; _top_pill.offset_right = 225
	_top_pill.offset_top = 18; _top_pill.offset_bottom = 54
	_top_caption = Label.new()
	_top_caption.text = "第 1 圈 · 吃 6 枚音符，唤醒八音盒"
	_top_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_top_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_top_caption.add_theme_font_size_override("font_size", 14)
	_top_caption.add_theme_color_override("font_color", Color("fff2c6"))
	_top_pill.add_child(_top_caption)
	add_child(_top_pill)

func _build_top_right() -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", CPMaterialFactory.panel_style(Color(0.96, 0.93, 0.86, 0.94), Color("b88b45"), 10, 2, 12))
	panel.anchor_left = 1.0; panel.anchor_right = 1.0
	panel.anchor_top = 0.0; panel.anchor_bottom = 0.0
	panel.offset_right = -20; panel.offset_left = -240
	panel.offset_top = 18; panel.offset_bottom = 66
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	_lap_lbl = Label.new()
	_lap_lbl.text = "圈 1/3"
	_lap_lbl.add_theme_font_size_override("font_size", 16)
	_lap_lbl.add_theme_color_override("font_color", Color("231c15"))
	_time_lbl = Label.new()
	_time_lbl.text = "0:00.00"
	_time_lbl.add_theme_font_size_override("font_size", 16)
	_time_lbl.add_theme_color_override("font_color", Color("5c3a1e"))
	var pbtn := Button.new()
	pbtn.text = "II"
	pbtn.focus_mode = Control.FOCUS_NONE
	pbtn.custom_minimum_size = Vector2(36, 28)
	pbtn.add_theme_stylebox_override("normal", CPMaterialFactory.button_style(Color("0d293b"), Color("d8a74a"), 6, 1))
	pbtn.add_theme_color_override("font_color", Color("fff2d2"))
	pbtn.pressed.connect(func(): pause_pressed.emit())
	hb.add_child(_lap_lbl); hb.add_child(_time_lbl); hb.add_child(pbtn)
	panel.add_child(hb)
	add_child(panel)

	_place_card = PanelContainer.new()
	_place_card.add_theme_stylebox_override("panel", CPMaterialFactory.panel_style(Color(0.96, 0.93, 0.86, 0.94), Color("b88b45"), 10, 2, 10))
	_place_card.anchor_left = 1.0; _place_card.anchor_right = 1.0
	_place_card.anchor_top = 1.0; _place_card.anchor_bottom = 1.0
	_place_card.offset_right = -24; _place_card.offset_left = -112
	_place_card.offset_bottom = -22; _place_card.offset_top = -82
	_place_lbl = Label.new()
	_place_lbl.text = "1 / 6"
	_place_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_place_lbl.add_theme_font_size_override("font_size", 24)
	_place_lbl.add_theme_color_override("font_color", Color("b23432"))
	_place_card.add_child(_place_lbl)
	add_child(_place_card)

func _build_wish_radar() -> void:
	_wish_panel = PanelContainer.new()
	_wish_panel.visible = false
	_wish_panel.add_theme_stylebox_override("panel", CPMaterialFactory.panel_style(Color(0.05, 0.13, 0.21, 0.92), Color("ffe399"), 10, 2, 10))
	_wish_panel.anchor_left = 1.0; _wish_panel.anchor_right = 1.0
	_wish_panel.anchor_top = 0.0; _wish_panel.anchor_bottom = 0.0
	_wish_panel.offset_right = -20; _wish_panel.offset_left = -240
	_wish_panel.offset_top = 78; _wish_panel.offset_bottom = 136
	_wish_lbl = Label.new()
	_wish_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wish_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_wish_lbl.add_theme_font_size_override("font_size", 13)
	_wish_lbl.add_theme_color_override("font_color", Color("ffe7a2"))
	_wish_panel.add_child(_wish_lbl)
	add_child(_wish_panel)

func _build_speedometer() -> void:
	var wrap := VBoxContainer.new()
	wrap.anchor_left = 0.5; wrap.anchor_right = 0.5
	wrap.anchor_top = 1.0; wrap.anchor_bottom = 1.0
	wrap.offset_left = -84; wrap.offset_right = 84
	wrap.offset_bottom = -20; wrap.offset_top = -114
	wrap.add_theme_constant_override("separation", 5)
	wrap.alignment = BoxContainer.ALIGNMENT_END
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_drift_pill = PanelContainer.new()
	_drift_pill.visible = false
	_drift_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_drift_pill.add_theme_stylebox_override("panel", CPMaterialFactory.panel_style(Color(0.04, 0.11, 0.17, 0.94), Color("63e7ff"), 999, 1, 10))
	var dvb := VBoxContainer.new()
	dvb.add_theme_constant_override("separation", 3)
	_drift_lbl = Label.new()
	_drift_lbl.text = "蓄力"
	_drift_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_drift_lbl.add_theme_font_size_override("font_size", 11)
	_drift_lbl.add_theme_color_override("font_color", Color("63e7ff"))
	var dbg := ColorRect.new()
	dbg.color = Color(1, 1, 1, 0.18)
	dbg.custom_minimum_size = Vector2(96, 4)
	_drift_bar = ColorRect.new()
	_drift_bar.color = Color("63e7ff")
	_drift_bar.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	_drift_bar.anchor_right = 0.0
	dbg.add_child(_drift_bar)
	dvb.add_child(_drift_lbl); dvb.add_child(dbg)
	_drift_pill.add_child(dvb)
	wrap.add_child(_drift_pill)

	_speed_panel = PanelContainer.new()
	_speed_panel.add_theme_stylebox_override("panel", CPMaterialFactory.panel_style(Color(0.035, 0.10, 0.16, 0.90), Color("f0ca78", 0.56), 10, 2, 10))
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 4)
	_speed_lbl = Label.new()
	_speed_lbl.text = "000"
	_speed_lbl.add_theme_font_override("font", CPMaterialFactory.title_font())
	_speed_lbl.add_theme_font_size_override("font_size", 28)
	_speed_lbl.add_theme_color_override("font_color", Color("fff6de"))
	var unit := Label.new()
	unit.text = "KM/H"
	unit.add_theme_font_size_override("font_size", 10)
	unit.add_theme_color_override("font_color", Color("c9d8e2"))
	unit.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	hb.add_child(_speed_lbl); hb.add_child(unit)
	_speed_panel.add_child(hb)
	wrap.add_child(_speed_panel)
	add_child(wrap)

func _build_pop_and_countdown() -> void:
	_pop_panel = PanelContainer.new()
	_pop_panel.visible = false
	_pop_panel.anchor_left = 0.5; _pop_panel.anchor_right = 0.5
	_pop_panel.anchor_top = 0.0; _pop_panel.anchor_bottom = 0.0
	_pop_panel.offset_left = -165; _pop_panel.offset_right = 165
	_pop_panel.offset_top = 64; _pop_panel.offset_bottom = 98
	_pop_panel.add_theme_stylebox_override("panel", CPMaterialFactory.panel_style(Color(0.06, 0.14, 0.22, 0.94), Color("ffdf7a"), 999, 1, 10))
	_pop_lbl = Label.new()
	_pop_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pop_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_pop_lbl.add_theme_font_size_override("font_size", 14)
	_pop_lbl.add_theme_color_override("font_color", Color("ffe79a"))
	_pop_panel.add_child(_pop_lbl)
	add_child(_pop_panel)

	_countdown_lbl = Label.new()
	_countdown_lbl.visible = false
	_countdown_lbl.anchor_left = 0.5; _countdown_lbl.anchor_right = 0.5
	_countdown_lbl.anchor_top = 0.5; _countdown_lbl.anchor_bottom = 0.5
	_countdown_lbl.offset_left = -160; _countdown_lbl.offset_right = 160
	_countdown_lbl.offset_top = -60; _countdown_lbl.offset_bottom = 60
	_countdown_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_countdown_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_countdown_lbl.add_theme_font_size_override("font_size", 76)
	_countdown_lbl.add_theme_color_override("font_color", Color("fff4cf"))
	_countdown_lbl.add_theme_color_override("font_outline_color", Color("0a2030"))
	_countdown_lbl.add_theme_constant_override("outline_size", 10)
	add_child(_countdown_lbl)

func _build_minimap() -> void:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", CPMaterialFactory.panel_style(Color(0.95, 0.91, 0.82, 0.92), Color("b88b45"), 10, 2, 8))
	frame.anchor_left = 0.0; frame.anchor_right = 0.0
	frame.anchor_top = 1.0; frame.anchor_bottom = 1.0
	frame.offset_left = 20; frame.offset_right = 152
	frame.offset_bottom = -20; frame.offset_top = -152
	_minimap = _MinimapDrawer.new(self)
	_minimap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.add_child(_minimap)
	add_child(frame)

func set_track_preview(track: CPTrackData) -> void:
	_track_pts.clear()
	var min_v := Vector2(INF, INF)
	var max_v := Vector2(-INF, -INF)
	for i in range(0, CPTrackData.SAMPLES, 4):
		var p := Vector2(track.points[i].x, track.points[i].z)
		min_v.x = minf(min_v.x, p.x); min_v.y = minf(min_v.y, p.y)
		max_v.x = maxf(max_v.x, p.x); max_v.y = maxf(max_v.y, p.y)
	_map_min = min_v
	_map_span = maxf(max_v.x - min_v.x, max_v.y - min_v.y)
	_map_draw_sz = 96.0
	_map_ox = (_map_draw_sz - (max_v.x - min_v.x) / _map_span * _map_draw_sz) * 0.5 + 8.0
	_map_oy = (_map_draw_sz - (max_v.y - min_v.y) / _map_span * _map_draw_sz) * 0.5 + 8.0
	for i in range(0, CPTrackData.SAMPLES, 4):
		var p := Vector2(track.points[i].x, track.points[i].z)
		_track_pts.append(Vector2(_map_ox + (p.x - min_v.x) / _map_span * _map_draw_sz, _map_oy + (p.y - min_v.y) / _map_span * _map_draw_sz))

func _to_map(world: Vector3, _track: CPTrackData) -> Vector2:
	return Vector2(
		_map_ox + (world.x - _map_min.x) / _map_span * _map_draw_sz,
		_map_oy + (world.z - _map_min.y) / _map_span * _map_draw_sz
	)

func refresh(state: CPGameState, player: CPKartController, karts: Array[CPKartController], track: CPTrackData, place: int, nearest_hint: String, wish_text: String) -> void:
	_score_lbl.text = "%d" % state.score
	if state.combo >= 2:
		_combo_lbl.text = "%d连击 ×%d" % [state.combo, state.combo_mult() * (2 if state.fever_left > 0.0 else 1)]
	else:
		_combo_lbl.text = ""

	if state.fever_left > 0.0:
		_fever_bar.anchor_right = clampf(state.fever_left / CPConstants.FEVER_DURATION, 0.0, 1.0)
		_fever_bar.color = Color("78ffd6")
		_fever_lbl.text = "狂欢护盾 %.1fs · ×2" % state.fever_left
	elif state.fever >= 100.0:
		_fever_bar.anchor_right = 1.0
		_fever_bar.color = Color("ffd966")
		_fever_lbl.text = "狂欢就绪! [F]"
	else:
		_fever_bar.anchor_right = clampf(state.fever / 100.0, 0.0, 1.0)
		_fever_bar.color = Color("e8b24f", 0.72)
		_fever_lbl.text = "发条蓄力 %d%% · F" % int(round(state.fever))

	_song_bar.anchor_right = clampf(state.song_energy, 0.0, 1.0)
	_song_bar.color = Color("ffd966") if state.song_energy >= 0.80 else Color("76ffd8")

	if state.brought_gifts.size() > 0:
		_gift_row.visible = true
		while _gift_row.get_child_count() > state.brought_gifts.size():
			_gift_row.get_child(0).free()
		for i in state.brought_gifts.size():
			var gd := CPConstants.gift_by_id(state.brought_gifts[i])
			var chip: ColorRect
			if i < _gift_row.get_child_count():
				chip = _gift_row.get_child(i) as ColorRect
			else:
				chip = ColorRect.new()
				chip.custom_minimum_size = Vector2(14, 14)
				_gift_row.add_child(chip)
			chip.color = gd.get("color", CPConstants.COL_GOLD)
	else:
		_gift_row.visible = false

	var is_formal := (state.mode == CPGameState.Mode.FORMAL)
	_steps_row.visible = is_formal
	_place_card.visible = is_formal
	var progs := [
		"★" if state.goals[0] else "%d/6" % mini(6, state.notes_lap1),
		"★" if state.goals[1] else "%d/3" % mini(3, state.ice_crossed),
		"★" if state.goals[2] else ("已挂%d" % state.brought_gifts.size() if state.brought_gifts.size() > 0 else "带1件")
	]
	for i in 3:
		_step_progs[i].text = progs[i]
		var bg: Color; var bd: Color
		if state.goals[i]:
			bg = Color(0.95, 0.76, 0.30, 0.34); bd = Color("ffe182")
		elif i == clampi(state.lap - 1, 0, 2) and state.mode == CPGameState.Mode.FORMAL:
			bg = Color(1.0, 0.85, 0.42, 0.16); bd = Color("ffd975")
		else:
			bg = Color(1, 1, 1, 0.04); bd = Color(1, 1, 1, 0.18)
		_step_boxes[i].add_theme_stylebox_override("panel", CPMaterialFactory.panel_style(bg, bd, 8, 1, 5))

	var cap := nearest_hint
	if state.phase == CPGameState.Phase.COUNTDOWN:
		cap = "准备发车 · 1圈唤乐 → 2圈冰门 → 3圈送礼"
	elif player.wrong_way:
		cap = "逆向行驶 · 请掉头"
	elif not player.on_road:
		cap = "← 向左回到赛道" if player.lateral > 0.0 else "向右回到赛道 →"
	elif player.drift_active and player.drift_tier >= 1:
		cap = "漂移 " + "◆".repeat(player.drift_tier) + " · 松开加速"
	elif state.stage_banner_left > 0.0:
		cap = state.stage_banner
	_top_caption.text = cap

	if state.mode == CPGameState.Mode.STAR_RUN:
		_top_caption.text = "追星 %d / %d（目标 %d）· 按 ← / → 换道" % [state.star_hits, state.star_total, state.star_target]

	_lap_lbl.text = "圈 %d/%d" % [state.lap, state.total_laps]
	var secs := state.race_time
	var m := int(secs) / 60
	var s := fmod(secs, 60.0)
	_time_lbl.text = "%d:%05.2f" % [m, s]
	_place_lbl.text = "%d / %d" % [place, karts.size()]

	if wish_text != "" and ((state.mode == CPGameState.Mode.FORMAL and state.lap == 3) or state.mode == CPGameState.Mode.SCENIC):
		_wish_panel.visible = true
		_wish_lbl.text = wish_text
	else:
		_wish_panel.visible = false

	var kmh := int(round(absf(player.speed) * 3.6))
	_speed_lbl.text = "%03d" % kmh
	if _speed_lines != null:
		(_speed_lines as _SpeedLinesOverlay).intensity = 0.85 if state.fever_left > 0.0 else (0.62 if player.boost_time > 0.0 else 0.0)
		_speed_lines.queue_redraw()
	var active_col: Color = Color("f0ca78", 0.56)
	if player.drift_active:
		var t := clampi(player.drift_tier, 0, 3)
		active_col = CPConstants.DRIFT_COLORS[t]
		_drift_pill.visible = true
		_drift_lbl.text = "蓄力" if t == 0 else ("漂移 " + "◆".repeat(t))
		_drift_lbl.add_theme_color_override("font_color", active_col)
		_drift_bar.color = active_col
		var lo := 0.0 if t == 0 else float(CPConstants.DRIFT_TIERS[t - 1])
		var hi := float(CPConstants.DRIFT_TIERS[mini(2, t)])
		var fill := 1.0 if t == 3 else clampf((float(t) + (player.drift_charge - lo) / maxf(hi - lo, 0.01)) / 3.0, 0.0, 1.0)
		_drift_bar.anchor_right = fill
		_drift_pill.add_theme_stylebox_override("panel", CPMaterialFactory.panel_style(Color(0.04, 0.11, 0.17, 0.94), active_col, 999, 1, 10))
	elif player.boost_time > 0.0:
		active_col = Color("ffe078")
		_drift_pill.visible = true
		_drift_lbl.text = "冲刺!"
		_drift_lbl.add_theme_color_override("font_color", active_col)
		_drift_bar.color = active_col
		_drift_bar.anchor_right = clampf(player.boost_time / 1.7, 0.0, 1.0)
		_drift_pill.add_theme_stylebox_override("panel", CPMaterialFactory.panel_style(Color(0.04, 0.11, 0.17, 0.94), active_col, 999, 1, 10))
	else:
		_drift_pill.visible = false
	_speed_panel.add_theme_stylebox_override("panel", CPMaterialFactory.panel_style(Color(0.035, 0.10, 0.16, 0.90), active_col, 10, 2, 10))

	if state.pop_left > 0.0 and state.pop_text != "":
		_pop_panel.visible = true
		_pop_lbl.text = state.pop_text
	else:
		_pop_panel.visible = false

	if state.phase == CPGameState.Phase.COUNTDOWN:
		_countdown_lbl.visible = true
		var n := int(ceil(state.countdown_time))
		_countdown_lbl.text = str(n) if n > 0 else "出发!"
	else:
		_countdown_lbl.visible = false

	_player_map_pos = _to_map(player.pos, track)
	_ai_map_pos.clear()
	for k in karts:
		if k != player:
			_ai_map_pos.append(_to_map(k.pos, track))
	_minimap.queue_redraw()

class _MinimapDrawer extends Control:
	var owner_hud: CPHUD
	func _init(h: CPHUD) -> void:
		owner_hud = h
	func _draw() -> void:
		if owner_hud._track_pts.size() > 2:
			var closed := owner_hud._track_pts.duplicate()
			closed.append(closed[0])
			draw_polyline(closed, Color("2e4457"), 4.6, true)
			draw_polyline(closed, Color("e2cca3"), 1.6, true)
		for ap in owner_hud._ai_map_pos:
			draw_circle(ap, 3.0, Color("5c8299"))
		draw_circle(owner_hud._player_map_pos, 4.8, Color("c6383c"))
		draw_arc(owner_hud._player_map_pos, 5.6, 0, TAU, 16, Color("ffe182"), 1.4)

class _SpeedLinesOverlay extends Control:
	var intensity: float = 0.0
	func _draw() -> void:
		if intensity <= 0.02:
			return
		var w := size.x; var h := size.y
		var c := Vector2(w * 0.5, h * 0.52)
		var r_out := Vector2(w, h).length() * 0.58
		var r_in := minf(w, h) * 0.42
		var t := float(Time.get_ticks_msec()) * 0.008
		for i in 22:
			var ang := TAU * float(i) / 22.0 + sin(t + float(i) * 1.7) * 0.04
			var pulse := 0.45 + 0.55 * sin(t * 2.5 + float(i) * 2.3)
			var d := Vector2(cos(ang), sin(ang))
			draw_line(c + d * (r_in + pulse * 26.0), c + d * r_out, Color(1.0, 0.90, 0.58, 0.24 * intensity * pulse), 2.2, true)
