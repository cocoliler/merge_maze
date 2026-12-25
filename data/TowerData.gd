class_name TowerData
## 防御塔数值配置（外置数据文件）。调整造价/伤害/射程/描述只改这里。
## 注意：Kind 枚举顺序需与 Tower.gd 中的 enum 保持完全一致。

## 狙击塔 / 弹射塔已下线（2026-11-27）：狙击塔的「超远单体」被炮塔+闪电塔盖住，
## 弹射塔的「弹跳」和闪电塔的链式几乎重合，两座塔在实战里只是多两个按钮、多两条变异支线。
## 枚举直接删掉这两个值 —— 塔类型没有任何持久化（存档只存波数），改枚举不会撞老数据。
enum Kind { ARROW, CANNON, FROST, TESLA, FLAME, POISON, MINER }

const MAX_LEVEL := 3          # 最高等级：满级后可以「变异」（见 MUTATIONS）

## 每升 1 级的成长系数。
## 平衡目标：满级塔的「每金币 DPS」只比 Lv.1 高 10~20% —— 升级的收益来自
## 「省塔位 + 省操作」，而不是纯粹的性价比碾压，否则最优解永远是只堆一两座塔，
## 中期之后金币一溢出就没有压力了。
## 实测「塔明显偏强」之后整体压过一次：伤害成长 0.95 → 0.72（Lv.3 由 ×2.90 降到 ×2.44），
## 减速成长 0.20 → 0.12（冰塔 Lv.3 的减速不再比 Lv.1 高出一大截）。
## 2026-12-24 调价复核（L1 裸塔 DPS/金）：箭塔 0.343 仍是单体基准，其余塔按「场景收益」
## 拿溢价：炮塔 0.256（+1.6 半径 55% 溅射）、冰塔 0.194（减速 + 溅射 + 冰火联动）、
## 闪电塔 0.179（4 目标链式 0.716）、喷火塔 0.106 直伤 / 0.247 含灼烧、毒瓶 0.066 / 0.182 含毒池。
const LV_DMG_GROWTH := 0.72     # 伤害：每级 +72% 基础值
const LV_RATE_GROWTH := 0.16    # 攻速：每级 +16% 基础值
const LV_RANGE_GROWTH := 0.16   # 射程：每级 +16% 基础值
const LV_SLOW_GROWTH := 0.12    # 减速：每级 +12% 基础值

## 升级造价系数：升到 Lv.N 要花 cost × UPGRADE_COST_COEF × (N-1)。
## 调大 = 升级更贵、更鼓励铺塔；调小 = 更鼓励集中升级。
## 0.85 → 0.65（2026-12-24）：原来升到 Lv.3 共花 3.55×造价，换 3.22× DPS，
## 满级反而比 Lv.1 的每金币 DPS 低 9%（和上面的目标相反）。
## 现在 L1→L2 花 0.65C、L2→L3 花 1.30C，满级共 2.95C：Lv.2 每金收益 +21%、Lv.3 +9%。
const UPGRADE_COST_COEF := 0.65

## 变异造价（相对塔的建造成本）。这是后期主要的金币出口：
## 满级塔全部变异一遍 ≈ 再花掉 60% 的造塔预算，正好吃掉后期溢出的收入。
const MUTATION_COST_COEF := 0.6

## 塔的解锁波次：开局只有箭塔 / 炮塔，随着波次推进逐步开放。
## 改这里就能调整解锁节奏（数值 = 从第几波开始可以建造）。
const UNLOCK := {
	Kind.ARROW: 1,
	Kind.CANNON: 1,
	Kind.MINER: 2,
	Kind.FROST: 3,
	Kind.FLAME: 4,
	Kind.TESLA: 7,
	Kind.POISON: 8,
}

## 溅射伤害衰减：爆炸半径内「非直接命中目标」只吃该比例的伤害。
## 1.0 = 全员满额（原来的一炮清场），调小 = 溅射更偏向「顺手刮一下」，
## 炮塔的定位变成「单体高伤 + 少量范围补刀」。想加强炮塔就把这个数往 1.0 调。
const SPLASH_DMG_COEF := 0.55

