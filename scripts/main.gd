extends Node3D

# Main scene orchestrator for Clockwork Post: Music Box Seasons (M1 Winter Slice).
# Clean-room Godot 4 architecture — zero legacy kagit-kart dependencies.

var track: CPTrackData
var state: CPGameState
var save_store: CPSaveStore
var audio: CPAudioEngine
var diorama: CPDioramaBuilder
var track_builder: CPTrackBuilder
var cam: CPChaseCamera
var player: CPKartController
var karts: Array[CPKartController] = []
var hud: CPHUD
var overlays: CPOverlays
var finale_ui: CPFinaleUI
var ui_layer: CanvasLayer
var burst_particles: CPUParticles3D
var _elapsed: float = 0.0
var _note_step: int = 0
var _prev_phase: CPGameState.Phase = CPGameState.Phase.TITLE
var _drop_cooldown: float = 0.0

func _exit_tree() -> void:
	CPMaterialFactory.clear_cache()

func _ready() -> void:
	save_store = CPSaveStore.new()
	state = CPGameState.new()
	state.night_index = int(save_store.data.get("nights_completed", 0)) % CPConstants.NIGHTS.size()
	track = CPTrackData.new()

	audio = CPAudioEngine.new()
	audio.sfx_volume = float(save_store.data.get("sfx_volume", 0.85))
	audio.music_volume = float(save_store.data.get("music_volume", 0.65))
	audio.muted = bool(save_store.data.get("muted", false))
	add_child(audio)

	diorama = CPDioramaBuilder.new()
	diorama.build(CPConstants.NIGHTS[state.night_index])
	add_child(diorama)

	track_builder = CPTrackBuilder.new()
	track_builder.build(track)
	add_child(track_builder)

	_build_burst_fx()

	cam = CPChaseCamera.new()
	cam.current = true
	add_child(cam)

	_spawn_karts(str(save_store.data.get("character_id", "pip")), 6)

	ui_layer = CanvasLayer.new()
	add_child(ui_layer)

	var app_theme := Theme.new()
	app_theme.default_font = CPMaterialFactory.ui_font()
	hud = CPHUD.new()
	hud.theme = app_theme
	hud.visible = false
	hud.set_track_preview(track)
	hud.fever_pressed.connect(_on_fever_or_bell)
	hud.pause_pressed.connect(_toggle_pause)
	ui_layer.add_child(hud)

	overlays = CPOverlays.new()
	overlays.theme = app_theme
	overlays.start_requested.connect(_start_race)
	overlays.open_collection_requested.connect(_open_collection)
	overlays.resume_requested.connect(_resume_race)
	overlays.restart_requested.connect(_restart_race)
	overlays.return_title_requested.connect(_return_title)
	overlays.audio_changed.connect(_on_audio_changed)
	ui_layer.add_child(overlays)
	overlays.sync_audio_controls(audio.sfx_volume, audio.music_volume, audio.muted)

	finale_ui = CPFinaleUI.new()
	finale_ui.theme = app_theme
	finale_ui.visible = false
	finale_ui.play_again_requested.connect(func(): _start_race(CPGameState.Mode.FORMAL, state.character_id, state.wish_gift_id))
	finale_ui.return_title_requested.connect(_return_title)
	ui_layer.add_child(finale_ui)

	_pose_title_hero()
	cam.update_title_orbit(0.01)

	# Automated visual capture mode when launched with -- --capture-suite
	var uargs := OS.get_cmdline_user_args()
	if uargs.has("--capture-suite") or uargs.has("capture-suite"):
		call_deferred("_run_visual_capture_suite")

