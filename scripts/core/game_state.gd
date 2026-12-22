class_name CPGameState
extends RefCounted

# Unified state machine & Three-Lap Ritual model for Clockwork Post: Music Box Seasons

enum Phase { TITLE, GIFT_PICK, COUNTDOWN, RACE, PAUSED, WORKSHOP, POSTCARD, STAR_RESULT }
enum Mode { FORMAL, SCENIC, STAR_RUN }

var phase: Phase = Phase.TITLE
var mode: Mode = Mode.FORMAL
var night_index: int = 0
var character_id: String = "pip"
var wish_gift_id: String = ""

var total_laps: int = 3
var countdown_time: float = 0.0
var race_time: float = 0.0
var lap: int = 1
var score: int = 0
var combo: int = 0
var best_combo: int = 0
var combo_timer: float = 0.0

var fever: float = 0.0 # 0..100
var fever_left: float = 0.0
var song_energy: float = 0.30 # 0..1 (drives dynamic music box orchestration)

# Three-Lap Ritual tracking
var notes_lap1: int = 0
var notes_total: int = 0
var ice_crossed: int = 0
var goals: Array[bool] = [false, false, false] # [唤乐, 冰门, 送礼]
var brought_gifts: Array[String] = [] # Gift IDs currently hitched on kart tail
var placed_tree_gifts: Array[Dictionary] = [] # [{slot, id}] in workshop

# Star Run mode
var star_hits: int = 0
var star_total: int = 24
var star_target: int = 10
var star_chain: int = 0
var star_max_chain: int = 0
var star_new_record: bool = false

# Transient UI banner / popups (strict 1-line cap to prevent clutter)
var stage_banner: String = ""
var stage_banner_left: float = 0.0
var pop_text: String = ""
var pop_tone: String = "gold"
var pop_left: float = 0.0

var finished: bool = false
var final_place: int = 1
var reward_committed: bool = false

func reset_for_race(new_mode: Mode, char_id: String, wish_id: String, night_idx: int) -> void:
	mode = new_mode
	character_id = char_id
	wish_gift_id = wish_id
	night_index = night_idx % CPConstants.NIGHTS.size()
	total_laps = CPConstants.LAP_COUNT_FORMAL if mode == Mode.FORMAL else 1
	phase = Phase.COUNTDOWN if mode == Mode.FORMAL else Phase.RACE
	countdown_time = 2.6 if mode == Mode.FORMAL else 0.0
	race_time = 0.0
	lap = 1
	score = 0
	combo = 0
	best_combo = 0
	combo_timer = 0.0
	fever = 0.0
	fever_left = 0.0
	song_energy = 0.32
	notes_lap1 = 0
	notes_total = 0
	ice_crossed = 0
	goals = [false, false, false]
	brought_gifts.clear()
	placed_tree_gifts.clear()
	star_hits = 0
	star_chain = 0
	star_max_chain = 0
	star_new_record = false
	finished = false
	final_place = 1
	reward_committed = false
	pop_text = ""
	pop_left = 0.0
	if mode == Mode.FORMAL:
		set_stage_banner("第 1 圈 · 吃 6 枚音符，唤醒八音盒", 4.4)
	elif mode == Mode.SCENIC:
		set_stage_banner("雪夜兜风 · 慢慢绕着八音盒看雪吧", 4.4)
	else:
		set_stage_banner("追星体验 · 轻按 ← / → 接住金星", 3.5)

func set_stage_banner(text: String, dur: float = 4.0) -> void:
	stage_banner = text
	stage_banner_left = dur

func show_pop(text: String, tone: String = "gold", dur: float = 1.4) -> void:
	pop_text = text
	pop_tone = tone
	pop_left = dur

func combo_mult() -> int:
	if combo >= 16:
		return 4
	if combo >= 8:
		return 3
	if combo >= 4:
		return 2
	return 1

func add_score(base_pts: int, add_combo: int = 1, add_fever: float = 8.0) -> int:
	if finished:
		return 0
	if add_combo > 0:
		combo += add_combo
		combo_timer = CPConstants.COMBO_WINDOW
		if combo > best_combo:
			best_combo = combo
	var mult := combo_mult() * (2 if fever_left > 0.0 else 1)
	var gained := base_pts * mult
	score += gained
	if fever_left <= 0.0 and add_fever > 0.0:
		fever = minf(100.0, fever + add_fever)
	return gained

