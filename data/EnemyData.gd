class_name EnemyData
## 敌人数值配置（外置数据文件）。调整血量/速度/奖励/颜色/描述只改这里。
## 注意：Kind 枚举顺序需与 Enemy.gd 中的 enum 保持完全一致。

enum Kind { GRUNT, RUNNER, TANK, BOSS, FLYER, SHIELD, HEALER, SPLITTER, CLOAK, MINI_BOSS, ICEBREAKER, FROSTWEAVER, FROSTLING, SNOWKING, PINELORD, HELLDEMON, FIREIMP, MAGMAGOLEM, FIREBAT, VOLCANO_BOSS }

## ---------------------------------------------------------------- 首领专属技能
## 技能逻辑在 Enemy._tick_boss_skill() 里，这里只管数值 —— 想调强度只改下面这些常量。

## 小首领「裂角斧手」· 战吼：每 WARCRY_INTERVAL 秒，给半径内的**所有友军** +WARCRY_HASTE 移速，
## 持续 WARCRY_TIME 秒。配合重甲护卫一起冲锋，逼玩家先处理首领。
## 不再跳过首领：战吼对同行的大首领也生效（加速本身取最强、不叠乘，不会滚雪球）。
const WARCRY_INTERVAL := 8.0
const WARCRY_RADIUS := 7.0
const WARCRY_HASTE := 0.35
const WARCRY_TIME := 3.5

## 半血触发（一次性）：血量首次跌到 SUMMON_HP_RATIO 时召唤援军。
## 召唤物是小兵，血量按当前波血量成长 × SUMMON_HP_COEF 结算，不会白送奖励上限。
const SUMMON_HP_RATIO := 0.5
const SUMMON_HP_COEF := 0.6
const MINI_BOSS_SUMMON := 2
const BOSS_SUMMON := 3
## 霜松「扎根」召唤的霜崽数量（冰原主题：叫来的不是小兵，是跟着它混的霜崽）
const PINE_SUMMON := 7

## 大首领「烬冠祭司」· 迷雾（开波即生效，整波存在，收波消失）：
## 在道路中段铺 FOG_BANK_COUNT 团雾，站在雾里的敌人**不可锁定、免疫伤害、看不见身影**。
## 雾的覆盖半径 FOG_RADIUS ≈ 3.0 格；位置按路线比例取，太靠入口等于白送一段无敌路，
## 太靠家又来不及绕 —— 所以夹在 FOG_RATIO_MIN ~ FOG_RATIO_MAX 之间。
## 每条路线在该区间等分取 FOG_SAMPLES_PER_ROUTE 个候选点，再按路线平摊（两路图 2+1 团，不会全挤在一侧）。
const FOG_BANK_COUNT := 3
const FOG_RADIUS := 6.0
const FOG_RATIO_MIN := 0.30
const FOG_RATIO_MAX := 0.72
const FOG_SAMPLES_PER_ROUTE := 4

## 大首领 · 虚空赐福：每 BOSS_AURA_INTERVAL 秒，给半径内的友军叠一层强化，
## 最多 BOSS_AURA_STACKS 层。每层：体型 +EMPOWER_SIZE、生命上限 +EMPOWER_HP（并把这份血补上）、
## 移速 +EMPOWER_SPEED。强化是**乘法**叠加，所以第 3 层的小兵已经能明显看出"比同类大一圈"。
const BOSS_AURA_INTERVAL := 7.0
const BOSS_AURA_RADIUS := 6.5
const BOSS_AURA_STACKS := 3
const EMPOWER_SIZE := 0.16
const EMPOWER_HP := 0.15
const EMPOWER_SPEED := 0.15

## 大首领 · 狂暴（半血时一次性）：移速 +BOSS_ENRAGE_HASTE、护甲 +BOSS_ENRAGE_ARMOR。
const BOSS_ENRAGE_HASTE := 0.35
const BOSS_ENRAGE_ARMOR := 0.10

