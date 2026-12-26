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
const SAVE_PATH := "user://save.cfg"         # exe 目录不可写时的回退 / 旧存档位置
const SAVE_FILE := "save.cfg"
const RUN_SAVE_SECTION := "run"              # 局内进度存档段（与最高波分开）

## 当前存档文件位置（_init 里决定）：编辑器运行版本与导出包都写在「游戏同目录」的 save.cfg ——
## 编辑器运行 = 工程根目录（res://，和 project.godot 同级），导出包 = exe 所在目录，整个文件夹拷走也能接着玩。
## 该目录不可写（如导出包装在 Program Files）时自动退回 user://save.cfg；
## 首次在新位置启动且旧位置（user://save.cfg）已有存档时，会把旧存档整份复制过去，老进度不丢。
var save_path: String = SAVE_PATH

var gold: int = START_GOLD
var lives: int = START_LIVES
var wave: int = 0
var running: bool = true
var wave_active: bool = false   # 当前是否处于一波战斗中间（用于判断塔的解锁时机）

var total_kills: int = 0
var total_leaks: int = 0
var best_wave: int = 0

## 冰湖是否已经被凿穿（碎冰者第一次下水时置 true）。
## 霜崽自己砸不开冰面：只有这张图上的冰面通过一次以后，它才会选水下路线。
## 换图 / 重开都会走 reset()，所以这个标记天然按「一局一张图」重置。
var ice_opened: bool = false

## 压力自测（命令行 --soak）专用：水晶不扣血 —— 敌人漏进基地照常消失、照常记漏怪数，
## 只是不扣生命，免得压测后期波次时 game_over 提前结束测试。换图 / 重开走 reset() 自动关掉。
var soak_invincible: bool = false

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
	soak_invincible = false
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
	# 压力自测（--soak）：漏怪照样消失、照样计入漏怪数（on_leak 在 Enemy._leak 里先调），
	# 只是不扣生命 —— 于是 game_over 永远触发不了，可以放心压测后期波次。
	if soak_invincible:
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


func _init() -> void:
	save_path = _resolve_save_path()


## 决定存档位置：编辑器运行 → 工程根目录（res:// 的绝对路径）；导出包 → exe 同目录。都是游戏同目录下的 save.cfg。
func _resolve_save_path() -> String:
	var dir := ""
	if OS.has_feature("editor"):
		dir = ProjectSettings.globalize_path("res://")
	else:
		dir = OS.get_executable_path().get_base_dir()
	if dir == "":
		return SAVE_PATH
	var p := dir.path_join(SAVE_FILE)
	# 新位置还没有存档、旧位置（user://save.cfg）有：把旧存档整份复制过去（老进度不丢）
	if not FileAccess.file_exists(p) and FileAccess.file_exists(SAVE_PATH):
		var bytes := FileAccess.get_file_as_bytes(SAVE_PATH)
		if bytes.size() > 0:
			var f := FileAccess.open(p, FileAccess.WRITE)
			if f != null:
				f.store_buffer(bytes)
				f.close()
				return p
	return p


## 写存档：游戏目录不可写（只读目录 / 无权限）时退回 user://save.cfg，不让存档功能失效
func _write_cfg(cf: ConfigFile) -> void:
	if cf.save(save_path) != OK and save_path != SAVE_PATH:
		save_path = SAVE_PATH
		cf.save(SAVE_PATH)


func load_save() -> void:
	var cf := ConfigFile.new()
	if cf.load(save_path) == OK:
		best_wave = int(cf.get_value("game", "best_wave", 0))


func save_best() -> void:
	_patch_save("game", "best_wave", best_wave)


## 存档里同时有最高波次与局内进度（不同段）。每次都先读再改再写，
## 否则存其中一项会把另一项冲掉。
func _patch_save(section: String, key: String, value) -> void:
	var cf := ConfigFile.new()
	cf.load(save_path)
	cf.set_value(section, key, value)
	_write_cfg(cf)


## 写入一局进度快照（map / wave / gold / lives / buffs / taken_cards / towers 等）。
## 仍然走 _patch_save 的「先读再改再写」，避免冲掉 best_wave。
func write_run_save(snapshot: Dictionary) -> void:
	_patch_save(RUN_SAVE_SECTION, "snapshot", snapshot)


func read_run_save() -> Dictionary:
	var cf := ConfigFile.new()
	if cf.load(save_path) != OK:
		return {}
	var v = cf.get_value(RUN_SAVE_SECTION, "snapshot", {})
	return v if v is Dictionary else {}


func has_saved_run() -> bool:
	return not read_run_save().is_empty()


## 新开局 / 重开 / 战败 / 全通时清掉局内存档，标题页就不会再出现「继续游戏」
func clear_run_save() -> void:
	var cf := ConfigFile.new()
	if cf.load(save_path) != OK:
		return
	if not cf.has_section(RUN_SAVE_SECTION):
		return
	cf.erase_section(RUN_SAVE_SECTION)
	_write_cfg(cf)
