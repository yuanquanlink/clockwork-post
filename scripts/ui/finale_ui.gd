class_name CPFinaleUI
extends Control

# Interactive Music-Box Tree Workshop & Folding Postcard Exporter (1560x900 clean card PNG!).
# Illustrated with aurora night sky, scalloped frosted evergreen boughs, twinkling garlands,
# walnut music-box drum + brass wind-up key, and 6 orbiting miniature courier karts!

var workshop_panel: Control
var postcard_panel: Control
var _postcard_frame: PanelContainer
var _tree_canvas: Control
var _tray_box: HBoxContainer
var _tray_hint: Label
var _card_stats: Label
var _card_goals: Label
var _card_title: Label
var _card_line: Label
var _card_status: Label
var _card_badge: Label
var _selected_tray_idx: int = -1
var _state: CPGameState
var _save: CPSaveStore
var _export_tree_canvas: Control
var _whisper_edit: LineEdit

signal play_again_requested()
signal return_title_requested()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_workshop()
	_build_postcard()

func open_workshop(state: CPGameState, save: CPSaveStore) -> void:
	_state = state
	_save = save
	_selected_tray_idx = 0 if state.brought_gifts.size() > 0 else -1
	visible = true
	workshop_panel.visible = true
	postcard_panel.visible = false
	_rebuild_tray()
	_tree_canvas.queue_redraw()

func open_collection_postcard(save: CPSaveStore, dummy_state: CPGameState) -> void:
	_state = dummy_state
	_save = save
	visible = true
	workshop_panel.visible = false
	postcard_panel.visible = true
	_refresh_postcard_text(true)
	_export_tree_canvas.queue_redraw()

func _build_workshop() -> void:
	workshop_panel = Control.new()
	workshop_panel.visible = false
	workshop_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new(); dim.color = Color(0.02, 0.05, 0.11, 0.62); dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); workshop_panel.add_child(dim)
	var cc := CenterContainer.new(); cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := PanelContainer.new(); card.custom_minimum_size = Vector2(960, 540)
	card.add_theme_stylebox_override("panel", CPMaterialFactory.panel_style(Color("0b2334", 0.96), Color("e8bf6f"), 18, 2, 22))
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 24)

	var left_wrap := PanelContainer.new()
	left_wrap.custom_minimum_size = Vector2(430, 490)
	left_wrap.add_theme_stylebox_override("panel", CPMaterialFactory.panel_style(Color("081b29"), Color("d8b263", 0.65), 14, 2, 6))
	_tree_canvas = _TreeCanvas.new(self, true)
	_tree_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	left_wrap.add_child(_tree_canvas)
	hb.add_child(left_wrap)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 14)
	var kick := Label.new(); kick.text = "终点仪式  ✦  装点八音盒树"
	kick.add_theme_color_override("font_color", Color("f4d996"))
	kick.add_theme_font_size_override("font_size", 12)
	var h2 := Label.new(); h2.text = "把今晚带回的礼物挂上树"
	h2.add_theme_color_override("font_color", Color("fff4d6"))
	h2.add_theme_font_size_override("font_size", 28)
	_tray_hint = Label.new()
	_tray_hint.text = "点选右边礼物，再点树上的金色加号把它挂上去。"
	_tray_hint.add_theme_color_override("font_color", Color("c9dce8"))
	_tray_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tray_box = HBoxContainer.new()
	_tray_box.add_theme_constant_override("separation", 10)
	right.add_child(kick); right.add_child(h2); right.add_child(_tray_hint); right.add_child(_tray_box)

	var spacer := Control.new(); spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL; right.add_child(spacer)

	var acts := HBoxContainer.new(); acts.add_theme_constant_override("separation", 12)
	var auto_btn := Button.new(); auto_btn.text = "帮我挂好剩下的"
	auto_btn.custom_minimum_size = Vector2(160, 44)
	auto_btn.add_theme_stylebox_override("normal", CPMaterialFactory.button_style(Color("163950"), Color("e8bf6f"), 999, 1))
	auto_btn.add_theme_color_override("font_color", Color("fff4d6"))
	auto_btn.pressed.connect(_auto_hang_remaining)
	var done_btn := Button.new(); done_btn.text = "挂好并看明信片 ›"
	done_btn.custom_minimum_size = Vector2(190, 44)
	done_btn.add_theme_stylebox_override("normal", CPMaterialFactory.button_style(Color("e6b655"), Color("fff0c2"), 999, 2))
	done_btn.add_theme_color_override("font_color", Color("2b1908"))
	done_btn.pressed.connect(func():
		_save_tree_layout()
		workshop_panel.visible = false
		postcard_panel.visible = true
		_refresh_postcard_text(false)
		_export_tree_canvas.queue_redraw()
	)
	acts.add_child(auto_btn); acts.add_child(done_btn)
	right.add_child(acts)
	hb.add_child(right)
	card.add_child(hb); cc.add_child(card); workshop_panel.add_child(cc)
	add_child(workshop_panel)