## 雪人王「雪球」：每隔 SNOWBALL_INTERVAL 秒挑一座射程内的塔丢一颗雪球，
## 命中后那座塔攻速 ×(1 − SNOWBALL_SLOW)、持续 SNOWBALL_TIME 秒（塔不会被摧毁）。
## 半血后间隔 ×SNOWBALL_ENRAGE_COEF —— 雪人王不会狂暴冲锋，它改用「更密的雪球」施压。
const SNOWBALL_INTERVAL := 6.0
const SNOWBALL_RANGE := 8.5
const SNOWBALL_SLOW := 0.60
const SNOWBALL_TIME := 5.0
const SNOWBALL_ENRAGE_COEF := 0.6
const SNOWBALL_SPEED := 9.0
const SNOWBALL_ARC := 1.3
const SNOWBALL_SUMMON := 5

## 雪人王「滚雪球」：先在身边聚球（附近最多 3 只普通小怪），随后沿路向前滚一段并炸开。
## 滚动途中会把路径上碰到的**所有怪物**一并卷入（不限种类 / 数量）——
## 被卷的怪全程**无敌 / 不可锁定 / 不移动**，滚完从球里散出来 —— 等于被雪人王白送了一段路。
const ROLL_FIRST_DELAY := 7.0     # 首次技能延迟（登场先走一小段）
const ROLL_INTERVAL := 16.0        # 冷却（半血后 ×ROLL_ENRAGE_COEF）
const ROLL_RADIUS := 8.0           # 聚球吸附半径（约 4 格）
const ROLL_MAX_GUESTS := 3         # 聚球阶段最多卷几只（滚动途中沿途吸收不设上限）
const ROLL_GATHER_TIME := 1.2      # 聚球最长时长
const ROLL_ABSORB_TICK := 0.25     # 每隔多久吸一只
const ROLL_PATH_RATIO := 0.5       # 向前滚的路点数 ≈ 整条路线路点数的 1/2（终点仍卡在倒数第二个路点）
const ROLL_PICKUP_RADIUS := 2.6    # 滚动途中沿途吸附半径（路径中心线附近约 1.3 格内的所有怪物都卷入）
const ROLL_MAX_PATH_RATIO := 0.5   # 路程过半后技能封存：后半程再送怪等于直接送到基地门口
const ROLL_SPEED := 7.0            # 滚动速度（世界单位 / 秒）
const ROLL_BASE_RADIUS := 0.50     # 空球半径
const ROLL_RADIUS_STEP := 0.18     # 每卷一只球变大多少
const ROLL_ENRAGE_COEF := 0.6      # 半血「暴雪」后冷却缩短

## 破浆而出：火翼蝠魔不从出怪点走，而是从中央熔岩湖岸边钻出来。
## 这段时间里它整只沉在湖面以下（不可锁定、血条隐藏），配合 LavaEruption 的喷发升到飞行高度。
## 0.95 秒：喷发火柱正好升到最高点，它从火里钻出来，玩家一眼就能看见。
const FIREBAT_EMERGE := 0.95

## ---------------------------------------------------------------- 霜语者的冰甲
## 每 ICE_ARMOR_INTERVAL 秒，给 ICE_ARMOR_RADIUS 内的同伴套一层吸收伤害的护盾。
## 护盾量按**挨打那只怪自己的最大生命**算 —— 不这么写的话，后期血量成长起来，
## 冰甲就形同虚设（早期按固定值会过强，后期会过弱）。
## 冰甲唯一的破绽是火：ICE_FIRE_MULT 倍于其它属性的「削甲速度」。
const ICE_ARMOR_INTERVAL := 6.5
const ICE_ARMOR_RADIUS := 6.5
const ICE_ARMOR_RATIO := 0.30
const ICE_ARMOR_TIME := 9.0
const ICE_FIRE_MULT := 2.6

## 炎岩巨魔的「岩石封锁」：走到塔附近时从地下顶出岩块，封住一座塔使其哑火数秒。
## 每只炎岩巨魔整场只用一次、只封单座塔（不像旧火墙那样封一整侧），给玩家留出挪火力的空间。
const ROCK_SEAL_FIRST := 3.2           # 首次封锁延迟：登场先走一段
const ROCK_SEAL_RETRY := 0.3           # 射程内暂时没塔（或塔都已被封）时的重试间隔
const ROCK_SEAL_TIME := 4.5            # 单座塔被封多久
const ROCK_SEAL_TOWER_RANGE := 9.0     # 离塔多近才能顶岩（世界单位，4.5 格；原 5.0 只够贴脸，巨魔还没走到就被打死）

