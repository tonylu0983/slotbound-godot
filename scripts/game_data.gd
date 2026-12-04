extends Node

const META_PATH := "user://slotbound_meta.json"
const RUN_PATH := "user://slotbound_run.json"

const STAR_EXP_NEED := [0.0, 2.0, 4.0, 7.0, 11.0, 999.0]
const STAR_MULT := [1.0, 1.0, 1.68, 2.8, 4.5, 7.2]

const SYMBOLS := {
	"warrior":  { "id": "warrior",  "name": "戰士", "type": "unit",    "weight": 19.0, "color": Color("#e29055") },
	"ranger":   { "id": "ranger",   "name": "遊俠", "type": "unit",    "weight": 19.0, "color": Color("#78cf68") },
	"mage":     { "id": "mage",     "name": "法師", "type": "unit",    "weight": 17.0, "color": Color("#64c2e8") },
	"paladin":  { "id": "paladin",  "name": "聖騎", "type": "unit",    "weight": 15.0, "color": Color("#ebc966") },
	"assassin": { "id": "assassin", "name": "刺客", "type": "unit",    "weight": 14.0, "color": Color("#eb7575") },
	"gold":     { "id": "gold",     "name": "金幣", "type": "gold",    "weight": 14.0, "color": Color("#eab949") },
	"essence":  { "id": "essence",  "name": "精華", "type": "essence", "weight": 10.0, "color": Color("#3ad1b3") },
	"wild":     { "id": "wild",     "name": "百搭", "type": "wild",    "weight": 11.0, "color": Color("#ffe08a") },
	"prism":    { "id": "prism",    "name": "稜鏡", "type": "prism",   "weight": 4.0,  "color": Color("#6bf2dc") }
}

const PAYLINES := [
	{ "name": "上排",   "cells": [0, 1, 2], "diag": false },
	{ "name": "中排",   "cells": [3, 4, 5], "diag": false },
	{ "name": "下排",   "cells": [6, 7, 8], "diag": false },
	{ "name": "左列",   "cells": [0, 3, 6], "diag": false },
	{ "name": "中列",   "cells": [1, 4, 7], "diag": false },
	{ "name": "右列",   "cells": [2, 5, 8], "diag": false },
	{ "name": "主對角", "cells": [0, 4, 8], "diag": true  },
	{ "name": "副對角", "cells": [2, 4, 6], "diag": true  }
]

