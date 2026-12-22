class_name CPOverlays
extends Control

# Clean Storybook Overlays: Title Cover with gradient scrim & courier color dots,
# Gift Picker with custom painted gift swatches, Pause & Audio Settings, Star Run Result.

var title_panel: Control
var gift_panel: Control
var pause_panel: Control
var star_panel: Control

var _sfx_slider: HSlider
var _bgm_slider: HSlider
var _mute_chk: CheckButton
var _star_body: Label
var _star_title: Label
var _selected_char_id: String = "pip"
var _selected_gift_id: String = ""
var _pending_mode: CPGameState.Mode = CPGameState.Mode.FORMAL
var _gift_buttons: Dictionary = {}
var _char_buttons: Dictionary = {}
var _gift_route_lbl: Label

signal start_requested(mode: CPGameState.Mode, char_id: String, wish_gift_id: String)
signal open_collection_requested()
signal resume_requested()
signal restart_requested()
signal return_title_requested()
signal audio_changed(sfx_vol: float, bgm_vol: float, muted: bool)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_title()
	_build_gift_picker()
	_build_pause()
	_build_star_result()

func _build_title() -> void:
	title_panel = Control.new()
	title_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Smooth silky gradient left scrim so text pops crisply while the right-side 3D music box shines!
	var scrim := TextureRect.new()
	scrim.texture = CPMaterialFactory.left_scrim_texture()
	scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scrim.stretch_mode = TextureRect.STRETCH_SCALE
	scrim.anchor_left = 0.0; scrim.anchor_right = 0.0
	scrim.anchor_top = 0.0; scrim.anchor_bottom = 1.0
	scrim.offset_left = 0; scrim.offset_right = 640
	scrim.offset_top = 0; scrim.offset_bottom = 0
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_panel.add_child(scrim)

	var col := VBoxContainer.new()
	col.position = Vector2(56, 74)
	col.custom_minimum_size = Vector2(390, 0)
	col.add_theme_constant_override("separation", 12)

	var kicker := Label.new()
	kicker.text = "CLOCKWORK POST  ✦  WINTER EDITION"
	kicker.add_theme_font_size_override("font_size", 12)
	kicker.add_theme_color_override("font_color", Color("f4d996"))
	col.add_child(kicker)

	var h1 := Label.new()
	h1.text = "发条邮差\n四季八音盒"
	h1.add_theme_font_override("font", CPMaterialFactory.title_font())
	h1.add_theme_font_size_override("font_size", 54)
	h1.add_theme_color_override("font_color", Color("fff5d8"))
	h1.add_theme_color_override("font_shadow_color", Color(0.02, 0.05, 0.1, 0.82))
	h1.add_theme_constant_override("shadow_offset_y", 4)
	col.add_child(h1)

	var sub := Label.new()
	sub.text = "胡桃木发条玩具镇  ·  冬章「雪夜八音盒」"
	sub.add_theme_font_size_override("font_size", 14)
	sub.add_theme_color_override("font_color", Color("d5e4ef"))
	col.add_child(sub)

	var spacer := Control.new(); spacer.custom_minimum_size = Vector2(0, 10); col.add_child(spacer)

	var start_btn := Button.new()
	start_btn.text = "正式赛场  ›\n3 圈仪式 · 6 位发条邮差"
	start_btn.custom_minimum_size = Vector2(320, 74)
	start_btn.focus_mode = Control.FOCUS_NONE
	start_btn.add_theme_stylebox_override("normal", CPMaterialFactory.button_style(Color("c6383c"), Color("ffe18a"), 16, 2))
	start_btn.add_theme_stylebox_override("hover", CPMaterialFactory.button_style(Color("dc4a4e"), Color("fff0b8"), 16, 2))
	start_btn.add_theme_color_override("font_color", Color("fff7df"))
	start_btn.add_theme_font_size_override("font_size", 18)
	start_btn.pressed.connect(func():
		_pending_mode = CPGameState.Mode.FORMAL
		show_gift_picker(true)
	)
	col.add_child(start_btn)

	var goal := Label.new()
	goal.text = "1 圈唤乐  ·  2 圈穿冰门  ·  3 圈带礼回家"
	goal.add_theme_font_size_override("font_size", 14)
	goal.add_theme_color_override("font_color", Color("ffe39b"))
	col.add_child(goal)

	var modes := HBoxContainer.new()
	modes.add_theme_constant_override("separation", 12)
	for cfg in [
		{"label": "追星体验 · 自动过弯", "mode": CPGameState.Mode.STAR_RUN},
		{"label": "雪夜兜风 · 1圈看雪", "mode": CPGameState.Mode.SCENIC},
	]:
		var mb := Button.new()
		mb.text = str(cfg["label"])
		mb.focus_mode = Control.FOCUS_NONE
		mb.add_theme_stylebox_override("normal", CPMaterialFactory.button_style(Color(0.05, 0.14, 0.22, 0.78), Color("f4d996", 0.50), 999, 1))
		mb.add_theme_stylebox_override("hover", CPMaterialFactory.button_style(Color(0.10, 0.24, 0.34, 0.92), Color("ffe7a0"), 999, 1))
		mb.add_theme_color_override("font_color", Color("edf5fa"))
		mb.add_theme_font_size_override("font_size", 13)
		var m_val: CPGameState.Mode = cfg["mode"]
		mb.pressed.connect(func():
			if m_val == CPGameState.Mode.SCENIC:
				_pending_mode = m_val
				show_gift_picker(true)
			else:
				start_requested.emit(m_val, _selected_char_id, "")
		)
		modes.add_child(mb)
	col.add_child(modes)

	var clbl := Label.new()
	clbl.text = "选择发条邮差："
	clbl.add_theme_font_size_override("font_size", 12)
	clbl.add_theme_color_override("font_color", Color("c8dae6"))
	col.add_child(clbl)

	var cgrid := GridContainer.new()
	cgrid.columns = 3
	cgrid.add_theme_constant_override("h_separation", 8)
	cgrid.add_theme_constant_override("v_separation", 8)
	for ch in CPConstants.CHARACTERS:
		var cb := Button.new()
		cb.text = "● " + str(ch["short"])
		cb.tooltip_text = "%s — %s" % [ch["name"], ch["tag"]]
		cb.focus_mode = Control.FOCUS_NONE
		cb.custom_minimum_size = Vector2(102, 36)
		var cid: String = str(ch["id"])
		cb.pressed.connect(func(): _select_char(cid))
		cgrid.add_child(cb)
		_char_buttons[cid] = cb
	col.add_child(cgrid)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 14)
	var col_btn := Button.new()
	col_btn.text = "我的八音盒树"
	col_btn.focus_mode = Control.FOCUS_NONE
	col_btn.add_theme_stylebox_override("normal", CPMaterialFactory.button_style(Color(0.08, 0.22, 0.26, 0.88), Color("d8b263", 0.72), 8, 1))
	col_btn.add_theme_color_override("font_color", Color("ffeab2"))
	col_btn.pressed.connect(func(): open_collection_requested.emit())
	foot.add_child(col_btn)
	var hint := Label.new()
	hint.text = "W/↑ 加速 · 空格漂移 · F 狂欢"
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color("d8eaf5"))
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	foot.add_child(hint)
	col.add_child(foot)

	title_panel.add_child(col)
	add_child(title_panel)
	_refresh_char_styles()