func _rebuild_tray() -> void:
	for c in _tray_box.get_children():
		c.queue_free()
	if _state == null:
		return
	var placed_count := _state.placed_tree_gifts.size()
	var total := _state.brought_gifts.size()
	_tray_hint.text = "已挂 %d / %d 件 · 点树上的金色加号挂载（也可点「帮我挂好剩下的」）。" % [placed_count, total]
	for i in total:
		var gid: String = _state.brought_gifts[i]
		var gd := CPConstants.gift_by_id(gid)
		var already := false
		for p in _state.placed_tree_gifts:
			if int(p.get("tray_idx", -1)) == i:
				already = true
		if already:
			continue
		var b := Button.new()
		b.text = str(gd.get("name", gid))
		b.custom_minimum_size = Vector2(118, 42)
		var sel := (i == _selected_tray_idx)
		b.add_theme_stylebox_override("normal", CPMaterialFactory.button_style(
			gd.get("color", CPConstants.COL_CRIMSON) if sel else Color("14364a"),
			Color("fff2be") if sel else Color("f0cb75", 0.55), 10, 2 if sel else 1
		))
		b.add_theme_color_override("font_color", Color("fff9eb"))
		var cap_i := i
		b.pressed.connect(func():
			_selected_tray_idx = cap_i
			_rebuild_tray()
		)
		_tray_box.add_child(b)

func _try_place_on_slot(slot_idx: int) -> void:
	if _state == null or _selected_tray_idx < 0 or _selected_tray_idx >= _state.brought_gifts.size():
		return
	for p in _state.placed_tree_gifts:
		if int(p["slot"]) == slot_idx:
			return
	_state.placed_tree_gifts.append({"slot": slot_idx, "id": _state.brought_gifts[_selected_tray_idx], "tray_idx": _selected_tray_idx})
	_selected_tray_idx = -1
	for i in _state.brought_gifts.size():
		var used := false
		for p in _state.placed_tree_gifts:
			if int(p.get("tray_idx", -1)) == i:
				used = true
		if not used:
			_selected_tray_idx = i
			break
	_rebuild_tray()
	_tree_canvas.queue_redraw()

func _auto_hang_remaining() -> void:
	if _state == null:
		return
	var used_slots := {}
	var used_tray := {}
	for p in _state.placed_tree_gifts:
		used_slots[int(p["slot"])] = true
		used_tray[int(p.get("tray_idx", -1))] = true
	for i in _state.brought_gifts.size():
		if used_tray.has(i):
			continue
		for si in CPConstants.TREE_SLOTS.size():
			if not used_slots.has(si):
				used_slots[si] = true
				_state.placed_tree_gifts.append({"slot": si, "id": _state.brought_gifts[i], "tray_idx": i})
				break
	_selected_tray_idx = -1
	_rebuild_tray()
	_tree_canvas.queue_redraw()

func _save_tree_layout() -> void:
	if _save == null or _state == null:
		return
	if _state.placed_tree_gifts.size() > 0:
		var clean: Array = []
		for p in _state.placed_tree_gifts:
			clean.append({"slot": int(p["slot"]), "id": str(p["id"])})
		_save.data["tree_gifts"] = clean
		_save.save()

