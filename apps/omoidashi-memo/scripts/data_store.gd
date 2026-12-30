class_name DataStore
extends RefCounted

const SAVE_PATH := "user://reminder_notebook.json"

var data: Dictionary = {}

func load_data() -> void:
	data = _default_data()
	if FileAccess.file_exists(SAVE_PATH):
		var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
		if file:
			var parsed: Variant = JSON.parse_string(file.get_as_text())
			if parsed is Dictionary:
				_merge_loaded(parsed)
				if _repair_sample_categories():
					save_data()
	else:
		_add_samples()
		save_data()

func save_data() -> bool:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if not file:
		push_error("保存ファイルを開けません: %s" % SAVE_PATH)
		return false
	file.store_string(JSON.stringify(data, "\t"))
	return true

func memo_limit() -> int:
	return AppConfig.UNLOCKED_MEMO_LIMIT if data.get("limit_unlocked", false) else AppConfig.FREE_MEMO_LIMIT

func can_add_memo() -> bool:
	return data.memos.size() < memo_limit()

func add_memo(values: Dictionary) -> String:
	if not can_add_memo():
		return ""
	var memo := _new_memo(values)
	data.memos.append(memo)
	save_data()
	return memo.id

func update_memo(id: String, values: Dictionary) -> bool:
	var memo := find_memo(id)
	if memo.is_empty():
		return false
	var old_goal := int(memo.get("goal", 5))
	for key in ["question", "answer", "category", "notification_enabled", "goal", "time_window", "pace"]:
		if values.has(key):
			memo[key] = values[key]
	if int(memo.goal) != old_goal:
		memo.completed = int(memo.goal) > 0 and int(memo.stage) >= int(memo.goal)
	if bool(values.get("resume", false)):
		memo.completed = false
		memo.notification_enabled = true
		memo.next_due_date = date_after_days(interval_days(memo, int(memo.stage)))
	memo.updated_at = Time.get_unix_time_from_system()
	save_data()
	return true

func delete_memo(id: String) -> bool:
	for i in range(data.memos.size()):
		if str(data.memos[i].id) == id:
			data.memos.remove_at(i)
			save_data()
			return true
	return false

func find_memo(id: String) -> Dictionary:
	for memo in data.memos:
		if str(memo.id) == id:
			return memo
	return {}

func review(id: String, remembered: bool) -> bool:
	var memo := find_memo(id)
	if memo.is_empty() or not is_due(memo):
		return false
	var stage: int = int(memo.stage)
	if remembered:
		stage = mini(stage + 1, AppConfig.STAGE_INTERVAL_DAYS.size() - 1)
		memo.next_due_date = date_after_days(interval_days(memo, stage))
	else:
		stage = maxi(stage - 1, 0)
		memo.next_due_date = date_after_days(1)
	memo.stage = stage
	if remembered and int(memo.get("goal", 5)) > 0 and stage >= int(memo.get("goal", 5)):
		memo.completed = true
	memo.last_reviewed_at = Time.get_unix_time_from_system()
	memo.updated_at = memo.last_reviewed_at
	save_data()
	return true

func interval_days(memo: Dictionary, stage: int) -> int:
	if int(memo.get("goal", 5)) == 0 and stage >= 10:
		return 365
	var intervals: Array = AppConfig.PACE_INTERVALS.get(str(memo.get("pace", AppConfig.DEFAULT_PACE)), AppConfig.PACE_INTERVALS[AppConfig.DEFAULT_PACE])
	return int(intervals[clampi(stage, 0, intervals.size() - 1)])

func due_memos() -> Array:
	return data.memos.filter(is_due)

func is_due(memo: Dictionary) -> bool:
	# 保存済みの日付は端末の現地時刻 0:00 を表す。
	return not memo.is_empty() and not bool(memo.get("completed", false)) and str(memo.next_due_date) <= today_string()

func today_string() -> String:
	var now := Time.get_datetime_dict_from_system()
	return "%04d-%02d-%02d" % [now.year, now.month, now.day]

func date_after_days(days: int) -> String:
	var unix := Time.get_unix_time_from_datetime_string(today_string() + "T00:00:00") + days * 86400
	var value := Time.get_datetime_dict_from_unix_time(unix)
	return "%04d-%02d-%02d" % [value.year, value.month, value.day]

func _default_data() -> Dictionary:
	return {
		"version": 1,
		"memos": [],
		"limit_unlocked": false,
		"settings": {
			"notification_start_hour": AppConfig.DEFAULT_NOTIFICATION_START_HOUR,
			"notification_end_hour": AppConfig.DEFAULT_NOTIFICATION_END_HOUR,
			"notifications_per_day": AppConfig.DEFAULT_NOTIFICATIONS_PER_DAY,
			"theme_name": "ミント",
		},
	}

func _merge_loaded(loaded: Dictionary) -> void:
	if loaded.has("memos") and loaded.memos is Array:
		data.memos = loaded.memos
		for memo in data.memos:
			if not memo.has("goal"):
				memo.goal = 5
			if not memo.has("time_window"):
				memo.time_window = "いつでも"
			if not memo.has("pace"):
				memo.pace = AppConfig.DEFAULT_PACE
			if not memo.has("completed"):
				memo.completed = int(memo.goal) > 0 and int(memo.stage) >= int(memo.goal)
	if loaded.has("limit_unlocked"):
		data.limit_unlocked = bool(loaded.limit_unlocked)
	if loaded.has("settings") and loaded.settings is Dictionary:
		for key in data.settings.keys():
			if loaded.settings.has(key):
				data.settings[key] = loaded.settings[key]

func _add_samples() -> void:
	for sample in AppConfig.SAMPLE_MEMOS:
		data.memos.append(_new_memo(sample))

func _repair_sample_categories() -> bool:
	var changed := false
	for memo in data.memos:
		if memo.question == "資源ごみを出す曜日は？" and memo.answer == "水曜日" and memo.category == "人の名前":
			memo.category = "生活"
			changed = true
	return changed

func _new_memo(values: Dictionary) -> Dictionary:
	var now := Time.get_unix_time_from_system()
	return {
		"id": "%d-%d" % [int(now * 1000.0), randi()],
		"question": str(values.get("question", "")),
		"answer": str(values.get("answer", "")),
		"category": str(values.get("category", "未選択")),
		"notification_enabled": bool(values.get("notification_enabled", true)),
		"goal": int(values.get("goal", 5)),
		"time_window": str(values.get("time_window", "いつでも")),
		"pace": str(values.get("pace", AppConfig.DEFAULT_PACE)),
		"completed": false,
		"stage": 0,
		"next_due_date": date_after_days(1),
		"created_at": now,
		"updated_at": now,
		"last_reviewed_at": 0,
	}
