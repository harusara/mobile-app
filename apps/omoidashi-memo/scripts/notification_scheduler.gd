class_name NotificationScheduler
extends RefCounted

var last_reservations: Array[Dictionary] = []

func rebuild(store: DataStore, reason: String) -> Array[Dictionary]:
	_clear_platform_notifications()
	last_reservations = _build_reservations(store)
	if not _schedule_with_plugin(last_reservations):
		print("[NotificationMock] rebuild reason=%s count=%d" % [reason, last_reservations.size()])
		for item in last_reservations:
			print("[NotificationMock] %s | %s | %s" % [item.datetime, item.memo_id, item.question])
	return last_reservations

func send_test(store: DataStore) -> void:
	var message := "テスト通知: 思い出したいことを確認しましょう"
	# プラグインAPIは未確定のため、導入されるまでは安全にモック動作する。
	print("[NotificationMock] %s (設定 %d:00〜%d:00)" % [message, int(store.data.settings.notification_start_hour), int(store.data.settings.notification_end_hour)])

func _build_reservations(store: DataStore) -> Array[Dictionary]:
	var candidates: Array = store.data.memos.filter(func(memo: Dictionary) -> bool: return bool(memo.notification_enabled) and not bool(memo.get("completed", false)))
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if str(a.next_due_date) == str(b.next_due_date):
			return int(a.stage) < int(b.stage)
		return str(a.next_due_date) < str(b.next_due_date)
	)
	var output: Array[Dictionary] = []
	var settings: Dictionary = store.data.settings
	var per_day := maxi(0, int(settings.notifications_per_day))
	if per_day == 0:
		return output
	var start_minute := int(settings.notification_start_hour) * 60
	var end_minute := int(settings.notification_end_hour) * 60
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var scheduled_counts: Dictionary = {}
	for day_offset in range(1, AppConfig.SCHEDULE_LOOKAHEAD_DAYS + 1):
		if output.size() >= AppConfig.MAX_NOTIFICATION_RESERVATIONS:
			break
		var day_date := store.date_after_days(day_offset)
		var available: Array = candidates.filter(func(memo: Dictionary) -> bool: return str(memo.next_due_date) <= day_date)
		available.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var a_count := int(scheduled_counts.get(str(a.id), 0))
			var b_count := int(scheduled_counts.get(str(b.id), 0))
			if a_count != b_count:
				return a_count < b_count
			if str(a.next_due_date) != str(b.next_due_date):
				return str(a.next_due_date) < str(b.next_due_date)
			return int(a.stage) < int(b.stage)
		)
		var day_count := mini(per_day, available.size())
		if day_count == 0:
			continue
		var times: Array[int] = []
		for i in range(available.size()):
			if times.size() >= day_count:
				break
			if output.size() >= AppConfig.MAX_NOTIFICATION_RESERVATIONS:
				break
			var memo: Dictionary = available[i]
			var window: Array = AppConfig.TIME_WINDOWS.get(str(memo.get("time_window", "いつでも")), [])
			var low := start_minute
			var high := end_minute - 1
			if not window.is_empty():
				var overlap_low := maxi(low, int(window[0]) * 60)
				var overlap_high := mini(high, int(window[1]) * 60 - 1)
				if overlap_low <= overlap_high:
					low = overlap_low
					high = overlap_high
			var possible: Array[int] = []
			for candidate in range(low, high + 1):
				if times.all(func(t: int) -> bool: return absi(t - candidate) >= AppConfig.MIN_NOTIFICATION_GAP_MINUTES):
					possible.append(candidate)
			if possible.is_empty():
				continue
			var minute: int = possible[rng.randi_range(0, possible.size() - 1)]
			times.append(minute)
			output.append({
				"memo_id": str(memo.id),
				"question": str(memo.question),
				"date": day_date,
				"datetime": "%s %02d:%02d" % [day_date, int(minute / 60), minute % 60],
			})
			scheduled_counts[str(memo.id)] = int(scheduled_counts.get(str(memo.id), 0)) + 1
			# 同一メモは同日1回まで。翌日以降は再び候補になる。
	output.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.datetime) < str(b.datetime))
	return output

func _random_times(rng: RandomNumberGenerator, start_minute: int, end_minute: int, count: int) -> Array[int]:
	var values: Array[int] = []
	if end_minute <= start_minute:
		return values
	var usable_span := end_minute - start_minute
	var effective_gap := mini(AppConfig.MIN_NOTIFICATION_GAP_MINUTES, int(usable_span / maxi(count, 1)))
	for index in range(count):
		var segment_start := start_minute + int(index * usable_span / count)
		var segment_end := start_minute + int((index + 1) * usable_span / count) - 1
		if not values.is_empty():
			segment_start = maxi(segment_start, values[-1] + effective_gap)
		values.append(rng.randi_range(segment_start, maxi(segment_start, segment_end)))
	return values

func _clear_platform_notifications() -> void:
	# 通知プラグイン導入後の接続点。現時点では古いOS通知を消すAPIは未確認。
	print("[NotificationMock] clear_all")

func _schedule_with_plugin(_reservations: Array[Dictionary]) -> bool:
	# 特定プラグインのAPIを推測して呼ばない。未導入環境は必ずモックへフォールバック。
	return false
