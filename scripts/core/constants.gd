class_name CPConstants
extends RefCounted

# Clean-room design constants for Clockwork Post: Music Box Seasons
# Visual Trinity: Walnut/Brass Music Box + Rounded Toy-Block Town + Seasonal Courier

const VERSION := "M1-v0.1.0-winter"
const LAP_COUNT_FORMAL := 3
const LAP_COUNT_SCENIC := 1
const LAP_COUNT_STAR := 1

# Palette — warm walnut, brushed brass, felt snow, midnight sky, crimson mail accents
const COL_MIDNIGHT := Color("091c2e")
const COL_HORIZON := Color("1d3f5e")
const COL_WALNUT := Color("5a3622")
const COL_WALNUT_DARK := Color("3b2214")
const COL_OAK := Color("8d5d39")
const COL_BRASS := Color("d8a74a")
const COL_GOLD := Color("ffe18a")
const COL_FELT_SNOW := Color("eef4f8")
const COL_FELT_SHADOW := Color("cadbe8")
const COL_CRIMSON := Color("c6383c")
const COL_CREAM := Color("faf2df")
const COL_PINE := Color("175a52")
const COL_PINE_DARK := Color("0e3d3a")
const COL_ROAD := Color("2e3f52")
const COL_ROAD_EDGE := Color("43586f")
const COL_ICE := Color("63e7ff")
const COL_AMBER := Color("ffc35c")
const COL_ROSE := Color("ff8199")
const COL_WINDOW := Color("ffe498")

# 3-Tier drift tuning (clean-room balanced arcade feel)
const DRIFT_TIERS := [0.46, 1.02, 1.56]
const DRIFT_BOOST_DUR := [0.65, 1.12, 1.70]
const DRIFT_BOOST_STR := [0.74, 0.90, 1.06]
const DRIFT_COLORS := [
	Color("7fdfff"),
	Color("63e7ff"),
	Color("ffc35c"),
	Color("ff8199"),
]
const FEVER_DURATION := 2.6
const COMBO_WINDOW := 4.8

# Original 6 Clockwork Toy Couriers (zero overlap with legacy fox/tilki cast)
const CHARACTERS := [
	{
		"id": "pip",
		"name": "发条松鼠 · Pip",
		"short": "Pip",
		"tag": "封面主角 · 均衡",
		"body": Color("c93b3e"),
		"fur": Color("a45c2f"),
		"accent": Color("f0c464"),
		"hat": Color("b82a34"),
		"speed_mul": 1.00,
		"accel_mul": 1.02,
		"drift_mul": 1.02,
		"kind": "squirrel"
	},
	{
		"id": "koko",
		"name": "瓷偶企鹅 · Koko",
		"short": "Koko",
		"tag": "飘移稳健",
		"body": Color("2a7a99"),
		"fur": Color("f4f1ea"),
		"accent": Color("7fe4f5"),
		"hat": Color("1e4663"),
		"speed_mul": 0.99,
		"accel_mul": 1.00,
		"drift_mul": 1.07,
		"kind": "penguin"
	},
	{
		"id": "bramble",
		"name": "木雕小熊 · Bramble",
		"short": "Bramble",
		"tag": "沉稳极速",
		"body": Color("1f6b56"),
		"fur": Color("7c4e2e"),
		"accent": Color("e2b154"),
		"hat": Color("3f2617"),
		"speed_mul": 1.03,
		"accel_mul": 0.97,
		"drift_mul": 0.98,
		"kind": "bear"
	},
	{
		"id": "mimi",
		"name": "绒线小鹿 · Mimi",
		"short": "Mimi",
		"tag": "起步灵敏",
		"body": Color("d18a47"),
		"fur": Color("bc7a48"),
		"accent": Color("fff1cc"),
		"hat": Color("9b2d36"),
		"speed_mul": 0.98,
		"accel_mul": 1.07,
		"drift_mul": 1.01,
		"kind": "deer"
	},
	{
		"id": "bobo",
		"name": "铜帽青蛙 · Bobo",
		"short": "Bobo",
		"tag": "转向灵巧",
		"body": Color("3c8f58"),
		"fur": Color("58ab69"),
		"accent": Color("e3b450"),
		"hat": Color("b88232"),
		"speed_mul": 0.99,
		"accel_mul": 1.02,
		"drift_mul": 1.06,
		"kind": "frog"
	},
	{
		"id": "mochi",
		"name": "陶土柴犬 · Mochi",
		"short": "Mochi",
		"tag": "温和好开",
		"body": Color("d15c3c"),
		"fur": Color("de9d60"),
		"accent": Color("fff3dc"),
		"hat": Color("2a5c52"),
		"speed_mul": 1.00,
		"accel_mul": 1.01,
		"drift_mul": 1.03,
		"kind": "shiba"
	}
]

