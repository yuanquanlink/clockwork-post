class_name CPSaveStore
extends RefCounted

const SAVE_PATH := "user://clockwork_post_save.json"

var data: Dictionary = {}

func _init() -> void:
	reset_defaults()
	load_save()

func reset_defaults() -> void:
	data = {
		"version": 1,
		"character_id": "pip",
		"wish_gift_id": "",
		"sfx_volume": 0.85,
		"music_volume": 0.65,
		"muted": false,
		"best_score": 0,
		"best_trio_stars": 0,
		"best_star_run": 0,
		"nights_completed": 0,
		"gift_album": [],
		"tree_gifts": [],
		"lantern_spot": "bakery",
		"whisper": "",
	}

func load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var text := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(text)
	if typeof(parsed) == TYPE_DICTIONARY:
		for k in parsed.keys():
			data[k] = parsed[k]

func save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(data, "\t"))
	f.close()

func record_gift_brought(gift_id: String) -> void:
	var album: Array = data.get("gift_album", [])
	if gift_id != "" and not album.has(gift_id):
		album.append(gift_id)
		data["gift_album"] = album

func record_race_result(score: int, trio_stars: int, brought_gifts: Array) -> void:
	if score > int(data.get("best_score", 0)):
		data["best_score"] = score
	if trio_stars > int(data.get("best_trio_stars", 0)):
		data["best_trio_stars"] = trio_stars
	data["nights_completed"] = int(data.get("nights_completed", 0)) + 1
	for gid in brought_gifts:
		record_gift_brought(str(gid))
	save()

func record_star_run(hits: int) -> bool:
	var old_best := int(data.get("best_star_run", 0))
	if hits > old_best:
		data["best_star_run"] = hits
		save()
		return true
	return false
