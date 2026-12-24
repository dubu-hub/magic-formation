extends RefCounted

# McGonagall's token transformation: white flash -> cat silhouette -> landing.
const TRANSFORM_FLASH_MS := 100
const TRANSFORM_SHRINK_MS := 180
const TRANSFORM_SETTLE_MS := 120
const TRANSFORM_MS := 400

# Color, motif, total milliseconds, pooled particle allowance (including hit fragments).
const SPELLS := {
	"S01": [Color("#D7263D"),"beam",320,20],
	"S02": [Color("#6EC6FF"),"wave",380,24],
	"S03": [Color("#FF6B2C"),"fire",600,36],
	"S04": [Color("#9BE7FF"),"ice",420,24],
	"S05": [Color("#C9A227"),"rope",360,18],
	"S06": [Color("#8FD3FF"),"dome",400,16],
	"S07": [Color("#E8F4FF"),"cut",300,12],
	"S08": [Color("#FFD166"),"orb",350,18],
	"S09": [Color("#C9A227"),"speed",300,10],
	"S10": [Color("#9AA7B8"),"echo",420,16],
	"S11": [Color("#FFB703"),"blast",450,32],
	"S12": [Color("#DCEBFF"),"stag",600,28],
	"S13": [Color("#7B2CBF"),"strings",450,20],
	"S14": [Color("#8B0000"),"bolt",400,24],
	"S15": [Color("#39FF14"),"curse",500,30],
	"I08": [Color("#D7263D"),"voice",350,16],
	"attack": [Color("#ffcf8a"),"strike",330,12],
}

const BUFFS := {
	"shield": ["护盾","buff",Color("#7FD4FF")],
	"burn": ["灼烧","debuff",Color("#FF6B2C")],
	"slow": ["减速","debuff",Color("#9BE7FF")],
	"bind": ["束缚","debuff",Color("#C9A227")],
	"taunt": ["嘲讽","neutral",Color("#B07A3A")],
	"disguise": ["伪装","buff",Color("#9A7BB8")],
	"sleep": ["沉睡","debuff",Color("#8FA3B8")],
	"atk_up": ["攻击提升","buff",Color("#E63946")],
	"atk_down": ["攻击降低","debuff",Color("#8A8A8A")],
	"atk_halved": ["攻击减半","debuff",Color("#8A8A8A")],
	"no_attack": ["不能攻击","debuff",Color("#8A8A8A")],
	"no_move": ["不能移动","debuff",Color("#8A8A8A")],
	"immune_direct": ["免疫直接攻击","buff",Color("#DCEBFF")],
	"untargetable_spell": ["不能被咒语选中","buff",Color("#B8C4CC")],
	"intent_visible": ["意图可见","neutral",Color("#E8D5B0")],
	"delayed": ["延迟触发","neutral",Color("#C9A227")],
	"field": ["场地效果","neutral",Color("#8B6F47")],
	"equipment": ["装备","neutral",Color("#B08D57")],
	"patronus": ["守护神","buff",Color("#DCEBFF")],
	"magical_creature": ["神奇动物","neutral",Color("#B07A3A")],
	"dark_curse": ["黑魔法反噬","debuff",Color("#7B2CBF")],
	"stun": ["眩晕","debuff",Color("#ffd166")],
	"puppet": ["傀儡","debuff",Color("#c78cff")],
	"regen": ["持续治疗","buff",Color("#63d99b")],
}
const ICONS := {"root":"bind", "guardian":"patronus", "confuse":"puppet", "spell_immune":"untargetable_spell", "no_attack_next":"delayed"}
const PRIORITY := {"debuff":0,"buff":1,"neutral":2}
const INK := Color("#3B2A1A")
const GOLD := Color("#C9A227")
const NUMBERS := {"exhaustion": Color("#D2C0E3"), "damage": Color("#E63946"), "heal": Color("#2E9E5B"),"shield":Color("#7FD4FF"),
	"loss": Color("#5FB7E8"),"curse":Color("#7B2CBF"), "immune":GOLD, "burn":Color("#FF6B2C"),"revive": Color("#2E9E5B")}

static func before(a: Dictionary,b: Dictionary) -> bool:
	if a.type != b.type: return PRIORITY[a.type] < PRIORITY[b.type]
	return (a.duration if a.duration else 99) < (b.duration if b.duration else 99)