## 熔心之主「水晶能量爆发」的节拍（技能逻辑在 Enemy._tick_lava_boss）：
## 平时无敌且不可被锁定，定时从两条古道的入口召唤小怪；每击杀 KILLS_REQUIRED 只非首领敌人，
## 水晶能量充满并爆发 —— 首领眩晕 STUN_TIME 秒，期间所有塔无视射程都能攻击它。
## 眩晕结束后能量清零、恢复无敌并继续召唤，循环往复直到被击败。
const LAVA_BOSS_KILLS_REQUIRED := 65   # 充满水晶能量需要的击杀数（怪多，不能一下就充满）
const LAVA_BOSS_STUN_TIME := 7.0       # 能量爆发后 boss 的眩晕时长（可被攻击窗口）
const LAVA_BOSS_FIRST_SUMMON := 1.2    # 登场后第一次召唤的延迟
const LAVA_BOSS_SUMMON_INTERVAL := 3.5 # 两次召唤之间的间隔（放慢，避免瞬间堆满屏幕）
const LAVA_BOSS_SUMMON_COUNT := 2      # 每次召唤几只（两条入口交替出）
const LAVA_BOSS_SUMMON_HP_COEF := 0.55 # 召唤物血量 = 当前波成长 × 该系数（和普通半血召唤一个量级）
const LAVA_BOSS_SUMMON_LIVE_CAP := 12  # 场上同时存活的 boss 召唤物上限（防止小怪海把能量刷爆）
const LAVA_BOSS_RESUME_DELAY := 1.4    # 眩晕结束到恢复召唤的缓冲
## 熔心之主「熔火战吼」：一阶段起每 LAVA_BOSS_WARCRY_INTERVAL 秒对**全图场上所有怪物**（不限距离）
## 施加 +LAVA_BOSS_WARCRY_HASTE 移速、持续 LAVA_BOSS_WARCRY_TIME 秒（取最强不叠乘）；
## 二阶段吼得更密：间隔 ×LAVA_BOSS_P2_WARCRY_COEF。
const LAVA_BOSS_WARCRY_FIRST := 4.0     # 登场后第一次战吼的延迟
const LAVA_BOSS_WARCRY_INTERVAL := 10.0 # 一阶段两次战吼之间的间隔
const LAVA_BOSS_WARCRY_HASTE := 0.30    # 战吼加速幅度（+30% 移速）
const LAVA_BOSS_WARCRY_TIME := 4.0      # 战吼加速持续时长
const LAVA_BOSS_P2_WARCRY_COEF := 0.75  # 二阶段战吼间隔倍率（10 → 7.5 秒）
## 半血二阶段：召唤物血量 / 速度强化，并立刻抓取岩浆团砸向红圈预警的塔（随机销毁 1~2 座），之后进入冷却
const LAVA_BOSS_P2_HP_MUL := 1.6       # 二阶段召唤物血量倍率（叠在 SUMMON_HP_COEF 上）
const LAVA_BOSS_P2_SPEED_MUL := 1.35   # 二阶段召唤物速度倍率
const LAVA_BOSS_ERUPT_INTERVAL := 14.0 # 二阶段抓取岩浆砸塔的冷却（首次在进二阶段时立即触发）
const LAVA_BOSS_ERUPT_MIN := 1         # 每次随机选中的塔数下限
const LAVA_BOSS_ERUPT_MAX := 2         # 每次随机选中的塔数上限
const LAVA_BOSS_GRAB_TIME := 0.28      # 石拳伸进湖里抓取岩浆团、岩浆团在掌中成形的时刻
const LAVA_BOSS_THROW_TIME := 0.74     # 挥臂脱手时刻（之后岩浆团开始飞行）
const LAVA_BOSS_ERUPT_WARN := 1.5      # 从技能触发到岩浆团砸落的耗时（也是红圈预警时长，给玩家一点心理准备）