const CLASSES := {
	"warrior": {
		"id": "warrior", "name": "重甲戰士", "color": Color("#e28f52"), "pref_col": 2,
		"hp": 290.0, "atk": 28.0, "aspd": 1.05, "range": 105.0, "crit": 0.12, "splash": 48.0,
		"skill_desc": "順劈斬：滿魔對前方範圍造成 185% 傷害",
		"evos": [
			{ "id": "berserker", "name": "狂血戰神", "hp_mul": 1.15, "atk_mul": 1.45, "aspd_mul": 1.25, "range": 115.0, "splash": 76.0,
			  "desc": "超高攻速與大範圍嗜血劈斬，攻擊附帶 15% 吸血",
			  "fx": { "hue_shift": -0.06, "recolor": 0.68, "armor_tint": Color("#ff6852"), "outline_color": Color("#ff3b2e"), "accent_glow": Color("#ff9838"), "particle_color": Color("#ff4433"), "aura_style": "flame", "skill_name": "血怒旋風斬" } },
			{ "id": "bastion", "name": "鋼鐵堡壘", "hp_mul": 1.70, "atk_mul": 1.10, "aspd_mul": 0.95, "range": 110.0, "splash": 85.0,
			  "desc": "極高護甲與生命，技能震暈前方敵人 1.4 秒並獲得護盾",
			  "fx": { "hue_shift": 0.04, "recolor": 0.52, "armor_tint": Color("#ffe49e"), "outline_color": Color("#f5c84c"), "accent_glow": Color("#fff6c4"), "particle_color": Color("#ffd966"), "aura_style": "shield", "skill_name": "泰坦震地" } }
		]
	},
	"ranger": {
		"id": "ranger", "name": "疾風遊俠", "color": Color("#74d168"), "pref_col": 0,
		"hp": 175.0, "atk": 24.0, "aspd": 1.45, "range": 520.0, "crit": 0.24, "splash": 0.0,
		"skill_desc": "連射箭雨：滿魔同時射出 3 支高爆箭矢",
		"evos": [
			{ "id": "sniper", "name": "裂風神射", "hp_mul": 1.05, "atk_mul": 1.55, "aspd_mul": 1.10, "range": 620.0, "splash": 0.0,
			  "desc": "超遠穿透狙擊，暴擊率 +25%，暴擊傷害 2.4x",
			  "fx": { "hue_shift": 0.07, "recolor": 0.58, "armor_tint": Color("#a6f77e"), "outline_color": Color("#5eff9c"), "accent_glow": Color("#e0ff9c"), "particle_color": Color("#82ff96"), "aura_style": "wind", "skill_name": "裂空穿甲箭" } },
			{ "id": "frost_volley", "name": "霜箭獵手", "hp_mul": 1.15, "atk_mul": 1.18, "aspd_mul": 1.35, "range": 560.0, "splash": 44.0,
			  "desc": "每次普攻發射 2 支冰霜箭，大幅減速敵軍 40%",
			  "fx": { "hue_shift": 0.25, "recolor": 0.72, "armor_tint": Color("#7ce4ff"), "outline_color": Color("#5ee8ff"), "accent_glow": Color("#e0fcff"), "particle_color": Color("#9bf2ff"), "aura_style": "frost", "skill_name": "極寒箭雨" } }
		]
	},
	"mage": {
		"id": "mage", "name": "秘法術士", "color": Color("#5cc2eb"), "pref_col": 0,
		"hp": 165.0, "atk": 32.0, "aspd": 0.92, "range": 480.0, "crit": 0.14, "splash": 96.0,
		"skill_desc": "元素爆裂：滿魔引發超大範圍秘法爆炸",
		"evos": [
			{ "id": "pyromancer", "name": "烈焰賢者", "hp_mul": 1.10, "atk_mul": 1.48, "aspd_mul": 1.00, "range": 500.0, "splash": 136.0,
			  "desc": "召喚隕石轟炸大範圍並附加灼燒傷害",
			  "fx": { "hue_shift": -0.45, "recolor": 0.78, "armor_tint": Color("#ff8a3d"), "outline_color": Color("#ff5a1f"), "accent_glow": Color("#ffe066"), "particle_color": Color("#ff7b29"), "aura_style": "flame", "skill_name": "焚天隕石" } },
			{ "id": "arcanist", "name": "雷霆秘術師", "hp_mul": 1.10, "atk_mul": 1.25, "aspd_mul": 1.35, "range": 520.0, "splash": 72.0,
			  "desc": "高速雷球彈射 4 名敵人，短暫麻痺目標",
			  "fx": { "hue_shift": 0.05, "recolor": 0.55, "armor_tint": Color("#75f7f2"), "outline_color": Color("#42fff2"), "accent_glow": Color("#ffffff"), "particle_color": Color("#70fff8"), "aura_style": "lightning", "skill_name": "連鎖極電" } }
		]
	},
	"paladin": {
		"id": "paladin", "name": "聖盾騎士", "color": Color("#ecc862"), "pref_col": 2,
		"hp": 340.0, "atk": 20.0, "aspd": 0.95, "range": 108.0, "crit": 0.08, "splash": 0.0,
		"skill_desc": "聖光庇護：治療血量最低的友軍並賦予護盾",
		"evos": [
			{ "id": "oracle", "name": "光耀神使", "hp_mul": 1.30, "atk_mul": 1.25, "aspd_mul": 1.20, "range": 380.0, "splash": 70.0,
			  "desc": "全隊治療並提升所有友軍 25% 攻速，遠程聖光打擊",
			  "fx": { "hue_shift": 0.02, "recolor": 0.50, "armor_tint": Color("#fff6c4"), "outline_color": Color("#ffe875"), "accent_glow": Color("#ffffff"), "particle_color": Color("#fff299"), "aura_style": "holy", "skill_name": "天界聖光" } },
			{ "id": "judgement", "name": "審判騎士", "hp_mul": 1.55, "atk_mul": 1.40, "aspd_mul": 1.05, "range": 125.0, "splash": 108.0,
			  "desc": "聖雷重擊周圍所有敵人並為自身恢復 20% 生命",
			  "fx": { "hue_shift": -0.05, "recolor": 0.62, "armor_tint": Color("#ffb44a"), "outline_color": Color("#ff7326"), "accent_glow": Color("#ffe680"), "particle_color": Color("#ff9c38"), "aura_style": "lightning", "skill_name": "聖雷裁決" } }
		]
	},
	"assassin": {
		"id": "assassin", "name": "影刃刺客", "color": Color("#e86f6f"), "pref_col": 1,
		"hp": 205.0, "atk": 34.0, "aspd": 1.40, "range": 122.0, "crit": 0.34, "splash": 0.0,
		"skill_desc": "致命背刺：必中暴擊造成 265% 傷害",
		"evos": [
			{ "id": "reaper", "name": "影刃死神", "hp_mul": 1.20, "atk_mul": 1.55, "aspd_mul": 1.30, "range": 136.0, "splash": 38.0,
			  "desc": "極致暴擊處決，擊殺敵人後立刻回滿魔力",
			  "fx": { "hue_shift": -0.04, "recolor": 0.70, "armor_tint": Color("#ff4d5c"), "outline_color": Color("#ff2442"), "accent_glow": Color("#ffa0ad"), "particle_color": Color("#ff3850"), "aura_style": "shadow", "skill_name": "幽影十字斬" } },
			{ "id": "venom", "name": "毒霧夜行者", "hp_mul": 1.25, "atk_mul": 1.25, "aspd_mul": 1.45, "range": 185.0, "splash": 96.0,
			  "desc": "投擲劇毒飛刃造成持續毒傷與大範圍擴散",
			  "fx": { "hue_shift": 0.34, "recolor": 0.74, "armor_tint": Color("#72f56b"), "outline_color": Color("#4aff52"), "accent_glow": Color("#d4ff82"), "particle_color": Color("#64ff58"), "aura_style": "venom", "skill_name": "劇毒煙幕彈" } }
		]
	}
}

