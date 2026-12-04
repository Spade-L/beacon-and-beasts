extends RefCounted
class_name LevelData

enum DayPeriod { DAY, DUSK, NIGHT }
const DAY_PERIOD_NAMES: Array[String] = ["白天", "黄昏", "夜晚"]
const DAY_LIGHT_COLORS: Array[Color] = [Color("#ffe1af"), Color("#ff9569"), Color("#98b5ef")]

const LIGHT_MOVE_SPEED := 4.2
const CREATURE_SPAWN := Vector3(-16.0, 0.0, -11.0)
const FARM_GOAL := Vector3(15.0, 0.05, 5.0)
const PLAYABLE_SPECIES: Array[int] = [1, 0, 2]

# Each group approaches the field from a different part of the farm.
const CREATURE_APPROACHES := [
	[ # Short, across the middle of the farm.
		[Vector2(-12, -5), Vector2(1, -5), Vector2(8, 1)],
		[Vector2(-11, -6), Vector2(4, -6), Vector2(10, 2)],
		[Vector2(-13, -6), Vector2(1, -3), Vector2(8, 2)]
	],
	[ # Around the northern edge.
		[Vector2(-14, -16), Vector2(3, -16), Vector2(13, -6)],
		[Vector2(-12, -15), Vector2(4, -12), Vector2(15, -7)],
		[Vector2(-16, -16), Vector2(9, -15), Vector2(17, -4)]
	],
	[ # Wide loop around the south.
		[Vector2(-19, 3), Vector2(-8, 14), Vector2(8, 13)],
		[Vector2(-17, 4), Vector2(-6, 15), Vector2(12, 12)],
		[Vector2(-20, 1), Vector2(-9, 12), Vector2(9, 15)]
	],
	[ # Through the lower part of the farm.
		[Vector2(-15, 0), Vector2(-5, 5), Vector2(6, 8)],
		[Vector2(-13, 2), Vector2(-4, 7), Vector2(7, 6)],
		[Vector2(-14, 3), Vector2(-5, 8), Vector2(8, 9)]
	]
]

const SPECIES: Array[Dictionary] = [
	{"name": "鸭", "season": "小暑", "speed": 0.94, "size": 1.16, "can_hide": true, "movement": "waddle", "body": Color(0.44, 0.76, 0.92), "accent": Color(0.96, 0.66, 0.18), "form": "duck"},
	{"name": "鸡", "season": "立春", "speed": 0.88, "size": 1.0, "can_hide": true, "movement": "peck", "body": Color(0.96, 0.96, 0.92), "accent": Color(0.94, 0.38, 0.12), "form": "chicken"},
	{"name": "鹅", "season": "秋分", "speed": 1.05, "size": 1.5, "can_hide": true, "movement": "stride", "body": Color(0.96, 0.86, 0.57), "accent": Color(0.98, 0.50, 0.16), "form": "goose"},
	{"name": "水獭", "season": "雨水 / 谷雨", "speed": 0.84, "size": 1.2, "can_hide": true, "movement": "slalom", "body": Color(0.53, 0.34, 0.21), "accent": Color(0.77, 0.57, 0.35), "form": "otter"},
	{"name": "燕子", "season": "春分 / 清明", "speed": 0.82, "size": 0.58, "can_hide": true, "movement": "dash", "body": Color(0.12, 0.20, 0.35), "accent": Color(0.82, 0.72, 0.57), "form": "swallow"},
	{"name": "螳螂", "season": "芒种 / 夏至", "speed": 0.72, "size": 0.42, "can_hide": true, "movement": "dart", "body": Color(0.26, 0.62, 0.25), "accent": Color(0.72, 0.82, 0.27), "form": "mantis"},
	{"name": "老鹰", "season": "霜降 / 立冬", "speed": 1.08, "size": 1.4, "can_hide": false, "movement": "glide", "body": Color(0.45, 0.28, 0.17), "accent": Color(0.96, 0.68, 0.18), "form": "eagle"},
	{"name": "麋鹿", "season": "大雪 / 冬至", "speed": 1.34, "size": 2.4, "can_hide": false, "movement": "charge", "body": Color(0.59, 0.39, 0.24), "accent": Color(0.89, 0.73, 0.48), "form": "elk"},
	{"name": "大雁", "season": "寒露 / 霜降", "speed": 1.18, "size": 1.7, "can_hide": false, "movement": "formation", "body": Color(0.69, 0.72, 0.70), "accent": Color(0.89, 0.42, 0.18), "form": "wild_goose"}
]

