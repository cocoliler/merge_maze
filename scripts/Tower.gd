extends Node3D
class_name Tower
## 防御塔：6 种类型 × 3 个等级；满级（Lv.3）后从 3 个「变异」方向里选一个，决定最终形态。
## 升级只走金币路线（不提供塔对塔的合成）。
## 狙击塔 / 弹射塔已下线（见 TowerData.Kind 的说明），枚举顺序要与 TowerData 保持一致。

enum Kind { ARROW, CANNON, FROST, TESLA, FLAME, POISON, MINER }

enum Priority { FRONT, STRONG, WEAK, CLOSE }
const PRIORITY_NAMES := ["最前", "最血多", "最血少", "最近"]

const MAX_LEVEL := TowerData.MAX_LEVEL

## 等级 → [底部, 中部, 顶部, 屋顶] 各用 a/b/c 哪个变体；空串表示不装屋顶
const LVL_PARTS := [
	["a", "a", "a", ""],
	["a", "b", "a", ""],
	["b", "b", "b", ""],
	["b", "c", "b", "a"],
	["c", "c", "c", "c"],
]

## 塔的色调（乘在 colormap 贴图上，让一眼能分清塔的类型）
const KIND_TINT := TowerData.KIND_TINT

## 外部模型接管时，各等级塔的目标身高（世界单位）。
## 参考原来 Kenney 部件堆叠出来约 4.9 高、底宽 2.0，这里保持同一量级。
const TOWER_HEIGHT := [4.0, 4.4, 4.8]

## 炮口高度占塔高的比例（不同塔的"出弹点"位置不一样，子弹才不会从塔肚子里飞出来）
const MUZZLE_RATIO := {
	# 箭塔的弩臂藏在干草尖顶里面，出弹点必须抬到接近顶点，
	# 否则箭和枪口特效都是从锥形屋顶内部冒出来的，一半被屋顶挡掉
	Kind.ARROW: 0.97,
	Kind.CANNON: 0.72,
	Kind.FROST: 0.90,
	Kind.TESLA: 0.92,
	Kind.FLAME: 0.90,
	# 毒瓶塔的出手点是坩埚口（比塔身矮一截），瓶子从这里抛出去才对得上
	Kind.POISON: 0.62,
	# 矿工塔的「出手点」是矿洞口：矿石从矿道里被扔出来，压在塔身一半以下
	Kind.MINER: 0.42,
}

## 火龙探在塔顶前方多远（占塔高比例）：火柱得从龙嘴出来，
## 否则会从塔轴线上、也就是龙的脖子后面冒出来，看着像火从肚子里漏的。
const FLAME_MOUTH_RATIO := 0.19

## 顶部武器会跟着目标走的塔：模型里带独立 Turret 节点，塔身不动、只有炮管/弩臂/发射槽转。
## 箭塔（靶心木屋）、冰塔（冰晶）、电塔（电球）是全向的，不需要转向；
## 火塔的塔顶是一整只火龙，必须转身才能对着敌人喷火，所以也算瞄准塔。
## 毒瓶塔的 Turret 是「炼金师举着瓶子的那条手臂」，转起来像在瞄着往哪扔。
const AIMING := [Kind.CANNON, Kind.FLAME, Kind.POISON]

## 转向速度：越大越快；14 大约 0.25 秒转 90°，看起来有份量又不拖沓
const AIM_TURN := 14.0

## 重新挑目标的间隔（秒）：没必要每帧扫一遍全场敌人
const AIM_REFRESH := 0.12

## 喷火塔的喷射周期：固定 2.5 秒一轮（喷 1.5 秒 + 停 1.0 秒），**不受攻速影响**。
## 攻速只决定「喷的过程中每秒结算几段伤害」，所以这里绝不能再乘 fire_rate / GameState.buffs["rate"]。
const FLAME_SPRAY_TIME := 1.5
const FLAME_CYCLE := 2.5

## 段伤害**不写死**，由「每轮喷多久 + 攻速」反推（见 flame_ticks / flame_seg_damage）：
##   每轮段数 n = round(1.5 × 攻速)，段伤害 = 面板伤害 × 攻速 × 2.5 / n
## 于是平均 DPS = n × 段伤害 / 2.5 = 面板伤害 × 攻速，和改造前「每 1/攻速 秒打一发」完全相等，
## 而且攻速取任何值都成立（四舍五入带来的差量被段伤害吸收，不会因为取整而偷偷削弱/加强）。
## 火柱半径（世界单位）：1 格 = 2.0，0.7 大约 1/3 格宽；判定只算水平面。
const FLAME_RADIUS := 0.7

## 火焰最短长度（世界单位）：目标贴脸时火柱也不至于缩成一小团
const FLAME_MIN_LEN := 3.0

## 变异「火墙」把火柱加宽到的倍数（原来的 +1.6 溅射改成「一条更宽的火柱」）
const FLAME_WALL_WIDE := 2.2

## 火烧地（纯视觉）：从塔脚外 0.9 开始点着，别把火铺到塔底下；横向比火柱再宽一圈
const FLAME_FIELD_START := 0.9
const FLAME_FIELD_WIDE := 3.0

# ---------------------------------------------------------------- 电塔变异
## 雷暴：不再从塔口劈一条直线，而是在目标头顶召来一团乌云，自己往下连劈 3 道。
## 每道：主目标吃 0.34 倍面板伤害，再顺着附近 2 个目标各跳 0.24 倍 ——
## 打单个敌人约等于原来的一发链式闪电，打一团怪则是范围压制。
const STORM_STRIKES := 3
const STORM_GAP := 0.30
const STORM_DURATION := 1.05
const STORM_Y := 5.6                 # 乌云悬浮高度（相对地面）：要明显高过塔顶，别糊在怪脸上
const STORM_RADIUS := 3.2            # 云底能劈到多大范围
const STORM_PRIMARY := 0.34
const STORM_CHAIN := 0.24
const STORM_CHAIN_N := 2

## 静电场：没有单发，整片射程就是攻击范围，按攻速节奏电击圈内所有敌人。
## 0.6 = 每次电击的伤害系数：单怪时略弱于一发链式闪电，两三个怪以上就明显更强。
const FIELD_COEF := 0.60
const FIELD_VFX_MAX := 6             # 每次结算最多在几个敌人身上补电花，别让满屏都是特效

## 过载：不再是链式闪电，而是一道从塔口直插目标的粗雷射线。
## 主线宽度是普通电弧的 2~3 倍，命中点周围 1.2 范围内再吃 55% 溅射伤害。
const OVERLOAD_WIDTH := 0.26
const OVERLOAD_RADIUS := 1.2

## 静电场的地面罩子：极坐标下的高频噪声当乱窜电弧，外沿一道亮环勾出射程。
const FIELD_SHADER := [
	"shader_type spatial;",
	"render_mode unshaded, cull_disabled, depth_draw_never;",
	"uniform vec3 field_col : source_color = vec3(0.96, 0.42, 1.0);",
	"uniform vec3 hot_col : source_color = vec3(1.0, 0.94, 1.0);",
	"uniform float intensity : hint_range(0.0, 3.0) = 1.0;",
	"float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }",
	"float noise(vec2 p) {",
	"	vec2 i = floor(p);",
	"	vec2 f = fract(p);",
	"	f = f * f * (3.0 - 2.0 * f);",
	"	float a = hash(i);",
	"	float b = hash(i + vec2(1.0, 0.0));",
	"	float c = hash(i + vec2(0.0, 1.0));",
	"	float d = hash(i + vec2(1.0, 1.0));",
	"	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);",
	"}",
	"float fbm(vec2 p) {",
	"	float v = 0.0;",
	"	float a = 0.5;",
	"	for (int i = 0; i < 3; i++) {",
	"		v += a * noise(p);",
	"		p *= 2.03;",
	"		a *= 0.5;",
	"	}",
	"	return v;",
	"}",
	"void fragment() {",
	"	vec2 uv = UV * 2.0 - 1.0;",
	"	float d = length(uv);",
	# 方片裁成圆：射程圈之外直接丢掉
	"	if (d > 1.0) {",
	"		discard;",
	"	}",
	# 外沿亮环 + 内圈一道细环，电场才有「边界」
	"	float rim = smoothstep(0.975, 0.995, d) * (1.0 - smoothstep(0.995, 1.0, d));",
	"	float ring = smoothstep(0.80, 0.83, d) * (1.0 - smoothstep(0.83, 0.86, d)) * 0.35;",
	# 电弧：极坐标下把角度拉长，噪声就变成绕着塔乱窜的弧线。
	# 不用「fbm 过阈值」那种画法 —— 三维噪声在平面上是一条条粗带，放大后整片像粉雾；
	# 这里改成「被噪声扭过的正弦尖峰」：只有靠近峰值的一小段留亮，才是细电弧。
	"	float a = atan(uv.y, uv.x);",
	"	vec2 q = vec2(a * 4.2, d * 7.0 - TIME * 0.55);",
	"	float n = fbm(q * 2.2 + vec2(TIME * 0.15, 0.0));",
	"	float wave = abs(sin(a * 9.0 + n * 9.0 + TIME * 1.4));",
	"	float wave2 = abs(sin(a * 17.0 - n * 5.0 - TIME * 2.1));",
	"	float fade = smoothstep(0.16, 0.34, d) * (1.0 - smoothstep(0.72, 0.97, d));",
	"	float arc = (smoothstep(0.90, 0.995, wave) + smoothstep(0.94, 0.999, wave2) * 0.55) * fade;",
	"	float pulse = 0.55 + 0.45 * sin(TIME * 3.6 - d * 9.0);",
	"	float ripple = smoothstep(0.90, 0.98, abs(sin(d * 16.0 - TIME * 2.2))) * 0.12;",
	"	vec3 col = mix(field_col, hot_col, smoothstep(0.55, 0.95, wave * 0.6 + n * 0.4));",
	"	ALBEDO = col;",
	"	ALPHA = clamp((0.035 + rim * 0.55 + ring * pulse + ripple + arc * 0.40) * intensity, 0.0, 1.0);",
	"}",
]

const DATA := TowerData.DATA
const UNLOCK := TowerData.UNLOCK

## 火柱脚本用 preload 取，而不是依赖 class_name —— 新建脚本的全局类要等编辑器扫盘才登记，
## 这里显式 preload 就永远不会出现「工程一跑就 Identifier 'FlameJet' not declared」。
const FlameJetScript := preload("res://scripts/FlameJet.gd")
const FlameFieldScript := preload("res://scripts/FlameField.gd")


## 该塔从第几波开始可以建造
static func unlock_wave(k: int) -> int:
	return int(TowerData.UNLOCK.get(k, 1))


## 当前是否可以建造该塔。
## 战斗中按「当前波」判断，波间休整则按「下一波」判断 —— 这样新塔会在
## 上一波结束的瞬间开放，玩家有时间在开下一波前把它造好。
static func is_unlocked(k: int) -> bool:
	var reach := GameState.wave + (0 if GameState.wave_active else 1)
	return reach >= unlock_wave(k)


## 恰好在某一波解锁的塔（用于「新解锁」提示）
static func unlocked_at(wave: int) -> Array[int]:
	var out: Array[int] = []
	for k in TowerData.UNLOCK:
		if int(TowerData.UNLOCK[k]) == wave:
			out.append(int(k))
	return out

var kind: int = Kind.ARROW
var level: int = 1
var cell: Vector2i = Vector2i.ZERO
var value: int = 0          # 累计投入金币（用于出售返还）

var damage: float = 0.0
var fire_rate: float = 0.0
var range_v: float = 0.0
var splash: float = 0.0
var slow: float = 0.0
var chain: int = 0
var dot: float = 0.0

## 经济塔（矿工塔）：每次采矿的金币 / 每次击杀的额外赏金（见 _recalc），
## earned_total 是这座塔累计挖出 + 赏金的总收入 —— 面板上给玩家看回本进度。
var mine_gold: int = 0
var bounty_gold: int = 0
var earned_total: int = 0
var _mine_timer: float = 0.0
var _winch_spin: float = 0.0     # 绞盘持续转动的累计角度（纯装饰）

var priority: int = Priority.FRONT

var mutation: String = ""     # 变异 id；空串表示还没变异
var crit_bonus: float = 0.0   # 变异带来的塔级暴击加成（叠加在全局 crit 上）

## 被首领「压制类」技能命中的剩余时间：压制期间冷却照常走完，但不开火（塔不会被摧毁）。
## 目前没有首领在用这套接口（大首领改成了迷雾 + 虚空赐福），保留给以后"让塔熄火"的技能。
var suppress_timer: float = 0.0

