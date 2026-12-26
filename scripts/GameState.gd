extends Node
## 全局游戏状态（Autoload，单例名为 GameState）
## 负责：金币、生命、波次，以及 Roguelike 的永久增益 buff。

signal gold_changed(value: int)
signal lives_changed(value: int)
signal wave_changed(value: int)

## 开局金币 300 → 400（2026-12-24）：只帮前 1~2 波把塔位铺开，不改变中后期
## 「塔位封顶 + 升级/强化吃光金币」的收支曲线。调它是全局难度里最轻的一档。
const START_GOLD := 400
const START_LIVES := 20
const SAVE_PATH := "user://save.cfg"
const RUN_SAVE_SECTION := "run"              # 局内进度存档段（与最高波 / 画质分开）

var gold: int = START_GOLD
var lives: int = START_LIVES
var wave: int = 0
var running: bool = true
var wave_active: bool = false   # 当前是否处于一波战斗中间（用于判断塔的解锁时机）

var total_kills: int = 0
var total_leaks: int = 0
var best_wave: int = 0

## 画质预设：-1 = 还没选过（首次进游戏按显卡型号自动判断），0 高 / 1 中 / 2 低。
## 写进存档而不是只放内存：整台电脑被拖卡的用户改一次就该一直有效，
## 不该每次重开又回到「高」再卡一遍。
var quality_preset: int = -1

## 冰湖是否已经被凿穿（碎冰者第一次下水时置 true）。
## 霜崽自己砸不开冰面：只有这张图上的冰面通过一次以后，它才会选水下路线。
## 换图 / 重开都会走 reset()，所以这个标记天然按「一局一张图」重置。
var ice_opened: bool = false

## 上帝模式：水晶无敌 —— 敌人漏进基地照常消失、照常记漏怪数，但不扣生命。
## 开发用开关，由上帝模式面板控制；换图 / 重开走 reset() 自动关掉。
var crystal_invincible: bool = false

## 跨地图：金币 / 焰心（水晶生命）/ 塔 / 波次都从头开始，
## 但遗物（卡牌 buff、已拿卡牌计数）会带到下一张图 —— 见 carry_relics() / take_carried_relics()。

## Roguelike 全局增益，卡牌会修改这里的值
var buffs := {
	"damage": 1.0,   # 伤害倍率
	"range": 1.0,    # 射程倍率
	"rate": 1.0,     # 攻速倍率
	"slow": 1.0,     # 减速效果倍率
	"splash": 1.0,   # 溅射范围倍率
	"crit": 0.0,     # 暴击概率
	"interest": 0.0, # 每波结束金币利息比例
	"tower_dmg": {}, # 按塔类型(Tower.Kind)的额外伤害倍率
	"melt_dmg": 0.0,     # 融化反应（喷火塔打结霜目标）额外加成
	"overload_dmg": 0.0, # 超载反应（喷火塔引爆感电）额外加成
	"poison_dps": 0.0,   # 所有塔子弹附带的中毒每秒伤害（0 = 无）
	"poison_time": 3.0,
	# 毒瓶塔专属（只影响毒瓶塔砸出来的毒池，不影响上面的「子弹附带中毒」）
	"poison_pool_r": 0.0,    # 毒池半径加成（米）
	"poison_pool_time": 0.0, # 毒池停留时间加成（秒）
	"poison_rot": 0.0,       # 毒池腐蚀：站在池里的敌人护甲 -X（离开后 2 秒恢复）
	"bleed_dps": 0.0,    # 所有塔子弹附带的流血每秒伤害（0 = 无）
	"bleed_time": 2.5,
	"armor_break": 0.0,  # 命中后的破甲量（敌人护甲 -X，叠加时取最大值）
	"vuln": 0.0,         # 命中后的易伤（敌人受到伤害 +X%）
	"execute": 0.0,      # 处决：目标残血时的额外伤害倍率
	"death_blast": 0.0,  # 敌人死亡时爆炸，伤害 = 自身最大生命 × 该比例
	"life_regen": 0,     # 每波结束回复的生命
	"refund": 0.5,       # 出售返还比例
}

## 标题页「继续游戏」读取后交给 Main._ready() 还原：地图靠 MapDefs.pending_id，
## 其余（波次 / 金币 / 生命 / buff / 塔）都在这份快照里。取走后立即清空。
var pending_run_restore: Dictionary = {}

## 跨地图带走的遗物暂存区：切场景前由 Main 写入，新场景 _ready() 里取走并清空。
## 只放在 autoload 上，因为 Main 会随着 change_scene_to_file 一起被释放。
var carried_buffs: Dictionary = {}
var carried_cards: Dictionary = {}