## 减速持续时间（秒）：冰塔子弹给敌人挂的减速时长。
## 配合塔数据里的 slow（减速比例）一起决定冰塔的控场强度。
const SLOW_TIME := 1.15

## 元素联动「冰火两重天」：喷火塔命中正被冰塔减速（结霜）的敌人时，
## 直接伤害额外提高的比例。想调强度只改这一个数（0.0 即关闭联动）。
const CHILL_DMG_BONUS := 0.6

## 元素联动「火电引爆」：闪电塔命中会给目标挂「感电」，
## 喷火塔命中感电目标时会引爆一次小范围爆炸（爆炸后消耗感电，需要重新打电）。
const SHOCK_TIME := 2.5              # 感电持续时间（秒）
const SHOCK_BLAST_RADIUS := 2.2      # 爆炸半径（世界单位，1 格 = 2.0）
const SHOCK_BLAST_MULT := 1.4        # 爆炸伤害 = 这次喷火命中的伤害 × 该倍率

## 变异「震地雷」：命中不再直接把敌人减速，而是在落点炸出一个泥潭，
## 站在泥潭里的敌人被减速——想控场就得把泥潭铺在敌人必经的路上。
const MUD_RADIUS := 1.7              # 泥潭半径（世界单位，1 格 = 2.0）
const MUD_TIME := 1.5                # 泥潭存在时间（秒），到点自行干涸
const MUD_SLOW := 0.16               # 泥潭内的减速比例

## 毒瓶塔：砸在地上留下的毒液池。
## 半径不写死 —— 直接沿用这颗子弹的 splash（升级 / 变异 / 卡牌让它变大时会一起变大），
## 最小给 POISON_POOL_MIN_R 兜底，免得单发溅射被削到 0 时毒池变成一个点。
const POISON_POOL_MIN_R := 1.5
const POISON_POOL_TIME := 4.2        # 毒池停留时间（秒）
const POISON_REFRESH := 0.50         # 每次给圈内敌人续的中毒时长：走出毒池这么久后才停
                                     # （0.65 → 0.50：后续毒的尾巴也一起缩短，别让敌人跑出毒池还在掉血）
const POISON_TICK := 0.25            # 毒池扫描敌人的间隔

## 矿工塔（MINER）：经济塔，不靠输出吃饭。
## · 开波期间每 MINER_TICK 秒挖出一次金币（波间休整不结算 —— 否则玩家靠挂机就能刷钱）；
## · 它自己打死的敌人额外给一份赏金（普通击杀奖励照发，赏金是叠上去的）。
## 升级同时抬高两项收益：采矿 ×(1 + MINER_LV_GROWTH × (等级-1))、赏金 ×(1 + MINER_BOUNTY_GROWTH × …)。
## 回本节奏：Lv.1 约 2~3 波（≈1.8 分钟开波时间）；Lv.2 略快（≈1.7 分钟）、Lv.3 略慢（≈2.1 分钟）
## —— 经济塔不该「越升越划算」，升级买的是「少占一个塔位、一次挖更多」。
## 2026-12-24 余额复核：富矿脉的采矿倍率 1.70 → 1.35（原来 Lv.3 追加 51 金只要 42.5 秒就挖回来，
## 比不进化回本还快，是整条经济线里最离谱的一处）；赏金猎手 ×3 → ×2.5 同理收敛。
## 2026-12-24 前期补强：mine 3 → 4 金/次 —— 玩家反馈前期采矿塔「获取金币效率太低」，
## Lv.1 回本由 142s 缩到 106s；Lv.2 / Lv.3 同步由 5 / 8 金涨到 7 / 10 金，升级曲线不变。
const MINER_TICK := 5.0
const MINER_LV_GROWTH := 0.75
const MINER_BOUNTY_GROWTH := 0.60