## 被雪人王的「雪球」砸中：攻速下降的比例（0 = 正常）与剩余时间。
## 和 suppress 的区别：压制是「完全不开火」，雪球只是「开火变慢」—— 塔照常输出，只是变钝。
var atk_slow: float = 0.0
var _atk_slow_timer: float = 0.0

var cooldown: float = 0.0
var muzzle_y: float = 1.5
var _recoil: float = 0.0
var _spin: float = 0.0

var _base: Node3D
var _body_root: Node3D
var _body_base_y: float = 0.0
var _custom_body: bool = false   # 塔身是否由外部 GLB 接管（决定要不要自转/染色）
var _turret: Node3D              # 顶部可转向武器（外部模型的 Turret 节点 / 部件堆叠的武器）
var _turret_yaw: float = 0.0     # 当前朝向（弧度），只在能转向的塔上生效
var _aim_target = null           # 正在瞄的敌人（不必每帧重新挑）
var _aim_timer: float = 0.0
var _ring: MeshInstance3D        # 射程圈：半透明圆盘
var _ring_edge: MeshInstance3D   # 射程圈：描边圆环（让边界一眼可见）
var _suppress_ring: MeshInstance3D # 压制提示圈：被首领脉冲熄火时脚下亮紫圈
var _snow_ring: MeshInstance3D    # 雪球提示圈：被雪人王砸中、攻速下降时脚下亮冰蓝圈
var _pip_root: Node3D
var _selected: bool = false
var _hovered: bool = false

## 持续射线（冰塔）：射线本体 + 锁定状态。没有目标时 _beam 保持隐藏，不销毁。
var _beam: IceBeam
var _beam_target = null
var _beam_scan: float = 0.0      # 下一次重挑目标的倒计时
var _beam_tick: float = 0.0      # 距离下一次「打出一发」还差多久（等价于原来的 cooldown）

## 光环塔（变异「霜环」）：完全不打伤害，只在射程内铺一层冰雾并持续减速
var _fog: FrostFog
var _fog_tick: float = 0.0
## 冰雾拖尾：射程内的地面敌人每 AURA_TICK 秒在脚下留一摊霜迹（纯视觉，不参与减速）
var _frost_trail_tick: float = 0.0

## 喷火塔（持续火柱）：三个时钟互不影响
##   _fj_gap  —— 距离下一轮开喷还有多久（固定 2.5 秒周期里剩下的部分）
##   _fj_left —— 本轮还剩多少秒火（固定 1.5 秒）
##   _fj_tick —— 距离下一段伤害结算还有多久（由攻速决定）
var _fj: FlameJetScript               # 贴图缺失时为 null，自动回退成旧的「火球」逻辑
var _fj_left: float = 0.0             # 本轮还剩多少秒火
var _fj_gap: float = 0.0              # 距离下一轮喷火还有多少秒
var _fj_tick: float = 0.0             # 距离下一段伤害还有多少秒
var _fj_dir := Vector3.FORWARD        # 锁死的三维方向（火柱外观用）
var _fj_hdir := Vector3.FORWARD       # 水平方向（命中判定用）
var _fj_len: float = 0.0              # 锁死的火柱长度

## 龙嘴朝前探出的距离（世界单位，按塔高算）：目标在身后时火柱会明显缩短，
## 记下来给 _muzzle_pos() 用，免得每帧再算一次转身
var _flame_mouth_fwd: float = 0.0

## 电塔变异「雷暴」：当前头顶那团乌云（同一座塔只保留一朵，换目标就整团挪过去）
var _storm: Node3D
var _storm_mat: StandardMaterial3D
var _storm_core: MeshInstance3D
var _storm_crit: bool = false
var _storm_hits: int = 0             # 这朵云已经劈了几道（STORM_STRIKES 封顶）
var _storm_left: float = 0.0
var _storm_tick: float = 0.0
var _storm_next: float = 0.0         # 下一次落雷的时间点（相对云存在的秒数）
var _storm_base_y: float = 0.0

## 电塔变异「静电场」：铺满射程的电场面 + 结算节拍
var _field_mi: MeshInstance3D
var _field_mat: ShaderMaterial
var _field_tick: float = 0.0

## 炎岩巨魔的岩石封锁：整座塔被岩块封住期间哑火（射线 / 火柱 / 电场立刻中断）
var _rock_seal_timer: float = 0.0
var _rock_seal_root: Node3D = null

# ---------------------------------------------------------------- 生命周期

func setup(k: int, c: Vector2i) -> void:
	kind = k
	cell = c
	level = 1
	value = int(DATA[k]["cost"])
	global_position = cell_to_world(c)
	add_to_group("towers")     # 首领的压制脉冲按这个组找塔
	_build_base()
	recalc_and_rebuild()


func cell_to_world(c: Vector2i) -> Vector3:
	# 与 GameGrid 的换算保持一致（y 对齐到草地顶面）
	return Vector3(
		(c.x - (GameGrid.COLS - 1) * 0.5) * GameGrid.CELL,
		GameGrid.SURFACE_Y,
		(c.y - (GameGrid.ROWS - 1) * 0.5) * GameGrid.CELL
	)


func _process(delta: float) -> void:
	if not GameState.running:
		# 暂停 / 波间休整：射线必须立刻断掉，否则会留一条挂在敌人身上的死线；
		# 火柱同理，不然暂停时火会一直烧在半空中
		if _beam != null and is_instance_valid(_beam):
			_beam.stop()
		if _fj != null and is_instance_valid(_fj):
			_fj.stop()
		return

	if suppress_timer > 0.0:
		suppress_timer -= delta
		if suppress_timer <= 0.0 and _suppress_ring != null and is_instance_valid(_suppress_ring):
			_suppress_ring.visible = false

	# 雪球减速：到点自动恢复，不需要任何「解除」入口
	if _atk_slow_timer > 0.0:
		_atk_slow_timer -= delta
		if _atk_slow_timer <= 0.0:
			atk_slow = 0.0
			if _snow_ring != null and is_instance_valid(_snow_ring):
				_snow_ring.visible = false

	if _recoil > 0.0:
		_recoil = maxf(_recoil - delta * 4.0, 0.0)
		if _body_root != null:
			_body_root.position.y = _body_base_y - _recoil * 0.18

	_update_aim(delta)
	# 雷暴的乌云有自己的落雷节拍，和开火冷却无关：这座塔这一帧没开火，云也要继续劈
	_update_storm(delta)
	# 经济塔的采矿：和岩石封锁 / 压制无关 —— 矿脉还在脚下
	_update_mine(delta)

	# 岩石封锁（炎岩巨魔）：被岩块封住的塔整座哑火，到点自动碎裂恢复
	if _rock_seal_timer > 0.0:
		_rock_seal_timer -= delta
		if _rock_seal_timer <= 0.0:
			clear_rock_seal()
		else:
			_stop_attacks_for_seal()
			return

	# 箭塔/冰塔轻微旋转，增加画面活力（外部模型是完整建筑，转起来会露馅，所以不转；
	# 会瞄准的塔也不转 —— 它们靠 Turret 节点转向目标）
	if not _custom_body and not can_aim() and _body_root != null:
		_spin += delta * (0.5 + 0.1 * level)
		_body_root.rotation.y = _spin

	# 矿工塔的绞盘：外部模型自带 Turret（绞盘轮），让它慢慢转，塔才像「在干活」
	if kind == Kind.MINER and _turret != null:
		_winch_spin += delta * 1.3
		_turret.rotation.x = _winch_spin

	# 光环型（霜环）：完全没有攻击方式，只负责在射程内铺雾 + 减速
	if is_aura():
		_update_aura(delta)
		return

	# 持续射线型（冰塔）：没有冷却、不打子弹，走另一条更新路径
	if is_beam():
		_update_beam(delta)
		return

	# 持续喷火型（喷火塔）：固定周期 + 锁死方向的火柱，同样不打子弹
	if is_flame():
		_update_flame_spray(delta)
		return

	# 电塔「静电场」：没有单发，整片射程就是一个持续攻击的电场
	if is_static_field():
		_update_static_field(delta)
		return

	cooldown -= delta
	if cooldown > 0.0:
		return
	# 被大首领压制：冷却照常走完，但打不出去（压制结束后立刻恢复火力）
	if suppress_timer > 0.0:
		return
	var target = _find_target()
	if target == null:
		return
	cooldown = 1.0 / maxf(fire_rate, 0.05)
	_shoot(target)


# ---------------------------------------------------------------- 持续火柱（喷火塔）

## 喷火塔的规则：**固定 2.5 秒一轮**（喷 1.5 秒 + 停 1.0 秒），周期不受攻速影响；
## 方向在点火瞬间按目标锁死，整轮不再追人；1.5 秒里的伤害按攻速分成 n 段，
## 段伤害由「面板伤害 × 攻速 × 2.5 / n」反推，平均 DPS 与「每 1/攻速 秒打一发」完全相等。
##
## 这套东西和冰塔的持续射线是同一类改造：外观连续，但伤害节奏仍然走攻速 ——
## 所以数值一行都没动，TowerData 里只改了描述文案。
func is_flame() -> bool:
	return kind == Kind.FLAME and _fj != null


## 火柱半径：变异「火墙」把它拉宽到 2.2 倍（判定、火柱、火烧地三者共用一个倍率）
func flame_radius() -> float:
	var wide := FLAME_WALL_WIDE if mutation == "flame_wall" else 1.0
	return FLAME_RADIUS * wide


## 喷火塔的**有效攻速**：雪人王的雪球会把 atk_slow 打折（和子弹塔共用同一个 debuff），
## 减速期间段数变少、段伤变大，但平均 DPS 依然等于「伤害 × 有效攻速」。
func flame_rate() -> float:
	return fire_rate * (1.0 - atk_slow)


## 本轮要结算几段伤害：n = round(喷 1.5 秒 × 有效攻速)，至少 1 段
func flame_ticks() -> int:
	return maxi(1, int(round(FLAME_SPRAY_TIME * flame_rate())))


## 两段伤害之间的间隔：把 1.5 秒均分给 n 段
func flame_tick_interval() -> float:
	return FLAME_SPRAY_TIME / float(flame_ticks())


## 单段伤害：面板伤害 × 有效攻速 × 2.5 / n
## 于是 n 段打完的平均 DPS = 面板伤害 × 有效攻速，和旧的「每发满额伤害」严格相等，
## 取整（round）带来的差量被段伤害吸收，攻速取任何值都不会偷偷变强 / 变弱。
func flame_seg_damage() -> float:
	return damage * flame_rate() * FLAME_CYCLE / float(flame_ticks())


## 枪口位置：龙嘴在塔顶前方一段距离（模型没换成龙时为 0，退回塔轴线）
func _muzzle_pos() -> Vector3:
	var p := global_position + Vector3(0.0, muzzle_y, 0.0)
	if _flame_mouth_fwd > 0.0 and _fj != null:
		p += Vector3(sin(_turret_yaw), 0.0, cos(_turret_yaw)) * _flame_mouth_fwd
	return p


## 喷火塔的每帧更新：喷 1.5 秒 → 停 1.0 秒 → 循环。
##
## 这里有两个**互不影响**的时钟：
##   · 喷射周期 FLAME_CYCLE（固定 2.5s）—— 攻速再快也不会缩短，塔不会变成连喷；
##   · 伤害节拍 —— 把 1.5 秒均分给 n 段（n = round(1.5 × 攻速)），段伤害折算过占空比，
##     所以整场平均 DPS 和「每 1/攻速 秒打一发」的旧机制完全相等（见 flame_seg_damage）。
##
## 方向在 _start_flame_spray 里定下，整轮 1.5 秒不再改；目标走出火柱就是空喷，不重新瞄准。
func _update_flame_spray(delta: float) -> void:
	if _fj == null or not is_instance_valid(_fj):
		return

	# 被首领脉冲压制：火柱立刻断掉，这一轮作废；压制结束后重新走一整轮
	if suppress_timer > 0.0:
		if _fj_left > 0.0:
			_end_flame_spray()
			_fj_gap = 0.0
		_fj.stop()
		return

	# —— 喷射中：方向/长度锁死，只播火舌 + 按攻速结算 ——
	if _fj_left > 0.0:
		_fj_left -= delta
		if _fj_left <= 0.0:
			_end_flame_spray()
			return
		_fj.fire(_muzzle_pos(), _fj_dir, _fj_len, delta)
		_fj_tick += delta
		var interval := flame_tick_interval()
		if _fj_tick >= interval:
			# 用减法而不是清零：掉帧时也不会把伤害段吃掉
			_fj_tick -= interval
			_flame_tick()
		return

	# —— 间隔期 ——
	_fj.stop()
	if _fj_gap > 0.0:
		_fj_gap -= delta
		if _fj_gap > 0.0:
			return
	# 冷却好了但场上没目标：不点火，周期保持「已就绪」，敌人一出现立刻喷
	var tgt = _find_target()
	if tgt == null:
		return
	_start_flame_spray(tgt)