func _build_postcard() -> void:
	postcard_panel = Control.new()
	postcard_panel.visible = false
	postcard_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new(); dim.color = Color(0.02, 0.05, 0.11, 0.68); dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); postcard_panel.add_child(dim)
	var cc := CenterContainer.new(); cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var vb_outer := VBoxContainer.new(); vb_outer.add_theme_constant_override("separation", 16)

	_postcard_frame = PanelContainer.new()
	_postcard_frame.custom_minimum_size = Vector2(960, 520)
	_postcard_frame.add_theme_stylebox_override("panel", CPMaterialFactory.panel_style(Color("faf2e1"), Color("c99848"), 18, 4, 18))
	var hb := HBoxContainer.new(); hb.add_theme_constant_override("separation", 26)

	var left_wrap := PanelContainer.new()
	left_wrap.custom_minimum_size = Vector2(436, 480)
	left_wrap.add_theme_stylebox_override("panel", CPMaterialFactory.panel_style(Color("091e2e"), Color("c99848"), 14, 2, 4))
	_export_tree_canvas = _TreeCanvas.new(self, false)
	_export_tree_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	left_wrap.add_child(_export_tree_canvas)
	hb.add_child(left_wrap)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 14)
	right.alignment = BoxContainer.ALIGNMENT_CENTER

	var kicker := Label.new(); kicker.text = "CLOCKWORK POST  ·  雪夜八音盒"
	kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kicker.add_theme_color_override("font_color", Color("8b6b45"))
	kicker.add_theme_font_size_override("font_size", 12)
	_card_title = Label.new(); _card_title.text = "圣诞快乐"
	_card_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_title.add_theme_font_override("font", CPMaterialFactory.title_font())
	_card_title.add_theme_font_size_override("font_size", 48)
	_card_title.add_theme_color_override("font_color", Color("9e2632"))
	_card_line = Label.new()
	_card_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_line.add_theme_color_override("font_color", Color("3d2c20"))
	_card_line.add_theme_font_size_override("font_size", 15)

	var rule := ColorRect.new(); rule.color = Color("d8b982"); rule.custom_minimum_size = Vector2(0, 1); rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var stats_box := PanelContainer.new()
	stats_box.add_theme_stylebox_override("panel", CPMaterialFactory.panel_style(Color("f3e5c6"), Color("d9b368"), 12, 1, 14))
	_card_stats = Label.new()
	_card_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_stats.add_theme_color_override("font_color", Color("2b1e14"))
	_card_stats.add_theme_font_size_override("font_size", 15)
	stats_box.add_child(_card_stats)

	_card_goals = Label.new()
	_card_goals.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_goals.add_theme_color_override("font_color", Color("176156"))
	_card_goals.add_theme_font_size_override("font_size", 16)

	_card_badge = Label.new()
	_card_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_badge.add_theme_color_override("font_color", Color("8a5d22"))
	_card_badge.add_theme_font_size_override("font_size", 13)

	_whisper_edit = LineEdit.new()
	_whisper_edit.placeholder_text = "写一句留给明年冬天的悄悄话（仅保存在本地）"
	_whisper_edit.add_theme_stylebox_override("normal", CPMaterialFactory.input_style(Color("fffaf0"), Color("c9a468"), 10))
	_whisper_edit.add_theme_stylebox_override("focus", CPMaterialFactory.input_style(Color("ffffff"), Color("9e2632"), 10))
	_whisper_edit.add_theme_color_override("font_color", Color("332319"))
	_whisper_edit.add_theme_color_override("font_placeholder_color", Color("96826b"))
	_whisper_edit.text_changed.connect(func(t: String):
		if _save != null:
			_save.data["whisper"] = t
			_save.save()
	)
	_card_status = Label.new()
	_card_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card_status.add_theme_color_override("font_color", Color("7a5b32"))
	_card_status.add_theme_font_size_override("font_size", 12)

	right.add_child(kicker); right.add_child(_card_title); right.add_child(_card_line)
	right.add_child(rule); right.add_child(stats_box); right.add_child(_card_goals)
	right.add_child(_card_badge); right.add_child(_whisper_edit); right.add_child(_card_status)
	hb.add_child(right)
	_postcard_frame.add_child(hb)
	vb_outer.add_child(_postcard_frame)

	var acts := HBoxContainer.new(); acts.alignment = BoxContainer.ALIGNMENT_CENTER; acts.add_theme_constant_override("separation", 14)
	var home_btn := Button.new(); home_btn.text = "返回封面"
	home_btn.custom_minimum_size = Vector2(124, 42)
	home_btn.add_theme_stylebox_override("normal", CPMaterialFactory.button_style(Color("0b2434"), Color("d8b263"), 999, 1))
	home_btn.add_theme_color_override("font_color", Color("fff4d6"))
	home_btn.pressed.connect(func(): visible = false; return_title_requested.emit())
	var save_btn := Button.new(); save_btn.text = "保存高清明信片 PNG"
	save_btn.custom_minimum_size = Vector2(190, 42)
	save_btn.add_theme_stylebox_override("normal", CPMaterialFactory.button_style(Color("e6b655"), Color("fff0c2"), 999, 2))
	save_btn.add_theme_color_override("font_color", Color("2b1908"))
	save_btn.pressed.connect(_export_png)
	var again_btn := Button.new(); again_btn.text = "再跑一局"
	again_btn.custom_minimum_size = Vector2(124, 42)
	again_btn.add_theme_stylebox_override("normal", CPMaterialFactory.button_style(Color("c6383c"), Color("ffe18a"), 999, 2))
	again_btn.add_theme_color_override("font_color", Color("fff7df"))
	again_btn.pressed.connect(func(): visible = false; play_again_requested.emit())
	acts.add_child(home_btn); acts.add_child(save_btn); acts.add_child(again_btn)
	vb_outer.add_child(acts)

	cc.add_child(vb_outer)
	postcard_panel.add_child(cc)
	add_child(postcard_panel)