func _select_char(cid: String) -> void:
	_selected_char_id = cid
	_refresh_char_styles()

func _refresh_char_styles() -> void:
	for cid in _char_buttons.keys():
		var btn: Button = _char_buttons[cid]
		var active: bool = (cid == _selected_char_id)
		btn.add_theme_stylebox_override("normal", CPMaterialFactory.button_style(
			Color("d8a74a") if active else Color(0.06, 0.16, 0.24, 0.86),
			Color("fff1c4") if active else Color("d8b263", 0.45),
			8, 2 if active else 1
		))
		btn.add_theme_color_override("font_color", Color("24170c") if active else Color("eef4f8"))

func _build_gift_picker() -> void:
	gift_panel = Control.new()
	gift_panel.visible = false
	gift_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.05, 0.10, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gift_panel.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(820, 0)
	box.add_theme_stylebox_override("panel", CPMaterialFactory.panel_style(Color("0b2334", 0.96), Color("e8bf6f"), 18, 2, 26))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)

	var kicker := Label.new()
	kicker.text = "发条邮差  /  礼物橱窗"
	kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kicker.add_theme_font_size_override("font_size", 12)
	kicker.add_theme_color_override("font_color", Color("f4d996"))
	vb.add_child(kicker)

	var h2 := Label.new()
	h2.text = "今晚，想带哪件回家？"
	h2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h2.add_theme_font_size_override("font_size", 30)
	h2.add_theme_color_override("font_color", Color("fff4d6"))
	vb.add_child(h2)

	var sub := Label.new()
	sub.text = "1 圈唤乐 → 2 圈冰门 → 第 3 圈把它带回终点，亲手装上八音盒树。"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 13)
	sub.add_theme_color_override("font_color", Color("c9dce8"))
	vb.add_child(sub)

	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	for g in CPConstants.GIFTS:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(180, 110)
		btn.focus_mode = Control.FOCUS_NONE
		var sw := _GiftSwatch.new(g.get("color", CPConstants.COL_CRIMSON), g.get("ribbon", CPConstants.COL_GOLD))
		sw.position = Vector2(72, 12)
		sw.size = Vector2(36, 36)
		sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(sw)
		var gid: String = str(g["id"])
		btn.pressed.connect(func():
			_selected_gift_id = "" if _selected_gift_id == gid else gid
			_refresh_gift_styles()
		)
		grid.add_child(btn)
		_gift_buttons[gid] = btn
	vb.add_child(grid)

	_gift_route_lbl = Label.new()
	_gift_route_lbl.text = "选中一件心愿礼物，第 3 圈得分翻倍并高亮指引！"
	_gift_route_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gift_route_lbl.add_theme_font_size_override("font_size", 13)
	_gift_route_lbl.add_theme_color_override("font_color", Color("ffe39b"))
	vb.add_child(_gift_route_lbl)

	var acts := HBoxContainer.new()
	acts.alignment = BoxContainer.ALIGNMENT_CENTER
	acts.add_theme_constant_override("separation", 14)
	var back := Button.new()
	back.text = "返回"
	back.custom_minimum_size = Vector2(110, 44)
	back.focus_mode = Control.FOCUS_NONE
	back.add_theme_stylebox_override("normal", CPMaterialFactory.button_style(Color("153245"), Color("9cb4c4"), 999, 1))
	back.add_theme_color_override("font_color", Color("eef4f8"))
	back.pressed.connect(func(): gift_panel.visible = false; title_panel.visible = true)
	var go := Button.new()
	go.text = "出发!"
	go.custom_minimum_size = Vector2(200, 44)
	go.focus_mode = Control.FOCUS_NONE
	go.add_theme_stylebox_override("normal", CPMaterialFactory.button_style(Color("e6b655"), Color("fff0c2"), 999, 2))
	go.add_theme_color_override("font_color", Color("2b1908"))
	go.pressed.connect(func():
		gift_panel.visible = false
		start_requested.emit(_pending_mode, _selected_char_id, _selected_gift_id)
	)
	acts.add_child(back); acts.add_child(go)
	vb.add_child(acts)

	box.add_child(vb)
	center.add_child(box)
	gift_panel.add_child(center)
	add_child(gift_panel)
	_refresh_gift_styles()

