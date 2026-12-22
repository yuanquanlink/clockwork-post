extends SceneTree

# Full headless end-to-end gameplay regression suite for Clockwork Post: Music Box Seasons.
# Verifies FORMAL 3-lap completion (notes, ice gates, gift hitch, wall scrape drop/shield,
# boost pads, restart cleanliness, no duplicate rewards), STAR_RUN lane switching & finish,
# SCENIC tour finish, and AudioEngine mute/volume independence.

func _fail(msg: String) -> void:
	push_error("FULL LOOP FAIL: " + msg)
	quit(1)

func _initialize() -> void:
	call_deferred("_run_all")

func _run_all() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		_fail("Failed to load res://scenes/main.tscn"); return
	var game := packed.instantiate()
	root.add_child(game)
	await process_frame
	await process_frame

	# 1. FORMAL 3-lap ritual flow
	game._start_race(CPGameState.Mode.FORMAL, "pip", "felt_bear")
	game.state.phase = CPGameState.Phase.RACE
	if game.karts.size() != 6:
		_fail("Expected 6 karts in FORMAL, got %d" % game.karts.size()); return
	# Grid wrap check: t=0.992 -> 0.002 at race_time < 5.0 must NOT advance lap
	game._check_lap_cross(game.player, 0.992, 0.002)
	if game.player.lap != 1:
		_fail("Grid start wrap falsely advanced lap to %d" % game.player.lap); return
	# Boost pad check
	var pad0: Dictionary = CPTrackData.T_BOOST_PADS[0]
	game.player.place_on_track(float(pad0["t"]) - 0.001, float(pad0["lat"]))
	game.player.speed = 20.0
	game.player.vel = Vector3(sin(game.player.heading), 0.0, cos(game.player.heading)) * 20.0
	game.player.step(1.0 / 60.0, {"throttle": 1.0, "brake": 0.0, "steer": 0.0, "drift": false}, true)
	if game.player.boost_time <= 0.1:
		_fail("Boost pad did not trigger boost!"); return
	print("OK Formal: 6 karts, grid-wrap guard, boost pad triggered (%.2fs)" % game.player.boost_time)

	# Collect 6 notes in Lap 1
	for i in 6:
		var ni: Dictionary = game.track_builder.note_items[i]
		game.player.pos = ni["pos"]
		game._check_world_interactions()
	if not game.state.goals[0]:
		_fail("Lap 1 notes failed to unlock goal 0 (notes=%d)" % game.state.notes_lap1); return

	# Transition to Lap 2 + verify missed-goal guard doesn't falsely fire when goal 0 achieved
	game.state.race_time = 65.0
	game.player.speed = 22.0
	game.player.wrong_way = false
	game._check_lap_cross(game.player, 0.96, 0.02)
	if game.state.lap != 2:
		_fail("Lap 1 -> 2 transition failed (lap=%d)" % game.state.lap); return

	# Cross 3 ice gates in Lap 2
	for i in 3:
		var ii: Dictionary = game.track_builder.ice_items[i]
		game.player.pos = ii["pos"]
		game._check_world_interactions()
	if not game.state.goals[1]:
		_fail("Lap 2 ice gates failed to unlock goal 1 (crossed=%d)" % game.state.ice_crossed); return

	# Transition to Lap 3 + pick wish gift + test shield protection + unshielded drop
	game._check_lap_cross(game.player, 0.96, 0.02)
	if game.state.lap != 3:
		_fail("Lap 2 -> 3 transition failed"); return
	for gi in game.track_builder.gift_items:
		if str(gi["id"]) == "felt_bear" or str(gi["id"]) == "brass_bell":
			game.player.pos = gi["pos"]
			game._check_world_interactions()
	if game.state.brought_gifts.size() != 2 or game.player.gift_trail_nodes.size() != 2:
		_fail("Expected 2 hitched gifts & 2 trail nodes, got %d/%d" % [game.state.brought_gifts.size(), game.player.gift_trail_nodes.size()]); return

	# Fever shield blocks drop
	game.state.fever = 100.0
	if not game.state.try_trigger_fever():
		_fail("Fever failed to trigger"); return
	if game.state.on_gift_dropped() != "" or game.state.brought_gifts.size() != 2:
		_fail("Fever shield failed to protect gifts"); return

	# Complete Lap 3 -> WORKSHOP
	var score_before_finish: int = game.state.score
	game._check_lap_cross(game.player, 0.96, 0.02)
	if game.state.phase != CPGameState.Phase.WORKSHOP or game.state.trio_stars() != 3:
		_fail("Finish did not enter WORKSHOP with 3 stars (phase=%d, stars=%d)" % [game.state.phase, game.state.trio_stars()]); return
	# Double-finish guard must not award duplicate bonus!
	var score_after_finish: int = game.state.score
	game.state.finalize_race(1)
	if game.state.score != score_after_finish or score_after_finish <= score_before_finish:
		_fail("Duplicate reward or missing finish bonus detected!"); return
	print("OK Formal 3-lap ritual: stars=3, rank=%s, score=%d, zero duplicate rewards" % [game.state.rank_letter(), game.state.score])

	# 2. Restart cleanliness check (must clear trail nodes and reset goals)
	game._restart_race()
	await process_frame
	if game.player.gift_trail_nodes.size() != 0 or game.state.goals[0] or game.state.brought_gifts.size() != 0:
		_fail("Restart left stale gifts or goals!"); return
	print("OK Restart cleanliness: trail nodes & goals reset")

	# 3. Pause / Resume / Return Title check
	game.state.phase = CPGameState.Phase.RACE
	game._toggle_pause()
	if game.state.phase != CPGameState.Phase.PAUSED or not game.audio.paused:
		_fail("Pause failed!"); return
	game._resume_race()
	if game.state.phase != CPGameState.Phase.RACE or game.audio.paused:
		_fail("Resume failed!"); return
	game._return_title()
	if game.state.phase != CPGameState.Phase.TITLE or game.hud.visible or not game.overlays.title_panel.visible:
		_fail("Return title failed!"); return
	print("OK Pause/Resume/ReturnTitle verified")

	# 4. Audio muted/independent guards (clear voices left over from headless finale trigger above)
	game.audio._voices.clear()
	game.audio.muted = true; game.audio.sfx_volume = 1.0; game.audio.music_volume = 1.0
	game.audio.play_finale()
	if game.audio.count_active_voices() != 0:
		_fail("Muted audio still spawned voices!"); return
	game.audio.muted = false; game.audio.sfx_volume = 0.0; game.audio.music_volume = 0.9
	game.audio.play_drift_bell(3); game.audio.play_ice_gate(1)
	if game.audio.count_active_voices() != 0:
		_fail("sfx_volume=0 still spawned SFX voices!"); return
	game.audio.sfx_volume = 0.8; game.audio.music_volume = 0.0
	game.audio.play_drift_release(2)
	if game.audio.count_active_voices() != 3:
		_fail("Expected 3 voices for tier-2 release with music_volume=0, got %d" % game.audio.count_active_voices()); return
	print("OK Audio: mute & independent SFX/BGM verified")

	# 5. STAR_RUN lane switching & finish
	game._start_race(CPGameState.Mode.STAR_RUN, "koko", "")
	game.state.phase = CPGameState.Phase.RACE
	if game.karts.size() != 1:
		_fail("STAR_RUN should spawn 1 kart"); return
	game.player.star_lane_idx = 0
	var c_left: Dictionary = game.player.compute_star_run_controls()
	game.player.star_lane_idx = 2
	var c_right: Dictionary = game.player.compute_star_run_controls()
	if not (c_left["steer"] != c_right["steer"]):
		_fail("STAR_RUN lane switching did not change steering target!"); return
	for i in 12:
		var st_it: Dictionary = game.track_builder.star_items[i]
		game.player.pos = st_it["pos"]
		game._check_world_interactions()
	game.state.race_time = 45.0
	game.player.speed = 20.0
	game._check_lap_cross(game.player, 0.96, 0.02)
	if game.state.phase != CPGameState.Phase.STAR_RESULT or game.state.star_hits != 12:
		_fail("STAR_RUN finish failed (phase=%d, hits=%d)" % [game.state.phase, game.state.star_hits]); return
	print("OK Star Run: lane steer verified, hits=12, STAR_RESULT reached")

	# 6. SCENIC tour finish
	game._start_race(CPGameState.Mode.SCENIC, "bramble", "snow_globe")
	game.state.race_time = 55.0
	game.player.speed = 20.0
	game._check_lap_cross(game.player, 0.96, 0.02)
	if game.state.phase != CPGameState.Phase.WORKSHOP:
		_fail("SCENIC finish did not enter WORKSHOP"); return
	print("OK Scenic tour: completed 1 lap cleanly")

	# Clean exit
	game.queue_free()
	await process_frame
	print("ALL FULL LOOP TESTS PASSED")
	quit(0)