const IMPRINTS := [
	{ "id": "vampiric", "name": "吸血",   "desc": "造成傷害的 20% 轉為自身生命" },
	{ "id": "overlord", "name": "霸主",   "desc": "親手擊殺的敵人化為亡靈隨從為你作戰" },
	{ "id": "chain",    "name": "連環雷", "desc": "普攻彈射額外 2 名敵人造成 45% 傷害" },
	{ "id": "frenzy",   "name": "狂怒",   "desc": "每次攻擊永久提升本波 6% 攻速 (最高+90%)" },
	{ "id": "frost",    "name": "寒霜",   "desc": "攻擊減緩敵人移速與攻速 35%" },
	{ "id": "thorns",   "name": "荊棘",   "desc": "反彈 35% 受到的近戰傷害並減傷 15%" },
	{ "id": "execute",  "name": "處決",   "desc": "對生命低於 35% 的敵人造成 +65% 傷害" },
	{ "id": "greed",    "name": "貪婪",   "desc": "每次擊殺額外獲得 +3 金幣" },
	{ "id": "aegis",    "name": "神盾",   "desc": "每波開戰獲得 40% 最大生命值的護盾" },
	{ "id": "detonate", "name": "爆裂",   "desc": "擊殺敵人時引發爆炸造成目標 22% 最大生命傷害" }
]