func show_gift_picker(show_flag: bool) -> void:
	title_panel.visible = not show_flag
	gift_panel.visible = show_flag
	_refresh_gift_styles()

func _refresh_gift_styles() -> void:
	for g in CPConstants.GIFTS:
		var gid: String = str(g["id"])
		var btn: Button = _gift_buttons[gid]
		var picked: bool = (gid == _selected_gift_id)
		btn.add_theme_stylebox_override("normal", CPMaterialFactory.button_style(
			Color("e8c474") if picked else Color("123247"),
			Color("fff4ce") if picked else Color("f0cb75", 0.45),
			14, 2 if picked else 1
		))
		btn.add_theme_color_override("font_color", Color("2a1a0d") if picked else Color("f4ecd8"))
		btn.text = "\n\n%s\n%s · %s+%d" % [g["name"], g["tag"], "★×2 " if picked else "", int(g["pts"])]
	if _selected_gift_id != "":
		var cur := CPConstants.gift_by_id(_selected_gift_id)
		_gift_route_lbl.text = "★ 心愿礼物：%s · 第 3 圈双倍 +%d 分" % [cur["name"], int(cur["pts"]) * 2]
	else:
		_gift_route_lbl.text = "也可以不选，直接出发随心收集！"

func _build_pause() -> void:
	pause_panel = Control.new()
	pause_panel.visible = false
	pause_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.06, 0.12, 0.70)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_panel.add_child(dim)

	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(380, 0)
	card.add_theme_stylebox_override("panel", CPMaterialFactory.panel_style(Color("0b2334", 0.96), Color("e8bf6f"), 16, 2, 24))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	var title := Label.new()
	title.text = "暂停 · 音量与控制"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color("fff4d6"))
	vb.add_child(title)

	var s_lbl := Label.new(); s_lbl.text = "音效音量（钟声 / 漂移 / 礼盒）"
	s_lbl.add_theme_color_override("font_color", Color("d8e6ef"))
	_sfx_slider = HSlider.new(); _sfx_slider.min_value = 0.0; _sfx_slider.max_value = 1.0; _sfx_slider.step = 0.05; _sfx_slider.value = 0.85
	var m_lbl := Label.new(); m_lbl.text = "音乐音量（八音盒旋律）"
	m_lbl.add_theme_color_override("font_color", Color("d8e6ef"))
	_bgm_slider = HSlider.new(); _bgm_slider.min_value = 0.0; _bgm_slider.max_value = 1.0; _bgm_slider.step = 0.05; _bgm_slider.value = 0.65
	_mute_chk = CheckButton.new(); _mute_chk.text = "全局静音"
	_mute_chk.add_theme_color_override("font_color", Color("fff0c8"))

	var emit_audio := func(_v = null):
		audio_changed.emit(_sfx_slider.value, _bgm_slider.value, _mute_chk.button_pressed)
	_sfx_slider.value_changed.connect(emit_audio)
	_bgm_slider.value_changed.connect(emit_audio)
	_mute_chk.toggled.connect(emit_audio)

	vb.add_child(s_lbl); vb.add_child(_sfx_slider)
	vb.add_child(m_lbl); vb.add_child(_bgm_slider)
	vb.add_child(_mute_chk)

	var acts := VBoxContainer.new(); acts.add_theme_constant_override("separation", 8)
	var b1 := Button.new(); b1.text = "继续发车"
	b1.add_theme_stylebox_override("normal", CPMaterialFactory.button_style(Color("c6383c"), Color("ffe18a"), 10, 2))
	b1.add_theme_color_override("font_color", Color("fff7df"))
	b1.pressed.connect(func(): resume_requested.emit())
	var b2 := Button.new(); b2.text = "重新开跑"
	b2.add_theme_stylebox_override("normal", CPMaterialFactory.button_style(Color("163950"), Color("d8b263"), 10, 1))
	b2.add_theme_color_override("font_color", Color("eef4f8"))
	b2.pressed.connect(func(): restart_requested.emit())
	var b3 := Button.new(); b3.text = "返回封面"
	b3.add_theme_stylebox_override("normal", CPMaterialFactory.button_style(Color("102636"), Color("9cb4c4"), 10, 1))
	b3.add_theme_color_override("font_color", Color("c9d9e4"))
	b3.pressed.connect(func(): return_title_requested.emit())
	acts.add_child(b1); acts.add_child(b2); acts.add_child(b3)
	vb.add_child(acts)
	card.add_child(vb)
	cc.add_child(card)
	pause_panel.add_child(cc)
	add_child(pause_panel)