func _build_burst_fx() -> void:
	burst_particles = CPUParticles3D.new()
	burst_particles.one_shot = true
	burst_particles.explosiveness = 0.92
	burst_particles.amount = 28
	burst_particles.lifetime = 0.65
	burst_particles.spread = 180.0
	burst_particles.initial_velocity_min = 6.0
	burst_particles.initial_velocity_max = 14.0
	burst_particles.gravity = Vector3(0.0, -14.0, 0.0)
	var bm := BoxMesh.new(); bm.size = Vector3(0.20, 0.20, 0.06)
	burst_particles.mesh = bm
	burst_particles.scale_amount_min = 0.7
	burst_particles.scale_amount_max = 1.35
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("ffe17d")
	mat.emission_enabled = true
	mat.emission = Color("ffcf5c")
	mat.emission_energy_multiplier = 1.25
	burst_particles.material_override = mat
	add_child(burst_particles)

func _emit_burst(world_pos: Vector3, col: Color) -> void:
	if DisplayServer.get_name() == "headless":
		return
	burst_particles.global_position = world_pos + Vector3.UP * 1.4
	var m := burst_particles.material_override as StandardMaterial3D
	m.albedo_color = col
	m.emission = col
	burst_particles.restart()
	burst_particles.emitting = true

func _pose_title_hero() -> void:
	if player == null:
		return
	# Curate Pip hero kart right in the sunlit lower-right foreground of the title cover!
	player.position = Vector3(18.0, 1.8, 72.0)
	player.pos = player.position
	player.heading = deg_to_rad(-142.0)
	player.rotation = Vector3(0.0, player.heading, 0.0)
	player.sync_gift_chain(["brass_bell", "felt_bear"], track_builder)
	for gi in player.gift_trail_nodes.size():
		player.gift_trail_nodes[gi].position = player.pos + Vector3(2.4 + gi * 1.4, 1.1 + gi * 0.65, -2.0 + gi * 0.6)
		player.gift_trail_nodes[gi].rotation.y = float(gi) * 0.6

func _spawn_karts(player_char_id: String, count: int) -> void:
	for k in karts:
		for gt in k.gift_trail_nodes:
			gt.queue_free()
		k.gift_trail_nodes.clear()
		k.queue_free()
	karts.clear()

	var p_cfg := CPConstants.char_by_id(player_char_id)
	player = CPKartController.new()
	player.setup(track, p_cfg, true, false)
	player.place_on_track(0.992, 0.0)
	player.hop_started.connect(func(): audio.play_hop())
	player.boost_pad_hit.connect(func(): audio.play_boost_pad())
	player.drift_tier_up.connect(func(tier: int):
		audio.play_drift_bell(tier)
	)
	player.drift_released.connect(func(tier: int, manual: bool):
		if manual and tier >= 1:
			audio.play_drift_release(tier)
			state.add_score(90 * tier, 1, 6.0 + tier * 4.0)
			_emit_burst(player.pos, CPConstants.DRIFT_COLORS[clampi(tier, 0, 3)])
	)
	player.gift_bump_drop.connect(func():
		if _drop_cooldown > 0.0 or state.brought_gifts.is_empty():
			return
		_drop_cooldown = 2.2
		var lost := state.on_gift_dropped()
		if lost != "":
			audio.play_gift_drop()
			player.sync_gift_chain(state.brought_gifts, track_builder)
			# Drop lost gift back slightly ahead on road so player can rescue it!
			for gi in track_builder.gift_items:
				if str(gi["id"]) == lost:
					gi["picked"] = false
					break
	)
	add_child(player)
	karts.append(player)
	cam.target = player

	var idx := 1
	for ch in CPConstants.CHARACTERS:
		if karts.size() >= count:
			break
		if str(ch["id"]) == player_char_id:
			continue
		var ai := CPKartController.new()
		ai.setup(track, ch, false, true)
		var row := (idx + 1) / 2
		var side := -3.4 if idx % 2 == 1 else 3.4
		ai.place_on_track(track.wrap_t(0.992 - row * 0.008), side)
		ai.ai_target_lat = -2.8 + float(idx % 3) * 2.8
		ai.ai_speed_bias = 0.78 + float(idx) * 0.032
		add_child(ai)
		karts.append(ai)
		idx += 1