## 点火：按当前目标定下方向与长度，然后整轮锁死。
func _start_flame_spray(tgt) -> void:
	# 点火这一瞬间就让龙面向目标：_update_aim 是平滑转向，会慢半拍，
	# 开头几帧火柱会从龙的侧面喷出来。龙嘴位置又依赖朝向，所以必须先转身再算枪口。
	var tp: Vector3 = tgt.global_position
	var ddx := tp.x - global_position.x
	var ddz := tp.z - global_position.z
	if _turret != null and is_instance_valid(_turret) and ddx * ddx + ddz * ddz > 0.0001:
		_turret_yaw = atan2(ddx, ddz)
		_turret.rotation.y = _turret_yaw

	var muzzle := _muzzle_pos()
	var d: Vector3 = tgt.global_position + Vector3(0.0, 0.7, 0.0) - muzzle
	var flat := Vector3(d.x, 0.0, d.z)
	var hdist := flat.length()
	if hdist < 0.0001:
		# 目标和塔重合（几乎不可能）：随手给个方向，别让除零把火柱弄成 NaN
		flat = Vector3(0.0, 0.0, 1.0)
		hdist = 0.0001
	_fj_hdir = flat / hdist
	_fj_dir = d.normalized() if d.length_squared() > 0.0001 else _fj_hdir
	# 长度锁死：到目标的水平距离，最短 1.5 格，最长不超过射程
	# 例外：眩晕显形的熔心之主无视射程，火柱直接拉满到它身上
	var fj_max := range_v
	if tgt.has_method("is_global_target") and tgt.is_global_target():
		fj_max = maxf(hdist, FLAME_MIN_LEN)
	_fj_len = clampf(hdist, FLAME_MIN_LEN, fj_max)

	# 火舌的粗细直接跟着命中半径走：变异「火墙」连喷出去的火本身都要肉眼可见地变粗
	# （不只是地上的火烧地变宽），否则会出现「地面宽了、火柱还是原来那根」的割裂感
	var wide := flame_radius() / FLAME_RADIUS
	_fj.set_width_mul(wide)

	_fj_left = FLAME_SPRAY_TIME
	_fj_tick = 0.0
	_fj.fire(muzzle, _fj_dir, _fj_len, 0.0)
	# 起手立刻烧一下：和原来「冷却归零时立刻开一枪」一致
	_flame_tick()
	_recoil = 1.0
	Sound.play_tower_attack(kind, -12.0)
	# 枪口点火光：颜色跟变异走（焚尽橙红 / 烈焰亮橙 / 火墙深橙），火墙再放大一号
	var col := Color(1.0, 0.62, 0.26)
	var md := mutation_def()
	if md.has("tint"):
		col = col.lerp(md["tint"] as Color, 0.45)
	Fx.flash(get_parent(), muzzle + _fj_hdir * 0.25, col, 0.38 * wide, 0.14)

	# 火烧地：火柱扫过的地面被点着，纯视觉、不造成伤害，寿命 2.5 秒
	_spawn_flame_field()


## 在火柱方向的地面上留一条「火烧地」（脚本 scripts/FlameField.gd）。
## 只负责好看：伤害全部在 _flame_tick 里按火柱结算，这层不参与任何判定。
## 每轮喷火生成一条，残留的 1 秒正好接上下一轮的 1.5 秒，看起来是持续燃烧的地面。
func _spawn_flame_field() -> void:
	var parent := get_parent()
	if parent == null:
		return
	var length := maxf(_fj_len - FLAME_FIELD_START, 1.2)
	var width := flame_radius() * FLAME_FIELD_WIDE
	var f := FlameFieldScript.new()
	parent.add_child(f)
	# setup 失败（没放 fx_flame_field_*.png）就直接扔掉，喷火本身照常
	if not f.setup(global_position + _fj_hdir * FLAME_FIELD_START, _fj_hdir, length, width):
		f.queue_free()


## 收火：周期从「开始喷」算起，喷完 1.5 秒，剩下的 1.0 秒就是间隔。
func _end_flame_spray() -> void:
	_fj_left = 0.0
	_fj_tick = 0.0
	_fj_gap = FLAME_CYCLE - FLAME_SPRAY_TIME
	if _fj != null and is_instance_valid(_fj):
		_fj.stop()


## 结算一段火柱伤害：沿锁死方向最靠前的敌人吃满额，同一根火柱里的其他敌人吃衰减
## （TowerData.SPLASH_DMG_COEF，和炮塔溅射同一套系数，玩家已经有认知）。
## 没有敌人就是空喷 —— 方向不追人，敌人走出火柱就是打不到。
func _flame_tick() -> void:
	var parent := get_parent()
	if parent == null:
		return
	var hits := _flame_targets()
	if hits.is_empty():
		return
	var seg := flame_seg_damage()
	var crit: bool = randf() < float(GameState.buffs["crit"]) + crit_bonus
	var first = hits[0]["e"]
	for h in hits:
		var e = h["e"]
		var coef := 1.0 if e == first else float(TowerData.SPLASH_DMG_COEF)
		_deal_flame(e, seg * coef, crit)
	# 命中反馈只挂在主目标身上，避免每段把屏幕糊满
	_spawn_flame_hit_mark(first.global_position)


## 火柱内的敌人，按「沿火柱方向离枪口多远」从近到远排序。
## 判定只算水平面：火柱在视觉上是斜着往下喷的，但俯视角下敌人都在同一层地面上，
## 用三维垂直距离会把稍微站远一点的目标判出火柱。
func _flame_targets() -> Array:
	var out: Array = []
	var muzzle := _muzzle_pos()
	var radius := flame_radius()
	var max_len := _fj_len + radius
	for e in get_tree().get_nodes_in_group("enemies"):
		if e == null or not is_instance_valid(e) or e.is_hidden():
			continue
		var p: Vector3 = e.global_position
		var rel := Vector3(p.x - muzzle.x, 0.0, p.z - muzzle.z)
		var along := rel.dot(_fj_hdir)
		if along < 0.0 or along > max_len:
			continue
		if (rel - _fj_hdir * along).length() > radius:
			continue
		out.append({"e": e, "d": along})
	out.sort_custom(func(a, b): return float(a["d"]) < float(b["d"]))
	return out


## 一段火焰伤害：规则和子弹命中完全一致（冰火联动 / 处决协议 / 暴击 / 灼烧 / 词条 / 火电引爆）。
## dmg 传进来时**不含暴击**，暴击在这里统一 ×2，火电爆炸也按不含暴击的基数算。
func _deal_flame(e, dmg: float, is_crit: bool) -> void:
	var mult := 1.0
	if e.has_method("is_chilled") and e.is_chilled():
		mult = 1.0 + float(TowerData.CHILL_DMG_BONUS) + float(GameState.buffs.get("melt_dmg", 0.0))
	var hit := dmg * mult
	var exec_bonus := float(GameState.buffs.get("execute", 0.0))
	if exec_bonus > 0.0 and e.hp <= e.max_hp * Bullet.EXECUTE_HP_RATIO:
		hit *= 1.0 + exec_bonus
	var final := hit * (2.0 if is_crit else 1.0)
	# 3 段/秒，每段都飘字会把屏幕糊满：只有暴击显示数字（和旧的喷火口径一致）
	# 第四个参数 element = "fire"：喷火对霜语者的冰甲是融化伤害（合并后新增的元素规则）
	e.take_damage(final, is_crit, is_crit, "fire")
	if dot > 0.0:
		e.apply_dot(dot, 2.0)
	Bullet.apply_on_hit_status(e, slow, TowerData.SLOW_TIME)
	if e.has_method("consume_shock") and e.consume_shock():
		Bullet.shock_blast(get_parent(), e, hit, is_crit)
	if mult > 1.0:
		Fx.flash(get_parent(), e.global_position + Vector3(0.0, 0.65, 0.0),
				Color(0.80, 0.95, 1.0), 0.42, 0.16)


## 火柱烧到主目标的那一下：一小团橙光 + 几颗火星。
## 比「命中一发子弹」克制得多 —— 火柱每 0.3 秒就要烧一次，太花会盖住火柱本身。
func _spawn_flame_hit_mark(pos: Vector3) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var p := pos + Vector3(0.0, 0.95, 0.0)
	Fx.flash(parent, p, Color(1.0, 0.66, 0.28), 0.42, 0.14)
	Fx.sparks(parent, p, Vector3.UP, Color(1.0, 0.74, 0.32), 3, PI, 2.6, 0.12, 0.20)

# ---------------------------------------------------------------- 电塔变异（雷暴 / 过载 / 静电场）

## 雷暴：目标头顶召来乌云，云下自己连劈 3 道（伤害全部走云的节拍，和开火冷却解耦）
func is_tesla_storm() -> bool:
	return kind == Kind.TESLA and mutation == "tesla_storm"


## 过载：一道更粗的雷射线直插目标 + 落点小范围溅射
func is_tesla_overload() -> bool:
	return kind == Kind.TESLA and mutation == "tesla_overload"


## 静电场：没有单发，整片射程就是攻击范围
func is_static_field() -> bool:
	return kind == Kind.TESLA and mutation == "tesla_field"


## 造一发「只用来结算伤害」的子弹：不飞、不进场景树，命中公式 / 暴击 / 处决 / 感电 /
## 减速 / 毒 / 流血全部复用 Bullet 那一套，避免在这里写第二份伤害实现。
## chain 与 splash 必须清零：_deal 不负责链式和溅射，调用方自己决定打谁。
func _damage_pack(is_crit: bool) -> Bullet:
	var b := Bullet.new()
	b.damage = damage
	b.slow = slow
	b.slow_time = TowerData.SLOW_TIME
	b.is_crit = is_crit
	b.src_kind = kind
	b.src_level = level
	b.src_mutation = mutation
	b.chain = 0
	b.splash = 0.0
	return b


## 离 center 最近、且没被 used 记录过的敌人（只看水平距离；隐身的不算）
func _storm_enemy_near(center: Vector3, used: Array, radius: float):
	var best = null
	var best_d := radius * radius
	for e in get_tree().get_nodes_in_group("enemies"):
		if e == null or not is_instance_valid(e) or e.is_hidden() or e.hp <= 0.0:
			continue
		if used.has(e):
			continue
		var p: Vector3 = e.global_position
		var dx := p.x - center.x
		var dz := p.z - center.z
		var dsq := dx * dx + dz * dz
		if dsq > best_d:
			continue
		best_d = dsq
		best = e
	return best


## 一座塔只留一朵云：换目标就整团挪过去（x/z 移动，高度不变）
func _shoot_storm(target, is_crit: bool) -> void:
	if target == null or not is_instance_valid(target):
		return
	_storm_crit = is_crit
	var want := to_local(target.global_position)
	want.y = STORM_Y
	if _storm == null or not is_instance_valid(_storm):
		_build_storm_cloud()
		_storm.position = want
	else:
		_storm.position = Vector3(want.x, _storm.position.y, want.z)
	_storm_base_y = STORM_Y
	_storm_left = STORM_DURATION
	_storm_tick = 0.0
	_storm_next = 0.06
	_storm_hits = 0
	_recoil = 1.0
	Sound.play_tower_attack(kind, -6.0)
	var parent := get_parent()
	# 召唤的那一瞬：云底压下一团紫光，告诉玩家「这片天要打雷了」
	Fx.flash(parent, _storm.global_position + Vector3(0.0, -0.25, 0.0),
			Color(0.72, 0.54, 1.0), 0.65, 0.22)


