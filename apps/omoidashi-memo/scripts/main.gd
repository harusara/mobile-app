extends Control

var BG := Color("#F2FAF5")
const CARD := Color("#ffffff")
const INK := Color("#1C1E22")
const MUTED := Color("#6B7280")
const LINE := Color("#E5E7EB")
const PRIMARY := Color("#0E7C66")
var ACCENT := Color("#3FA37C")
const DANGER := Color("#D64545")
var CHIP := Color("#D8F0E2")
const SUCCESS_FILL := Color("#D8F0E2")
const PAD := 20
const CARD_PAD := 16
const GAP := 12
const BODY := 16
const SMALL := 13
const HEADING := 22
const QUESTION := 18
const APP_SIZE := 28
const BUTTON_HEIGHT := 52
const TRANSITION := 0.18
var bold_font: SystemFont
var footer: VBoxContainer
var ad_panel: PanelContainer
var toast_timer: Timer
var category_value := "未選択"
var scroll: ScrollContainer
var fixed_home: VBoxContainer
var selected_filter := "すべて"
var practice_mode := false
var background: ColorRect
var filter_scroll: ScrollContainer
var home_active := false
var filter_position := 0
var list_positions: Dictionary = {}
var goal_input: OptionButton
var pace_input: OptionButton
var back_button: Button
var settings_button: Button
var time_input: OptionButton
var resume_requested := false
var transition_tween: Tween

var store := DataStore.new()
var scheduler := NotificationScheduler.new()
var content: VBoxContainer
var title_label: Label
var editing_id := ""
var review_id := ""
var question_input: TextEdit
var answer_input: TextEdit
var notification_input: CheckButton
var answer_panel: VBoxContainer
var status_label: Label

func _ready() -> void:
	store.load_data()
	_apply_palette()
	_build_shell()
	show_home()
	scheduler.rebuild(store, "app_start")

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and is_node_ready():
		scheduler.rebuild(store, "foreground")
		if content:
			show_home()

func _build_shell() -> void:
	theme = _make_theme()
	background = ColorRect.new()
	background.color = BG
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var safe_margin := MarginContainer.new()
	safe_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	safe_margin.add_theme_constant_override("margin_left", PAD)
	safe_margin.add_theme_constant_override("margin_right", PAD)
	safe_margin.add_theme_constant_override("margin_top", PAD)
	safe_margin.add_theme_constant_override("margin_bottom", 12)
	add_child(safe_margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 12)
	safe_margin.add_child(root)

	var header := HBoxContainer.new()
	root.add_child(header)
	back_button = _button("← 戻る", CARD)
	back_button.pressed.connect(show_home)
	header.add_child(back_button)
	title_label = Label.new()
	title_label.text = AppConfig.APP_TITLE
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.add_theme_font_size_override("font_size", APP_SIZE)
	title_label.add_theme_font_override("font", bold_font)
	title_label.add_theme_color_override("font_color", INK)
	header.add_child(title_label)
	settings_button = _button("⚙ 設定", CARD)
	settings_button.custom_minimum_size.y = 44
	settings_button.pressed.connect(show_settings)
	header.add_child(settings_button)

	fixed_home = VBoxContainer.new()
	root.add_child(fixed_home)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(scroll)
	content = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 12)
	scroll.add_child(content)

	footer = VBoxContainer.new()
	root.add_child(footer)
	footer.add_theme_constant_override("separation", GAP)
	ad_panel = PanelContainer.new()
	ad_panel.custom_minimum_size.y = 56
	ad_panel.add_theme_stylebox_override("panel", _style(BG, 12, LINE))
	root.add_child(ad_panel)
	var ad := Label.new()
	ad.text = "広告  ·  開発用プレースホルダー"
	ad.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ad.add_theme_color_override("font_color", MUTED)
	ad.add_theme_font_size_override("font_size", SMALL)
	ad_panel.add_child(ad)

	status_label = Label.new()
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.add_theme_color_override("font_color", Color.WHITE)
	status_label.add_theme_stylebox_override("normal", _style(INK, 14, INK, 12))
	status_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	status_label.offset_left = PAD
	status_label.offset_right = -PAD
	status_label.offset_top = -90
	status_label.offset_bottom = -24
	status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(status_label)
	status_label.hide()
	toast_timer = Timer.new()
	toast_timer.one_shot = true
	toast_timer.timeout.connect(status_label.hide)
	add_child(toast_timer)
	set_process(true)