func sync_audio_controls(sfx_vol: float, bgm_vol: float, muted: bool) -> void:
	if _sfx_slider == null:
		return
	_sfx_slider.value = sfx_vol
	_bgm_slider.value = bgm_vol
	_mute_chk.button_pressed = muted

func _build_star_result() -> void:
	star_panel = Control.new()
	star_panel.visible = false
	star_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new(); dim.color = Color(0.02, 0.05, 0.10, 0.65); dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); star_panel.add_child(dim)
	var cc := CenterContainer.new(); cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := PanelContainer.new(); card.custom_minimum_size = Vector2(460, 0)
	card.add_theme_stylebox_override("panel", CPMaterialFactory.panel_style(Color("f7efdf"), Color("c99848"), 18, 3, 28))
	var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", 12)
	_star_title = Label.new()
	_star_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_star_title.add_theme_font_size_override("font_size", 32)
	_star_title.add_theme_color_override("font_color", Color("ae2834"))
	_star_body = Label.new()
	_star_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_star_body.add_theme_font_size_override("font_size", 16)
	_star_body.add_theme_color_override("font_color", Color("332319"))
	var row := HBoxContainer.new(); row.alignment = BoxContainer.ALIGNMENT_CENTER; row.add_theme_constant_override("separation", 12)
	var again := Button.new(); again.text = "再追一圈"
	again.add_theme_stylebox_override("normal", CPMaterialFactory.button_style(Color("c6383c"), Color("ffe18a"), 999, 2))
	again.add_theme_color_override("font_color", Color("fff7df"))
	again.pressed.connect(func(): star_panel.visible = false; start_requested.emit(CPGameState.Mode.STAR_RUN, _selected_char_id, ""))
	var home := Button.new(); home.text = "返回封面"
	home.add_theme_stylebox_override("normal", CPMaterialFactory.button_style(Color("0b2434"), Color("d8b263"), 999, 1))
	home.add_theme_color_override("font_color", Color("fff4d6"))
	home.pressed.connect(func(): star_panel.visible = false; return_title_requested.emit())
	row.add_child(home); row.add_child(again)
	vb.add_child(_star_title); vb.add_child(_star_body); vb.add_child(row)
	card.add_child(vb); cc.add_child(card); star_panel.add_child(cc)
	add_child(star_panel)