const CORES := [
	{ "id": "golden_gear",    "cat": "經濟", "name": "黃金齒輪", "desc": "拉霸費用永久 -25% (最低 6 金幣)" },
	{ "id": "compound_vault", "cat": "經濟", "name": "複利金庫", "desc": "每波結算獲得當前金幣 20% 的額外利息 (上限 +35G)" },
	{ "id": "midas_touch",    "cat": "經濟", "name": "點金之手", "desc": "金幣與精華連線獎勵提升 +65%" },
	{ "id": "free_spin",      "cat": "經濟", "name": "幸運代幣", "desc": "每次拉霸有 25% 機率完全免費" },
	{ "id": "feast_frenzy",   "cat": "軍團", "name": "吞噬狂潮", "desc": "吞噬單位獲得 +45% 經驗，且每次吞噬永久 +6% 攻擊力" },
	{ "id": "blood_banner",   "cat": "軍團", "name": "戰意軍旗", "desc": "全體友軍攻速 +25%、回魔加速" },
	{ "id": "prism_res",      "cat": "軍團", "name": "稜鏡共鳴", "desc": "3★ 以上單位獲得 +35% 暴擊傷害與 +25% 最大生命" },
	{ "id": "boss_slayer",    "cat": "軍團", "name": "審判破滅", "desc": "對首領與精英敵人造成的傷害提升 +35%" },
	{ "id": "necromancy",     "cat": "軍團", "name": "亡靈契約", "desc": "全隊每累計擊殺 4 名敵人自動召喚一名亡靈戰士" },
	{ "id": "fortress_wall",  "cat": "軍團", "name": "鋼鐵防線", "desc": "立刻回復 35 城牆血量，每波開戰全隊獲得 20% 護盾" },
	{ "id": "fate_hammer",    "cat": "操盤", "name": "命運之錘", "desc": "百搭符號出現機率大幅提升 +65%" },
	{ "id": "diag_king",      "cat": "操盤", "name": "對角帝王", "desc": "對角線召喚出的單位直接升為 2★ 並附帶額外 +10 金幣" },
	{ "id": "prism_magnet",   "cat": "操盤", "name": "稜鏡磁鐵", "desc": "稜鏡出現率翻倍，命運槽充能速度 +40%" },
	{ "id": "nudge_master",   "cat": "操盤", "name": "精準微調", "desc": "每波額外贈送 +2 次免費微調代幣" },
	{ "id": "double_line",    "cat": "操盤", "name": "命運回響", "desc": "每波首次拉霸中獎的連線效果雙重觸發！" }
]

const KEEP_UPGRADES := [
	{ "id": "startGold", "name": "起始金庫", "desc": "開局 +12 金幣 / 級", "max": 5, "base_cost": 15 },
	{ "id": "maxHp",     "name": "城牆加固", "desc": "城牆血量 +20 / 級", "max": 5, "base_cost": 15 },
	{ "id": "wildLuck",  "name": "命運祝福", "desc": "百搭與稜鏡權重 +12% / 級", "max": 5, "base_cost": 20 },
	{ "id": "absorbExp", "name": "吞噬天賦", "desc": "吞噬經驗 +12% / 級", "max": 5, "base_cost": 20 }
]

var meta: Dictionary = {
	"crests": 0, "best_wave": 0, "runs": 0,
	"upgrades": { "startGold": 0, "maxHp": 0, "wildLuck": 0, "absorbExp": 0 }
}
var run: Dictionary = {}
var uid_seq: int = 1
var _tex_cache: Dictionary = {}
var _hero_shader: Shader = null

func _ready() -> void:
	randomize()
	load_meta()

func get_tex(path: String) -> Texture2D:
	if not _tex_cache.has(path):
		if ResourceLoader.exists(path):
			_tex_cache[path] = load(path)
		else:
			_tex_cache[path] = null
	return _tex_cache[path]