## 乌云本体：几团压扁的暗紫球 + 云底一颗会脉动的电核。
## 走普通光照材质而不是 unshaded —— 场景整体很亮，纯色平面会像贴纸，有明暗才像云。
func _build_storm_cloud() -> void:
	_storm = Node3D.new()
	_storm.name = "StormCloud"
	add_child(_storm)

	_storm_mat = StandardMaterial3D.new()
	_storm_mat.albedo_color = Color(0.19, 0.15, 0.29)
	_storm_mat.roughness = 1.0
	_storm_mat.emission_enabled = true
	_storm_mat.emission = Color(0.38, 0.18, 0.72)
	_storm_mat.emission_energy_multiplier = 0.40

	# 云团：偏移量手写，避免每次召唤都随机出一种奇怪的形状。
	# 整团压在 1.6 世界单位以内（不到一格）：太大就会变成一坨盖住整条路的紫色球堆。
	# 三团大的撑轮廓、五团小的补边缘，才不会看成「三颗紫葡萄」。
	var puffs := [
		Vector3(-0.55, 0.02, 0.08), Vector3(0.53, 0.06, -0.10),
		Vector3(0.02, 0.20, 0.00),
		Vector3(-0.28, -0.10, 0.30), Vector3(0.32, -0.12, -0.26),
		Vector3(0.00, -0.02, -0.38), Vector3(-0.34, 0.14, -0.24),
		Vector3(0.36, 0.16, 0.24),
	]
	for i in puffs.size():
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.42 if i < 3 else 0.27
		sm.height = sm.radius * 2.0
		sm.radial_segments = 10
		sm.rings = 6
		mi.mesh = sm
		mi.material_override = _storm_mat
		mi.position = puffs[i]
		mi.scale = Vector3(1.28, 0.52, 1.10)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_storm.add_child(mi)

	# 云底电核：小颗品红球，_update_storm 里缩放当「蓄电」
	_storm_core = MeshInstance3D.new()
	var cm := SphereMesh.new()
	cm.radius = 0.16
	cm.height = 0.32
	cm.radial_segments = 8
	cm.rings = 4
	_storm_core.mesh = cm
	var cmat := StandardMaterial3D.new()
	cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cmat.albedo_color = Fx.BOLT_COLOR.lerp(Color.WHITE, 0.35)
	cmat.emission_enabled = true
	cmat.emission = Fx.BOLT_COLOR
	cmat.emission_energy_multiplier = 2.2
	_storm_core.material_override = cmat
	_storm_core.position = Vector3(0.0, -0.24, 0.0)
	_storm_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_storm.add_child(_storm_core)


func _clear_storm() -> void:
	if _storm != null and is_instance_valid(_storm):
		_storm.free()
	_storm = null
	_storm_mat = null
	_storm_core = null
	_storm_left = 0.0
	_storm_hits = 0


## 云的每帧节拍：上下浮动 + 电核脉动 + 到点落雷。
## 被首领压制时只停雷、不没收云（压制一结束接着劈），生命计时也跟着暂停。
func _update_storm(delta: float) -> void:
	if _storm == null or not is_instance_valid(_storm):
		return
	_storm_tick += delta
	_storm.position.y = _storm_base_y + sin(_storm_tick * 2.4) * 0.12
	_storm.rotation.y += delta * 0.18
	if _storm_core != null and is_instance_valid(_storm_core):
		var pulse := 0.85 + 0.20 * sin(_storm_tick * 9.0)
		_storm_core.scale = Vector3(pulse, pulse, pulse)
	if _storm_left <= 0.0:
		_clear_storm()
		return
	if suppress_timer > 0.0:
		return
	_storm_left -= delta
	if _storm_hits < STORM_STRIKES and _storm_tick >= _storm_next:
		_storm_next += STORM_GAP
		_storm_hits += 1
		_storm_strike()
	if _storm_left <= 0.0:
		_clear_storm()


## 一道落雷：云底 → 圈内最近的敌人，再顺着附近 2 个目标各跳一下。
## 每次都重新挑人，主目标中途死掉时云不会对着空气继续劈。
func _storm_strike() -> void:
	if _storm == null or not is_instance_valid(_storm):
		return
	var center := _storm.global_position
	var primary = _storm_enemy_near(center, [], STORM_RADIUS)
	if primary == null:
		return
	var parent := get_parent()
	var pack := _damage_pack(_storm_crit)
	pack._deal(primary, STORM_PRIMARY)

	var from: Vector3 = center + Vector3(0.0, -0.38, 0.0)
	var at: Vector3 = primary.global_position + Vector3(0.0, 0.7, 0.0)
	Fx.bolt(parent, from, at, Fx.BOLT_COLOR, 0.15, 0.19)
	Fx.bolt_burst(parent, at, Fx.BOLT_COLOR, 1.0, 0.15)
	Fx.ring(parent, Vector3(at.x, primary.global_position.y + 0.1, at.z),
			Fx.BOLT_COLOR, 0.9, 0.24)

	var used: Array = [primary]
	var prev := at
	var jumped := 0
	while jumped < STORM_CHAIN_N:
		var nxt = _storm_enemy_near(prev, used, 3.4)
		if nxt == null:
			break
		var np: Vector3 = nxt.global_position + Vector3(0.0, 0.7, 0.0)
		Fx.bolt(parent, prev, np, Fx.BOLT_COLOR, 0.085, 0.15)
		Fx.bolt_burst(parent, np, Fx.BOLT_COLOR, 0.7, 0.12)
		pack._deal(nxt, STORM_CHAIN)
		used.append(nxt)
		prev = np
		jumped += 1
	pack.free()
	Sound.play("explosion", -18.0)


## 过载：主线一道粗雷 + 两侧各一道细雷绞在一起，落点炸一圈。
## 伤害：主目标满额，落点 1.2 范围内其余敌人吃标准溅射衰减。
func _shoot_overload(target, is_crit: bool) -> void:
	if target == null or not is_instance_valid(target):
		return
	var parent := get_parent()
	var muzzle := global_position + Vector3(0.0, muzzle_y, 0.0)
	var at: Vector3 = target.global_position + Vector3(0.0, 0.7, 0.0)
	var dir := at - muzzle
	if dir.length_squared() > 0.0001:
		muzzle += dir.normalized() * 0.30
	# 先用一条实心亮带铺底：只画折线的话，宽电弧的外圈是加色柔光，
	# 叠在亮草地 / 电场上会洗成半透明粉，看不出「这道雷比普通闪电粗一倍」
	Fx.tracer(parent, muzzle, at, Fx.BOLT_COLOR.lerp(Color.WHITE, 0.10),
			0.30, 0.20, 0.62, 0.95)
	Fx.bolt(parent, muzzle, at, Fx.BOLT_COLOR, OVERLOAD_WIDTH, 0.20)
	var side := dir.cross(Vector3.UP)
	if side.length_squared() > 0.0001:
		side = side.normalized() * 0.16
		var thin := Fx.BOLT_COLOR.lerp(Color.WHITE, 0.25)
		Fx.bolt(parent, muzzle + side, at + side * 0.5, thin, 0.09, 0.18)
		Fx.bolt(parent, muzzle - side, at - side * 0.5, thin, 0.09, 0.18)
	Fx.flash(parent, muzzle, Fx.BOLT_COLOR.lerp(Color.WHITE, 0.4), 0.36, 0.12)
	Fx.bolt_burst(parent, at, Fx.BOLT_COLOR, 1.15, 0.18)
	Fx.ring(parent, Vector3(at.x, target.global_position.y + 0.1, at.z),
			Fx.BOLT_COLOR, OVERLOAD_RADIUS, 0.26)

	var pack := _damage_pack(is_crit)
	pack._deal(target)
	var p: Vector3 = target.global_position
	for e in get_tree().get_nodes_in_group("enemies"):
		if e == null or not is_instance_valid(e) or e == target or e.is_hidden():
			continue
		if e.global_position.distance_squared_to(p) > OVERLOAD_RADIUS * OVERLOAD_RADIUS:
			continue
		pack._deal(e, float(TowerData.SPLASH_DMG_COEF))
	pack.free()
	_recoil = 1.0
	Sound.play_tower_attack(kind, -4.0)


## 静电场：没有单发，也不朝目标拉电弧 —— 塔本身不开火，整片射程就是一个持续伤害区。
## 每 1/攻速 秒对圈内所有敌人结算一次 60% 面板伤害（总 DPS 与「拉电弧」版本完全一致），
## 只在被电到的敌人身上补一小簇电花，电花数量封顶，怪多的时候不会把屏幕糊满。
func _update_static_field(delta: float) -> void:
	if _field_mi == null or not is_instance_valid(_field_mi):
		return
	var live := suppress_timer <= 0.0
	_field_mi.visible = live
	if not live:
		return

	_field_tick += delta
	var interval := shot_interval()
	if _field_tick < interval:
		return
	_field_tick -= interval

	var is_crit: bool = randf() < float(GameState.buffs["crit"]) + crit_bonus
	var pack := _damage_pack(is_crit)
	var hit: Array = []
	for e in get_tree().get_nodes_in_group("enemies"):
		if e == null or not is_instance_valid(e) or e.is_hidden() or e.hp <= 0.0:
			continue
		if not _in_range(e):
			continue
		pack._deal(e, FIELD_COEF)
		hit.append(e)
	pack.free()
	if hit.is_empty():
		return

	# 电场自己就是攻击：塔不再朝目标拉电弧（那样看起来又变回「一发一发打出去」了），
	# 只在被电到的敌人身上补一小簇电花，告诉玩家伤害确实在结算。
	# 伤害总量不变：仍然是每隔 1/攻速 对圈内所有敌人结算一次 FIELD_COEF 倍伤害。
	var parent := get_parent()
	var shown := mini(hit.size(), FIELD_VFX_MAX)
	for i in shown:
		var e = hit[i]
		var at: Vector3 = e.global_position + Vector3(0.0, 0.7, 0.0)
		Fx.bolt_burst(parent, at, Fx.BOLT_COLOR, 0.7, 0.16)


## 电场地面罩：每次重建塔身都按当前 range_v 重铺（和射程圈同一个尺寸），
## 走法参照 _rebuild_fog —— 升级 / 变异 / 卡牌改射程后不会和圈脱节。
func _rebuild_field() -> void:
	if _field_mi != null and is_instance_valid(_field_mi):
		_field_mi.free()
	_field_mi = null
	_field_mat = null
	_field_tick = 0.0
	if not is_static_field():
		return

	var pm := PlaneMesh.new()
	pm.size = Vector2(range_v * 2.0, range_v * 2.0)
	_field_mi = MeshInstance3D.new()
	_field_mi.name = "StaticField"
	_field_mi.mesh = pm
	_field_mat = ShaderMaterial.new()
	_field_mat.shader = _field_shader()
	# 电场用变异色（浅蓝），和品红闪电分开：一片蓝电里劈品红的雷，两种效果才不会糊成一团
	var md := mutation_def()
	if md.has("tint"):
		# 变异色偏白，直接当电场色会变成一滩白雾；往电蓝压一档才读得出「电场」
		var fc: Color = (md["tint"] as Color).lerp(Color(0.30, 0.58, 1.0), 0.55)
		_field_mat.set_shader_parameter("field_col", fc)
	_field_mi.material_override = _field_mat
	# 抬到 0.16：高于土路路面（0.09），电场才不会被路切成两半
	_field_mi.position.y = 0.16
	_field_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_field_mi)


## 电场 shader 编译一次就缓存：每座静电场塔各编一份太浪费
static var _field_shader_cache: Shader


func _field_shader() -> Shader:
	if _field_shader_cache == null:
		_field_shader_cache = Shader.new()
		_field_shader_cache.code = "\n".join(PackedStringArray(FIELD_SHADER))
	return _field_shader_cache

# ---------------------------------------------------------------- 瞄准

## 这座塔的顶部武器是否会转向目标
func can_aim() -> bool:
	return kind in AIMING


## 顶部武器转向当前目标。每 AIM_REFRESH 秒重挑一次目标（不必每帧扫全场敌人），
## 角度用 lerp_angle 平滑插值，不会瞬移；没目标时保持上一次朝向，看起来像在警戒。
func _update_aim(delta: float) -> void:
	if _turret == null or not is_instance_valid(_turret):
		return
	# 喷火中：方向和长度都已锁死，龙也得钉在原地不动。
	# 否则目标中途死掉时龙会转身去找下一个，而火柱还朝着老方向 —— 看起来像火从龙侧面漏出去。
	if is_flame() and _fj_left > 0.0:
		return
	_aim_timer -= delta
	if _aim_timer <= 0.0:
		_aim_timer = AIM_REFRESH
		_aim_target = _find_target()
	if _aim_target != null and not is_instance_valid(_aim_target):
		_aim_target = null
	if _aim_target == null:
		return
	var d: Vector3 = _aim_target.global_position - global_position
	if d.x * d.x + d.z * d.z < 0.0001:
		return
	var want := atan2(d.x, d.z)          # 模型正面朝 +Z，所以是 atan2(x, z)
	_turret_yaw = lerp_angle(_turret_yaw, want, clampf(delta * AIM_TURN, 0.0, 1.0))
	_turret.rotation.y = _turret_yaw