func _start_race(mode: CPGameState.Mode, char_id: String, wish_gift_id: String) -> void:
	save_store.data["character_id"] = char_id
	save_store.data["wish_gift_id"] = wish_gift_id
	save_store.save()

	var kart_cnt := 6 if mode == CPGameState.Mode.FORMAL else 1
	_spawn_karts(char_id, kart_cnt)
	player.sync_gift_chain([], track_builder)
	player.star_lane_idx = 1
	player.autopilot_star_run = (mode == CPGameState.Mode.STAR_RUN)
	track_builder.reset_items(mode)
	state.reset_for_race(mode, char_id, wish_gift_id, int(save_store.data.get("nights_completed", 0)))

	overlays.title_panel.visible = false
	overlays.gift_panel.visible = false
	overlays.pause_panel.visible = false
	overlays.star_panel.visible = false
	finale_ui.visible = false
	hud.visible = true

	audio.paused = false
	audio.bgm_active = true
	cam.snap_behind()

func _open_collection() -> void:
	overlays.title_panel.visible = false
	hud.visible = false
	finale_ui.open_collection_postcard(save_store, state)

func _toggle_pause() -> void:
	if state.phase == CPGameState.Phase.RACE or state.phase == CPGameState.Phase.COUNTDOWN:
		_prev_phase = state.phase
		state.phase = CPGameState.Phase.PAUSED
		audio.paused = true
		overlays.pause_panel.visible = true
	elif state.phase == CPGameState.Phase.PAUSED:
		_resume_race()

func _resume_race() -> void:
	state.phase = _prev_phase
	audio.paused = false
	overlays.pause_panel.visible = false

func _restart_race() -> void:
	_start_race(state.mode, state.character_id, state.wish_gift_id)

func _return_title() -> void:
	state.phase = CPGameState.Phase.TITLE
	audio.bgm_active = false
	audio.paused = false
	hud.visible = false
	finale_ui.visible = false
	overlays.pause_panel.visible = false
	overlays.gift_panel.visible = false
	overlays.star_panel.visible = false
	overlays.title_panel.visible = true
	_pose_title_hero()

func _on_audio_changed(sfx_v: float, bgm_v: float, is_muted: bool) -> void:
	audio.sfx_volume = sfx_v
	audio.music_volume = bgm_v
	audio.muted = is_muted
	save_store.data["sfx_volume"] = sfx_v
	save_store.data["music_volume"] = bgm_v
	save_store.data["muted"] = is_muted
	save_store.save()

func _on_fever_or_bell() -> void:
	if state.phase != CPGameState.Phase.RACE:
		return
	if state.try_trigger_fever():
		audio.play_fever_burst()
		player.apply_boost(CPConstants.FEVER_DURATION, 1.05)
		_emit_burst(player.pos, Color("ffe17d"))
	else:
		audio.play_bell_honk()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE or event.keycode == KEY_P:
			if state.phase == CPGameState.Phase.RACE or state.phase == CPGameState.Phase.COUNTDOWN or state.phase == CPGameState.Phase.PAUSED:
				_toggle_pause()
		elif event.keycode == KEY_F or event.keycode == KEY_SHIFT:
			_on_fever_or_bell()
		elif state.mode == CPGameState.Mode.STAR_RUN and state.phase == CPGameState.Phase.RACE:
			if event.keycode == KEY_LEFT or event.keycode == KEY_A:
				player.star_lane_idx = maxi(0, player.star_lane_idx - 1)
			elif event.keycode == KEY_RIGHT or event.keycode == KEY_D:
				player.star_lane_idx = mini(2, player.star_lane_idx + 1)

func _read_player_controls() -> Dictionary:
	if state.mode == CPGameState.Mode.STAR_RUN:
		return player.compute_star_run_controls()
	var throttle := 1.0 if (Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or state.mode == CPGameState.Mode.SCENIC) else 0.0
	var brake := 1.0 if (Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) else 0.0
	var steer := 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		steer -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		steer += 1.0
	var drift := Input.is_key_pressed(KEY_SPACE)
	return {"throttle": throttle, "brake": brake, "steer": steer, "drift": drift}