func get_hero_shader() -> Shader:
	if _hero_shader == null and ResourceLoader.exists("res://shaders/hero_ascend.gdshader"):
		_hero_shader = load("res://shaders/hero_ascend.gdshader")
	return _hero_shader

func get_evo_fx(class_id: String, evo_id: String) -> Dictionary:
	var evo := get_evo(class_id, evo_id)
	if not evo.is_empty() and evo.has("fx"):
		return evo["fx"]
	return {}

func make_hero_shader_material(class_id: String, evo_id: String, is_prism: bool, star: int) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	var sh := get_hero_shader()
	if sh != null:
		mat.shader = sh
	var fx := get_evo_fx(class_id, evo_id)
	if not fx.is_empty():
		mat.set_shader_parameter("recolor_strength", float(fx["recolor"]))
		mat.set_shader_parameter("hue_shift", float(fx["hue_shift"]))
		mat.set_shader_parameter("armor_tint", fx["armor_tint"])
		mat.set_shader_parameter("accent_glow_color", fx["accent_glow"])
		mat.set_shader_parameter("outline_color", fx["outline_color"])
		mat.set_shader_parameter("outline_width", 3.4 if star >= 4 else 2.8)
		mat.set_shader_parameter("sheen_intensity", 0.95 if star >= 4 else 0.72)
		mat.set_shader_parameter("sheen_speed", 1.25)
	else:
		mat.set_shader_parameter("recolor_strength", 0.0)
		mat.set_shader_parameter("hue_shift", 0.0)
		mat.set_shader_parameter("armor_tint", Color(1.0, 1.0, 1.0, 1.0))
		mat.set_shader_parameter("accent_glow_color", Color("#5ce1e6") if is_prism else Color("#ffe08a"))
		mat.set_shader_parameter("outline_color", Color("#5ce1e6") if is_prism else Color("#ffe08a"))
		mat.set_shader_parameter("outline_width", 2.6 if is_prism else (2.2 if star >= 4 else 0.0))
		mat.set_shader_parameter("sheen_intensity", 0.55 if is_prism else 0.0)
		mat.set_shader_parameter("sheen_speed", 1.1)
	mat.set_shader_parameter("prism_mode", 1.0 if is_prism else 0.0)
	mat.set_shader_parameter("flash_amount", 0.0)
	mat.set_shader_parameter("ascend_flash", 0.0)
	return mat

func get_hero_tex(class_id: String) -> Texture2D:
	return get_tex("res://assets/sprites/hero_%s.png" % class_id)

func get_enemy_tex(kind: String) -> Texture2D:
	match kind:
		"boss_magma": return get_tex("res://assets/sprites/boss_magma.png")
		"boss_lich":  return get_tex("res://assets/sprites/boss_lich.png")
		_:            return get_tex("res://assets/sprites/enemy_%s.png" % kind)

func get_symbol_tex(sym_id: String) -> Texture2D:
	return get_tex("res://assets/ui/sym_%s.png" % sym_id)

func load_meta() -> void:
	if not FileAccess.file_exists(META_PATH):
		return
	var f := FileAccess.open(META_PATH, FileAccess.READ)
	if f:
		var parsed = JSON.parse_string(f.get_as_text())
		if parsed is Dictionary:
			meta = parsed

func save_meta() -> void:
	var f := FileAccess.open(META_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(meta))

func has_saved_run() -> bool:
	return FileAccess.file_exists(RUN_PATH)

func save_run() -> void:
	if run.is_empty() or run.get("phase", "") == "ended":
		if FileAccess.file_exists(RUN_PATH):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(RUN_PATH))
		return
	var snap := run.duplicate(true)
	snap["phase"] = "prep"
	snap["spinning"] = false
	snap["nudge_mode"] = false
	snap["selected"] = null
	var f := FileAccess.open(RUN_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({ "uid_seq": uid_seq, "snap": snap }))