func _refresh_postcard_text(is_collection: bool) -> void:
	var night: Dictionary = CPConstants.NIGHTS[_state.night_index % CPConstants.NIGHTS.size()]
	_card_title.text = "我的八音盒树" if is_collection else "圣诞快乐"
	_card_line.text = str(night["line"])
	var album_cnt := (_save.data.get("gift_album", []) as Array).size()
	if is_collection:
		_card_stats.text = "已点亮 %d 夜  ·  礼物图鉴 %d / 8  ·  历史最高 %d 分" % [int(_save.data.get("nights_completed", 0)), album_cnt, int(_save.data.get("best_score", 0))]
		_card_goals.text = "历史最高星章：%d / 3  ·  追星最佳 %d 颗" % [int(_save.data.get("best_trio_stars", 0)), int(_save.data.get("best_star_run", 0))]
		_card_badge.text = "发条邮差典藏 · 图鉴持续生长中"
	else:
		var m := int(_state.race_time) / 60
		var s := fmod(_state.race_time, 60.0)
		var ch := CPConstants.char_by_id(_state.character_id)
		_card_stats.text = "第 %d 名  ·  %d:%05.2f  ·  %s 级 %d 分\n音符 %d  ·  带回 %d 件礼物" % [_state.final_place, m, s, _state.rank_letter(), _state.score, _state.notes_total, _state.brought_gifts.size()]
		var labels := ["唤乐", "冰门", "送礼"]
		var parts: Array[String] = []
		for i in 3:
			parts.append(("★ " if _state.goals[i] else "☆ ") + labels[i])
		_card_goals.text = "    ".join(parts)
		_card_badge.text = "今日邮差：%s  ·  %s" % [ch["name"], night["title"]]
	_whisper_edit.text = str(_save.data.get("whisper", ""))
	_card_status.text = ""