# ---------------------------------------------------------------- 数值

func recalc_and_rebuild() -> void:
	_recalc()
	_build_body()


func _recalc() -> void:
	var d: Dictionary = DATA[kind]
	var lv := level - 1
	var tdmg: Dictionary = GameState.buffs.get("tower_dmg", {})
	var kind_bonus := float(tdmg.get(kind, 0.0))
	damage = float(d["dmg"]) * (1.0 + TowerData.LV_DMG_GROWTH * lv) * float(GameState.buffs["damage"]) * (1.0 + kind_bonus)
	range_v = float(d["range"]) * (1.0 + TowerData.LV_RANGE_GROWTH * lv) * float(GameState.buffs["range"])
	fire_rate = float(d["rate"]) * (1.0 + TowerData.LV_RATE_GROWTH * lv) * float(GameState.buffs["rate"])
	splash = float(d["splash"]) * float(GameState.buffs["splash"])
	slow = float(d["slow"]) * (1.0 + TowerData.LV_SLOW_GROWTH * lv) * float(GameState.buffs["slow"])
	chain = int(d.get("chain", 0))
	dot = float(d.get("dot", 0.0)) * float(GameState.buffs["damage"])
	# 毒瓶塔的 dot 是毒池每秒伤害、喷火塔的 dot 是灼烧每秒伤害：两者都跟着等级长，
	# 但只吃「伤害成长」（不吃攻速成长 —— 灼烧/毒池不是一箭一箭打出去的）。
	# 喷火塔的直伤吃伤害×攻速（L3 ×3.22），灼烧只吃伤害（L3 ×2.44）；如果灼烧留在 Lv1 数值，
	# 满级喷火塔的总 DPS 只有箭塔的 69%，升级几乎只买到直伤那一半。
	# 塔专属倍率（buffs["tower_dmg"]，如「淬毒工坊」）只加毒伤：毒瓶塔的毒伤就是 dot，
	# 只乘 damage 会让这张卡对毒池完全无效，所以毒瓶塔额外乘 kind_bonus。
	if kind == Kind.POISON:
		dot *= (1.0 + TowerData.LV_DMG_GROWTH * lv) * (1.0 + kind_bonus)
	elif kind == Kind.FLAME:
		dot *= (1.0 + TowerData.LV_DMG_GROWTH * lv)
	crit_bonus = 0.0

	# 经济塔的收入同样跟着等级长（但成长率单独写，见 TowerData.MINER_*）。
	# 其它塔的 mine/bounty 是 0，这里算出来就是 0，不会影响它们。
	mine_gold = int(round(float(d.get("mine", 0.0)) * (1.0 + TowerData.MINER_LV_GROWTH * lv)))
	bounty_gold = int(round(float(d.get("bounty", 0.0)) * (1.0 + TowerData.MINER_BOUNTY_GROWTH * lv)))

	# 变异：在基础数值结算完之后再乘/加一层，保证卡牌 buff 和变异能叠加
	var suffix := ""
	if mutation != "":
		var m := mutation_def()
		if not m.is_empty():
			var mods: Dictionary = m["mods"]
			damage *= float(mods.get("dmg_mul", 1.0))
			fire_rate *= float(mods.get("rate_mul", 1.0))
			range_v *= float(mods.get("range_mul", 1.0))
			splash += float(mods.get("splash_add", 0.0))
			# 减速有两种写法：slow_add 是加值（普通变异），slow_set 是定死（霜环那种光环塔 ——
			# 它没有冰弹了，减速完全来自冰雾，不该再叠基础塔的 0.22）
			var slow_set := float(mods.get("slow_set", -1.0))
			if slow_set >= 0.0:
				slow = slow_set * float(GameState.buffs["slow"])
			else:
				slow = maxf(0.0, slow + float(mods.get("slow_add", 0.0)))
			chain = maxi(0, chain + int(mods.get("chain_add", 0)))
			dot *= float(mods.get("dot_mul", 1.0))
			crit_bonus = float(mods.get("crit_add", 0.0))
			# 经济塔的两条变异线：直接把收入乘上去（对其它塔没有意义，值为 1.0）
			mine_gold = int(round(float(mine_gold) * float(mods.get("mine_mul", 1.0))))
			bounty_gold = int(round(float(bounty_gold) * float(mods.get("bounty_mul", 1.0))))
			suffix = "·" + str(m.get("name", ""))
	name = "%s%s_L%d" % [d["name"], suffix, level]


func level_up() -> void:
	if level >= MAX_LEVEL:
		return
	level += 1
	recalc_and_rebuild()


## 花金币直接升一级的造价；已满级返回 -1。
## 造价 = 建塔成本 × UPGRADE_COST_COEF × 当前等级，等级越高越贵。
func upgrade_cost() -> int:
	if level >= MAX_LEVEL:
		return -1
	return int(round(float(DATA[kind]["cost"]) * TowerData.UPGRADE_COST_COEF * float(level)))


## 该类型塔可选的 3 个变异方向
static func mutations_for(k: int) -> Array:
	return TowerData.MUTATIONS.get(k, [])


## 当前变异的数据（未变异返回空字典）
func mutation_def() -> Dictionary:
	if mutation == "":
		return {}
	for m in mutations_for(kind):
		if str(m["id"]) == mutation:
			return m
	return {}


## 满级且还没变异 —— 浮窗会把「升级」按钮换成「变异」入口
func can_mutate() -> bool:
	return level >= MAX_LEVEL and mutation == ""


## 变异要花的钱（造价的固定比例）；不能变异时返回 -1
func mutation_cost() -> int:
	if not can_mutate():
		return -1
	return int(round(float(DATA[kind]["cost"]) * TowerData.MUTATION_COST_COEF))


## 变异一次定终身：选了就不能改
func apply_mutation(id: String) -> void:
	if id == "" or mutation != "":
		return
	mutation = id
	recalc_and_rebuild()

# ---------------------------------------------------------------- 经济塔（矿工塔）

## 采矿节拍：每 TowerData.MINER_TICK 秒结算一次，和开火冷却完全无关 ——
## 输出再低、被火墙挡住、被首领压制，矿照样在挖（经济塔的收入不该被战斗状态打断）。
## 但只在**开波期间**结算：波间休整是玩家自己控制时长的，不设这道闸就能靠挂机刷钱。
func _update_mine(delta: float) -> void:
	if kind != Kind.MINER:
		return
	if not GameState.wave_active:
		return
	_mine_timer += delta
	var tick := float(TowerData.MINER_TICK)
	if _mine_timer < tick:
		return
	# 用减法保留溢出，掉帧时也不会把整跳金币吞掉
	_mine_timer -= tick
	if mine_gold <= 0:
		return
	GameState.add_gold(mine_gold)
	earned_total += mine_gold
	_mine_fx()


## 采矿到账的表现：矿石从矿洞口（塔身前下方）冒一下金光 + 飘「+N 金」。
## 不能飘在塔顶 —— 塔顶是绞盘，金币从那儿出来看着像天上掉的。
func _mine_fx() -> void:
	var parent := get_parent()
	if parent == null:
		return
	var pos := global_position + Vector3(0.0, 0.85, 0.5)
	Fx.flash(parent, pos, Color(1.0, 0.82, 0.32), 0.46, 0.20)
	Fx.sparks(parent, pos, Vector3.UP, Color(1.0, 0.86, 0.40), 8, 0.55, 3.2, 0.15, 0.30)
	Fx.damage_number(parent, pos + Vector3(0.0, 0.45, 0.0), "+%d 金" % mine_gold,
		Color(1.0, 0.88, 0.42), false)
	Sound.play("coin", -11.0)


## 矿工塔自己打死的敌人：额外补一份赏金（普通击杀奖励已经在 Enemy._die 里发过了）。
## 由 Bullet 在 take_damage 返回「这一下打死了」时调用，所以是精确的「谁补的刀谁拿赏金」，
## 溅射 / 毒池 / 灼烧这些没有子弹归属的伤害不会白送赏金。
func on_kill_bounty(e) -> void:
	if kind != Kind.MINER or bounty_gold <= 0:
		return
	GameState.add_gold(bounty_gold)
	earned_total += bounty_gold
	var parent := get_parent()
	if parent == null:
		return
	var pos := global_position + Vector3(0.0, muzzle_y * 0.7, 0.4)
	if e != null and is_instance_valid(e):
		pos = e.global_position + Vector3(0.0, 0.9, 0.0)
	Fx.flash(parent, pos, Color(1.0, 0.80, 0.30), 0.34, 0.16)
	Fx.sparks(parent, pos, Vector3.UP, Color(1.0, 0.85, 0.35), 5, 0.55, 2.8, 0.12, 0.26)
	Fx.damage_number(parent, pos, "+%d 金" % bounty_gold, Color(1.0, 0.88, 0.42), false)
	Sound.play("coin", -13.0)

# ---------------------------------------------------------------- 战斗

## 炎岩巨魔的岩石封锁：巨岩从地里顶出，把这座塔裹住，期间整座哑火。
func apply_rock_seal(duration: float) -> void:
	if duration <= 0.0:
		return
	_rock_seal_timer = maxf(_rock_seal_timer, duration)
	if _rock_seal_root == null or not is_instance_valid(_rock_seal_root):
		_build_rock_seal()
	_stop_attacks_for_seal()


func is_rock_sealed() -> bool:
	return _rock_seal_timer > 0.0


func clear_rock_seal() -> void:
	_rock_seal_timer = 0.0
	if _rock_seal_root != null and is_instance_valid(_rock_seal_root):
		_rock_seal_root.queue_free()
		_rock_seal_root = null


## 程序化岩块：几块深褐玄武岩加熔岩裂缝围住塔身，不用外部模型 / 贴图。
func _build_rock_seal() -> void:
	var root := Node3D.new()
	root.name = "RockSeal"
	var rock_mat := StandardMaterial3D.new()
	rock_mat.albedo_color = Color(0.22, 0.16, 0.14)
	rock_mat.roughness = 0.92
	var crack_mat := StandardMaterial3D.new()
	crack_mat.albedo_color = Color(0.95, 0.30, 0.06)
	crack_mat.emission_enabled = true
	crack_mat.emission = Color(1.0, 0.36, 0.08)
	crack_mat.emission_energy_multiplier = 1.4
	var specs := [
		[Vector3(0.0, 0.75, 0.0), Vector3(1.55, 1.45, 1.55), 0.2],
		[Vector3(0.85, 1.35, 0.35), Vector3(0.95, 1.25, 0.85), 0.7],
		[Vector3(-0.85, 1.15, -0.30), Vector3(0.90, 1.10, 0.90), -0.5],
		[Vector3(0.20, 1.65, -0.75), Vector3(0.80, 1.05, 0.75), 0.4],
	]
	for sp in specs:
		var pos: Vector3 = sp[0]
		var sz: Vector3 = sp[1]
		var rot: float = sp[2]
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = sz
		mi.mesh = bm
		mi.material_override = rock_mat
		mi.position = pos
		mi.rotation = Vector3(0.12 * rot, rot, 0.15 * rot)
		root.add_child(mi)
	# 熔岩裂缝：缠在石块外圈的细棱柱，让「被封住」一眼可辨
	for i in 4:
		var a := TAU * float(i) / 4.0 + 0.35
		var crack := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.055
		cm.bottom_radius = 0.085
		cm.height = 1.35
		crack.mesh = cm
		crack.material_override = crack_mat
		crack.position = Vector3(cos(a) * 0.95, 1.20, sin(a) * 0.95)
		crack.rotation.z = 0.22 * (1.0 if i % 2 == 0 else -1.0)
		crack.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(crack)
	add_child(root)
	_rock_seal_root = root


## 被封锁时收掉一切正在进行的攻击；冷却与瞄准不动，岩块碎了就能接着打。
func _stop_attacks_for_seal() -> void:
	if _beam != null and is_instance_valid(_beam):
		_beam.stop()
		_beam_target = null
		_beam_tick = 0.0
	if _fj != null and is_instance_valid(_fj):
		_fj.stop()
	if _fj_left > 0.0:
		_end_flame_spray()
	_clear_storm()
	if _field_mi != null and is_instance_valid(_field_mi):
		_field_mi.visible = false
		_field_tick = 0.0
	if _fog != null and is_instance_valid(_fog):
		_fog.visible = false