func load_saved_run() -> bool:
	if not FileAccess.file_exists(RUN_PATH):
		return false
	var f := FileAccess.open(RUN_PATH, FileAccess.READ)
	if not f:
		return false
	var parsed = JSON.parse_string(f.get_as_text())
	if not (parsed is Dictionary) or not parsed.has("snap"):
		return false
	uid_seq = int(parsed.get("uid_seq", 100))
	run = parsed["snap"]
	run["phase"] = "prep"
	run["spinning"] = false
	run["nudge_mode"] = false
	run["selected"] = null
	return true

func create_new_run() -> void:
	uid_seq = 1
	var ups: Dictionary = meta.get("upgrades", {})
	var max_hp: int = 100 + int(ups.get("maxHp", 0)) * 20
	var start_gold: int = 65 + int(ups.get("startGold", 0)) * 12
	var board: Array = []
	board.resize(9)
	board.fill(null)

	run = {
		"wave": 1, "endless": false, "phase": "prep",
		"castle_hp": max_hp, "castle_max_hp": max_hp,
		"gold": start_gold, "essence": 10, "nudges": 1,
		"fate": 0, "speed": 1, "first_win_used": false,
		"board": board, "bench": [],
		"core_unit_id": "", "cores": [],
		"reels": ["warrior", "gold", "ranger", "mage", "wild", "paladin", "assassin", "essence", "warrior"],
		"locks": [false, false, false, false, false, false, false, false, false],
		"spinning": false, "nudge_mode": false, "selected": null,
		"total_kills": 0, "total_absorbs": 0,
		"pending_evos": [], "pending_core_draft": false
	}
	var starter := make_unit("warrior", 1, false, 1.08)
	run["board"][5] = starter
	run["core_unit_id"] = starter["id"]
	save_run()

func has_core(cid: String) -> bool:
	return not run.is_empty() and (cid in run["cores"])

func roll_grade(force_high: bool = false) -> Dictionary:
	var r: float = randf_range(0.72, 1.0) if force_high else randf()
	if r > 0.92: return { "grade": "S+", "mul": 1.22 }
	if r > 0.76: return { "grade": "S",  "mul": 1.14 }
	if r > 0.45: return { "grade": "A",  "mul": 1.05 }
	if r > 0.18: return { "grade": "B",  "mul": 0.97 }
	return { "grade": "C", "mul": 0.90 }

func make_unit(class_id: String, star: int = 1, is_prism: bool = false, force_mul: float = -1.0) -> Dictionary:
	var rolled := { "grade": "A", "mul": force_mul } if force_mul > 0.0 else roll_grade(is_prism)
	var imp: Dictionary = IMPRINTS[randi() % IMPRINTS.size()]
	uid_seq += 1
	var mul: float = max(1.18, float(rolled["mul"]) * 1.15) if is_prism else float(rolled["mul"])
	var grade: String = "S" if (is_prism and float(rolled["mul"]) < 1.14) else String(rolled["grade"])
	return {
		"id": "u_%d" % uid_seq,
		"class_id": class_id,
		"evo_id": "",
		"star": star,
		"exp": 0.0,
		"is_prism": is_prism,
		"grade": grade,
		"stat_mul": mul,
		"absorb_bonus": 0.0,
		"imprint": imp["id"],
		"kills": 0
	}

func get_imprint(imp_id: String) -> Dictionary:
	for imp in IMPRINTS:
		if imp["id"] == imp_id:
			return imp
	return IMPRINTS[0]

func get_evo(class_id: String, evo_id: String) -> Dictionary:
	if evo_id == "":
		return {}
	for e in CLASSES[class_id]["evos"]:
		if e["id"] == evo_id:
			return e
	return {}

func unit_display_name(u: Dictionary) -> String:
	var cls: Dictionary = CLASSES[String(u["class_id"])]
	var evo := get_evo(String(u["class_id"]), String(u.get("evo_id", "")))
	var prefix := "稜鏡 " if bool(u.get("is_prism", false)) else ""
	return prefix + (String(evo["name"]) if not evo.is_empty() else String(cls["name"]))