## ---------------------------------------------------------------- 减速规则
## 直接减速（塔造成的减速，走 Enemy.apply_slow 那一层）单层上限：取最强之后最多只减 50%。
## 地形减速（震地雷泥潭这类，走 slow_extra 乘区）不受这个限制，所以总减速可以更高：
## 50% × (1 − 16%) → 速度 0.42，总减速 58%。想调「塔能把敌人冻多狠」只改这一个数。
const MAX_DIRECT_SLOW := 0.5

## 最终速度倍率的全局下限：不管叠了多少层减速，敌人至少还有 25% 速度。
## 兜的是极端叠加（直接减速 50% × 地形减速 90% = 0.05 倍速），避免出现「贴地爬 / 卡住」。
## 注意：加速（战吼 / 狂暴）是在这之前乘的，不会被这个下限吃掉。
const MIN_SPEED_MUL := 0.25

## size 是体型系数（程序化几何与外部模型的缩放都按它算身高）。
## 路面加宽到 3.2 世界单位后，原来 0.8~1.0 的体型在宽路上显小，
## 整体放大到约 1.45 倍；首领再额外拉高，撑满路面才有压迫感（大首领身宽≈路宽）。
## slow_cap：首领的减速抗性，一次减速最多只能削到该比例（0.5 = 最高半速的一半），
## 避免冰塔把首领冻成不动靶子。
const DATA := {
	Kind.GRUNT: {"name": "小兵", "hp": 62.0, "speed": 2.30, "reward": 8, "color": Color(0.88, 0.38, 0.42), "size": 1.45, "flying": false, "armor": 0.0, "heal": 0.0, "split": 0, "cloak": false, "desc": "最基础的敌人，血量较低"},
	Kind.RUNNER: {"name": "疾行者", "hp": 44.0, "speed": 3.70, "reward": 10, "color": Color(0.95, 0.80, 0.35), "size": 1.20, "flying": false, "armor": 0.0, "heal": 0.0, "split": 0, "cloak": false, "desc": "移动迅速，但很脆弱"},
	Kind.TANK: {"name": "重甲", "hp": 280.0, "speed": 1.40, "reward": 24, "color": Color(0.55, 0.45, 0.85), "size": 1.95, "flying": false, "armor": 0.0, "heal": 0.0, "split": 0, "cloak": false, "desc": "高血量，移动缓慢"},
	Kind.BOSS: {"name": "烬冠祭司", "hp": 1600.0, "speed": 1.00, "reward": 260, "color": Color(0.95, 0.20, 0.55), "size": 3.05, "flying": false, "armor": 0.15, "heal": 0.0, "split": 0, "cloak": false, "slow_cap": 0.4, "desc": "烬冠祭司：血量极高、护甲减免 15%。开波先铺白雾：站在雾里的敌人不可锁定、免疫伤害、看不见身影；它自己等这一波出一半才出发。技能①虚空赐福：每 7 秒给周围 6.5 内的敌军叠一层强化（体型 +16%、生命上限 +15%、移速 +15%，最多 3 层）；技能②狂暴：半血后移速 +35%、护甲 +10% 并召唤 3 只小兵"},
	Kind.MINI_BOSS: {"name": "裂角斧手", "hp": 620.0, "speed": 1.35, "reward": 80, "color": Color(0.96, 0.50, 0.20), "size": 2.35, "flying": false, "armor": 0.0, "heal": 0.0, "split": 0, "cloak": false, "slow_cap": 0.55, "desc": "裂角斧手：血量厚实，常带重甲冲锋。技能①战吼：每 8 秒给周围 7 内的所有友军 +35% 移速 3.5 秒；技能②集结：半血时召唤 2 只小兵"},
	Kind.FLYER: {"name": "飞行怪", "hp": 36.0, "speed": 3.2, "reward": 12, "color": Color(0.65, 0.55, 0.95), "size": 1.15, "flying": true, "armor": 0.0, "heal": 0.0, "split": 0, "cloak": false, "desc": "飞行单位，无视地形直线飞向基地"},
	Kind.SHIELD: {"name": "护盾怪", "hp": 120.0, "speed": 1.8, "reward": 20, "color": Color(0.35, 0.75, 0.90), "size": 1.60, "flying": false, "armor": 0.3, "heal": 0.0, "split": 0, "cloak": false, "desc": "护盾减伤 30%，磨起来很拖时间；奖励比同级怪高"},
	Kind.HEALER: {"name": "治疗怪", "hp": 90.0, "speed": 1.6, "reward": 15, "color": Color(0.40, 0.90, 0.55), "size": 1.45, "flying": false, "armor": 0.0, "heal": 12.0, "split": 0, "cloak": false, "desc": "持续治疗周围友军"},
	Kind.SPLITTER: {"name": "分裂怪", "hp": 100.0, "speed": 1.9, "reward": 14, "color": Color(0.95, 0.60, 0.25), "size": 1.45, "flying": false, "armor": 0.0, "heal": 0.0, "split": 2, "cloak": false, "desc": "死亡后分裂成 2 个小兵"},
	# 隐身怪「幕行者」：外观是程序化 3D 造型（scripts/CloakModel.gd）——
	# 深紫灰兜帽斗篷 + 无脸面罩 + 青蓝发光眼 + 弯匕首，隐身时整只随材质一起淡出。
	Kind.CLOAK: {"name": "隐身怪", "hp": 40.0, "speed": 2.6, "reward": 13, "color": Color(0.34, 0.31, 0.50), "size": 1.30, "flying": false, "armor": 0.0, "heal": 0.0, "split": 0, "cloak": true, "desc": "兜帽斗篷的「幕行者」：周期性隐身（隐身时塔无法锁定，但会被溅射 / 链式伤害打到）"},
	# 冰原专属：不沿雪径走，而是砸开冰面横穿冻湖抄近路 —— 冰面上不能建塔，
	# 所以湖对岸那半圈塔是打不到它的，必须靠湖边的塔补位。
	Kind.ICEBREAKER: {"name": "碎冰者", "hp": 320.0, "speed": 1.25, "reward": 26, "color": Color(0.21, 0.37, 0.56), "size": 2.00, "flying": false, "armor": 0.15, "heal": 0.0, "split": 0, "cloak": false, "icebreak": true, "desc": "砸开冰面横穿冻湖的巨魔：**潜在冰下时不可锁定、也吃不到任何伤害**，只有爬上对岸那一刻才能打 —— 冰面上不能建塔，所以得靠湖边的塔在它出水的位置集火"},
	# 冰原专属辅助：自己不打人，只负责给同伴套冰甲。先杀它，或者用喷火塔拆甲。
	Kind.FROSTWEAVER: {"name": "霜语者", "hp": 150.0, "speed": 1.50, "reward": 22, "color": Color(0.46, 0.86, 0.80), "size": 1.55, "flying": false, "armor": 0.0, "heal": 0.0, "split": 0, "cloak": false, "iceshield": true, "desc": "给周围同伴套冰甲的萨满：冰甲按目标最大生命吸收伤害，火属性打上去破得快 2.6 倍 —— 喷火塔拆甲、其余塔补刀"},
	# 冰原小怪：外形是程序化 3D 造型（scripts/FrostlingModel.gd），原画只作设计参考。
	# underwater = 能走水下段，但**自己砸不开冰面** —— 要等碎冰者先把湖凿穿，
	# 它才跟着冰洞游过去；冰面没通时老老实实沿雪径绕湖。
	Kind.FROSTLING: {"name": "霜崽", "hp": 52.0, "speed": 2.90, "reward": 11, "color": Color(1.0, 1.0, 1.0), "size": 1.05, "flying": false, "armor": 0.0, "heal": 0.0, "split": 0, "cloak": false, "underwater": true, "desc": "冰原小怪：体型小、跑得快；碎冰者凿穿冰面后，它会跟着从冰洞底下游过去抄近路（水下同样不可锁定、不可受伤，上岸才打得到）"},
	# 第二张图的压轴 Boss（第 10 波）。外观是**程序化 3D 造型**（scripts/SnowkingModel.gd），
	# 不是原画精灵：造型刻意改造过（冰晶王冠 / 六棱冰甲 / 胸口冰核 / 单手蓄力雪球），别再把原画贴上去。
	# 和「大首领」的区别：它不砸塔、不脉冲熄火，而是**往炮塔丢雪球压攻速** ——
	# 塔不会被拆，但被砸中的那几秒输出会明显变慢，逼玩家把塔散开摆、别全挤在湖岸。
	Kind.SNOWKING: {"name": "雪人王", "hp": 1700.0, "speed": 0.95, "reward": 240, "color": Color(0.90, 0.94, 1.0), "size": 2.90, "flying": false, "armor": 0.15, "heal": 0.0, "split": 0, "cloak": false, "slow_cap": 0.4, "snowball": true, "entrance_wait": true, "desc": "霜渊的压轴首领：血量高、护甲减免 15%。它一开波就堵在入口，把这波刚出门的杂兵卷成雪球往前送，等这一波出到一半才动身往里走（不会一直蹲到最后）。技能①雪球：每 6 秒朝射程内的一座塔扔雪球，命中后那座塔攻速 −60%、持续 5 秒（塔不会被摧毁）；技能②暴雪：半血后雪球间隔缩短到 60%，并召唤 5 只霜崽；技能③滚雪球：每 16 秒先在身边把至多 3 只杂兵卷成雪球，再向前滚约整条路线的二分之一，沿途把路径上碰到的所有怪物一并卷入后炸开 —— 被卷的怪全程无敌，等于被它白送一段路（它自己走过一半路程后就不再滚了）"},
	# 第二张图的第 5 波小首领（无尽每 5 波）。外观是程序化 3D 造型（scripts/PineBossModel.gd）：
	# 一棵会走路的霜松 —— 三层树冠 + 树枝手臂 + 树根脚 + 树顶冰晶。
	# 技能沿用「小首领」的战吼，但半血「扎根」召唤的是霜崽（冰原杂兵）。
	Kind.PINELORD: {"name": "霜松", "hp": 680.0, "speed": 1.30, "reward": 85, "color": Color(0.20, 0.52, 0.34), "size": 2.35, "flying": false, "armor": 0.10, "heal": 0.0, "split": 0, "cloak": false, "slow_cap": 0.55, "desc": "霜渊的小首领：一棵会走路的霜松，护甲减免 10%。技能①战吼：每 8 秒给周围小怪 +30% 移速 3 秒；技能②扎根：半血时召唤 7 只霜崽"},
	# 第三张图「炎龙洞穴」的压轴首领。外观是程序化 3D 造型（scripts/LavaBossModel.gd）：
	# 骷髅头 + 铜角头冠 + 额头熔火宝石 + 暗红长袍，两只巨大石拳撑在熔岩湖两侧岸上。
	# 机制和其它首领完全不同：不沿路线走，盘踞在熔岩湖中央，平时无敌不可锁定，定时从两条入口召唤小怪；
	# 击杀足够的小怪后水晶能量爆发，它眩晕并显形，所有塔无视射程都能攻击它；
	# 半血进入二阶段：召唤物血量 / 速度强化，并周期性从湖中抓起岩浆团（scripts/LavaBlob.gd）砸毁 1~2 座塔。
	Kind.VOLCANO_BOSS: {"name": "熔心之主", "hp": 5400.0, "speed": 0.0, "reward": 380, "color": Color(0.95, 0.32, 0.10), "size": 3.40, "flying": false, "armor": 0.12, "heal": 0.0, "split": 0, "cloak": false, "slow_cap": 0.5, "lava_boss": true, "desc": "炎龙洞穴的压轴首领：平时无敌且无法被锁定，盘踞在熔岩湖中央不断召唤怪物。一阶段起每 10 秒「熔火战吼」一次，让场上所有怪物（不限距离）移速 +30% 持续 4 秒，二阶段间隔缩短至 7.5 秒。击杀小怪会积攒水晶能量（每只 +1），满 65 只时水晶爆发：它会眩晕并显形，所有塔无视射程都能攻击它；眩晕结束后恢复无敌，循环往复直到被击败。半血后进入二阶段：召唤物血量 ×1.6、速度 ×1.35，并会周期性伸手从熔岩湖里抓起岩浆团砸向红圈预警的塔，1.5 秒后随机摧毁 1~2 座炮塔（不退金币）。"},
	# 第三张图「炎龙洞穴」的专属精英：外观是程序化 3D 造型（scripts/HellDemonModel.gd）。
	# 造型参照用户给的炎角牛魔原画：橙红肌肉躯干、白色巨角、金黄肩甲与拳棘、发光黄眼、深色蹄。
	# size 1.30：模型高 ≈1.94×size → 实测身高 ≈2.52，介于小首领（2.23）与大首领（3.5）之间，
	# 肩宽仍明显比重甲大一圈；再大就会比大首领还高。
	Kind.HELLDEMON: {"name": "熔岩恶魔", "hp": 360.0, "speed": 1.22, "reward": 30, "color": Color(0.95, 0.42, 0.08), "size": 1.30, "flying": false, "armor": 0.20, "heal": 0.0, "split": 0, "cloak": false, "desc": "炎龙洞穴的熔岩牛魔：橙红肌肉上缠着熔岩裂纹，白角、金肩甲、巨拳上的金棘；护甲减免 20%，体型大、移动慢，适合用炮塔 / 闪电塔集火"},
	# 第三张图「炎龙洞穴」的常规小怪：外观是程序化 3D 造型（scripts/FireImpModel.gd）。
	# 造型参照用户给的小恶魔原画：橙红小身板、白角、发光黄绿眼、獠牙、手举火球、火焰尾尖。
	# size 0.62：模型高 ≈1.60×size → 实测身高 ≈1.0，比霜崽略大一点，
	# 靠「跑得快 + 数量多」压人；火球只是造型，没有额外技能。
	Kind.FIREIMP: {"name": "火苗小鬼", "hp": 46.0, "speed": 2.90, "reward": 9, "color": Color(1.0, 0.48, 0.08), "size": 0.62, "flying": false, "armor": 0.0, "heal": 0.0, "split": 0, "cloak": false, "desc": "炎龙洞穴的小恶魔：举着火球、跑得飞快，但血薄；一多起来容易漏怪，箭塔 / 闪电塔点掉最省事"},
	# 第三张图「炎龙洞穴」的岩石重甲：外观是程序化 3D 造型（scripts/MagmaGolemModel.gd）。
	# 造型参照用户给的熔岩石人原画：碎岩堆成的宽厚躯体、橙红熔岩裂缝、头顶火冠、发光黄眼、岩石巨拳。
	# size 1.45：模型高 ≈1.50×size → 实测身高 ≈2.18；宽肩 + 巨拳让它在路上显得比实际更高。
	Kind.MAGMAGOLEM: {"name": "炎岩巨魔", "hp": 560.0, "speed": 0.90, "reward": 26, "color": Color(0.42, 0.32, 0.28), "size": 1.45, "flying": false, "armor": 0.25, "heal": 0.0, "split": 0, "cloak": false, "desc": "炎龙洞穴的岩石巨魔：熔岩把碎岩黏成一体，护甲减免 25%，移动极慢、血量很厚。技能「岩石封锁」：每只只用一次，路过塔边时从地下顶出岩块，把最近的一座塔整座封死 4.5 秒（哑火，不摧毁），看到岩块封塔就赶紧在别处补火力"},
	# 第三张图「炎龙洞穴」的飞行辅助：外观是程序化 3D 造型（scripts/FireBatModel.gd）。
	# 造型参照用户给的火蝠原画：橙红蝠魔、奶白弯角、黄绿发光眼、展开的蝙蝠翼、下垂的带爪前肢。
	# 它不从出怪点走：从中央熔岩湖岸破浆而出（喷发见 scripts/LavaEruption.gd），再直线飞向基地。
	# size 1.00：模型高 ≈1.32×size → 实测身高 ≈1.32（翼展 ≈3.2），飞起来还有 0.3 的高度偏移。
	Kind.FIREBAT: {"name": "火翼蝠魔", "hp": 90.0, "speed": 1.75, "reward": 28, "color": Color(0.95, 0.32, 0.06), "size": 1.00, "flying": true, "armor": 0.0, "heal": 0.0, "split": 0, "cloak": false, "desc": "炎龙洞穴的飞行辅助：从中央熔岩湖里破浆而出，再直线飞向基地；移动偏慢、血薄，优先点掉免得漏进水晶"},
}