func _find_target():
	var best = null
	var best_score := -INF
	var range_sq := range_v * range_v
	for e in get_tree().get_nodes_in_group("enemies"):
		if e == null or not is_instance_valid(e):
			continue
		if e.is_hidden():
			continue
		var p: Vector3 = e.global_position
		var dx := p.x - global_position.x
		var dz := p.z - global_position.z
		var dsq := dx * dx + dz * dz
		# 熔心之主眩晕显形时（is_global_target）所有塔无视射程都能锁定它
		var global_target: bool = e.has_method("is_global_target") and e.is_global_target()
		if dsq > range_sq and not global_target:
			continue
		var score := _target_score(e, dsq)
		if score > best_score:
			best_score = score
			best = e
	return best


func _target_score(e, dsq: float) -> float:
	# 眩晕中的熔心之主永远最优先：能量爆发窗口就是给所有塔集火它用的
	if e.has_method("is_global_target") and e.is_global_target():
		return 1.0e9
	match priority:
		Priority.FRONT:
			return float(e.progress)
		Priority.STRONG:
			return float(e.hp)
		Priority.WEAK:
			return -float(e.hp)
		Priority.CLOSE:
			return -dsq
	return float(e.progress)


func cycle_priority() -> void:
	priority = (priority + 1) % 4


func priority_name() -> String:
	return PRIORITY_NAMES[priority]


func _shoot(target) -> void:
	var is_crit: bool = randf() < float(GameState.buffs["crit"]) + crit_bonus
	# 雷暴：这一发不是子弹，而是召来一朵乌云；伤害全部由云的落雷结算
	if is_tesla_storm():
		_shoot_storm(target, is_crit)
		return
	# 过载：也不是子弹，而是一道更粗的雷射线
	if is_tesla_overload():
		_shoot_overload(target, is_crit)
		return
	var muzzle := global_position + Vector3(0.0, muzzle_y, 0.0)
	var b := Bullet.new()
	b.name = "Bullet"
	get_parent().add_child(b)
	b.global_position = muzzle
	b.configure(target, damage, splash, slow, TowerData.SLOW_TIME, is_crit, float(DATA[kind]["bullet"]), chain, dot, kind, level, mutation, self)
	_recoil = 1.0
	Sound.play_tower_attack(kind)
	# 开火表现按塔分派：箭塔是四层「弩臂弹弦」，喷火塔在枪口补一记点火光，
	# 闪电塔是枪口一小团品红电光（电弧本体由 Bullet 沿路径劈出去），
	# 其余（炮塔 / 毒瓶 / 弩车）仍用原来那颗暖白小球。
	# 注意：毒瓶塔必须落进 else，别被下面的 else-if 漏掉。
	if kind == Kind.ARROW:
		_spawn_arrow_shot_fx(muzzle, target, is_crit)
	elif kind == Kind.FLAME:
		var col := Color(1.0, 0.62, 0.26)
		var md := mutation_def()
		if md.has("tint"):
			col = col.lerp(md["tint"] as Color, 0.45)
		Fx.flash(get_parent(), muzzle, col, 0.34, 0.12)
	elif kind == Kind.TESLA:
		Fx.flash(get_parent(), muzzle, Fx.BOLT_COLOR.lerp(Color.WHITE, 0.30), 0.28, 0.10)
	elif kind == Kind.MINER:
		# 矿工塔扔的是矿石：枪口一记金色爆闪（和命中时的金火星对得上）
		Fx.flash(get_parent(), muzzle, Color(1.0, 0.84, 0.36), 0.30, 0.10)
	else:
		Fx.flash(get_parent(), muzzle, Color(1.0, 0.9, 0.5), 0.22, 0.08)


## 箭塔开火的表现：弩臂弹弦 —— 枪口一记爆闪 + 离弦碎屑 + 一道横着的弩弦 + 顺着箭飞出去的方向划一道箭轨。
##
## 改造前这里和炮塔/喷火塔共用同一颗黄色小球，看不出「射的是箭」；
## 而光有 0.07 秒的小白点其实也看不出来（箭塔 1.45 发/秒，一眨眼就过去了），
## 所以这里叠了四层，让「开火」这件事在一整段动画里都读得出来。
##
## 箭轨只拉 1.5~2.3 格：箭本身是以 26 单位/秒飞出去的一张方片，曳光再长就会盖住箭、
## 变成两道光在飞。它只是「离弦」那一瞬的残影；飞行中的连续拖尾由 Bullet 自己负责。
##
## 起点要沿射击方向往前挪一点、再略微抬高：出弹点即使抬到塔顶附近，模型也还有一小截塔尖，
## 特效从塔内部开始就有一半被屋顶吃掉（实测只剩一道白线斜插在屋顶上）。
func _spawn_arrow_shot_fx(muzzle: Vector3, target, is_crit: bool) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var dir := Vector3(0.0, 0.0, 1.0)
	if is_instance_valid(target):
		var d: Vector3 = target.global_position + Vector3(0.0, 0.7, 0.0) - muzzle
		if d.length_squared() > 0.0001:
			dir = d.normalized()

	# 等级 + 暴击一起放大：满级、暴击的那一发要「一眼看出更狠」
	var boost := (1.5 if is_crit else 1.0) * (1.0 + 0.10 * float(level - 1))
	var col := _arrow_fx_color()
	var start := muzzle + dir * 0.34 + Vector3(0.0, 0.14, 0.0)

	# 1) 枪口爆闪：比原来大一倍、持续时间翻倍
	Fx.flash(parent, start, col, 0.30 * boost, 0.13)

	# 2) 离弦碎屑：少量火星顺着箭飞走的方向喷出去，强化「这一下是射出去的」
	Fx.sparks(parent, start, dir, col, int(3 + (2 if is_crit else 0)), 0.40,
			6.0 * boost, 0.11 * boost, 0.17)

	# 3) 弩弦：横在枪口、垂直于射击方向的一道短线 —— 弓弦弹回的那一瞬
	var perp := dir.cross(Vector3.UP)
	if perp.length_squared() > 0.0001:
		perp = perp.normalized() * 0.42 * boost
		Fx.tracer(parent, start - perp, start + perp, col, 0.05, 0.09, 0.0, 0.75)

	# 4) 箭轨：内芯最亮、外圈柔光，顺着箭的方向划出去
	Fx.tracer(parent, start, start + dir * 1.55 * boost, Color(1.0, 0.98, 0.92),
			0.085 * boost, 0.15, 0.30 * boost, 0.95)


## 箭塔特效的主色：默认暖白；选了变异就掺入变异色，和塔身光环对得上
func _arrow_fx_color() -> Color:
	var base := Color(1.0, 0.94, 0.74)
	var md := mutation_def()
	if md.has("tint"):
		base = base.lerp(md["tint"] as Color, 0.55)
	return base

# ---------------------------------------------------------------- 持续射线（冰塔）

## 射线塔的规则（目前只有冰塔）：外观是连续锁定的，但**伤害节奏完全沿用原来的攻速** ——
## 每 1/攻速 秒打出一发满额伤害，而不是把伤害摊平成「每秒多少」。
## 所以单发数值、射速、暴击、升级收益都和改造前一模一样，变的只有「子弹飞过去」那段过程。

## 冰塔命中特效的序列帧数量：res://textures/fx_ice_0.png、fx_ice_1.png …（缺帧自动跳过）
const ICE_FX_FRAMES := 2

## 变异「碎冰」击杀特效的序列帧数量：res://textures/fx_iceburst_0.png … fx_iceburst_5.png
const ICE_BURST_FX_FRAMES := 6

## 光环塔（变异「霜环」）刷减速的间隔：没必要每帧遍历全场敌人
const AURA_TICK := 0.2

## 这座塔是不是「持续射线」型：外观上锁定目标一直照射，但伤害仍按原攻速一发一发结算。
## 由 TowerData 里的 "beam": true 决定，以后加别的射线塔只改数据，不用动逻辑。
func is_beam() -> bool:
	return bool(DATA[kind].get("beam", false))


## 这座塔是不是「只减速、不攻击」的光环塔（变异「霜环」）。
## 由变异数据里的 "aura": true 决定 —— 它同时也是 is_beam() 的塔，所以判断要先看这一条。
func is_aura() -> bool:
	return bool(mutation_def().get("aura", false))


## 光环塔的每帧更新：射程内的敌人一直挂着减速，自己不打任何伤害。
## 冰雾本体是 FrostFog 节点，挂载见 _build_body()。
func _update_aura(delta: float) -> void:
	# 没有任何攻击方式：射线必须彻底关掉（霜环是从射线塔变异来的，别留一条残线）
	if _beam != null and is_instance_valid(_beam):
		_beam.stop()

	# 被首领脉冲压制：雾暂时熄灭，玩家一眼就能看出这座塔被「熄火」了
	var live := suppress_timer <= 0.0
	if _fog != null and is_instance_valid(_fog):
		_fog.visible = live
	if not live:
		return

	_fog_tick -= delta
	if _fog_tick > 0.0:
		return
	_fog_tick = AURA_TICK
	var fx_parent := get_parent()
	for e in get_tree().get_nodes_in_group("enemies"):
		if e == null or not is_instance_valid(e) or e.is_hidden():
			continue
		if not _in_range(e):
			continue
		# 只挂减速：毒 / 流血这些「弹药词条」本质上属于攻击，不造成伤害的塔不触发
		e.apply_slow(slow, TowerData.SLOW_TIME)
		# 冰雾拖尾：罩在雾里的敌人脚下不断留下霜迹，每 AURA_TICK 落一摊，
		# 靠敌人自己往前走把相邻的霜迹拉成一串（飞行怪不落地，跳过）
		if not e.flying and fx_parent != null:
			Fx.frost_puff(fx_parent, e.global_position, 1.4)


## 两发之间的间隔（秒）：直接用原来的攻速（1/攻速），改造前是多少现在就还是多少。
## 被雪人王的雪球砸中时攻速按 (1 - atk_slow) 打折 —— 乘在「面板攻速」上而不是改 fire_rate，
## 这样 debuff 结束时自动恢复，也不会污染升级 / 变异算出来的数值。
func shot_interval() -> float:
	return 1.0 / maxf(fire_rate * (1.0 - atk_slow), 0.05)


## 持续射线的每帧更新：挑目标 → 画射线 → 到点就打出一发（伤害本身不走「每秒摊平」）。
## 目标死亡 / 走出射程 / 进入隐身都会自动换下一个；被首领压制时整条射线断掉。
func _update_beam(delta: float) -> void:
	if _beam == null or not is_instance_valid(_beam):
		return

	_beam_scan -= delta
	var tgt = _beam_target
	# hp <= 0 也要立刻换人：死亡动画会拖 0.2 秒，不然射线会对着尸体再烧一会儿
	if tgt != null and (not is_instance_valid(tgt) or tgt.is_hidden()
			or tgt.hp <= 0.0 or not _in_range(tgt)):
		tgt = null
	if tgt == null and _beam_scan <= 0.0:
		_beam_scan = AIM_REFRESH
		tgt = _find_target()
	var had := _beam_target != null
	_beam_target = tgt

	if tgt == null or suppress_timer > 0.0:
		_beam.stop()
		_beam_tick = 0.0
		return

	var muzzle := global_position + Vector3(0.0, muzzle_y, 0.0)
	var tip: Vector3 = tgt.global_position + Vector3(0.0, 0.7, 0.0)
	# 起点朝目标方向挪一点：射线看起来才是从冰晶尖端射出去的，而不是从塔心穿出来
	var flat := tip - muzzle
	flat.y = 0.0
	if flat.length() > 0.01:
		muzzle += flat.normalized() * 0.24
	if not had:
		# 刚锁上目标：和原来「冷却归零时立刻开一枪」一样，第一发马上打出去
		Sound.play_tower_attack(kind, -14.0)
		_beam_tick = shot_interval()
	_beam.fire(muzzle, tip, delta)

	_beam_tick += delta
	var interval := shot_interval()
	if _beam_tick < interval:
		return
	# 用减法而不是清零：掉帧时也不会把射速吃掉，长期 DPS 和配置一致
	_beam_tick -= interval
	_beam_apply(tgt)