func _export_png() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://exports"))
	var saved_ph := _whisper_edit.placeholder_text
	if _whisper_edit.text.strip_edges() == "":
		_whisper_edit.placeholder_text = ""
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var full_img := get_viewport().get_texture().get_image()
	_whisper_edit.placeholder_text = saved_ph
	if full_img == null:
		_card_status.text = "当前渲染模式暂不支持导出"
		return
	# Crop strictly to the framed postcard so exported PNG looks like a collectible card!
	var r := _postcard_frame.get_global_rect()
	var scale_v := Vector2(full_img.get_width(), full_img.get_height()) / get_viewport_rect().size
	var crop_rect := Rect2i(
		Vector2i(maxi(0, int(r.position.x * scale_v.x)), maxi(0, int(r.position.y * scale_v.y))),
		Vector2i(mini(full_img.get_width(), int(r.size.x * scale_v.x)), mini(full_img.get_height(), int(r.size.y * scale_v.y)))
	)
	var card_img := full_img.get_region(crop_rect) if crop_rect.size.x > 100 else full_img
	card_img.resize(1560, 845, Image.INTERPOLATE_LANCZOS)
	var ts := Time.get_datetime_string_from_system().replace(":", "-")
	var out_path := ProjectSettings.globalize_path("res://exports/postcard-%s.png" % ts)
	var err := card_img.save_png(out_path)
	if err == OK:
		_card_status.text = "已保存高清明信片：" + out_path
	else:
		_card_status.text = "保存失败，错误码 %d" % err