## 变异（Mutation）：塔升到满级（MAX_LEVEL）后，从 3 个方向里选一个，
## 永久决定这座塔的最终形态 —— 同一座塔只能变异一次，选完不能再改。
## mods 的字段含义（全部由 Tower._recalc() 统一结算）：
##   dmg_mul / rate_mul / range_mul / dot_mul → 乘在对应数值上（1.0 = 不变）
##   mine_mul / bounty_mul → 乘在矿工塔的「每次采矿金币 / 击杀赏金」上（其它塔无意义）
##   splash_add / slow_add / chain_add / crit_add → 加在对应数值上
##   slow_set → 把减速**定死**在这个值（不叠基础塔的减速；霜环这类光环塔用）
## 顶层 "aura": true 表示这座塔变异后完全没有攻击方式，只在射程内铺冰雾 + 持续减速
## （见 Tower.is_aura() / Tower._update_aura()）。
## tint 用来给变异后的塔身和脚下光环染色，一眼看出选的是哪条路线。
const MUTATIONS := {
	Kind.ARROW: [
		{
			"id": "arrow_gale", "name": "疾风弩",
			"desc": "攻速 +45%，单发伤害 -18%\n用密集箭雨淹没整条古道",
			"mods": {"rate_mul": 1.45, "dmg_mul": 0.82},
			"tint": Color(0.55, 1.0, 0.72),
		},
		{
			"id": "arrow_pierce", "name": "裂空箭",
			"desc": "伤害 +35%，射程 +10%\n一箭贯穿，专治重甲",
			"mods": {"dmg_mul": 1.35, "range_mul": 1.1},
			"tint": Color(0.85, 1.0, 0.50),
		},
		{
			"id": "arrow_split", "name": "穿云矢",
			"desc": "箭矢命中后向邻近敌人弹射 2 次\n适合贴着拐角覆盖成群的怪",
			"mods": {"chain_add": 2},
			"tint": Color(0.45, 0.95, 1.0),
		},
	],
	Kind.CANNON: [
		{
			"id": "cannon_heavy", "name": "攻城巨炮",
			"desc": "伤害 +40%，溅射范围 +1.2，攻速 -22%\n一炮清空半条路",
			"mods": {"dmg_mul": 1.4, "splash_add": 1.2, "rate_mul": 0.78},
			"tint": Color(1.0, 0.60, 0.30),
		},
		{
			"id": "cannon_quake", "name": "震地雷",
			"desc": "溅射范围 +1.8，命中处炸出泥潭\n踏入泥潭的敌人减速 16%（持续 1.5 秒）",
			"mods": {"splash_add": 1.8},
			"tint": Color(0.95, 0.75, 0.40),
		},
		{
			"id": "cannon_twin", "name": "双管齐射",
			"desc": "攻速 +35%，单发伤害 -18%\n用弹幕代替单发重击",
			"mods": {"rate_mul": 1.35, "dmg_mul": 0.82},
			"tint": Color(1.0, 0.80, 0.45),
		},
	],
	Kind.FROST: [
		{
			"id": "frost_field", "name": "霜环",
			"desc": "彻底放弃攻击：射程内铺满冰雾\n圈内敌人减速 50%，自身不造成任何伤害",
			"mods": {"dmg_mul": 0.0, "slow_set": 0.50},
			"aura": true,
			"tint": Color(0.55, 0.85, 1.0),
		},
		{
			"id": "frost_shard", "name": "碎冰",
			"desc": "伤害 +45%，减速 -10%\n冰塔也能当输出塔用",
			"mods": {"dmg_mul": 1.45, "slow_add": -0.10},
			"tint": Color(0.72, 0.95, 1.0),
		},
		{
			"id": "frost_tide", "name": "寒潮",
			"desc": "射程 +25%，攻速 +12%\n覆盖更远，铺场更稳",
			"mods": {"range_mul": 1.25, "rate_mul": 1.12},
			"tint": Color(0.40, 0.70, 1.0),
		},
	],
	Kind.TESLA: [
		{
			"id": "tesla_storm", "name": "雷暴",
			"desc": "不再从塔口劈出闪电，而是在目标头顶\n召来乌云连劈 3 道，每道再跳 2 个目标",
			"mods": {"dmg_mul": 1.25},
			"tint": Color(0.70, 0.60, 1.0),
		},
		{
			"id": "tesla_overload", "name": "过载",
			"desc": "一道更粗的雷射线直插目标\n落点周围也吃 55% 伤害，配合感电引爆更狠",
			"mods": {"dmg_mul": 1.55},
			"tint": Color(0.85, 0.55, 1.0),
		},
		{
			"id": "tesla_field", "name": "静电场",
			"desc": "放弃单发：整片射程变成电场\n按攻速电击圈内所有敌人（每次 60% 伤害）",
			"mods": {"dmg_mul": 1.10, "range_mul": 1.08},
			"tint": Color(0.60, 0.70, 1.0),
		},
	],
	Kind.FLAME: [
		{
			"id": "flame_burn", "name": "焚尽",
			"desc": "灼烧伤害 +60%\n让敌人边走边被烧死",
			"mods": {"dot_mul": 1.6},
			"tint": Color(1.0, 0.45, 0.25),
		},
		{
			"id": "flame_blaze", "name": "烈焰",
			"desc": "伤害 +30%，攻速 +12%，射程 -8%\n贴脸喷射，短时间高爆发",
			"mods": {"dmg_mul": 1.3, "rate_mul": 1.12, "range_mul": 0.92},
			"tint": Color(1.0, 0.70, 0.30),
		},
		{
			"id": "flame_wall", "name": "火墙",
			"desc": "火柱加宽到 2.2 倍，射程 +10%\n从一根火柱变成一条火墙",
			"mods": {"splash_add": 1.6, "range_mul": 1.1},
			"tint": Color(1.0, 0.90, 0.45),
		},
	],
	Kind.POISON: [
		{
			"id": "poison_plague", "name": "瘟疫",
			"desc": "毒伤 +60%\n毒池里的敌人掉血快得离谱，适合铺在必经的拐角",
			"mods": {"dot_mul": 1.6},
			"tint": Color(0.55, 1.0, 0.35),
		},
		{
			"id": "poison_wide", "name": "腐蚀扩散",
			"desc": "溅射范围 +1.2，射程 +10%\n毒池铺得更开，一条路全泡在毒里",
			"mods": {"splash_add": 1.2, "range_mul": 1.1},
			"tint": Color(0.75, 1.0, 0.45),
		},
		{
			"id": "poison_rapid", "name": "连环投掷",
			"desc": "攻速 +40%，单发伤害 -15%\n用频率把毒池连成一片",
			"mods": {"rate_mul": 1.4, "dmg_mul": 0.85},
			"tint": Color(0.42, 0.95, 0.55),
		},
	],
	Kind.MINER: [
		{
			"id": "miner_vein", "name": "富矿脉",
			"desc": "每次采矿 +35%，射程 -6%\n镐头也磨钝了：伤害 -25%",
			"mods": {"mine_mul": 1.35, "dmg_mul": 0.75, "range_mul": 0.94},
			"tint": Color(1.0, 0.86, 0.34),
		},
		{
			"id": "miner_bounty", "name": "赏金猎手",
			"desc": "击杀赏金 ×2.5，攻速 +35%\n自己点掉的每一个敌人都值钱",
			"mods": {"bounty_mul": 2.5, "rate_mul": 1.35, "dmg_mul": 0.90},
			"tint": Color(1.0, 0.72, 0.26),
		},
		{
			"id": "miner_blast", "name": "爆破采矿",
			"desc": "炸药开矿：溅射 +1.6、伤害 +60%\n但炸塌了矿脉：采矿 -30%",
			"mods": {"splash_add": 1.6, "dmg_mul": 1.6, "mine_mul": 0.70},
			"tint": Color(1.0, 0.55, 0.20),
		},
	],
}