func _physics_process(dt: float) -> void:
	_elapsed += dt
	if _drop_cooldown > 0.0:
		_drop_cooldown -= dt

	diorama.update(dt, _elapsed, state.fever_left > 0.0, state.song_energy)
	audio.song_energy = state.song_energy

	if state.phase == CPGameState.Phase.TITLE or state.phase == CPGameState.Phase.GIFT_PICK:
		audio.engine_speed_norm = 0.0
		audio.drift_intensity = 0.0
		if player != null and player.mesh_node != null:
			player.mesh_node.update_visuals(dt, 4.0, 0.0, false, 0.0, 0, 0.0, false, true)
		cam.update_title_orbit(dt)
		return
	if state.phase == CPGameState.Phase.WORKSHOP or state.phase == CPGameState.Phase.POSTCARD or state.phase == CPGameState.Phase.STAR_RESULT:
		audio.engine_speed_norm = 0.0
		audio.drift_intensity = 0.0
		cam.update_finale_orbit(dt)
		return
	if state.phase == CPGameState.Phase.PAUSED:
		audio.engine_speed_norm = 0.0
		audio.drift_intensity = 0.0
		return

	var was_cd := (state.phase == CPGameState.Phase.COUNTDOWN)
	state.tick(dt)
	if was_cd and state.phase == CPGameState.Phase.RACE and state.mode == CPGameState.Mode.FORMAL:
		state.stage_banner = "第 1 圈 · 吃 6 枚音符，唤醒八音盒!"
		state.stage_banner_left = 4.2
	var allow_drive := (state.phase == CPGameState.Phase.RACE and not state.finished)
	var p_ctrl := _read_player_controls()
	for k in karts:
		var prev_t := k.track_t
		k.step(dt, p_ctrl if k == player else k.compute_ai_controls(), allow_drive)
		if allow_drive:
			_check_lap_cross(k, prev_t, k.track_t)

	# Soft bouncy toy-block kart-to-kart collisions so racing feels lively!
	if allow_drive and karts.size() > 1:
		for i in karts.size():
			for j in range(i + 1, karts.size()):
				var a := karts[i]; var b := karts[j]
				var diff := b.pos - a.pos
				diff.y = 0.0
				var d := diff.length()
				if d > 0.05 and d < 2.65:
					var n := diff / d
					var push := (2.65 - d) * 0.5
					a.pos -= n * push; b.pos += n * push
					a.vel -= n * 4.5; b.vel += n * 4.5
					if a == player or b == player:
						cam.add_shake(0.24)
						audio.play_bell_honk()

	if allow_drive:
		audio.engine_speed_norm = absf(player.speed) / maxf(player.base_top_speed, 1.0)
		audio.drift_intensity = 1.0 if (player.drift_active and player.grounded and absf(player.speed) > 6.5) else 0.0
		audio.drift_tier_cur = player.drift_tier
		_check_world_interactions()
		track_builder.update_items(dt, _elapsed, state)
		cam.update_race(dt)
		hud.refresh(state, player, karts, track, _compute_place(), _compute_hint(), _compute_wish_text())
	elif state.phase == CPGameState.Phase.COUNTDOWN:
		cam.update_race(dt)
		hud.refresh(state, player, karts, track, _compute_place(), "准备出发!", "")

func _check_lap_cross(k: CPKartController, prev_t: float, cur_t: float) -> void:
	if prev_t > 0.85 and cur_t < 0.15 and k.speed > 0.0 and not k.wrong_way:
		if k == player and state.race_time < 5.0:
			return # ignore initial start grid wrap from 0.992 -> 0.00
		k.lap += 1
		if k == player:
			if k.lap > state.total_laps:
				_finish_player_race()
			else:
				state.advance_lap(k.lap)
				audio.play_ice_gate(k.lap)