class _TreeCanvas extends Control:
	var owner_ui: CPFinaleUI
	var interactive: bool
	func _init(ui: CPFinaleUI, is_int: bool) -> void:
		owner_ui = ui
		interactive = is_int
		clip_contents = true
	func _gui_input(event: InputEvent) -> void:
		if not interactive:
			return
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			var lp: Vector2 = event.position
			for si in CPConstants.TREE_SLOTS.size():
				var sp: Vector2 = CPConstants.TREE_SLOTS[si] * size
				if lp.distance_to(sp) <= 28.0:
					owner_ui._try_place_on_slot(si)
					return
	func _draw() -> void:
		var w := size.x; var h := size.y
		if w < 10 or h < 10:
			return
		# Twilight sky vertical gradient strips
		var sky_top := Color("071728"); var sky_bot := Color("163d61")
		for i in 16:
			var y0 := h * (float(i) / 16.0)
			var hh := h / 16.0 + 1.0
			draw_rect(Rect2(0, y0, w, hh), sky_top.lerp(sky_bot, float(i) / 15.0))
		# Soft aurora glow waves behind tree
		for k in 3:
			var pts := PackedVector2Array()
			for xi in 18:
				var f := float(xi) / 17.0
				pts.append(Vector2(f * w, h * (0.18 + k * 0.06) + sin(f * 5.0 + k * 1.4) * 18.0))
			draw_polyline(pts, Color("6cf2d6", 0.14 if k != 1 else 0.18), 22.0 - k * 4.0, true)
		# Distant moon & crisp halo + stars
		var mpos := Vector2(w * 0.80, h * 0.15)
		draw_circle(mpos, 34, Color("ffe7a3", 0.14))
		draw_circle(mpos, 22, Color("fff0c2"))
		draw_circle(mpos + Vector2(8, -6), 19, Color("0b2136"))
		var rng := RandomNumberGenerator.new(); rng.seed = 2026
		for si in 44:
			var sp := Vector2(rng.randf() * w, rng.randf() * h * 0.68)
			draw_circle(sp, rng.randf_range(0.8, 2.2), Color("fff6db", rng.randf_range(0.4, 0.95)))
		# Soft snow hills strictly contained inside the clipped card frame
		draw_circle(Vector2(w * 0.16, h * 0.90), w * 0.28, Color("dce8f2"))
		draw_circle(Vector2(w * 0.84, h * 0.91), w * 0.30, Color("d4e2ee"))
		draw_rect(Rect2(0, h * 0.78, w, h * 0.22), Color("e6eff6"))
		for cx in [0.10, 0.84]:
			var hx: float = w * float(cx); var hy: float = h * 0.70
			draw_rect(Rect2(hx - 14, hy, 28, 24), Color("ae433e") if float(cx) < 0.5 else Color("2b5d7a"))
			draw_colored_polygon(PackedVector2Array([Vector2(hx - 18, hy + 2), Vector2(hx, hy - 14), Vector2(hx + 18, hy + 2)]), Color("e8f1f8"))
			draw_rect(Rect2(hx - 5, hy + 7, 10, 9), Color("ffe498"))

		# Wooden circular turntable track ring with 6 orbiting miniature courier karts!
		var ring_c := Vector2(w * 0.5, h * 0.80)
		var rx := w * 0.41; var ry := h * 0.095
		var rpts := PackedVector2Array(); var rpts_in := PackedVector2Array()
		for ri in 49:
			var a := TAU * float(ri) / 48.0
			rpts.append(ring_c + Vector2(cos(a) * rx, sin(a) * ry))
			rpts_in.append(ring_c + Vector2(cos(a) * (rx * 0.88), sin(a) * (ry * 0.84)))
		draw_colored_polygon(rpts, Color("6c4224"))
		draw_polyline(rpts, Color("e8bf6f"), 3.0, true)
		draw_colored_polygon(rpts_in, Color("eef4f8"))
		draw_polyline(rpts_in, Color("c6383c"), 2.0, true)

		# Walnut music-box pedestal & protruding brass wind-up key
		draw_rect(Rect2(w * 0.36, h * 0.75, w * 0.28, h * 0.07), Color("5e3820"))
		draw_rect(Rect2(w * 0.34, h * 0.80, w * 0.32, h * 0.02), Color("e2b355"))
		draw_line(Vector2(w * 0.64, h * 0.785), Vector2(w * 0.74, h * 0.785), Color("e2b355"), 4.0)
		draw_arc(Vector2(w * 0.76, h * 0.76), 7.5, 0, TAU, 16, Color("e8bf6f"), 2.8)
		draw_arc(Vector2(w * 0.76, h * 0.81), 7.5, 0, TAU, 16, Color("e8bf6f"), 2.8)

		# Trunk & 5 layered scalloped frosted pine tiers
		draw_rect(Rect2(w * 0.465, h * 0.69, w * 0.07, h * 0.08), Color("4f2f1e"))
		var cols := [Color("0f4441"), Color("14544e"), Color("19655c"), Color("1e7569"), Color("228273")]
		for i in 5:
			var y_top := h * (0.14 + i * 0.095)
			var y_bot := h * (0.30 + i * 0.105)
			var hw := w * (0.11 + i * 0.072)
			draw_colored_polygon(PackedVector2Array([
				Vector2(w * 0.5, y_top), Vector2(w * 0.5 - hw, y_bot),
				Vector2(w * 0.5 - hw * 0.45, y_bot + 7), Vector2(w * 0.5, y_bot + 1),
				Vector2(w * 0.5 + hw * 0.45, y_bot + 7), Vector2(w * 0.5 + hw, y_bot)
			]), cols[i])
			# Soft snow highlight along bough edge
			draw_polyline(PackedVector2Array([
				Vector2(w * 0.5 - hw, y_bot), Vector2(w * 0.5 - hw * 0.45, y_bot + 7),
				Vector2(w * 0.5, y_bot + 1), Vector2(w * 0.5 + hw * 0.45, y_bot + 7), Vector2(w * 0.5 + hw, y_bot)
			]), Color("e6f2fa", 0.55), 3.0, true)
			# Golden garland curve with glowing fairy lights
			if i >= 1:
				var gpts := PackedVector2Array()
				for gi in 12:
					var f := float(gi) / 11.0
					var gx := w * 0.5 + lerpf(-hw * 0.78, hw * 0.78, f)
					var gy := lerpf(y_top + (y_bot - y_top) * 0.48, y_top + (y_bot - y_top) * 0.78, 1.0 - pow(f * 2.0 - 1.0, 2.0))
					gpts.append(Vector2(gx, gy))
				draw_polyline(gpts, Color("ffd975", 0.85), 1.8, true)
				for gi in range(0, 12, 2):
					draw_circle(gpts[gi], 4.5, Color("ffe27d", 0.25))
					draw_circle(gpts[gi], 2.2, Color("fff3c4"))

		# Radiant 8-point brass star topper
		var st := Vector2(w * 0.5, h * 0.13)
		draw_circle(st, 24, Color("ffd96a", 0.22))
		for axis in 4:
			var ang := float(axis) * (PI / 4.0)
			var r_len := 15.0 if axis % 2 == 0 else 10.0
			draw_line(st - Vector2(cos(ang), sin(ang)) * r_len, st + Vector2(cos(ang), sin(ang)) * r_len, Color("ffe682"), 3.2)
		draw_circle(st, 5.5, Color("fff6cf"))

		# 6 adorable orbiting miniature clockwork courier tokens along the wooden turntable ring!
		for ci in CPConstants.CHARACTERS.size():
			var ca := 0.28 + TAU * float(ci) / float(CPConstants.CHARACTERS.size())
			var kp := ring_c + Vector2(cos(ca) * (rx * 0.94), sin(ca) * (ry * 0.92))
			var ch: Dictionary = CPConstants.CHARACTERS[ci]
			draw_circle(kp + Vector2(0, 3), 8.5, Color(0.05, 0.08, 0.12, 0.22))
			draw_rect(Rect2(kp.x - 9, kp.y - 4, 18, 8), ch["body"])
			draw_circle(kp + Vector2(0, -8), 6.2, ch["fur"])
			draw_circle(kp + Vector2(-4, 5), 3.0, Color("20242c"))
			draw_circle(kp + Vector2(4, 5), 3.0, Color("20242c"))
			draw_circle(kp + Vector2(-4, 5), 1.2, Color("e8bf6f"))
			draw_circle(kp + Vector2(4, 5), 1.2, Color("e8bf6f"))

		# Draw illustrated hanging gift ornaments from workshop or saved layout
		var list: Array = []
		if interactive and owner_ui._state != null:
			list = owner_ui._state.placed_tree_gifts
		elif owner_ui._state != null and owner_ui._state.placed_tree_gifts.size() > 0:
			list = owner_ui._state.placed_tree_gifts
		elif owner_ui._save != null:
			list = owner_ui._save.data.get("tree_gifts", [])
		var filled := {}
		for item in list:
			var si := int(item.get("slot", -1))
			if si < 0 or si >= CPConstants.TREE_SLOTS.size():
				continue
			filled[si] = true
			var sp: Vector2 = CPConstants.TREE_SLOTS[si] * size
			var gd := CPConstants.gift_by_id(str(item.get("id", "")))
			var col: Color = gd.get("color", CPConstants.COL_GOLD)
			var rib: Color = gd.get("ribbon", CPConstants.COL_CREAM)
			draw_circle(sp, 22, Color(col.r, col.g, col.b, 0.28))
			draw_circle(sp, 15, Color("fff4d4", 0.90))
			draw_rect(Rect2(sp.x - 9, sp.y - 7, 18, 15), col)
			draw_rect(Rect2(sp.x - 10, sp.y - 9, 20, 4), col.lightened(0.15))
			draw_rect(Rect2(sp.x - 2, sp.y - 9, 4, 17), rib)
			draw_rect(Rect2(sp.x - 9, sp.y - 1, 18, 3.2), rib)
			draw_arc(sp + Vector2(-3.5, -10.5), 3.2, 0, TAU, 12, rib, 1.8)
			draw_arc(sp + Vector2(3.5, -10.5), 3.2, 0, TAU, 12, rib, 1.8)
		if interactive:
			for si in CPConstants.TREE_SLOTS.size():
				if filled.has(si):
					continue
				var sp: Vector2 = CPConstants.TREE_SLOTS[si] * size
				draw_circle(sp, 14, Color(0.05, 0.14, 0.22, 0.72))
				draw_arc(sp, 14, 0, TAU, 24, Color("ffe28a"), 2.0)
				draw_line(sp + Vector2(-5, 0), sp + Vector2(5, 0), Color("fff6d2"), 2.2)
				draw_line(sp + Vector2(0, -5), sp + Vector2(0, 5), Color("fff6d2"), 2.2)