## 地图切换工具「补选遗物」：跳到较后章节时，前面章节缺的遗物次数记在这里；
## 新场景 _ready() 取走后用三选一面板逐次补选完再清零。不随 reset() 清掉。
var pending_relic_picks: int = 0


## 切图前打包遗物；deep copy 防止下一场景 reset() 把同一份字典清空。
func carry_relics(buffs_in: Dictionary, cards_in: Dictionary) -> void:
	carried_buffs = buffs_in.duplicate(true)
	carried_cards = cards_in.duplicate(true)


## 新场景开局取回遗物，取完立即清空，避免「重新开始」误继承上一轮。
func take_carried_relics() -> Dictionary:
	var out := {
		"buffs": carried_buffs.duplicate(true),
		"cards": carried_cards.duplicate(true),
	}
	carried_buffs = {}
	carried_cards = {}
	return out


func reset() -> void:
	gold = START_GOLD
	lives = START_LIVES
	wave = 0
	running = true
	wave_active = false
	total_kills = 0
	total_leaks = 0
	ice_opened = false
	crystal_invincible = false
	buffs = {
		"damage": 1.0,
		"range": 1.0,
		"rate": 1.0,
		"slow": 1.0,
		"splash": 1.0,
		"crit": 0.0,
		"interest": 0.0,
		"tower_dmg": {},
		"melt_dmg": 0.0,
		"overload_dmg": 0.0,
		"poison_dps": 0.0,
		"poison_time": 3.0,
		"poison_pool_r": 0.0,
		"poison_pool_time": 0.0,
		"poison_rot": 0.0,
		"bleed_dps": 0.0,
		"bleed_time": 2.5,
		"armor_break": 0.0,
		"vuln": 0.0,
		"execute": 0.0,
		"death_blast": 0.0,
		"life_regen": 0,
		"refund": 0.5,
	}
	gold_changed.emit(gold)
	lives_changed.emit(lives)
	wave_changed.emit(wave)


func add_gold(v: int) -> void:
	gold += v
	gold_changed.emit(gold)


func spend(v: int) -> bool:
	if gold < v:
		return false
	gold -= v
	gold_changed.emit(gold)
	return true


func lose_life(v: int = 1) -> void:
	# 上帝模式：水晶无敌。漏怪照样消失、照样计入漏怪数（on_leak 在 Enemy._leak 里先调），
	# 只是不扣生命 —— 于是 game_over 永远触发不了，可以放心压测后期波次。
	if crystal_invincible:
		return
	lives = max(lives - v, 0)
	lives_changed.emit(lives)
	if lives <= 0:
		running = false


func set_wave(v: int) -> void:
	wave = v
	wave_changed.emit(wave)


func on_kill() -> void:
	total_kills += 1


func on_leak() -> void:
	total_leaks += 1


func load_save() -> void:
	var cf := ConfigFile.new()
	if cf.load(SAVE_PATH) == OK:
		best_wave = int(cf.get_value("game", "best_wave", 0))
		quality_preset = int(cf.get_value("graphics", "quality", -1))


func save_best() -> void:
	_patch_save("game", "best_wave", best_wave)


func save_quality() -> void:
	_patch_save("graphics", "quality", quality_preset)


## 存档里现在不止一项（最高波次 + 画质）。每次都先读再改再写，
## 否则「存最高波次」会把 graphics 段冲掉，画质设置下一局就丢了。
func _patch_save(section: String, key: String, value) -> void:
	var cf := ConfigFile.new()
	cf.load(SAVE_PATH)
	cf.set_value(section, key, value)
	cf.save(SAVE_PATH)


## 写入一局进度快照（map / wave / gold / lives / buffs / taken_cards / towers 等）。
## 仍然走 _patch_save 的「先读再改再写」，避免冲掉 best_wave 与画质设置。
func write_run_save(snapshot: Dictionary) -> void:
	_patch_save(RUN_SAVE_SECTION, "snapshot", snapshot)


func read_run_save() -> Dictionary:
	var cf := ConfigFile.new()
	if cf.load(SAVE_PATH) != OK:
		return {}
	var v = cf.get_value(RUN_SAVE_SECTION, "snapshot", {})
	return v if v is Dictionary else {}


func has_saved_run() -> bool:
	return not read_run_save().is_empty()


## 新开局 / 重开 / 战败 / 全通时清掉局内存档，标题页就不会再出现「继续游戏」
func clear_run_save() -> void:
	var cf := ConfigFile.new()
	if cf.load(SAVE_PATH) != OK:
		return
	if not cf.has_section(RUN_SAVE_SECTION):
		return
	cf.erase_section(RUN_SAVE_SECTION)
	cf.save(SAVE_PATH)