# 8 Original Handcrafted Toy-Block Winter Gifts
const GIFTS := [
	{"id": "brass_bell", "name": "黄铜小铃盒", "tag": "清脆", "pts": 260, "color": Color("d8a446"), "ribbon": Color("c6383c")},
	{"id": "walnut_train", "name": "胡桃木小车", "tag": "经典", "pts": 300, "color": Color("7d4a2a"), "ribbon": Color("f0cb72")},
	{"id": "felt_bear", "name": "毛毡小熊匣", "tag": "暖心", "pts": 360, "color": Color("c6844b"), "ribbon": Color("d63b43")},
	{"id": "snow_globe", "name": "星屑水晶球", "tag": "梦境", "pts": 420, "color": Color("67e0eb"), "ribbon": Color("ffe79c")},
	{"id": "mint_drum", "name": "薄荷小铁鼓", "tag": "甜香", "pts": 290, "color": Color("e84252"), "ribbon": Color("faf3e2")},
	{"id": "pine_lantern", "name": "松绿玻璃灯", "tag": "常青", "pts": 320, "color": Color("1c7762"), "ribbon": Color("ffd97a")},
	{"id": "velvet_letter", "name": "火漆心形信", "tag": "温柔", "pts": 350, "color": Color("dc486e"), "ribbon": Color("ffe4a3")},
	{"id": "star_chest", "name": "发条金色星匣", "tag": "稀有", "pts": 600, "color": Color("233d6e"), "ribbon": Color("ffd866")}
]

# Night Story Variants (rotates every completed race without changing fairness)
const NIGHTS := [
	{"id": "bell", "title": "窗边的小钟", "line": "每扇亮着暖光的窗里，都有一段为你留的旋律。", "sky": Color("091c2e"), "fog": Color("1a3652")},
	{"id": "train", "title": "绕树末班车", "line": "发条嘀嗒作响，载着一车礼物陪你滑过雪坡。", "sky": Color("0d1c33"), "fog": Color("253657")},
	{"id": "scarf", "title": "冬夜红围巾", "line": "就算雪下得再大，这只木制八音盒也一直在转。", "sky": Color("0b212a"), "fog": Color("1c3d46")}
]

# Tree / Music-Box Base Ornament Slots (normalized 0..1 on the postcard tree diagram)
const TREE_SLOTS := [
	Vector2(0.50, 0.27),
	Vector2(0.41, 0.38), Vector2(0.59, 0.38),
	Vector2(0.34, 0.50), Vector2(0.50, 0.51), Vector2(0.66, 0.50),
	Vector2(0.28, 0.64), Vector2(0.44, 0.66), Vector2(0.58, 0.65), Vector2(0.72, 0.63)
]

static func gift_by_id(gid: String) -> Dictionary:
	for g in GIFTS:
		if g["id"] == gid:
			return g
	return {}

static func char_by_id(cid: String) -> Dictionary:
	for c in CHARACTERS:
		if c["id"] == cid:
			return c
	return CHARACTERS[0]