func _finish_player_race() -> void:
	var place := _compute_place()
	audio.play_finale()
	if state.mode == CPGameState.Mode.STAR_RUN:
		state.finished = true
		state.phase = CPGameState.Phase.STAR_RESULT
		state.star_new_record = save_store.record_star_run(state.star_hits)
		hud.visible = false
		overlays.show_star_result(state, int(save_store.data.get("best_star_run", 0)))
		return

	var stars := state.finalize_race(place)
	if not state.reward_committed:
		state.reward_committed = true
		save_store.record_race_result(state.score, stars, state.brought_gifts)
	hud.visible = false
	state.phase = CPGameState.Phase.WORKSHOP
	finale_ui.open_workshop(state, save_store)

func _check_world_interactions() -> void:
	var magnet := (state.fever_left > 0.0)
	var note_r := 11.0 if magnet else 3.2
	# Notes
	for it in track_builder.note_items:
		if not bool(it["active"]):
			continue
		var np: Vector3 = it["pos"]
		if player.pos.distance_to(np) <= note_r:
			it["active"] = false
			it["respawn"] = 14.0
			(it["node"] as Node3D).visible = false
			state.on_note_collected()
			audio.play_note_pickup(_note_step)
			_note_step += 1
			_emit_burst(np, Color("ffe37a"))

	# Lap 2 Ice Gates
	if state.mode == CPGameState.Mode.FORMAL and state.lap == 2:
		for it in track_builder.ice_items:
			if bool(it["crossed"]):
				continue
			var gp: Vector3 = it["pos"]
			if player.pos.distance_to(gp) <= 4.3:
				it["crossed"] = true
				(it["node"] as Node3D).visible = false
				player.apply_boost(0.62, 0.90)
				state.on_ice_gate_crossed()
				audio.play_ice_gate(state.ice_crossed)
				_emit_burst(gp, Color("63e7ff"))

	# Lap 3 Gifts (and Scenic tour)
	if (state.mode == CPGameState.Mode.FORMAL and state.lap == 3) or state.mode == CPGameState.Mode.SCENIC:
		for it in track_builder.gift_items:
			if bool(it["picked"]):
				continue
			var gp: Vector3 = it["pos"]
			if player.pos.distance_to(gp) <= 4.2:
				it["picked"] = true
				(it["node"] as Node3D).visible = false
				var gid: String = str(it["id"])
				state.on_gift_picked(gid)
				audio.play_gift_hitch(gid == "star_chest" or gid == state.wish_gift_id)
				player.sync_gift_chain(state.brought_gifts, track_builder)
				_emit_burst(gp, Color("ff8199"))

	# Star Run collectibles
	if state.mode == CPGameState.Mode.STAR_RUN:
		for it in track_builder.star_items:
			if bool(it["taken"]):
				continue
			var sp: Vector3 = it["pos"]
			if player.pos.distance_to(sp) <= 3.8:
				it["taken"] = true
				(it["node"] as Node3D).visible = false
				state.star_hits += 1
				state.star_chain += 1
				state.star_max_chain = maxi(state.star_max_chain, state.star_chain)
				audio.play_note_pickup(state.star_hits)
				_emit_burst(sp, Color("ffe17d"))
				if state.star_chain % 3 == 0:
					player.apply_boost(0.85, 0.95)
					state.show_pop("连收 3 颗 · 自动冲刺!", "gold", 1.2)

func _compute_place() -> int:
	var p_prog := float(player.lap) + player.track_t
	var place := 1
	for k in karts:
		if k != player and (float(k.lap) + k.track_t) > p_prog:
			place += 1
	return place

