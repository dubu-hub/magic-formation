extends RefCounted
class_name GameRules

# Player-facing names double as the stable values stored in saves and battle state.
const ACADEMIES := ["格兰芬多", "斯莱特林", "拉文克劳", "赫奇帕奇"]
const ACADEMY_DESCRIPTIONS := {
	"格兰芬多": "每回合我方第一次单位攻击伤害 +1。",
	"斯莱特林": "每回合第一张控制/削弱类卡牌费用 -1（最低 1 费）。",
	"拉文克劳": "每回合第一张咒语卡费用 -1（最低 0 费）。",
	"赫奇帕奇": "我方神奇动物和召唤物 HP +1。",
}
const ACADEMY_DETAILS := {
	"格兰芬多": "每回合我方第一次\n单位攻击伤害 +1。",
	"斯莱特林": "每回合第一张控制/削弱类卡牌\n费用 -1（最低 1 费）。",
	"拉文克劳": "每回合第一张咒语卡\n费用 -1（最低 0 费）。",
	"赫奇帕奇": "我方神奇动物和召唤物\nHP +1。",
}

const ENVIRONMENTS := ["禁林", "满月", "决斗俱乐部", "魔药课教室"]
const ENVIRONMENT_DESCRIPTIONS := {
	"禁林": "神奇动物 HP +1。",
	"满月": "夜骐攻击巫师伤害 +1；狼人 C13 攻击 +2；狼毒药剂费用 -1。",
	"决斗俱乐部": "每回合第一张伤害型咒语伤害 +1。",
	"魔药课教室": "每回合第一张魔药卡费用 -1（最低 0 费）。",
}
const ENVIRONMENT_DETAILS := {
	"禁林": "神奇动物 HP +1。",
	"满月": "夜骐攻击巫师伤害 +1；\n狼人 C13 攻击 +2；狼毒药剂费用 -1。",
	"决斗俱乐部": "每回合第一张伤害型咒语\n伤害 +1。",
	"魔药课教室": "每回合第一张魔药卡\n费用 -1（最低 0 费）。",
}

const AI_STYLES := ["快攻铺场", "咒语控制", "神奇动物召唤"]
const AI_STYLE_DESCRIPTIONS := {
	"快攻铺场": "低费单位连续铺场，以持续攻击抢占节奏。",
	"咒语控制": "用伤害与控制咒语逐步接管战局。",
	"神奇动物召唤": "以神奇动物铺场，依靠召唤与协同取胜。",
}

# Every list is a legal fixed 15-card deck. P13 appears once because of its deck limit.
const AI_DECKS := {
	"快攻铺场": ["P01", "P01", "P02", "P02", "P04", "P04", "P05", "P05", "P08", "P08", "C01", "C01", "C04", "C04", "S01"],
	"咒语控制": ["S01", "S01", "S02", "S02", "S03", "S04", "S04", "S05", "S05", "S07", "S11", "S13", "S14", "M10", "M12"],
	"神奇动物召唤": ["C01", "C02", "C03", "C05", "C05", "C06", "C06", "C07", "C08", "C08", "C10", "P05", "P08", "P13", "I13"],
}

const CONTROL_IDS := ["S02", "S04", "S05", "S13", "S14", "M04", "M10", "M11", "M12"]
const DAMAGE_SPELL_IDS := ["S01", "S02", "S03", "S04", "S07", "S11", "S14"]

static func is_control(card: Dictionary) -> bool:
	return bool(card.get("isControl", false)) or str(card.get("id", "")) in CONTROL_IDS

static func deals_damage(effect_id: String) -> bool:
	# S10 is resolved to the copied spell before this check is used.
	return effect_id in DAMAGE_SPELL_IDS

static func card_is_damage(effect_id: String) -> bool:
	return effect_id in DAMAGE_SPELL_IDS

static func academy_description(academy: String) -> String:
	return str(ACADEMY_DESCRIPTIONS.get(academy, ""))

static func environment_description(environment: String) -> String:
	return str(ENVIRONMENT_DESCRIPTIONS.get(environment, ""))

static func ai_style_description(style: String) -> String:
	return str(AI_STYLE_DESCRIPTIONS.get(style, ""))

# Every normal duel refreshes its environment before the academy picker. An
# explicit rng keeps tests repeatable; real duels pass no rng and get a fresh seed.
static func roll_environment(rng: RandomNumberGenerator = null) -> String:
	var picker := rng
	if picker == null:
		picker = RandomNumberGenerator.new()
		picker.randomize()
	return ENVIRONMENTS[picker.randi_range(0, ENVIRONMENTS.size() - 1)]