func show_star_result(state: CPGameState, best_hits: int) -> void:
	star_panel.visible = true
	_star_title.text = "一颗都没漏!" if state.star_hits >= state.star_total else ("圣诞树亮起来了!" if state.star_hits >= state.star_target else "还差 %d 颗星" % (state.star_target - state.star_hits))
	var rec := " · 刷新纪录!" if state.star_new_record else " · 个人最佳 %d 颗" % best_hits
	_star_body.text = "已收集 %d 颗（目标 %d / 共 %d 颗）\n最高连收 %d 颗%s" % [state.star_hits, state.star_target, state.star_total, state.star_max_chain, rec]

class _GiftSwatch extends Control:
	var box_col: Color
	var rib_col: Color
	func _init(bc: Color, rc: Color) -> void:
		box_col = bc; rib_col = rc
	func _draw() -> void:
		var w := size.x; var h := size.y
		# Tiny illustrated ribbon-tied gift box
		draw_circle(Vector2(w * 0.5, h * 0.56), w * 0.44, Color(box_col.r, box_col.g, box_col.b, 0.22))
		draw_rect(Rect2(w * 0.16, h * 0.30, w * 0.68, h * 0.58), box_col)
		draw_rect(Rect2(w * 0.12, h * 0.22, w * 0.76, h * 0.14), box_col.lightened(0.14))
		draw_rect(Rect2(w * 0.43, h * 0.22, w * 0.14, h * 0.66), rib_col)
		draw_rect(Rect2(w * 0.16, h * 0.50, w * 0.68, h * 0.12), rib_col)
		draw_arc(Vector2(w * 0.38, h * 0.18), w * 0.13, 0, TAU, 16, rib_col, 2.5)
		draw_arc(Vector2(w * 0.62, h * 0.18), w * 0.13, 0, TAU, 16, rib_col, 2.5)
