class_name AppConfig
extends RefCounted

const APP_TITLE := "思い出しメモ帳"
const DESIGN_VIEWPORT_WIDTH := 390
const DESIGN_VIEWPORT_HEIGHT := 844
const FREE_MEMO_LIMIT := 10
const UNLOCKED_MEMO_LIMIT := 50
const MAX_NOTIFICATION_RESERVATIONS := 60
const DEFAULT_NOTIFICATION_START_HOUR := 9
const DEFAULT_NOTIFICATION_END_HOUR := 22
const DEFAULT_NOTIFICATIONS_PER_DAY := 2

# 仕様に値がないため仮置き。設定画面には出さず、ここで調整する。
const MIN_NOTIFICATION_GAP_MINUTES := 120
const SCHEDULE_LOOKAHEAD_DAYS := 425
const MAX_DAILY_NOTIFICATION_COUNT := 10
const AD_PLACEHOLDER_TEXT := "広告表示エリア（未実装）"

const STAGE_INTERVAL_DAYS := [1, 3, 7, 14, 30, 60, 90, 120, 180, 270, 365]
const DEFAULT_PACE := "ゆっくり"
const PACE_INTERVALS := {
	"ゆっくり": [1, 7, 14, 30, 60, 90, 120, 180, 270, 365, 365],
	"標準": STAGE_INTERVAL_DAYS,
	"はやめ": [1, 2, 4, 7, 14, 30, 45, 60, 90, 120, 180],
}
const GOALS := [3, 5, 10, 0]
const TIME_WINDOWS := {"いつでも": [], "朝": [7, 10], "昼": [11, 14], "夜": [19, 22]}
const THEMES := {
	"ミント": ["#F2FAF5", "#3FA37C", "#D8F0E2"],
	"さくら": ["#FEF5F7", "#E58AA0", "#FADCE4"],
	"そら": ["#F2F8FD", "#6FA8D8", "#D9EAF8"],
	"ラベンダー": ["#F7F4FC", "#9B86CC", "#E7DFF6"],
	"クリーム": ["#FCF8EF", "#D2A24C", "#F6EAD0"],
	"グレー": ["#F5F6F8", "#7A8494", "#E6E9ED"],
}
const CATEGORIES := ["未選択", "人の名前", "置き場所", "買い物", "約束・予定", "生活", "その他"]

# SPEC.md がプロジェクト内に存在しなかったため、文面は変更可能な仮案。
const SAMPLE_MEMOS := [
	{"question": "家の予備の鍵はどこ？", "answer": "玄関の引き出し", "category": "置き場所"},
	{"question": "次に買う日用品は？", "answer": "洗剤とティッシュ", "category": "買い物"},
	{"question": "資源ごみを出す曜日は？", "answer": "水曜日", "category": "生活"},
]