func _compute_hint() -> String:
	if state.mode == CPGameState.Mode.SCENIC:
		return "雪夜兜风 · 按空格漂移听钟声，慢慢看雪吧"
	if state.lap == 1:
		if state.goals[0]:
			return "♪ 八音盒已醒 · 准备第 2 圈冰门"
		var nearest_d := INF; var lat := 0.0
		for it in track_builder.note_items:
			if not bool(it["active"]):
				continue
			var dt := track.wrap_t(float(it["t"]) - player.track_t)
			if dt > 0.002 and dt < nearest_d:
				nearest_d = dt; lat = float(it["lat"])
		var side := "左侧" if lat < -1.0 else ("右侧" if lat > 1.0 else "中间")
		return "开向%s音符　%d/6" % [side, state.notes_lap1]
	if state.lap == 2:
		if state.goals[1]:
			return "❄ 冰门集齐 · 准备第 3 圈送礼"
		var nearest_d := INF; var lat := 0.0
		for it in track_builder.ice_items:
			if bool(it["crossed"]):
				continue
			var dt := track.wrap_t(float(it["t"]) - player.track_t)
			if dt > 0.001 and dt < nearest_d:
				nearest_d = dt; lat = float(it["lat"])
		var meters := int(round(nearest_d * track.total_length))
		var side := "左侧" if lat < -1.0 else ("右侧" if lat > 1.0 else "中间")
		return "冰晶门 %s %d m　%d/3" % [side, meters, state.ice_crossed]
	# Lap 3
	if state.brought_gifts.size() > 0:
		if state.fever >= 100.0 and state.fever_left <= 0.0:
			return "已挂 %d 件 · 按 F 开狂欢护盾!" % state.brought_gifts.size()
		return "已挂 %d 件礼物 · 稳稳冲线" % state.brought_gifts.size()
	var nd := INF; var glat := 0.0
	for it in track_builder.gift_items:
		if bool(it["picked"]):
			continue
		var dt := track.wrap_t(float(it["t"]) - player.track_t)
		if dt > 0.001 and dt < nd:
			nd = dt; glat = float(it["lat"])
	var gm := int(round(nd * track.total_length))
	var gside := "左侧" if glat < -1.0 else ("右侧" if glat > 1.0 else "中间")
	return "捡起%s礼物　%d m" % [gside, gm]

func _compute_wish_text() -> String:
	var best_item: Dictionary = {}
	var best_dt := INF
	for it in track_builder.gift_items:
		if bool(it["picked"]):
			continue
		var dt := track.wrap_t(float(it["t"]) - player.track_t)
		var is_wish := (str(it["id"]) == state.wish_gift_id and state.wish_gift_id != "")
		if is_wish and dt > 0.001:
			var m := int(round(dt * track.total_length))
			var dir := "↖ 左" if float(it["lat"]) < -1.0 else ("右 ↗" if float(it["lat"]) > 1.0 else "↑ 中")
			return "★ %s\n%s %d m" % [it["name"], dir, m]
		if dt > 0.001 and dt < best_dt:
			best_dt = dt; best_item = it
	if not best_item.is_empty():
		var m := int(round(best_dt * track.total_length))
		var dir := "↖ 左" if float(best_item["lat"]) < -1.0 else ("右 ↗" if float(best_item["lat"]) > 1.0 else "↑ 中")
		return "%s\n%s %d m" % [best_item["name"], dir, m]
	return ""

# ===== Real GPU Screenshot Verification Suite =====
func _save_shot(name: String) -> void:
	for _i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img != null:
		var out_dir := ProjectSettings.globalize_path("res://docs/screenshots")
		DirAccess.make_dir_recursive_absolute(out_dir)
		img.save_png(out_dir + "/" + name + ".png")
		print("SHOT SAVED: " + name + ".png")

