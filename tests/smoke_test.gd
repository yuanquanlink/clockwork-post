extends SceneTree

# Headless automated smoke test for Clockwork Post: Music Box Seasons
# Verifies track math, 3-tier drift physics, counter-steering, 3-lap ritual, gift drop, save store, and audio guards.

func _fail(msg: String) -> void:
	push_error("SMOKE FAIL: " + msg)
	quit(1)

func _initialize() -> void:
	var track := CPTrackData.new()
	if not (track.total_length > 400.0):
		_fail("Track length too short: %f" % track.total_length); return
	var s0 := track.sample(0.0, 0.0)
	var q0 := track.nearest_t(s0["pos"], 0.0)
	if not (absf(float(q0["lateral"])) < 0.25):
		_fail("Track projection lateral drift too large"); return
	print("OK Track: total_length=%.1fm, samples=%d" % [track.total_length, CPTrackData.SAMPLES])

	# Test 3-tier drift physics & counter-steer arc
	var kart := CPKartController.new()
	kart.setup(track, CPConstants.char_by_id("pip"), true, false)
	root.add_child(kart)
	var tiers_seen: Array[int] = []
	var rel_info: Array = []
	kart.drift_tier_up.connect(func(t): tiers_seen.append(t))
	kart.drift_released.connect(func(t, m): rel_info.append([t, m]))

	kart.place_on_track(0.01, 0.0)
	kart.speed = 21.0
	kart.vel = Vector3(sin(kart.heading), 0.0, cos(kart.heading)) * 21.0
	var dt := 1.0 / 60.0
	var started := false
	for i in 10:
		kart.step(dt, {"throttle": 1.0, "brake": 0.0, "steer": 1.0, "drift": true}, true)
		if kart.drift_active:
			started = true
			break
	if not started:
		_fail("Drift failed to engage immediately on hop!"); return
	# Hold until tier 3 (~1.1s at charge_rate 1.56/s; gentle counter-steer stays cleanly on road)
	for i in 78:
		var st_in := 0.25 if (i % 4 < 2) else -0.15
		kart.step(dt, {"throttle": 1.0, "brake": 0.0, "steer": st_in, "drift": true}, true)
	if not (tiers_seen.has(1) and tiers_seen.has(2) and tiers_seen.has(3)):
		_fail("Expected drift tiers 1,2,3; got %s (charge=%.2f, speed=%.1f, active=%s)" % [tiers_seen, kart.drift_charge, kart.speed, kart.drift_active]); return
	kart.step(dt, {"throttle": 1.0, "brake": 0.0, "steer": 0.0, "drift": false}, true)
	if not (rel_info.size() == 1 and rel_info[0][0] == 3 and rel_info[0][1] == true):
		_fail("Expected manual tier-3 release, got %s" % [rel_info]); return
	if not (kart.boost_time > 1.5):
		_fail("Expected tier-3 boost time > 1.5s, got %.2f" % kart.boost_time); return
	print("OK Drift: tiers=%s, boost_after_release=%.2fs, speed=%.1f km/h" % [tiers_seen, kart.boost_time, kart.speed * 3.6])

	# Test counter-steer reduces yaw relative to inward steer
	kart.place_on_track(0.05, 0.0); kart.speed = 20.0; kart.vel = Vector3(sin(kart.heading), 0.0, cos(kart.heading)) * 20.0
	for i in 10:
		kart.step(dt, {"throttle": 1.0, "brake": 0.0, "steer": 1.0, "drift": true}, true)
		if kart.drift_active: break
	var h0 := kart.heading
	for i in 15: kart.step(dt, {"throttle": 1.0, "brake": 0.0, "steer": 1.0, "drift": true}, true)
	var yaw_in := absf(wrapf(kart.heading - h0, -PI, PI))
	kart.place_on_track(0.05, 0.0); kart.speed = 20.0; kart.vel = Vector3(sin(kart.heading), 0.0, cos(kart.heading)) * 20.0
	for i in 10:
		kart.step(dt, {"throttle": 1.0, "brake": 0.0, "steer": 1.0, "drift": true}, true)
		if kart.drift_active: break
	var h1 := kart.heading
	for i in 15: kart.step(dt, {"throttle": 1.0, "brake": 0.0, "steer": -1.0, "drift": true}, true)
	var yaw_out := absf(wrapf(kart.heading - h1, -PI, PI))
	if not (yaw_in > yaw_out * 2.0):
		_fail("Counter-steer should widen arc: yaw_in=%.3f yaw_out=%.3f" % [yaw_in, yaw_out]); return
	print("OK Counter-steer: yaw_in=%.3f rad vs yaw_out=%.3f rad" % [yaw_in, yaw_out])

	# Test true ski-jump launch airtime
	kart.place_on_track(CPTrackData.T_RAMP - 0.002, 0.0)
	kart.speed = 24.0; kart.vel = Vector3(sin(kart.heading), 0.0, cos(kart.heading)) * 24.0
	var launched := false
	for i in 15:
		kart.step(dt, {"throttle": 1.0, "brake": 0.0, "steer": 0.0, "drift": false}, true)
		if not kart.grounded and kart.vy > 4.0:
			launched = true; break
	if not launched:
		_fail("Ski-jump ramp failed to launch kart airborne!"); return
	print("OK Ski-jump: launched airborne with vy=%.2f m/s" % kart.vy)

	# Test Three-Lap Ritual & Fever Shield
	var st := CPGameState.new()
	st.reset_for_race(CPGameState.Mode.FORMAL, "pip", "felt_bear", 0)
	for i in 6: st.on_note_collected()
	if not st.goals[0]: _fail("Goal 0 failed"); return
	st.advance_lap(2)
	for i in 3: st.on_ice_gate_crossed()
	if not st.goals[1]: _fail("Goal 1 failed"); return
	st.advance_lap(3)
	st.on_gift_picked("felt_bear")
	if st.brought_gifts.size() != 1: _fail("Wish gift not hitched"); return
	st.fever = 100.0
	if not st.try_trigger_fever(): _fail("Fever failed to trigger"); return
	if st.on_gift_dropped() != "": _fail("Fever shield failed"); return
	var stars := st.finalize_race(1)
	if not (stars == 3 and st.goals[2] and st.rank_letter() == "S"):
		_fail("Expected 3 stars & S rank"); return
	print("OK Ritual: stars=%d, rank=%s, score=%d, gifts=%s" % [stars, st.rank_letter(), st.score, st.brought_gifts])

	# Test Audio SFX/BGM independence guards
	var audio := CPAudioEngine.new()
	audio.sfx_volume = 0.0; audio.music_volume = 0.8
	audio.play_drift_bell(2); audio.play_drift_release(2)
	if audio.count_active_voices() != 0: _fail("SFX must be silent when sfx_volume=0"); return
	audio.sfx_volume = 0.9; audio.music_volume = 0.0
	audio.play_drift_release(2)
	if audio.count_active_voices() != 3: _fail("SFX must play when music_volume=0"); return
	print("OK Audio: independent SFX/BGM guard verified")

	# Test SaveStore persistence roundtrip
	var ss := CPSaveStore.new()
	ss.record_race_result(12345, 3, ["felt_bear", "brass_bell"])
	var ss2 := CPSaveStore.new()
	if int(ss2.data.get("best_score", 0)) < 12345: _fail("SaveStore persistence failed"); return
	print("OK SaveStore: persisted best_score=%d, album=%s" % [ss2.data["best_score"], ss2.data["gift_album"]])

	audio.free()
	kart.free()
	print("ALL SMOKE TESTS PASSED")
	quit(0)