func show_home() -> void:
	editing_id = ""
	_clear_content()
	home_active = true
	back_button.hide()
	settings_button.show()
	title_label.text = AppConfig.APP_TITLE
	title_label.add_theme_font_size_override("font_size", APP_SIZE)
	ad_panel.show()
	status_label.text = ""

	var due_count := store.due_memos().size()
	if due_count > 0:
		var summary := _card(fixed_home)
		summary.add_child(_label("期限が来ているメモ %d件" % due_count, BODY, INK, true))
		var review_button := _button("復習する", ACCENT)
		review_button.pressed.connect(_start_review)
		summary.add_child(review_button)

	var add_button := _button("＋ 新規登録", ACCENT)
	add_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_button.disabled = not store.can_add_memo()
	add_button.pressed.connect(func(): show_editor(""))
	fixed_home.add_child(add_button)

	if not store.can_add_memo():
		var full := Label.new()
		full.text = "登録上限です。不要なメモを削除するか、上限解放をご利用ください。"
		full.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		full.add_theme_color_override("font_color", DANGER)
		fixed_home.add_child(full)

	var filters := ScrollContainer.new()
	filter_scroll = filters
	filters.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	filters.custom_minimum_size.y = 58
	fixed_home.add_child(filters)
	var chips := HBoxContainer.new()
	filters.add_child(chips)
	for category in ["すべて", "人の名前", "置き場所", "買い物", "約束・予定", "生活", "その他"]:
		var count := 0
		for memo in store.data.memos:
			if _matches_filter(memo, category):
				count += 1
		var chip := _button("%s %d" % [category, count], ACCENT if selected_filter == category else CHIP)
		chip.custom_minimum_size.y = 44
		chip.pressed.connect(_select_filter.bind(category))
		chips.add_child(chip)
	var heading := HBoxContainer.new()
	fixed_home.add_child(heading)
	var heading_label := _label("メモ一覧", HEADING, INK, true)
	heading_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(heading_label)
	heading.add_child(_label("登録 %d / %d件" % [store.data.memos.size(), store.memo_limit()], SMALL, MUTED))
	_show_filtered_memos()
	filter_scroll.set_deferred("scroll_horizontal", filter_position)
	scroll.set_deferred("scroll_vertical", int(list_positions.get(selected_filter, 0)))

func _matches_filter(memo: Dictionary, category: String) -> bool:
	return category == "すべて" or str(memo.category) == category or (category == "その他" and str(memo.category) == "未選択")

func _select_filter(category: String) -> void:
	_capture_home_position()
	home_active = false
	selected_filter = "すべて" if selected_filter == category else category
	show_home()

func _show_filtered_memos() -> void:
	if store.data.memos.is_empty():
		content.add_child(_empty_label("メモはまだありません。\n「新規登録」から追加できます。"))
		return

	var sorted: Array = store.data.memos.duplicate()
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.next_due_date) < str(b.next_due_date))
	for memo in sorted:
		if _matches_filter(memo, selected_filter):
			content.add_child(_memo_card(memo))
	if content.get_child_count() == 0:
		content.add_child(_empty_label("このカテゴリのメモはありません。"))