func _run_visual_capture_suite() -> void:
	await _save_shot("01-title")
	overlays._pending_mode = CPGameState.Mode.FORMAL
	overlays._selected_gift_id = "felt_bear"
	overlays.show_gift_picker(true)
	await _save_shot("02-gift-picker")

	_start_race(CPGameState.Mode.FORMAL, "pip", "felt_bear")
	state.phase = CPGameState.Phase.RACE
	player.place_on_track(0.03, 0.0)
	player.speed = 21.0
	cam.snap_behind()
	track_builder.update_items(0.016, 1.0, state)
	hud.refresh(state, player, karts, track, 2, _compute_hint(), _compute_wish_text())
	await _save_shot("03-lap1-notes")

	# Lap 2 drifting dynamically into glowing crystal arch WITH real curving drift ribbons!
	state.on_note_collected(); state.on_note_collected(); state.on_note_collected()
	state.on_note_collected(); state.on_note_collected(); state.on_note_collected()
	state.advance_lap(2)
	state.stage_banner_left = 0.0
	player.place_on_track(0.055, -2.5)
	player.speed = 24.5
	player.vel = Vector3(sin(player.heading), 0.0, cos(player.heading)) * 24.5
	player.drift_active = true; player.drift_dir = -1.0; player.drift_tier = 2; player.drift_charge = 1.24
	for _s in 14:
		player.step(0.025, {"throttle": 1.0, "brake": 0.0, "steer": -0.25, "drift": true}, true)
		cam.update_race(0.025)
	track_builder.update_items(0.016, 1.2, state)
	hud.refresh(state, player, karts, track, 1, _compute_hint(), _compute_wish_text())
	await _save_shot("04-lap2-ice-gate")

	# Lap 3 gift train + fever full!
	state.on_ice_gate_crossed(); state.on_ice_gate_crossed(); state.on_ice_gate_crossed()
	state.advance_lap(3)
	state.stage_banner_left = 0.0
	state.on_gift_picked("brass_bell"); state.on_gift_picked("felt_bear")
	state.fever = 100.0
	player.drift_active = false; player.drift_tier = 0
	player.place_on_track(0.56, 0.0)
	player.speed = 26.0; player.boost_time = 0.8; player.boost_strength = 1.0
	player.sync_gift_chain(state.brought_gifts, track_builder)
	for s_i in 24:
		player._pos_history.push_front(player.pos - Vector3(sin(player.heading), 0.0, cos(player.heading)) * float(24 - s_i) * 0.45 + Vector3.UP * 1.15)
	player.step(0.016, {"throttle": 1.0, "brake": 0.0, "steer": 0.0, "drift": false}, true)
	cam.snap_behind()
	track_builder.update_items(0.016, 2.0, state)
	hud.refresh(state, player, karts, track, 1, _compute_hint(), _compute_wish_text())
	await _save_shot("05-lap3-gift-train")

	# Finale Workshop & Postcard
	state.race_time = 148.62
	state.finalize_race(1)
	save_store.record_race_result(state.score, state.trio_stars(), state.brought_gifts)
	hud.visible = false
	state.phase = CPGameState.Phase.WORKSHOP
	finale_ui.open_workshop(state, save_store)
	await _save_shot("06-workshop")

	finale_ui._auto_hang_remaining()
	finale_ui._save_tree_layout()
	finale_ui.workshop_panel.visible = false
	finale_ui.postcard_panel.visible = true
	finale_ui._refresh_postcard_text(false)
	finale_ui._export_tree_canvas.queue_redraw()
	await _save_shot("07-postcard")
	await finale_ui._export_png()
	print("POSTCARD EXPORT TEST: " + finale_ui._card_status.text)

	# Star Run capture + Pause/Audio modal capture
	_start_race(CPGameState.Mode.STAR_RUN, "koko", "")
	state.phase = CPGameState.Phase.RACE
	state.star_hits = 9; state.star_chain = 3
	player.place_on_track(0.08, 0.0)
	player.speed = 22.0
	cam.snap_behind()
	track_builder.update_items(0.016, 1.5, state)
	hud.refresh(state, player, karts, track, 1, _compute_hint(), "")
	await _save_shot("08-star-run")

	_toggle_pause()
	await _save_shot("09-pause-audio")

	print("CAPTURE SUITE COMPLETE")
	get_tree().quit(0)