func compute_unit_stats(u: Dictionary) -> Dictionary:
	var cls: Dictionary = CLASSES[String(u["class_id"])]
	var evo := get_evo(String(u["class_id"]), String(u.get("evo_id", "")))
	var star: int = clampi(int(u["star"]), 1, 5)
	var star_m: float = STAR_MULT[star]
	var abs_m: float = 1.0 + float(u.get("absorb_bonus", 0.0))
	var prism_hp: float = 1.25 if (has_core("prism_res") and star >= 3) else 1.0
	var prism_cdmg: float = 0.35 if (has_core("prism_res") and star >= 3) else 0.0
	var blood_aspd: float = 1.25 if has_core("blood_banner") else 1.0

	var hp := int(round(float(cls["hp"]) * star_m * float(u["stat_mul"]) * abs_m * (float(evo["hp_mul"]) if not evo.is_empty() else 1.0) * prism_hp))
	var atk := int(round(float(cls["atk"]) * star_m * float(u["stat_mul"]) * abs_m * (float(evo["atk_mul"]) if not evo.is_empty() else 1.0)))
	var aspd: float = float(cls["aspd"]) * (float(evo["aspd_mul"]) if not evo.is_empty() else 1.0) * blood_aspd * (1.0 + (star - 1) * 0.06)
	var rng: float = float(evo["range"]) if not evo.is_empty() else float(cls["range"])
	var splash: float = float(evo["splash"]) if not evo.is_empty() else float(cls["splash"])
	var crit: float = minf(0.85, float(cls["crit"]) + (0.25 if u.get("evo_id", "") == "sniper" else 0.0) + (star - 1) * 0.03)
	var crit_dmg: float = (2.4 if u.get("evo_id", "") == "sniper" else 1.8) + prism_cdmg
	return { "hp": hp, "atk": atk, "aspd": aspd, "range": rng, "splash": splash, "crit": crit, "crit_dmg": crit_dmg }

func find_unit_by_id(uid: String) -> Dictionary:
	for i in range(9):
		var b = run["board"][i]
		if b != null and b["id"] == uid:
			return { "unit": b, "loc": "board", "idx": i }
	for i in range(run["bench"].size()):
		var b = run["bench"][i]
		if b != null and b["id"] == uid:
			return { "unit": b, "loc": "bench", "idx": i }
	return {}

func remove_unit_by_id(uid: String) -> bool:
	for i in range(9):
		var b = run["board"][i]
		if b != null and b["id"] == uid:
			run["board"][i] = null
			if run["core_unit_id"] == uid:
				run["core_unit_id"] = ""
			return true
	for i in range(run["bench"].size()):
		if run["bench"][i]["id"] == uid:
			run["bench"].remove_at(i)
			if run["core_unit_id"] == uid:
				run["core_unit_id"] = ""
			return true
	return false

func calc_absorb_exp(target: Dictionary, fodder: Dictionary) -> float:
	var table := [0.0, 1.0, 2.5, 5.2, 9.5, 16.0]
	var base: float = table[clampi(int(fodder["star"]), 1, 5)]
	var same_cls: float = 1.5 if target["class_id"] == fodder["class_id"] else 1.0
	var core_mul: float = 1.45 if has_core("feast_frenzy") else 1.0
	var keep_mul: float = 1.0 + int(meta.get("upgrades", {}).get("absorbExp", 0)) * 0.12
	return snappedf(base * same_cls * core_mul * keep_mul, 0.01)