const KIND_TINT := {
	Kind.ARROW: Color(1.0, 1.0, 1.0),
	Kind.CANNON: Color(1.0, 0.84, 0.60),
	Kind.FROST: Color(0.58, 0.76, 1.0),
	Kind.TESLA: Color(0.95, 0.38, 1.0),
	Kind.FLAME: Color(1.0, 0.55, 0.30),
	Kind.POISON: Color(0.62, 0.95, 0.40),
	Kind.MINER: Color(1.0, 0.86, 0.34),
}

## 射程基线说明：布防台离路中心线 SLOT_GAP = 2 格（4.0 世界单位），路面半宽 1.6。
## 塔对「路中心线」的有效覆盖 = sqrt(range² - 4²)，路面加宽后按这个口径统一上调过一轮：
## 现在各塔在路边能覆盖约 4~6 单位（2~3 格）的路段，射程圈看上去才和宽路匹配。
## 再调速射程只改下面的 range；注意喷火塔/冰塔这类短射程塔别低于 5.2，否则又会打不到路。
const DATA := {
	Kind.ARROW: {
		"name": "箭塔", "cost": 55, "dmg": 13.0, "rate": 1.45, "range": 7.0,
		"splash": 0.0, "slow": 0.0, "chain": 0, "color": Color(0.36, 0.86, 0.52),
		"bullet": 26.0, "desc": "单体高频，性价比高"
	},
	Kind.CANNON: {
		"name": "炮塔", "cost": 75, "dmg": 31.0, "rate": 0.62, "range": 6.2,
		"splash": 1.6, "slow": 0.0, "chain": 0, "color": Color(0.96, 0.56, 0.26),
		"bullet": 18.0, "desc": "单体重击，附带小范围溅射"
	},
	Kind.FROST: {
		"name": "冰塔", "cost": 65, "dmg": 12.0, "rate": 1.05, "range": 5.8,
		"splash": 1.9, "slow": 0.22, "chain": 0, "color": Color(0.45, 0.72, 1.0),
		"bullet": 20.0, "beam": true,
		"desc": "持续冰冻射线：锁定一个敌人一直照射，按原攻速结算伤害并挂减速；被它冻住的敌人更怕喷火塔"
	},
	Kind.TESLA: {
		"name": "闪电塔", "cost": 95, "dmg": 20.0, "rate": 0.85, "range": 6.6,
		"splash": 3.5, "slow": 0.0, "chain": 4, "color": Color(0.95, 0.38, 1.0),
		"bullet": 20.0, "desc": "链式闪电，弹射多个目标"
	},
	Kind.FLAME: {
		"name": "喷火塔", "cost": 85, "dmg": 5.0, "rate": 3.0, "range": 5.6,
		"splash": 0.0, "slow": 0.0, "chain": 0, "dot": 12.0, "color": Color(1.0, 0.55, 0.30),
		"bullet": 20.0, "desc": "间歇喷火：每 2.5s 喷 1.5s，方向锁定；被烧到的敌人持续灼烧"
	},
	# 毒瓶塔：伤害不高，靠「砸出来的毒池」持续掉血。dot 就是毒池的每秒伤害
	# （Splash 同时决定毒池半径）。毒伤无视护甲，打重甲 / 冰甲单位比直伤塔稳。
	# 这轮整体下调约 25%：毒是**无视护甲**的独立乘区，15 dps 叠上 4.2 秒毒池 + 0.65 秒留存，
	# 实际单位时间输出盖过了同价位直伤塔（尤其对重甲 / 首领），塔位一铺满就变成「等毒跳完」。
	# 2026-12-25 再削 10% DPS：直伤 9.0 → 8.1、毒池 11.0 → 9.9（两项同乘 0.9）。
	Kind.POISON: {
		"name": "毒瓶塔", "cost": 95, "dmg": 8.1, "rate": 0.70, "range": 6.6,
		"splash": 1.5, "slow": 0.0, "chain": 0, "dot": 9.9, "color": Color(0.62, 0.95, 0.40),
		"bullet": 15.0,
		"desc": "抛出毒瓶：落点砸伤并溅射，地上留下一滩毒液，站在里面的敌人持续中毒（无视护甲）"
	},
	# 矿工塔：经济塔 —— 挖矿 + 击杀赏金。输出刻意压到 6 dps（箭塔的 1/3），
	# 它的价值是「用一座塔位换一条稳定收入」，让玩家更早攒出满级塔。
	# mine = 每次采矿的金币，bounty = 自己击杀一只敌人的额外赏金（见 MINER_* 常量）。
	Kind.MINER: {
		"name": "矿工塔", "cost": 85, "dmg": 6.0, "rate": 1.0, "range": 6.2,
		"splash": 0.0, "slow": 0.0, "chain": 0, "color": Color(1.0, 0.80, 0.28),
		"bullet": 22.0, "mine": 4, "bounty": 2,
		"desc": "开波后每 5 秒挖出一笔金币；自己击杀的敌人额外给赏金。输出很低，靠经济养别的塔"
	},
}