func show_editor(id: String) -> void:
	editing_id = id
	_clear_content()
	title_label.text = "新規登録" if id.is_empty() else "メモを編集"
	status_label.text = ""
	var memo := store.find_memo(id)
	resume_requested = false

	content.add_child(_field_label("覚えたいこと（問題）"))
	question_input = TextEdit.new()
	question_input.custom_minimum_size.y = 105
	question_input.placeholder_text = "例：予備の鍵はどこ？"
	question_input.text = str(memo.get("question", ""))
	content.add_child(question_input)

	content.add_child(_field_label("回答"))
	answer_input = TextEdit.new()
	answer_input.custom_minimum_size.y = 105
	answer_input.placeholder_text = "例：玄関の引き出し"
	answer_input.text = str(memo.get("answer", ""))
	content.add_child(answer_input)

	content.add_child(_field_label("カテゴリ（任意）"))
	var categories := HFlowContainer.new()
	content.add_child(categories)
	var group := ButtonGroup.new()
	category_value = str(memo.get("category", "未選択"))
	for category in AppConfig.CATEGORIES:
		var chip_button := _button(category, CHIP)
		chip_button.custom_minimum_size.y = 44
		chip_button.toggle_mode = true
		chip_button.button_group = group
		chip_button.button_pressed = category == category_value
		for state in ["pressed", "hover_pressed"]:
			var selected_style := _style(CHIP, 999, ACCENT, 10)
			selected_style.set_border_width_all(2)
			chip_button.add_theme_stylebox_override(state, selected_style)
		chip_button.pressed.connect(func(): category_value = category)
		categories.add_child(chip_button)

	content.add_child(_field_label("定着目標"))
	goal_input = OptionButton.new()
	for goal in AppConfig.GOALS:
		goal_input.add_item("ずっと" if goal == 0 else "%d回" % goal)
	goal_input.select(AppConfig.GOALS.find(int(memo.get("goal", 5))))
	goal_input.custom_minimum_size.y = BUTTON_HEIGHT
	content.add_child(goal_input)
	content.add_child(_field_label("覚えるペース"))
	pace_input = OptionButton.new()
	for pace in AppConfig.PACE_INTERVALS:
		pace_input.add_item(pace)
	pace_input.select(maxi(0, AppConfig.PACE_INTERVALS.keys().find(str(memo.get("pace", AppConfig.DEFAULT_PACE)))))
	pace_input.custom_minimum_size.y = BUTTON_HEIGHT
	content.add_child(pace_input)
	content.add_child(_field_label("通知の時間帯"))
	time_input = OptionButton.new()
	for window in AppConfig.TIME_WINDOWS:
		time_input.add_item(window)
	time_input.select(maxi(0, AppConfig.TIME_WINDOWS.keys().find(str(memo.get("time_window", "いつでも")))))
	time_input.custom_minimum_size.y = BUTTON_HEIGHT
	content.add_child(time_input)
	notification_input = CheckButton.new()
	notification_input.text = "通知対象にする"
	notification_input.button_pressed = bool(memo.get("notification_enabled", true)) and not bool(memo.get("completed", false))
	content.add_child(notification_input)
	notification_input.custom_minimum_size.y = BUTTON_HEIGHT
	if bool(memo.get("completed", false)):
		notification_input.disabled = true
		var resume := _button("通知を再開", ACCENT)
		resume.pressed.connect(func():
			resume_requested = true
			notification_input.disabled = false
			notification_input.button_pressed = true
			resume.text = "保存すると再開します"
			resume.disabled = true)
		content.add_child(resume)

	var buttons := footer
	if not id.is_empty():
		var delete := Button.new()
		delete.text = "削除"
		delete.add_theme_color_override("font_color", DANGER)
		delete.pressed.connect(_confirm_delete)
		buttons.add_child(delete)
	var save := _button("保存", ACCENT)
	save.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save.pressed.connect(_save_current)
	buttons.add_child(save)

func show_review(id: String) -> void:
	var memo := store.find_memo(id)
	if memo.is_empty():
		show_home()
		return
	review_id = id
	_clear_content()
	practice_mode = not store.is_due(memo)
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	title_label.text = "練習" if practice_mode else "答え合わせ"
	status_label.text = ""

	var badge := Label.new()
	badge.text = "%s　%s" % [str(memo.category), _retention_text(memo)]
	badge.add_theme_color_override("font_color", INK)
	if practice_mode:
		content.add_child(_label("練習（定着度は変わりません）", SMALL, MUTED))
	else:
		content.add_child(_label("期限復習 残り %d件" % store.due_memos().size(), SMALL, MUTED))
	content.add_child(badge)
	var review_card := _card(content)
	review_card.add_child(_field_label("問題"))
	var question := _large_text(str(memo.question))
	review_card.add_child(question)

	var reveal := _button("答えを見る", ACCENT)
	reveal.custom_minimum_size.y = 56
	reveal.pressed.connect(_reveal_answer.bind(reveal))
	content.add_child(reveal)

	answer_panel = VBoxContainer.new()
	answer_panel.visible = false
	answer_panel.add_theme_constant_override("separation", 12)
	answer_panel.add_child(_field_label("回答"))
	answer_panel.add_child(_large_text(str(memo.answer)))
	var choices := HBoxContainer.new()
	if not practice_mode:
		answer_panel.add_child(choices)
	var forgot := _button("まだ忘れる", CARD)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		forgot.add_theme_color_override(state, DANGER)
	forgot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	forgot.pressed.connect(_finish_review.bind(false))
	choices.add_child(forgot)
	var remembered := _button("覚えた", SUCCESS_FILL)
	remembered.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	remembered.pressed.connect(_finish_review.bind(true))
	choices.add_child(remembered)
	if practice_mode:
		choices.free()
	review_card.add_child(answer_panel)
	var cancel := Button.new()
	cancel.text = "閉じる" if practice_mode else "答え合わせをやめる"
	cancel.pressed.connect(show_home)
	content.add_child(cancel)