## 打出一发：单发伤害 = 面板上的 damage（暴击 ×2），规则和子弹命中完全一致
## （溅射衰减、护甲、易伤、处决协议都在 take_damage 里）。
func _beam_apply(tgt) -> void:
	var crit: bool = randf() < float(GameState.buffs["crit"]) + crit_bonus
	var dmg: float = damage * (2.0 if crit else 1.0)
	var pos: Vector3 = tgt.global_position
	for e in get_tree().get_nodes_in_group("enemies"):
		if e == null or not is_instance_valid(e) or e.is_hidden():
			continue
		var coef := 1.0
		if e != tgt:
			if splash <= 0.0 or e.global_position.distance_squared_to(pos) > splash * splash:
				continue
			coef = float(TowerData.SPLASH_DMG_COEF)
		# 冰系伤害传 element = "ice"：霜语者的冰甲只吃火，冰打上去要按护甲规则处理
		var killed: bool = e.take_damage(dmg * coef, crit, true, "ice")
		# 每次命中都刷一次减速时长：只要敌人还在射线里，就一直是冻住的
		Bullet.apply_on_hit_status(e, slow, TowerData.SLOW_TIME)
		# 变异「碎冰」：被这道射线直接打死的主目标，在倒下的地方炸开一团冰爆。
		# 只认主目标 —— 溅射一次打中一群时，一人一团会把屏幕糊满。
		if killed and e == tgt and mutation == "frost_shard":
			_spawn_ice_burst(pos)

	_spawn_ice_hit(pos)


## 冰冻射线打中敌人时的特效：冰块炸开的序列帧（res://textures/fx_ice_0…1）。
## 只放在主目标身上 —— 溅射圈里的其他人由射线本身提示，一人一团会把屏幕糊满。
## 没放贴图时回退成程序化的冰蓝闪光 + 小冲击环，工程照样能跑。
func _spawn_ice_hit(pos: Vector3) -> void:
	var parent := get_parent()
	if parent == null:
		return
	# 抬到敌人胸口高度再往镜头方向推：这张素材的冰渣全挤在画布下半部，
	# 原来挂在 pos + 0.45 时，下半截被敌人身体挡住、最底下还压到路面（0.86）以下，
	# 剩下能看见的只有顶部那颗几像素的小冰晶 —— 看起来就像「特效没出」。
	var p := pos + Vector3(0.0, 0.85, 0.0)
	p += _cam_dir() * 0.55
	# 素材本身接近纯白，白对白一片糊：贴图乘一层更深的冰蓝，再补一颗亮芯闪光。
	# 尺寸 / 时长都比普通命中特效更大更长 —— 射线每发都要「打得响」。
	if Fx.burst_seq(parent, p, "fx_ice", ICE_FX_FRAMES, 3.4, 0.45, 0.16,
			Color(0.80, 0.96, 1.0), Color(0.55, 0.86, 1.0)):
		Fx.flash(parent, p, Color(0.85, 0.97, 1.0), 0.70, 0.18)
		return
	Fx.flash(parent, p, Color(0.62, 0.90, 1.0), 0.6, 0.18)
	Fx.ring(parent, pos + Vector3(0.0, 0.2, 0.0), Color(0.55, 0.85, 1.0), 0.7, 0.22)


## 变异「碎冰」击杀特效：敌人倒下的地方炸开一大团冰爆（res://textures/fx_iceburst_0…5）。
## 比射线命中的碎冰大一号、慢一档 —— 「打中」和「打死了」在视觉上要能一眼分开。
## 素材本身偏白，贴图乘一层更深的冰蓝压出颜色，再补一颗亮芯 + 一圈贴地冲击环。
## 没放贴图时回退成程序化的冰蓝闪光 + 冲击环，工程照样能跑。
func _spawn_ice_burst(pos: Vector3) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var p := pos + Vector3(0.0, 0.85, 0.0)
	if Fx.burst_seq(parent, p, "fx_iceburst", ICE_BURST_FX_FRAMES, 4.6, 0.62, 0.20,
			Color(0.80, 0.96, 1.0), Color(0.58, 0.88, 1.0)):
		Fx.flash(parent, p, Color(0.88, 0.98, 1.0), 0.95, 0.24)
		Fx.ring(parent, pos + Vector3(0.0, 0.2, 0.0), Color(0.62, 0.92, 1.0), 1.1, 0.34)
		return
	Fx.flash(parent, p, Color(0.62, 0.92, 1.0), 0.9, 0.26)
	Fx.ring(parent, pos + Vector3(0.0, 0.2, 0.0), Color(0.55, 0.88, 1.0), 1.1, 0.32)


## 「由场景指向相机」的单位向量：特效往这个方向偏一点就不会被目标身体挡住
func _cam_dir() -> Vector3:
	if not is_inside_tree():
		return Vector3.ZERO
	var vp := get_viewport()
	if vp == null:
		return Vector3.ZERO
	var cam := vp.get_camera_3d()
	if cam == null:
		return Vector3.ZERO
	# 相机看 -Z，所以 basis.z 就是朝向相机的那一侧
	return cam.global_transform.basis.z.normalized()


## 目标是否还在射程内（只算水平距离，和 _find_target 的口径一致）
## 例外：眩晕显形的熔心之主（is_global_target）无视射程，所有塔都能打到它
func _in_range(e) -> bool:
	if e == null or not is_instance_valid(e):
		return false
	if e.has_method("is_global_target") and e.is_global_target():
		return true
	var p: Vector3 = e.global_position
	var dx := p.x - global_position.x
	var dz := p.z - global_position.z
	return dx * dx + dz * dz <= range_v * range_v


## 跟着等级 / 变异同步射线的粗细和颜色：升级后冰晶变大，射线也该更粗；
## 选了变异就用变异色调（霜环淡蓝、碎冰亮白、寒潮深蓝），和脚下的光环对得上。
func _sync_beam_look() -> void:
	if not is_beam() or _beam == null or not is_instance_valid(_beam):
		return
	var glow := Color(0.34, 0.78, 1.0)
	var core := Color(0.90, 0.99, 1.0)
	var md := mutation_def()
	if md.has("tint"):
		glow = md["tint"]
	_beam.set_colors(core, glow)
	_beam.set_width_mul(1.0 + 0.10 * float(level - 1))


# ---------------------------------------------------------------- 外观

func _build_base() -> void:
	_base = ModelLib.instance("tower-round-base")
	_base.name = "Base"
	_base.scale = Vector3(ModelLib.SCALE, ModelLib.SCALE, ModelLib.SCALE)
	add_child(_base)

	_ring = MeshInstance3D.new()
	_ring.name = "RangeRing"
	var rm := CylinderMesh.new()
	rm.top_radius = 1.0
	rm.bottom_radius = 1.0
	rm.height = 0.02
	rm.radial_segments = 48
	_ring.mesh = rm
	var rmat := StandardMaterial3D.new()
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.albedo_color = Color(0.40, 0.85, 1.0, 0.16)
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ring.material_override = rmat
	# 抬到 0.12：高于土路路面（路面顶在 SURFACE_Y + 0.09），射程圈才不会被路盖住
	_ring.position.y = 0.12
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.visible = false
	add_child(_ring)

	# 外圈描边：只靠半透明圆盘很难看清边界，加一圈亮边
	_ring_edge = MeshInstance3D.new()
	_ring_edge.name = "RangeRingEdge"
	var tm := TorusMesh.new()
	tm.inner_radius = 0.98
	tm.outer_radius = 1.0
	tm.rings = 56
	tm.ring_segments = 6
	_ring_edge.mesh = tm
	var emat := StandardMaterial3D.new()
	emat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	emat.albedo_color = Color(0.45, 0.92, 1.0, 0.85)
	emat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	emat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ring_edge.material_override = emat
	_ring_edge.position.y = 0.13
	_ring_edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring_edge.visible = false
	add_child(_ring_edge)

	# 压制提示圈：被大首领脉冲打中时脚下亮紫圈，告诉玩家「这座塔只是熄火了，没被拆」
	_suppress_ring = MeshInstance3D.new()
	_suppress_ring.name = "SuppressRing"
	var sm := TorusMesh.new()
	sm.inner_radius = 0.86
	sm.outer_radius = 1.04
	sm.rings = 32
	sm.ring_segments = 6
	_suppress_ring.mesh = sm
	var smat := StandardMaterial3D.new()
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.albedo_color = Color(0.62, 0.38, 1.0, 0.95)
	smat.emission_enabled = true
	smat.emission = Color(0.55, 0.30, 1.0)
	smat.emission_energy_multiplier = 1.4
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_suppress_ring.material_override = smat
	_suppress_ring.position.y = 0.14
	_suppress_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_suppress_ring.visible = false
	add_child(_suppress_ring)

	# 雪球提示圈：比压制圈小一号、抬得更高，两种 debuff 同时在场时不会叠成一圈
	_snow_ring = MeshInstance3D.new()
	_snow_ring.name = "SnowRing"
	var nm := TorusMesh.new()
	nm.inner_radius = 0.70
	nm.outer_radius = 0.84
	nm.rings = 32
	nm.ring_segments = 6
	_snow_ring.mesh = nm
	var nmat := StandardMaterial3D.new()
	nmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	nmat.albedo_color = Color(0.72, 0.94, 1.0, 0.95)
	nmat.emission_enabled = true
	nmat.emission = Color(0.55, 0.85, 1.0)
	nmat.emission_energy_multiplier = 1.3
	nmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	nmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_snow_ring.material_override = nmat
	_snow_ring.position.y = 0.22
	_snow_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_snow_ring.visible = false
	add_child(_snow_ring)

	_pip_root = Node3D.new()
	_pip_root.name = "Pips"
	add_child(_pip_root)

	# 持续射线型（冰塔）：射线节点挂在塔身上，但 top_level = true 且变换为单位阵，
	# 这样顶点直接用世界坐标画，塔身换模型 / 重建塔身都不会影响它。
	if is_beam():
		_beam = IceBeam.new()
		_beam.name = "IceBeam"
		_beam.top_level = true
		_beam.transform = Transform3D.IDENTITY
		add_child(_beam)

	# 持续喷火型（喷火塔）：同样的挂法 —— 火柱是一条钉在世界坐标里的火舌。
	# setup() 失败（没放 fx_flame_jet_*.png）时 _fj 保持 null，这座塔自动回退成旧的「火球」。
	if kind == Kind.FLAME:
		var fj := FlameJetScript.new()
		fj.name = "FlameJet"
		fj.top_level = true
		fj.transform = Transform3D.IDENTITY
		add_child(fj)
		if fj.setup():
			_fj = fj
		else:
			fj.queue_free()


func _build_body() -> void:
	if _body_root != null and is_instance_valid(_body_root):
		_body_root.free()
	_turret = null
	_flame_mouth_fwd = 0.0
	_body_root = Node3D.new()
	_body_root.name = "Body"
	add_child(_body_root)

	# 优先用外部 GLB（放了模型就整座塔换掉，含石基座）；没有就回退部件堆叠
	_custom_body = _build_custom_tower()
	if not _custom_body:
		_build_stacked_body()
	if _turret != null:
		_turret.rotation.y = _turret_yaw

	var pip_col := Color(1.0, 0.92, 0.45)
	var md := mutation_def()
	if md.has("tint"):
		pip_col = md["tint"]
	_build_pips(pip_col)
	_build_mutation_aura()
	_sync_beam_look()
	_rebuild_fog()
	_rebuild_field()
	_ring.scale = Vector3(range_v, 1.0, range_v)
	_ring_edge.scale = Vector3(range_v, 1.0, range_v)
	_update_ring_visibility()


## 冰雾：只有光环塔（霜环）才有。射程会随升级 / 变异 / 卡牌变化，
## 所以每次重建塔身都按当前 range_v 重新铺一遍，保证雾圈和射程圈严丝合缝。
func _rebuild_fog() -> void:
	if _fog != null and is_instance_valid(_fog):
		_fog.free()
		_fog = null
	_fog_tick = 0.0
	if not is_aura():
		return
	# 底子用雾自己的深蓝，只掺一点变异色：直接拿变异的 tint（偏白的浅蓝）会糊在浅色路面上
	var col := FrostFog.FOG_COLOR
	var md := mutation_def()
	if md.has("tint"):
		col = col.lerp(md["tint"] as Color, 0.3)
	_fog = FrostFog.new()
	_fog.name = "FrostFog"
	add_child(_fog)
	_fog.setup(range_v, col)