func absorb_unit(target: Dictionary, fodder: Dictionary, inherit_imprint: bool = false) -> Dictionary:
	var gain := calc_absorb_exp(target, fodder)
	target["exp"] = snappedf(float(target["exp"]) + gain, 0.01)
	target["absorb_bonus"] = float(target["absorb_bonus"]) + 0.04 + (0.06 if has_core("feast_frenzy") else 0.0)
	if float(fodder["stat_mul"]) > float(target["stat_mul"]):
		var nm: float = float(target["stat_mul"]) * 0.55 + float(fodder["stat_mul"]) * 0.45
		target["stat_mul"] = nm
		if nm >= 1.20: target["grade"] = "S+"
		elif nm >= 1.12: target["grade"] = "S"
		elif nm >= 1.03: target["grade"] = "A"
	if inherit_imprint:
		target["imprint"] = fodder["imprint"]
	if bool(fodder.get("is_prism", false)):
		target["is_prism"] = true

	var starred_up := false
	while int(target["star"]) < 5 and float(target["exp"]) >= STAR_EXP_NEED[int(target["star"])]:
		target["exp"] = snappedf(float(target["exp"]) - STAR_EXP_NEED[int(target["star"])], 0.01)
		target["star"] = int(target["star"]) + 1
		starred_up = true
		if int(target["star"]) == 3 and String(target.get("evo_id", "")) == "":
			if not (target["id"] in run["pending_evos"]):
				run["pending_evos"].append(target["id"])
	run["total_absorbs"] = int(run["total_absorbs"]) + 1
	return { "gain": gain, "starred_up": starred_up }

func place_summoned_unit(unit: Dictionary) -> String:
	var pref: int = int(CLASSES[unit["class_id"]]["pref_col"])
	var col_order: Array = [2, 1, 0] if pref == 2 else ([0, 1, 2] if pref == 0 else [1, 2, 0])
	for c in col_order:
		for r in [1, 0, 2]:
			var idx: int = r * 3 + c
			if run["board"][idx] == null:
				run["board"][idx] = unit
				return "board"
	if run["bench"].size() < 6:
		run["bench"].append(unit)
		return "bench"
	var core := find_unit_by_id(String(run.get("core_unit_id", "")))
	if not core.is_empty():
		absorb_unit(core["unit"], unit, false)
		return "auto-fed"
	run["gold"] = int(run["gold"]) + 10 * int(unit["star"])
	run["essence"] = int(run["essence"]) + 3 * int(unit["star"])
	return "sold"

func get_spin_cost() -> int:
	var base: int = 12 + int(floor((int(run["wave"]) - 1) / 3.0)) * 2
	if has_core("golden_gear"):
		base = maxi(6, int(round(base * 0.75)))
	var lock_count := 0
	for l in run["locks"]:
		if l:
			lock_count += 1
	return base + lock_count * 5

func pick_random_symbol() -> String:
	var keep_wild: float = 1.0 + int(meta.get("upgrades", {}).get("wildLuck", 0)) * 0.12
	var total := 0.0
	var weights: Array = []
	for k in SYMBOLS.keys():
		var w: float = float(SYMBOLS[k]["weight"])
		if k == "wild":
			w *= keep_wild * (1.65 if has_core("fate_hammer") else 1.0)
		elif k == "prism":
			w *= keep_wild * (2.0 if has_core("prism_magnet") else 1.0)
		weights.append([k, w])
		total += w
	var r := randf() * total
	for pair in weights:
		r -= float(pair[1])
		if r <= 0.0:
			return String(pair[0])
	return "warrior"

func evaluate_paylines(reels: Array) -> Array:
	var wins: Array = []
	for li in range(PAYLINES.size()):
		var line: Dictionary = PAYLINES[li]
		var non_wild: Array = []
		for ci in line["cells"]:
			var s := String(reels[ci])
			if s != "wild":
				non_wild.append(s)
		if non_wild.is_empty():
			wins.append({ "line_idx": li, "line": line, "symbol": "prism", "is_prism_jackpot": true })
		else:
			var first := String(non_wild[0])
			var all_match := true
			for s in non_wild:
				if s != first:
					all_match = false
					break
			if all_match:
				wins.append({ "line_idx": li, "line": line, "symbol": first, "is_prism_jackpot": first == "prism" })
	return wins