func show_settings() -> void:
	_clear_content()
	title_label.text = "設定"
	status_label.text = ""
	var settings: Dictionary = store.data.settings
	content.add_child(_field_label("テーマカラー"))
	var swatches := HFlowContainer.new()
	content.add_child(swatches)
	for theme_name in AppConfig.THEMES:
		var palette: Array = AppConfig.THEMES[theme_name]
		var selected: bool = settings.theme_name == theme_name
		var swatch := _button(("✓ " if selected else "") + theme_name, Color(palette[2]))
		for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			var fill := Color(palette[2]).darkened(0.06) if state == "pressed" else Color(palette[2])
			var style := _style(fill, 14, Color(palette[1]) if selected else LINE, 10)
			style.set_border_width_all(3 if selected else 1)
			swatch.add_theme_stylebox_override(state, style)
		swatch.pressed.connect(_select_theme.bind(theme_name))
		swatches.add_child(swatch)

	content.add_child(_field_label("通知時間帯（時）"))
	var hours := HBoxContainer.new()
	content.add_child(hours)
	var start := SpinBox.new()
	start.name = "StartHour"
	start.min_value = 0
	start.max_value = 23
	start.value = int(settings.notification_start_hour)
	start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hours.add_child(start)
	var separator := Label.new()
	separator.text = " 〜 "
	hours.add_child(separator)
	var end := SpinBox.new()
	end.name = "EndHour"
	end.min_value = 1
	end.max_value = 24
	end.value = int(settings.notification_end_hour)
	end.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hours.add_child(end)

	content.add_child(_field_label("1日の通知回数"))
	var count := SpinBox.new()
	count.name = "DailyCount"
	count.min_value = 0
	count.max_value = AppConfig.MAX_DAILY_NOTIFICATION_COUNT
	count.value = int(settings.notifications_per_day)
	content.add_child(count)

	var save := _button("設定を保存", ACCENT)
	save.pressed.connect(_save_settings.bind(start, end, count))
	content.add_child(save)
	var test := Button.new()
	test.text = "テスト通知"
	test.pressed.connect(func(): scheduler.send_test(store); status_label.text = "テスト通知を実行しました（現在はモックログ）。")
	content.add_child(test)

	var purchase := Button.new()
	purchase.text = "メモ上限を50件に解放（未実装）"
	purchase.disabled = true
	content.add_child(purchase)
	var restore := Button.new()
	restore.text = "購入を復元（未実装）"
	restore.disabled = true
	content.add_child(restore)

	var note := Label.new()
	note.text = "購入・復元処理と実通知は、この叩き台では未実装です。"
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_color_override("font_color", MUTED)
	content.add_child(note)
	var links := _card(content)
	for link in ["プライバシーポリシー", "サポート"]:
		var item := _button(link + "　›", CARD)
		item.disabled = true
		links.add_child(item)
	var back := Button.new()
	back.text = "一覧へ戻る"
	back.pressed.connect(show_home)
	content.add_child(back)