func on_note_collected() -> int:
	notes_total += 1
	song_energy = minf(1.0, song_energy + 0.14)
	var gained := add_score(100, 1, 8.0)
	if mode == Mode.FORMAL and lap == 1:
		notes_lap1 += 1
		if notes_lap1 >= 6 and not goals[0]:
			goals[0] = true
			score += 800
			show_pop("★ 唤乐完成  +800", "gold", 1.8)
			return gained + 800
	return gained

func on_ice_gate_crossed() -> int:
	ice_crossed += 1
	song_energy = minf(1.0, song_energy + 0.12)
	var gained := add_score(180, 1, 11.0)
	if mode == Mode.FORMAL and not goals[1]:
		if ice_crossed >= 3:
			goals[1] = true
			score += 800
			show_pop("★ 冰门集齐  +800", "ice", 1.8)
			return gained + 800
		else:
			show_pop("冰晶门 %d/3  +%d" % [ice_crossed, gained], "ice", 1.2)
	return gained

func on_gift_picked(gift_id: String) -> int:
	var g := CPConstants.gift_by_id(gift_id)
	if g.is_empty():
		return 0
	var is_wish := (gift_id == wish_gift_id and wish_gift_id != "")
	var pts := int(g["pts"]) * (2 if is_wish else 1)
	brought_gifts.append(gift_id)
	song_energy = minf(1.0, song_energy + 0.10)
	var gained := add_score(pts, 2 if is_wish else 1, 16.0 if is_wish else 10.0)
	show_pop(("心愿上车! " if is_wish else "挂上礼物 ") + str(g["name"]), "rose" if is_wish else "gold", 1.5)
	return gained

func on_gift_dropped() -> String:
	if brought_gifts.is_empty():
		return ""
	if fever_left > 0.0:
		show_pop("狂欢护盾 · 礼物稳稳守护!", "gold", 1.3)
		return ""
	var lost: String = brought_gifts.pop_back()
	var g := CPConstants.gift_by_id(lost)
	show_pop("礼物掉了! 顺路捡回 " + str(g.get("name", "")), "rose", 1.5)
	return lost

func try_trigger_fever() -> bool:
	if fever_left <= 0.0 and fever >= 100.0:
		fever = 0.0
		fever_left = CPConstants.FEVER_DURATION
		song_energy = 1.0
		show_pop("发条狂欢! ×2分 · 磁吸 · 护盾", "gold", 1.8)
		return true
	return false

func advance_lap(new_lap: int) -> void:
	lap = new_lap
	if mode == Mode.FORMAL:
		if lap == 2:
			set_stage_banner("第 2 圈 · 穿过 3 道蓝色冰晶门", 4.2)
			if not goals[0]:
				show_pop("未集齐 6 枚音符 · 下局再来点亮唤乐!", "rose", 2.0)
		elif lap == 3:
			set_stage_banner("第 3 圈 · 捡起礼物，带回八音盒树", 4.4)

func finalize_race(place: int) -> int:
	if finished:
		return 0
	finished = true
	final_place = place
	if mode == Mode.FORMAL:
		if brought_gifts.size() > 0 and not goals[2]:
			goals[2] = true
			score += 800
		if trio_stars() == 3:
			score += 1600
	return trio_stars()

func trio_stars() -> int:
	var n := 0
	for ok in goals:
		if ok:
			n += 1
	return n

func rank_letter() -> String:
	if mode == Mode.SCENIC:
		return "S" if score >= 5000 else "A"
	if score >= 14000 or trio_stars() == 3:
		return "S"
	if score >= 8500 or trio_stars() >= 2:
		return "A"
	if score >= 4200 or trio_stars() >= 1:
		return "B"
	return "C"

func tick(dt: float) -> void:
	if stage_banner_left > 0.0:
		stage_banner_left = maxf(0.0, stage_banner_left - dt)
	if pop_left > 0.0:
		pop_left = maxf(0.0, pop_left - dt)
	if phase == Phase.COUNTDOWN:
		countdown_time -= dt
		if countdown_time <= 0.0:
			phase = Phase.RACE
		return
	if phase != Phase.RACE or finished:
		return
	race_time += dt
	if fever_left > 0.0:
		fever_left = maxf(0.0, fever_left - dt)
		song_energy = 1.0
	else:
		song_energy = maxf(0.18, song_energy - dt * 0.022)
		if combo > 0:
			combo_timer -= dt
			if combo_timer <= 0.0:
				combo = 0