const LEVELS: Array[Dictionary] = [
	{"season": "立春 / 雨水", "title": "田埂初醒", "weather": "薄雾", "rule": "花篱挡路并遮光，沿浅渠两端绕行。", "speed": 0.94, "heat": 0.0, "ground": Color(0.28, 0.42, 0.25), "sky": Color(0.08, 0.13, 0.20)},
	{"season": "惊蛰 / 春分", "title": "桃林风口", "weather": "穿林风", "rule": "从错开的花篱间绕行，低矮草丛可藏身。", "speed": 1.02, "heat": 0.0, "ground": Color(0.35, 0.48, 0.26), "sky": Color(0.10, 0.17, 0.24)},
	{"season": "清明 / 谷雨", "title": "竹林水渠", "weather": "细雨", "rule": "绕过分段水渠，利用渠间缺口穿过农场。", "speed": 0.98, "heat": 0.0, "ground": Color(0.23, 0.39, 0.24), "sky": Color(0.07, 0.14, 0.20)},
	{"season": "立夏 / 小满", "title": "麦田热浪", "weather": "晴热", "rule": "麦垛能遮光，走走停停可以恢复体力。", "speed": 1.05, "heat": 0.35, "ground": Color(0.52, 0.46, 0.22), "sky": Color(0.20, 0.20, 0.14)},
	{"season": "芒种 / 夏至", "title": "晒谷场", "weather": "长昼", "rule": "晒谷场中央开阔，沿两侧麦垛接近农田。", "speed": 1.07, "heat": 0.45, "ground": Color(0.58, 0.44, 0.20), "sky": Color(0.22, 0.19, 0.12)},
	{"season": "小暑 / 大暑", "title": "荷塘菜地", "weather": "闷热", "rule": "绕过荷塘，利用草丛和麦垛避开灯光。", "speed": 0.92, "heat": 0.65, "ground": Color(0.38, 0.48, 0.24), "sky": Color(0.24, 0.18, 0.12)},
	{"season": "立秋 / 处暑", "title": "果园落果", "weather": "果香", "rule": "避开成排果树的树干，利用树列之间的通道。", "speed": 1.0, "heat": 0.10, "ground": Color(0.42, 0.35, 0.19), "sky": Color(0.17, 0.14, 0.12)},
	{"season": "白露 / 秋分", "title": "玉米迷宫", "weather": "晨露", "rule": "玉米排挡路并遮光，可在错开的缺口间穿行。", "speed": 0.89, "heat": 0.0, "ground": Color(0.38, 0.43, 0.22), "sky": Color(0.12, 0.16, 0.22)},
	{"season": "寒露 / 霜降", "title": "石墙牧场", "weather": "初霜", "rule": "霜地移动较慢，石墙能挡路也能遮光。", "speed": 0.78, "heat": 0.0, "ground": Color(0.34, 0.39, 0.34), "sky": Color(0.10, 0.13, 0.19)},
	{"season": "立冬 / 小雪", "title": "木柴仓", "weather": "冷风", "rule": "木柴堆能遮光，雪堆会挡住地面路线。", "speed": 0.76, "heat": 0.0, "ground": Color(0.27, 0.31, 0.32), "sky": Color(0.08, 0.10, 0.16)},
	{"season": "大雪 / 冬至", "title": "雪夜谷仓", "weather": "暴雪", "rule": "沿雪堆间的空隙前进，柴堆和棚屋能挡光。", "speed": 0.70, "heat": 0.0, "ground": Color(0.58, 0.63, 0.66), "sky": Color(0.08, 0.12, 0.20)},
	{"season": "小寒 / 大寒", "title": "冰封农场", "weather": "结冰", "rule": "绕过冰脊和雪堆，冰脊也会挡住灯光。", "speed": 0.68, "heat": 0.0, "ground": Color(0.54, 0.64, 0.70), "sky": Color(0.07, 0.12, 0.19)}
]