func _memo_card(memo: Dictionary) -> PanelContainer:
	var panel := PanelContainer.new()
	var style := _style(CARD, 16, LINE, CARD_PAD)
	if store.is_due(memo):
		style.border_color = ACCENT
		style.border_width_left = 4
	panel.add_theme_stylebox_override("panel", style)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	var question := Label.new()
	question.text = str(memo.question)
	question.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	question.add_theme_font_size_override("font_size", 18)
	question.add_theme_font_override("font", bold_font)
	question.max_lines_visible = 2
	question.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	question.add_theme_color_override("font_color", INK)
	var top := HBoxContainer.new()
	box.add_child(top)
	question.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(question)
	top.add_child(_label("›", HEADING, MUTED))
	var meta := HFlowContainer.new()
	box.add_child(meta)
	for value in [str(memo.category), _retention_text(memo)]:
		var pill := _label(value, SMALL, INK)
		pill.add_theme_stylebox_override("normal", _style(CHIP, 999, CHIP, 5))
		pill.custom_minimum_size.y = 26
		meta.add_child(pill)
	if bool(memo.get("completed", false)):
		meta.add_child(_label("定着済み", SMALL, PRIMARY, true))
	else:
		meta.add_child(_label("次回 " + str(memo.next_due_date).substr(5).replace("-", "/"), SMALL, MUTED))
	if not bool(memo.notification_enabled):
		meta.add_child(_label("通知OFF", SMALL, MUTED))
	panel.gui_input.connect(func(event):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			show_review(str(memo.id)))
	for node in [box, top, question, meta]:
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var buttons := HBoxContainer.new()
	box.add_child(buttons)
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var edit := _button("編集", CARD)
	edit.custom_minimum_size.y = 44
	edit.pressed.connect(show_editor.bind(str(memo.id)))
	buttons.add_child(edit)
	return panel

func _save_current() -> void:
	var question := question_input.text.strip_edges()
	var answer := answer_input.text.strip_edges()
	if question.is_empty() or answer.is_empty():
		status_label.text = "問題と回答を入力してください。"
		return
	var values := {"question": question, "answer": answer, "category": category_value, "notification_enabled": notification_input.button_pressed, "goal": AppConfig.GOALS[goal_input.selected], "time_window": time_input.get_item_text(time_input.selected), "pace": pace_input.get_item_text(pace_input.selected), "resume": resume_requested}
	if notification_input.disabled:
		values.notification_enabled = bool(store.find_memo(editing_id).get("notification_enabled", true))
	var saved := false
	if editing_id.is_empty():
		saved = not store.add_memo(values).is_empty()
	else:
		saved = store.update_memo(editing_id, values)
	if not saved:
		status_label.text = "保存できませんでした。登録上限または保存状態を確認してください。"
		return
	scheduler.rebuild(store, "memo_saved")
	show_home()
	status_label.text = "保存しました。"

func _delete_current() -> void:
	if store.delete_memo(editing_id):
		scheduler.rebuild(store, "memo_deleted")
	show_home()
	status_label.text = "削除しました。"

func _start_review() -> void:
	var due := store.due_memos()
	var target: Dictionary
	if not due.is_empty():
		due.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.stage) < int(b.stage))
		target = due[0]
	else:
		show_home()
		return
	show_review(str(target.id))

func _reveal_answer(button: Button) -> void:
	button.visible = false
	answer_panel.visible = true
	answer_panel.modulate.a = 0.0
	create_tween().tween_property(answer_panel, "modulate:a", 1.0, TRANSITION)

func _finish_review(remembered: bool) -> void:
	if practice_mode or not store.review(review_id, remembered):
		show_home()
		return
	scheduler.rebuild(store, "review_finished")
	show_home()
	status_label.text = "記録しました。次回期限を更新しました。"

func _save_settings(start: SpinBox, end: SpinBox, count: SpinBox) -> void:
	if int(end.value) <= int(start.value):
		status_label.text = "終了時刻は開始時刻より後にしてください。"
		return
	store.data.settings.notification_start_hour = int(start.value)
	store.data.settings.notification_end_hour = int(end.value)
	store.data.settings.notifications_per_day = int(count.value)
	store.save_data()
	scheduler.rebuild(store, "settings_changed")
	status_label.text = "設定を保存し、予約リストを組み直しました。"

func _clear_content() -> void:
	_capture_home_position()
	home_active = false
	back_button.show()
	settings_button.hide()
	for parent in [content, footer, fixed_home]:
		for child in parent.get_children():
			parent.remove_child(child)
			child.queue_free()
	ad_panel.hide()
	title_label.add_theme_font_size_override("font_size", HEADING)
	scroll.scroll_vertical = 0
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	if transition_tween and transition_tween.is_running():
		transition_tween.kill()
	content.modulate.a = 0.0
	transition_tween = create_tween()
	transition_tween.tween_property(content, "modulate:a", 1.0, TRANSITION)

func _retention_text(memo: Dictionary) -> String:
	var goal := int(memo.get("goal", 5))
	var total := 10 if goal == 0 else goal
	var stage := clampi(int(memo.stage), 0, total)
	return "定着度 " + "●".repeat(stage) + "○".repeat(total - stage)