## 外部模型接管整座塔：把任意 GLB 命名为
## `res://models/towers/tower_<类型>_l<等级>.glb`（如 tower_frost_l2.glb）即可，
## 约定和敌人模型一致：原点在脚底、+Y 向上、正面 +Z，这里按身高自动缩放、贴地、居中。
## 模型自带石基座，所以连 Kenney 的 tower-round-base 一起隐藏。
## 找不到文件返回 false —— 回退部件堆叠，工程永远能跑。
##
## 变异专属外观：`tower_<类型>_l<等级>_<变异短名>.glb`（如 cannon_twin 满级 →
## tower_cannon_l3_twin.glb）存在时优先使用，没有就还是用普通模型。
func _build_custom_tower() -> bool:
	var model := ModelLib.instance_path(_custom_model_path())
	if model == null:
		return false
	var box := ModelLib.aabb_of(model)
	var base := model.scale
	var cur_h: float = box.size.y * absf(base.y)
	if cur_h <= 0.0001:
		model.queue_free()
		return false

	var target_h: float = float(TOWER_HEIGHT[mini(level, TOWER_HEIGHT.size()) - 1])
	var k := target_h / cur_h
	model.scale = base * k
	var c := box.get_center()
	model.position = Vector3(-c.x * base.x * k, -box.position.y * base.y * k, -c.z * base.z * k)
	_body_root.add_child(model)

	# 生成器把炮管/弩臂/发射槽单独做成 Turret 节点，转它才是"炮塔转向"
	_turret = model.find_child("Turret", true, false) as Node3D

	_body_base_y = 0.0
	_body_root.position.y = 0.0
	if _base != null and is_instance_valid(_base):
		_base.visible = false
	muzzle_y = target_h * float(MUZZLE_RATIO.get(kind, 0.88))
	# 火塔：枪口在龙嘴上，按塔高换算前探距离（模型没换成龙时保持 0，退回塔轴线）
	if kind == Kind.FLAME and _turret != null:
		_flame_mouth_fwd = target_h * FLAME_MOUTH_RATIO
	return true


## 原来的实现：把 Kenney 的 tower-round-* 按等级逐层堆起来
func _build_stacked_body() -> void:
	# 底座顶部作为堆叠起点（底座不随塔身旋转）
	_body_base_y = ModelLib.height_of(_base) * ModelLib.SCALE
	_body_root.position.y = _body_base_y

	var y := 0.0
	var parts: Array = LVL_PARTS[level - 1]
	y = _stack("tower-round-bottom-%s" % parts[0], y)
	y = _stack("tower-round-middle-%s" % parts[1], y)
	y = _stack("tower-round-top-%s" % parts[2], y)
	if str(parts[3]) != "":
		y = _stack("tower-round-roof-%s" % parts[3], y)
	if level >= MAX_LEVEL:
		_stack("tower-round-crystals", y - 0.05)

	# 塔顶武器：三种塔各配一种，靠它区分类型
	var wpn := ModelLib.instance(_weapon())
	if wpn != null:
		wpn.scale = Vector3(ModelLib.SCALE, ModelLib.SCALE, ModelLib.SCALE)
		_body_root.add_child(wpn)
		wpn.position.y = y
		# 没有外部模型时，塔顶武器本身就是可转向的部件
		if can_aim():
			_turret = wpn
		muzzle_y = _body_base_y + y + ModelLib.height_of(wpn) * ModelLib.SCALE + 0.15
	else:
		muzzle_y = _body_base_y + y + 0.15

	# 用色调区分塔类型（乘在调色板贴图上，底座也一起染）
	var tc: Color = KIND_TINT.get(kind, Color.WHITE)
	if tc != Color.WHITE:
		ModelLib.tint(_body_root, tc)
		ModelLib.tint(_base, tc)


## 往塔身上叠一个部件，返回叠完后的累计高度（已乘 SCALE）
func _stack(model: String, y: float) -> float:
	var part := ModelLib.instance(model)
	if part == null:
		return y
	part.scale = Vector3(ModelLib.SCALE, ModelLib.SCALE, ModelLib.SCALE)
	_body_root.add_child(part)
	part.position.y = y
	return y + ModelLib.height_of(part) * ModelLib.SCALE


## 变异后的外观：脚下发光光环 + 塔身换成变异色，远远一看就知道这座塔选了哪条路
func _build_mutation_aura() -> void:
	var md := mutation_def()
	if md.is_empty():
		return
	var col: Color = md["tint"]

	# 先换塔身颜色，再挂光环：ModelLib.tint 会遍历所有 MeshInstance3D，
	# 顺序反了会把光环材质也一起改成不透明纯色。
	# 外部模型自带上色（多种材质），染成纯色会毁掉造型，所以只给加法几何用。
	if not _custom_body:
		ModelLib.tint(_body_root, col)

	var aura := MeshInstance3D.new()
	aura.name = "MutationAura"
	var tm := TorusMesh.new()
	tm.inner_radius = 0.92
	tm.outer_radius = 1.06
	tm.rings = 44
	tm.ring_segments = 6
	aura.mesh = tm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(col.r, col.g, col.b, 0.85)
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 1.8
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	aura.material_override = mat
	aura.position.y = 0.16
	aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_body_root.add_child(aura)


## 外部模型的实际路径。变异有专属外观时优先：
## cannon_twin（双管齐射）→ tower_cannon_l3_twin.glb（工具脚本 tools/gen_tower_models.py 生成）。
func _custom_model_path() -> String:
	var base := "res://models/towers/tower_%s_l%d" % [kind_suffix(), level]
	var tag := mutation_short()
	if tag != "":
		var alt := "%s_%s.glb" % [base, tag]
		if ResourceLoader.exists(alt):
			return alt
	return base + ".glb"


## 变异 id 的短名："cannon_twin" → "twin"，用于拼模型文件名
func mutation_short() -> String:
	if mutation == "":
		return ""
	var parts: PackedStringArray = mutation.split("_")
	return parts[parts.size() - 1]


## 塔类型 → 外部模型槽位后缀（res://models/towers/tower_<后缀>_l<等级>.glb）
func kind_suffix() -> String:
	match kind:
		Kind.CANNON:
			return "cannon"
		Kind.FROST:
			return "frost"
		Kind.TESLA:
			return "tesla"
		Kind.FLAME:
			return "flame"
		Kind.POISON:
			return "poison"
		Kind.MINER:
			return "miner"
		_:
			return "arrow"


## 塔类型 → 顶部武器模型（仅部件堆叠模式用）
func _weapon() -> String:
	match kind:
		Kind.CANNON:
			return "weapon-cannon"
	# 毒瓶塔 / 矿工塔共用「平台 + 独立部件」的塔顶
		Kind.FROST, Kind.TESLA, Kind.FLAME, Kind.POISON, Kind.MINER:
			return "weapon-turret"
		_:
			return "weapon-ballista"


func _build_pips(col: Color) -> void:
	for c in _pip_root.get_children():
		c.free()
	for i in range(level):
		var pip := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.09
		sm.height = 0.18
		pip.mesh = sm
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(1.0, 0.92, 0.45)
		pip.material_override = mat
		var ang := TAU * float(i) / float(MAX_LEVEL)
		pip.position = Vector3(cos(ang) * 1.0, 0.5, sin(ang) * 1.0)
		_pip_root.add_child(pip)


## 首领的「压制」：塔在 time 秒内不开火（不摧毁、不降级）。
## 冷却会继续走完，压制结束后第一发几乎是立刻打出去的，玩家的感受是「熄火一下」。
func suppress(time: float) -> void:
	if suppress_timer <= 0.0:
		Fx.flash(get_parent(), global_position + Vector3(0.0, muzzle_y * 0.6, 0.0), Color(0.65, 0.42, 1.0), 0.8, 0.3)
	suppress_timer = maxf(suppress_timer, time)
	if _suppress_ring != null and is_instance_valid(_suppress_ring):
		_suppress_ring.visible = true


## 被雪人王的「雪球」砸中：攻速下降 factor、持续 time 秒（塔不会被摧毁，也不会停火）。
## 取更强 + 刷新时间：连着被砸不会叠乘成「整座塔废掉」，但会一直被压在更低的攻速上。
func chill(factor: float, time: float) -> void:
	factor = clampf(factor, 0.0, 0.7)
	if _atk_slow_timer <= 0.0:
		# 第一次命中才飘字：连续被砸时不刷屏，只靠脚下的冰蓝圈提示
		Fx.flash(get_parent(), global_position + Vector3(0.0, muzzle_y * 0.5, 0.0),
			Color(0.80, 0.94, 1.0), 0.9, 0.28)
		Fx.damage_number(get_parent(), global_position + Vector3(0.0, muzzle_y * 1.15, 0.0),
			"攻速 -%d%%" % int(round(factor * 100.0)), Color(0.70, 0.92, 1.0), false)
		Sound.play("hit", -12.0)
	atk_slow = maxf(atk_slow, factor)
	_atk_slow_timer = maxf(_atk_slow_timer, time)
	if _snow_ring != null and is_instance_valid(_snow_ring):
		_snow_ring.visible = true


func set_selected(v: bool) -> void:
	_selected = v
	_update_ring_visibility()


## 鼠标悬停时也显示射程圈：不用先点选就能比较两个塔位的覆盖范围
func set_hovered(v: bool) -> void:
	_hovered = v
	_update_ring_visibility()


func _update_ring_visibility() -> void:
	var on := _selected or _hovered
	if _ring != null and is_instance_valid(_ring):
		_ring.visible = on
	if _ring_edge != null and is_instance_valid(_ring_edge):
		_ring_edge.visible = on


## 元素联动说明（只在有联动的塔上显示），尽量压成一行，避免信息面板被撑爆
func synergy_text() -> String:
	var parts: Array[String] = []
	# 融化反应的加成 = 基础值 + 强化卡「熔核共鸣 / 元素共鸣」的加成，面板跟着一起变
	var melt := float(TowerData.CHILL_DMG_BONUS) + float(GameState.buffs.get("melt_dmg", 0.0))
	var pct := int(round(melt * 100.0))
	if pct > 0:
		if kind == Kind.FLAME:
			parts.append("冰塔减速 → 伤害 +%d%%" % pct)
		elif kind == Kind.FROST:
			parts.append("被你减速的敌人吃喷火 +%d%% 伤害" % pct)
	if kind == Kind.FLAME:
		parts.append("闪电感电 → 命中后小范围爆炸")
	elif kind == Kind.TESLA:
		parts.append("感电目标被喷火命中 → 小范围爆炸")
	if parts.is_empty():
		return ""
	return "\n联动：" + " · ".join(parts)


func info_text() -> String:
	var d: Dictionary = DATA[kind]
	var extra := ""
	# 同样是 dot，喷火塔是「灼烧」，毒瓶塔是「毒池每秒伤害」—— 面板上不能混着叫
	if dot > 0.0:
		extra = ("（毒池 %.0f/s）" if kind == Kind.POISON else "（灼烧 %.0f/s）") % dot
	var tip := ""
	var title_name := str(d["name"])
	if level >= MAX_LEVEL:
		if can_mutate():
			tip = "已满级 · 点「变异」选择最终形态（三选一，不可更改）"
		else:
			var mn := str(mutation_def().get("name", ""))
			tip = "已变异：%s（最终形态）" % mn
			title_name += "·" + mn
	else:
		tip = "升级到 Lv.%d：%d 金（浮窗「升级」按钮）\n满级 Lv.%d 后可变异，决定这座塔的最终形态" % [level + 1, upgrade_cost(), MAX_LEVEL]
	if suppress_timer > 0.0:
		tip = "⚠ 正被首领脉冲压制：%.1fs 内无法开火\n%s" % [suppress_timer, tip]
	if _atk_slow_timer > 0.0:
		tip = "❄ 正被雪球砸中：攻速 -%d%%，剩 %.1fs\n%s" % [int(round(atk_slow * 100.0)), _atk_slow_timer, tip]

	# 光环塔没有伤害和攻速，面板换成「范围减速」的说法，免得玩家以为它坏了
	# 被雪球砸中时面板显示「当前实际攻速」，玩家能直接看到这一下掉了多少
	var rate_now := fire_rate * (1.0 - atk_slow)
	var line := "伤害 %.0f%s · 射程 %.1f · 攻速 %.2f/s" % [damage, extra, range_v, rate_now]
	if atk_slow > 0.0:
		line += "（原 %.2f）" % fire_rate
	if is_aura():
		line = "冰雾光环：射程 %.1f 内减速 %.0f%% · 不造成伤害" % [range_v, slow * 100.0]
	# 矿工塔：把「挖矿 / 赏金」的具体数值写进说明行（随等级与变异实时变），
	# 不再另起一行 —— 情报面板只有 236px 高，多一行就会把等级提示顶出面板
	var desc := str(d["desc"])
	if kind == Kind.MINER:
		desc = "开波后每 %.0f 秒挖 %d 金 · 击杀赏金 +%d\n本塔已产出 %d 金" % [
			float(TowerData.MINER_TICK), mine_gold, bounty_gold, earned_total]
	return "[%s Lv.%d]\n%s\n%s\n目标优先级：%s（Q 切换）\n%s%s" % [
		title_name, level, line, desc, priority_name(), tip, synergy_text()
	]