func _capture_home_position() -> void:
	if home_active:
		filter_position = filter_scroll.scroll_horizontal
		list_positions[selected_filter] = scroll.scroll_vertical

func _apply_palette() -> void:
	var palette: Array = AppConfig.THEMES.get(str(store.data.settings.get("theme_name", "ミント")), AppConfig.THEMES["ミント"])
	BG = Color(palette[0])
	ACCENT = Color(palette[1])
	CHIP = Color(palette[2])

func _select_theme(theme_name: String) -> void:
	store.data.settings.theme_name = theme_name
	store.save_data()
	_apply_palette()
	background.color = BG
	theme = _make_theme()
	ad_panel.add_theme_stylebox_override("panel", _style(BG, 12, LINE))
	scheduler.rebuild(store, "settings_changed")
	show_settings()

func _field_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", SMALL)
	label.add_theme_color_override("font_color", MUTED)
	return label

func _large_text(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.custom_minimum_size.y = 100
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_color", INK)
	return label

func _empty_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.custom_minimum_size.y = 180
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", MUTED)
	return label

func _button(text: String, color: Color) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = BUTTON_HEIGHT
	var base := CHIP if color == ACCENT else color
	if color == PRIMARY:
		base = SUCCESS_FILL
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color", "font_disabled_color"]:
		button.add_theme_color_override(state, INK)
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		var fill := base
		if state == "pressed" or state == "hover_pressed":
			fill = base.darkened(0.06)
		elif state == "disabled":
			fill = base.lerp(CARD, 0.45)
		var border := ACCENT if color == ACCENT else LINE
		button.add_theme_stylebox_override(state, _style(fill, 14, border, 10))
	return button

func _style(fill: Color, radius: int, border: Color, padding: int = 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(radius)
	style.set_border_width_all(1)
	style.border_color = border
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		style.set_content_margin(side, padding)
	return style

func _make_theme() -> Theme:
	var result := Theme.new()
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Hiragino Sans", "Yu Gothic", "Noto Sans CJK JP", "Meiryo"])
	bold_font = SystemFont.new()
	bold_font.font_names = font.font_names
	bold_font.font_weight = 700
	result.default_font = font
	result.default_font_size = BODY
	result.set_color("font_color", "Label", INK)
	result.set_constant("line_spacing", "Label", 6)
	for type in ["Button", "CheckButton", "LineEdit", "TextEdit"]:
		for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			result.set_color(key, type, INK)
		result.set_color("font_placeholder_color", type, MUTED)
		result.set_color("caret_color", type, PRIMARY)
		result.set_color("font_disabled_color", type, MUTED)
		for state in ["normal", "hover", "pressed", "disabled", "read_only"]:
			result.set_stylebox(state, type, _style(CARD.darkened(0.06) if state == "pressed" else CARD, 14 if type == "Button" else 12, LINE, 12))
		result.set_stylebox("focus", type, _style(CARD, 12, PRIMARY, 12))
	for type in ["CheckButton", "OptionButton"]:
		for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			result.set_stylebox(state, type, _style(CARD, 12, LINE, 12))
		for key in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color", "font_disabled_color"]:
			result.set_color(key, type, INK)
	result.set_stylebox("panel", "PanelContainer", _style(CARD, 16, LINE, CARD_PAD))
	result.set_constant("separation", "HBoxContainer", 8)
	result.set_constant("separation", "VBoxContainer", GAP)
	return result

func _label(value: String, size: int, color: Color, heavy: bool = false) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	if heavy:
		label.add_theme_font_override("font", bold_font)
	return label

func _card(parent: Control) -> VBoxContainer:
	var panel := PanelContainer.new()
	parent.add_child(panel)
	var box := VBoxContainer.new()
	panel.add_child(box)
	return box

func _confirm_delete() -> void:
	var dialog := ConfirmationDialog.new()
	dialog.title = "メモを削除"
	dialog.dialog_text = "このメモを削除しますか？"
	dialog.ok_button_text = "削除"
	dialog.cancel_button_text = "キャンセル"
	add_child(dialog)
	dialog.confirmed.connect(_delete_current)
	dialog.confirmed.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered()

var shown_message := ""
func _process(_delta: float) -> void:
	if not is_instance_valid(status_label):
		return
	if status_label.text != shown_message:
		shown_message = status_label.text
		status_label.visible = not shown_message.is_empty()
		if status_label.visible:
			toast_timer.start(3.0)
