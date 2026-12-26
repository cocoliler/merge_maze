extends Node3D
## 主控制器：搭建 2.5D 场景、处理鼠标交互（建造 / 选中升级 / 面板出售）、驱动波次与 Roguelike 三选一。

# 相机（可平移 + 缩放）
var cam: Camera3D
var cam_target := Vector3.ZERO     # 视野中心
var cam_height := 24.0
var cam_back := 20.0
var cam_fov := 55.0
var panning := false
var _last_mouse := Vector2.ZERO
var _pan_anchor := Vector3.ZERO
var left_panning := false       # 左键在空白处按住（可能用于平移视角）
var left_dragging := false      # 左键已进入“拖动视角”模式
var _left_anchor := Vector3.ZERO
var _left_press_pos := Vector2.ZERO

## 「复利存款」卡的单波利息上限：不设上限时，后期本金一大，利息会自我滚雪球，
## 金币直接失去意义（也正是「后期不缺钱」的主要来源之一）。
const INTEREST_CAP := 150

## 遗物只在第 5 / 10 波结束时三选一（原来每波都给），跨地图由 GameState 带走。
const RELIC_WAVES := [5, 10]

## 同屏敌人软上限：波次后期一波几百只时同屏数量失控会明显拉高单帧时间
## （每只怪都要走 _process，每座塔每帧都要遍历全场敌人）。
## 超过上限只是**延迟出怪**，波次阵容完全不变，玩家的压力也不会凭空变大 ——
## 这是「长时间挂机越玩越卡」的兜底阀，而不是重做数值。
const MAX_LIVE_ENEMIES := 140
const SPAWN_RETRY := 0.25           # 场上满了以后多久再试一次

const CAM_MIN_H := 9.0
const CAM_MAX_H := 48.0
const CAM_BACK_RATIO := 18.0 / 21.0
const PAN_SPEED := 22.0     # 键盘平移速度（世界单位/秒）
const ZOOM_STEP := 1.15     # 每格滚轮缩放倍率

## 哪些波次熔心喷发由地图自己声明（MapDefs 的 erupt_waves），没声明的图不喷。
## 默认每次烧一座布防台（第 3 / 9 波左右交替）；erupt_pair_waves 里的第 6 波左右各烧一座，
## 全图合计 4 座，且都必须保留全线覆盖（见 _erupt_slot_one / _erupt_slot_pair）。

## 当前地图 id（MapDefs.MAPS 的键）。场景文件里不写这个值 —— 切地图靠
## MapDefs.pending_id 传递，_ready() 归一化后写回这里，之后 UI / 切换器都读它。
@export var map_id: String = ""

var grid: GameGrid
var towers_root: Node3D
var enemies_root: Node3D
var fog_root: Node3D
var scars_root: Node3D        # 被熔心吞掉的塔位留下的岩浆口（整局常驻）
var ui: GameUI

var hover_cell: Vector2i = Vector2i(-1, -1)
var hover_marker: MeshInstance3D
var hover_mat: StandardMaterial3D

var hover_tower = null                 # 鼠标悬停的塔（临时显示它的射程圈）
var range_preview: Node3D              # 建造模式：悬停格上「将要造的塔」的射程预览
var range_preview_mat: StandardMaterial3D
var range_preview_edge_mat: StandardMaterial3D

var build_kind: int = -1          # -1 表示未选择建造类型
var selected = null               # 当前选中的塔

var wave_active: bool = false
var spawn_queue: Array = []
var spawn_timer: float = 0.0
var spawn_interval: float = 0.0     # 本波实际出怪间隔（开波时算一次；熔心之主终波按整波均摊）
var spawn_infinite: bool = false    # 第三关终波：主队列出完就无限补怪，直到熔心之主被击败 / 终章开始
var spawn_cursor: int = 0
var taken_cards := {}
var _pending_end_after_cards: bool = false   # 第 10 波遗物选完后自动前往下一章
var _backfill_picks_left: int = 0            # 地图切换补选遗物：还需要补选几张
var _backfill_total: int = 0                 # 本次一共补选了 N 张（收尾提示用）
var _finale_active: bool = false             # 第三关 boss 沉入岩浆 → 心脏升起 → 强化水晶的过场进行中
var _heart_node: Node3D = null               # 过场中的熔心之主心脏（3D 模型）
var _heart_t: float = 0.0
var game_over: bool = false
var won: bool = false
var _last_lives: int = 9999
var game_speed := 1.0           # 游戏速度倍率（1x / 2x）
var _wave_kills_start: int = 0
var _wave_leaks_start: int = 0
var _preview_wave: int = -1        # 缓存的「下一波预告」对应波次
var _preview_text: String = ""     # 缓存的预告文本（避免每帧重建数组 + 洗牌）
var _ice_hint_wave: int = -1        # 碎冰者的「下水」提示：每波只闪一次
var _weaver_hint_wave: int = -1     # 霜语者的提示：同样每波只闪一次
var _spawnling_hint_wave: int = -1  # 霜崽「跟着冰洞游过去」的提示：每波只闪一次
var _firebat_hint_wave: int = -1    # 火翼蝠魔破浆而出的提示：每波只闪一次
var _golem_hint_wave: int = -1      # 炎岩巨魔「岩石封锁」的提示：每波只闪一次
var _ice_hole_keys := {}            # 已经破开的冰洞位置，防止多只碎冰者在同一入口反复砸出重叠破洞
var _info_hold: float = 0.0        # >0 时暂停 _update_info 覆盖，用于显示一次性提示
var _pending_unlock_msg: String = ""  # 波次结束后待提示的「新解锁」信息（等卡牌面板关掉再显示）
var _fullscreen: bool = false

# ---------------------------------------------------------------- 帧率 / 画质自适应
#
# 症状：玩到后期「整台电脑都卡」，不只是游戏掉帧。
# 原因不是逻辑算不过来（实测 _process 只有 5~9ms，16 核只占 1 核），
# 而是**显卡被喂满了**：敌人与特效越多，每帧的绘制调用越多（实测 700 → 2300），
# 无上限地满速渲染时，Windows 桌面合成（DWM）会跟着掉帧 —— 于是整机都像卡住。
# 三层兜底，每层都只动画面，不动任何数值：
#   1) 帧率上限：有 vsync 时听 vsync，没有也绝不会跑到 400 帧空烧 GPU；
#   2) 窗口失焦 / 最小化：压到 15 帧，后台不许跟桌面抢显卡；
#   3) 掉帧就降一档画质（关太阳阴影 = 少一整趟 shadow pass，实测 draw call −31%），
#      还不够就降 3D 分辨率、缩特效密度 —— 这一档可以手动选（暂停面板 / F3），
#      选了会存进存档，下次进游戏还是这一档。
## 前台帧率上限按画质档走。为什么默认只给 60 而不是 144：
## 「整台电脑像陷入慢动作、什么都动不了」不是帧率不够，而是**显卡队列被喂爆** ——
## 提交速度长期超过显卡出图速度时，WDDM 的队列会越积越深，桌面合成（DWM）抢不到 GPU，
## 鼠标、开始菜单、别的窗口一起变成慢动作。帧率上限是唯一能直接掐住提交速度的阀门，
## 而且它不依赖「fps 掉下去」这个信号：队列很深时 fps 照样报得很高，自适应根本不会触发。
## 144 → 60 只是把 GPU 负载砍到约 40%，普通显卡就有余量分给桌面了。
const FPS_CAP_HIGH := 144     # 「高」档：有 vsync 时其实等于刷新率
const FPS_CAP_MID := 60       # 「中」档（默认）
const FPS_CAP_LOW := 30       # 「低」档：显卡实在不行的最后一步
const FPS_CAP_BG := 15        # 失焦 / 最小化时的帧率上限
const QUALITY_SAMPLE := 2.0   # 画质采样窗口（秒）：太短会被一次卡顿误判
const QUALITY_WARMUP := 6.0   # 进图后的观察期（秒）：开局加载与首帧着色器编译都会掉帧，别误判
## 掉帧判据用「相对显示器刷新率的比例」而不是写死 45/58：
## 144Hz 的机器掉到 100 帧其实已经明显吃力，而 60Hz 的机器 55 帧还算正常。
const QUALITY_DROP_RATIO := 0.80   # 低于刷新率 80% 就降一档
const QUALITY_RISE_RATIO := 0.92   # 回到刷新率 92% 以上才开始计「可以升回去」的时长
const QUALITY_MIN_DROP_FPS := 40.0 # 再低也不能比这个还松：低于 40 帧一律降
const QUALITY_RISE_WAIT := 12.0 # 要连续快够这么久才升一级：升得慢，才不会「关阴影↔开阴影」反复闪
const QUALITY_HOLD := 3.0     # 每次升降后的冷却（秒），给渲染器时间稳定下来
const QUALITY_MAX := 3
const QUALITY_SCALE := [1.0, 1.0, 0.85, 0.7]   # 各档的 3D 渲染分辨率
const QUALITY_FX := [1.0, 1.0, 0.6, 0.35]      # 各档的特效密度
const QUALITY_NAME := ["高", "中", "低"]        # 玩家能选的三个基准档 = 0 / 1 / 2

var _sun: DirectionalLight3D     # 太阳：关它的阴影等于整趟阴影 pass 都不跑
var _env: Environment            # 低画质要关泛光（glow 是整条全屏后处理链）
var _stall_hits: int = 0         # 8 秒窗口内的长帧次数
var _stall_win: float = 0.0
var _q_base: int = 0         # 玩家选的基准档（0 高 / 1 中 / 2 低），掉帧只在它下面再降一级
var _q_level: int = 0        # 当前实际档位，范围 [_q_base, _q_base + 1]
var _q_target: float = 60.0  # 目标帧率 = 显示器刷新率（不超过帧率上限）
var _q_time: float = 0.0
var _q_hold: float = 0.0
var _q_fast: float = 0.0     # 连续「够快」的累计时长（满 QUALITY_RISE_WAIT 才升一级）
var _q_age: float = 0.0      # 进图后的总时长：开局建场景那几帧必然是低谷，不能算进判断
var _bg: bool = false        # 当前是不是后台状态

# ---------------------------------------------------------------- 压力自测（--soak）
#
# 「玩到途中才卡、卡起来整台电脑都不动」这种问题，手动打一局没法复现也没法等 ——
# 所以给一个命令行开关：自动满编塔 + 无敌 + 2 倍速 + 从第 20 波起连续开波，
# 定时把塔升满，跑够指定秒数后自动退出并打印一份统计。人只要双击脚本、离开电脑、
# 回来把控制台那几行和 user://perf.log 发出来。
var _soak_want: float = 0.0      # >0 表示命令行要求跑压力自测（秒）
var _soak := false
var _soak_left := 0.0
var _soak_gap := 0.0             # 下一波的开战延迟
var _soak_t := 0.0               # 已跑时长
var _soak_report := 60.0         # 下一次打简报的时间点
var _soak_upgrade := 120.0       # 下一次「全塔升级」的时间点
var _soak_frames := 0
var _soak_worst := 0.0
var _soak_long := 0

# ---------------------------------------------------------------- 初始化

func _ready() -> void:
	randomize()
	add_to_group("main")     # 敌人（熔心之主等）通过这个组拿主控制器接口
	# —— 地图选择：所有地图共用 scenes/Main.tscn，目标地图靠 MapDefs.pending_id 传进来
	# （change_scene_to_file 不能带参数），读完立刻清空，避免下次重开误进同一张图。
	# 命令行也能直进某张图（开发用，注意 -- 之后才是游戏参数）：
	#   godot --path . -- --map=ashfall
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--map="):
			map_id = str(a).substr(6)
		elif str(a) == "--soak":
			_soak_want = 600.0
		elif str(a).begins_with("--soak="):
			_soak_want = maxf(float(str(a).substr(7)), 10.0)
	map_id = MapDefs.resolve_id(map_id)
	MapDefs.pending_id = ""
	# 切场景时继承上一局的倍速 / 暂停状态没有任何意义，而且会直接卡住新场景
	Engine.time_scale = 1.0
	game_speed = 1.0
	get_tree().paused = false
	GameState.reset()
	# 跨地图只继承遗物：金币 / 生命 / 波次仍由 reset() 归零，buff 与已拿卡牌从 autoload 取回。
	# 若这次是从标题页「继续游戏」进来的，则改由局内进度快照整体还原（含塔与波次）。
	var restore := GameState.pending_run_restore
	GameState.pending_run_restore = {}
	if restore.is_empty():
		var carried := GameState.take_carried_relics()
		if not carried["buffs"].is_empty():
			GameState.buffs = carried["buffs"]
		taken_cards = carried["cards"]
	else:
		GameState.carried_buffs.clear()
		GameState.carried_cards.clear()
	GameState.load_save()
	Fx.reset_counters()
	# 画质档位是 static 的，重开一局要把上一局降过的档还原，否则新场景一进来就是半分辨率
	Fx.quality = 1.0
	get_viewport().scaling_3d_scale = 1.0
	_last_lives = GameState.lives
	_fullscreen = DisplayServer.window_get_mode(get_window().get_window_id()) == DisplayServer.WINDOW_MODE_FULLSCREEN
	process_mode = Node.PROCESS_MODE_ALWAYS   # 暂停时仍可操作相机 / 切换暂停
	# 显式要 vsync：窗口模式下不少驱动默认不开，队列会越积越深，
	# 结果就是「游戏帧率看着还行，整个桌面却在慢动作」。工程设置里写不住（等于默认值会被 Godot 删掉），
	# 所以只能在运行时要一次。
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	_apply_fps_cap()

	_build_environment()
	_build_camera()
	_build_lights()
	_init_quality()

	grid = GameGrid.new()
	grid.name = "Grid"
	grid.map_id = map_id          # 必须在 add_child 之前：GameGrid._ready() 里就要读地图数据
	add_child(grid)

	# 注意：Main 本身是 PROCESS_MODE_ALWAYS（暂停时还要处理相机 / ESC），
	# 所以子节点默认会跟着一直跑。战斗相关的两个子树必须显式改成 PAUSABLE，
	# 否则暂停时塔还在射击、敌人还在走、子弹还在飞。
	towers_root = Node3D.new()
	towers_root.name = "Towers"
	towers_root.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(towers_root)

	enemies_root = Node3D.new()
	enemies_root.name = "Enemies"
	enemies_root.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(enemies_root)

	# 大首领的迷雾：单独一棵子树。它和敌人一样只在战斗中跑，
	# 但**不能**跟着 enemies_root 一起清场（清场时雾要跟着消失，见 _clear_fog）
	fog_root = Node3D.new()
	fog_root.name = "Fog"
	fog_root.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(fog_root)

	# 被封死的塔位留下的岩浆口：挂着冒泡动画，跟战斗一起暂停
	scars_root = Node3D.new()
	scars_root.name = "LavaScars"
	scars_root.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(scars_root)

	_build_hover_marker()
	_build_range_preview()

	ui = GameUI.new()
	ui.name = "UI"
	add_child(ui)
	ui.setup(self)
	ui.update_quality_text(_q_base)
	_start_perf_log()
	if _soak_want > 0.0:
		_start_soak()

	GameState.gold_changed.connect(_on_stat_changed)
	GameState.lives_changed.connect(_on_lives_changed)
	GameState.wave_changed.connect(_on_stat_changed)

	ui.refresh()
	if not restore.is_empty():
		_apply_run_restore(restore)
	else:
		_save_run()   # 开局即写入进度快照，退出时再覆盖成最新状态
	# 地图切换工具补选遗物：切到较后章节时把前面章节缺的遗物逐次三选一补上
	_backfill_picks_left = maxi(GameState.pending_relic_picks, 0)
	GameState.pending_relic_picks = 0
	_backfill_total = _backfill_picks_left
	if _backfill_picks_left > 0:
		call_deferred("_offer_backfill_card")

	print("[Main] 地图 %s（%s）：%d 条路线 / %d 个布防台" % [
		map_id, MapDefs.name_of(map_id), grid.lanes.size(), grid.build_slots.size()])

	var slots := TextureLib.slot_list()
	if slots.size() > 0:
		print("[TextureLib] 已加载贴图: ", ", ".join(slots))
	else:
		print("[TextureLib] textures/ 为空，使用程序化外观（丢图进 res://textures/ 即可自动替换）")
	var missing := TextureLib.missing_slots()
	if missing.size() > 0:
		print("[TextureLib] 还缺 %d 个槽位: %s（同名图片放进 res://textures/ 即生效）" % [missing.size(), ", ".join(missing)])











# ---------------------------------------------------------------- 帧率 / 画质

## 窗口失焦 / 最小化时把帧率压到 15：后台照着 400 帧空烧显卡，
## 桌面合成会被挤掉帧，用户看到的就是「整台电脑都卡」。
func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_CLOSE_REQUEST:
			# 关窗前存下这一局进度，下次从标题页「继续游戏」接着打
			_save_run()
		NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_FOCUS_OUT:
			_bg = true
			_apply_fps_cap()
			if _q_age > 1.0:
				_perf_write("[%s] 窗口失焦 -> %d 帧上限" % [
					Time.get_time_string_from_system(), FPS_CAP_BG], true)
		NOTIFICATION_WM_WINDOW_FOCUS_IN, NOTIFICATION_APPLICATION_FOCUS_IN:
			_bg = false
			_apply_fps_cap()
			if _q_age > 1.0:
				_perf_write("[%s] 窗口回前台 -> %d 帧上限" % [
					Time.get_time_string_from_system(), _fg_cap()], true)
			# 回到前台立刻重采样：后台的低帧率不能算进画质判断
			_q_time = 0.0
			_q_fast = 0.0


## 「低」档会在 30 帧封顶、「中」档 60 帧：弱显卡上 144 帧的负载约是 60 帧的 2.5 倍，
## 而塔防对帧率不敏感 —— 宁可少几十帧，也要把显卡让一点出来给桌面，别把队列喂爆。
## 注意这里只跟**玩家选的基准档**挂钩，不跟自动降档挂钩：
## 否则自动降到 2 档后帧率被自己封在 30，永远升不回好看的那一档。
func _fg_cap() -> int:
	return [FPS_CAP_HIGH, FPS_CAP_MID, FPS_CAP_LOW][clampi(_q_base, 0, 2)]


func _apply_fps_cap() -> void:
	Engine.max_fps = FPS_CAP_BG if _bg else _fg_cap()


## 画质基准档：存档里选过就用存档，没选过就用默认档（见 _guess_quality_base）。
## 默认档已经是「中」，玩家不用自己翻菜单，也就不会「先卡一盘再去找设置」。
func _init_quality() -> void:
	if GameState.quality_preset >= 0:
		_q_base = clampi(GameState.quality_preset, 0, 2)
	else:
		_q_base = _guess_quality_base()
	_refresh_quality_target()
	_set_quality(_q_base)
	_apply_fps_cap()


## 目标帧率 = 显示器刷新率，且不超过当前帧率上限（「低」档封顶 60）
func _refresh_quality_target() -> void:
	var refresh := DisplayServer.screen_get_refresh_rate()
	_q_target = clampf(refresh if refresh > 0.0 else 60.0, 30.0, float(_fg_cap()))


## 首次进游戏（存档里还没选过画质）的默认档：**中**。
## 为什么默认不全开：「玩到途中整台电脑都卡」说明默认档已经把显卡喂满了，
## 而少一趟太阳阴影 pass（实测 draw call −31%）是最划算的第一步 ——
## 影子是这个俯视角里最不重要的画面元素，先砍它换整机流畅。
## 想要全开：F3 或暂停面板切「高」，选过一次会记住，不会每局再问。
## 软件渲染（没有可用显卡驱动）直接给「低」：那种机器上阴影和分辨率都别想。
func _guess_quality_base() -> int:
	var dev := RenderingServer.get_video_adapter_name().to_lower()
	for w in ["microsoft basic", "llvmpipe", "swiftshader", "software"]:
		if dev.contains(w):
			print("[Main] 显卡「%s」是软件渲染，画质默认「低」" % dev)
			return 2
	return 1


## 玩家手动选画质（暂停面板的按钮 / F3）：0 高 / 1 中 / 2 低。
## 存进存档，下次进游戏直接沿用 —— 这台机器扛不住「高」的话不用每局重设一遍。
func set_quality_preset(base: int) -> void:
	_q_base = clampi(base, 0, 2)
	GameState.quality_preset = _q_base
	GameState.save_quality()
	_q_fast = 0.0
	_refresh_quality_target()
	_apply_fps_cap()
	_set_quality(_q_base)
	if ui != null:
		ui.update_quality_text(_q_base)
	var detail: String = ["阴影 + 泛光 + 144 帧", "关太阳阴影 + 60 帧上限（默认）",
		"关阴影 / 泛光 + 降分辨率 + 缩特效 + 30 帧上限"][_q_base]
	_flash_info("画质：%s  （F3 切换，会记住）\n%s" % [QUALITY_NAME[_q_base], detail])


func cycle_quality_preset() -> void:
	set_quality_preset((_q_base + 1) % 3)


## F4：把当前负载数据弹到信息栏。整台电脑卡的时候按一下，把这几行拍下来就能定位
## 是「掉在显卡（绘制调用高）」还是「掉在逻辑（帧时间高但绘制调用低）」。
func _perf_snapshot() -> void:
	var ms := Performance.get_monitor(Performance.TIME_PROCESS)
	_flash_info("性能快照\nfps %d / 目标 %d / 逻辑 %.1f ms\n绘制调用 %d，图元 %d\n节点 %d，内存 %.0f MB\n画质 %s（实际档 %d）\n显卡 %s" % [
		Engine.get_frames_per_second(), int(_q_target), ms * 1000.0,
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		QUALITY_NAME[_q_base], _q_level,
		RenderingServer.get_video_adapter_name()])
	_info_hold = 8.0    # 快照要多停一会儿才看得清


## 每 QUALITY_SAMPLE 秒看一次真实帧率，掉下去就降一级画质，稳住了再升回来。
## 用 Engine.get_frames_per_second() 而不是自己数 delta：Engine.time_scale 是 2 倍速，
## 拿缩放后的 delta 换算会把帧率算高一倍。
func _update_quality(delta: float) -> void:
	if _q_hold > 0.0:
		_q_hold -= delta
	_q_age += delta
	if _q_age < QUALITY_WARMUP:
		# 建场景、首次编译特效着色器的几帧必然是低谷，这时候判「卡了」会白降一档
		return
	_q_time += delta
	if _q_time < QUALITY_SAMPLE:
		return
	# 暂停 / 已结算 / 卡牌遮罩 / 窗口最小化时负载不代表战斗，重新开始采样
	var idle := get_tree().paused or game_over or _bg \
		or get_window().mode == Window.MODE_MINIMIZED
	if idle:
		_q_time = 0.0
		_q_fast = 0.0
		return
	var fps := Engine.get_frames_per_second()
	var ceiling := mini(_q_base + 1, QUALITY_MAX)
	# 下限 40 帧是为了不把「本来就慢一点」当成卡；但显示刷新率只有 30 的机器上
	# 40 帧永远到不了，所以再夹一道「别超过目标的 95%」，否则会一直卡在降档状态
	var drop_at := minf(maxf(QUALITY_MIN_DROP_FPS, _q_target * QUALITY_DROP_RATIO), _q_target * 0.95)
	var rise_at := _q_target * QUALITY_RISE_RATIO
	_q_time = 0.0
	if _q_hold > 0.0:
		return
	if fps < drop_at and _q_level < ceiling:
		_q_fast = 0.0
		_set_quality(_q_level + 1)
		_q_hold = QUALITY_HOLD
	elif fps >= rise_at and _q_level > _q_base:
		# 升画质要「连续快够 QUALITY_RISE_WAIT 秒」：降是为了救急，升是为了好看，
		# 两者不对称才不会出现「关阴影 → 快到 60 → 开阴影 → 又掉到 40」的鬼畜循环。
		_q_fast += QUALITY_SAMPLE
		if _q_fast >= QUALITY_RISE_WAIT:
			_q_fast = 0.0
			_set_quality(_q_level - 1)
			_q_hold = QUALITY_HOLD
	else:
		_q_fast = 0.0


## 画质档位（只影响画面，不改任何数值）：
##   0 全开 / 1 关太阳阴影（少一整趟 shadow pass，实测 draw call −31%）
##   / 2 3D 分辨率 0.85 + 特效 0.6 / 3 0.7 + 特效 0.35（连伤害飘字都关掉）
func _set_quality(level: int) -> void:
	# 只在「玩家选的基准档」和「比它再低一档」之间浮动：玩家手动选了低，
	# 自动逻辑就不会擅自从最低档跳回全开
	level = clampi(level, _q_base, mini(_q_base + 1, QUALITY_MAX))
	if level == _q_level:
		return
	_q_level = level
	if _sun != null and is_instance_valid(_sun):
		_sun.shadow_enabled = level < 1
	# 泛光是一条全屏后处理链（降采样 → 模糊 → 合成），在最弱的两档一起关掉
	if _env != null:
		_env.glow_enabled = level < 2
	var vp := get_viewport()
	if vp != null:
		vp.scaling_3d_scale = float(QUALITY_SCALE[level])
	Fx.quality = float(QUALITY_FX[level])
	print("[Main] 画质档位 -> %d（基准 %d，fps=%d）" % [level, _q_base, Engine.get_frames_per_second()])
	_perf_write("[%s] 画质档 -> %d（基准 %d，fps %d，阴影 %s，泛光 %s）" % [
		Time.get_time_string_from_system(), level, _q_base, Engine.get_frames_per_second(),
		"开" if level < 1 else "关", "开" if level < 2 else "关"], true)


## 「整台电脑慢动作、什么都按不动」的现场兜底。
## 判据是**真实长帧**（≥0.4 秒），不是平均帧率 —— 队列积压时平均帧率可能还很漂亮，
## 真正能感觉到的只有「画面一顿一顿、鼠标拖不动」。12 秒内出现 3 次就认为扛不住，
## 直接把画质踩到最低、帧率封 30 并**写进存档**（下次进游戏就是低档，不用再卡一遍）。
## delta 要除掉 time_scale：2 倍速时 0.2 秒的真实卡顿会被放大成 0.4，会误判。
## 前 12 秒不判：首次使用的着色器编译本来就是几百毫秒的长帧，别把它当成机器不行。
const STALL_MS := 0.4
const STALL_HITS := 3
const STALL_WINDOW := 12.0
const STALL_ARM_AGE := 12.0


func _watch_stall(delta: float) -> void:
	if _stall_win > 0.0:
		_stall_win -= delta
	else:
		_stall_hits = 0
	if delta < STALL_MS or _q_age < STALL_ARM_AGE or _bg:
		return
	_stall_hits += 1
	_stall_win = STALL_WINDOW
	if _stall_hits < STALL_HITS:
		return
	_stall_hits = 0
	_stall_win = 0.0
	_emergency_quality()


func _emergency_quality() -> void:
	if _q_base >= 2 and _q_level >= 3:
		return
	if _soak:
		# 自测要保持固定负载，别自己降档把问题掩盖掉；只记一笔
		print("[Soak] 出现连续长帧（>0.4s），自测模式不自动降档")
		return
	print("[Main] 检测到连续长帧（>0.4s），画质降到最低、帧率封 %d" % FPS_CAP_LOW)
	set_quality_preset(2)
	_set_quality(QUALITY_MAX)
	_flash_info("检测到严重卡顿：已切到「低」画质 + %d 帧上限\n设置已记住（F3 可改回）" % FPS_CAP_LOW)


func _on_stat_changed(_v: int) -> void:
	if ui != null:
		ui.refresh()


func _build_environment() -> void:
	var env := Environment.new()
	_env = env

	# 可选天空贴图：res://textures/sky.png（等距柱状投影 / Equirectangular 全景图）
	var sky_tex := TextureLib.get_texture("sky")
	if sky_tex != null:
		var sky_mat := PanoramaSkyMaterial.new()
		sky_mat.panorama = sky_tex
		var sky := Sky.new()
		sky.sky_material = sky_mat
		env.background_mode = Environment.BG_SKY
		env.sky = sky
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_energy = 1.0
	else:
		# 天色跟着地图走：裂谷是冷蓝夜，灰烬荒原是暖褐的尘雾
		var env_def: Dictionary = MapDefs.get_map(map_id).get("env", {})
		env.background_mode = Environment.BG_COLOR
		env.background_color = env_def.get("bg", Color(0.045, 0.055, 0.085))
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = env_def.get("ambient", Color(0.34, 0.42, 0.60))
		env.ambient_light_energy = float(env_def.get("ambient_energy", 0.65))

	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.08
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 1.4

	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = env
	add_child(we)


func _build_camera() -> void:
	cam = Camera3D.new()
	cam.name = "Camera3D"
	add_child(cam)
	cam.fov = cam_fov
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	# 按地图尺寸自适应高度，保证开局能看到全图
	var w := GameGrid.COLS * GameGrid.CELL
	var d := GameGrid.ROWS * GameGrid.CELL
	cam_height = maxf(w, d) * 0.75
	cam_back = cam_height * CAM_BACK_RATIO
	cam_target = Vector3.ZERO
	_apply_camera()


func _apply_camera() -> void:
	cam.position = cam_target + Vector3(0.0, cam_height, cam_back)
	cam.look_at(cam_target, Vector3.UP)


## 滚轮缩放：factor > 1 放大画面（降低高度），factor < 1 缩小（拉高）
func _zoom(factor: float) -> void:
	cam_height = clampf(cam_height * factor, CAM_MIN_H, CAM_MAX_H)
	cam_back = cam_height * CAM_BACK_RATIO
	_apply_camera()


## 中键拖拽平移：把「按下时的地面点」与「当前地面点」的差平移给相机中心
func _on_middle_press(pos: Vector2) -> void:
	panning = true
	_pan_anchor = _mouse_world(pos)


func _on_middle_drag(pos: Vector2) -> void:
	var p := _mouse_world(pos)
	cam_target += _pan_anchor - p
	_pan_anchor = p
	_apply_camera()


## WASD / 方向键平移：相机始终朝 -Z、向右 +X，直接映射到世界轴
func _update_camera_pan(delta: float) -> void:
	var move := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		move.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		move.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		move.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		move.x += 1.0
	if move == Vector2.ZERO:
		return
	move = move.normalized()
	cam_target.x += move.x * PAN_SPEED * delta
	cam_target.z += move.y * PAN_SPEED * delta
	_apply_camera()


func _build_lights() -> void:
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	add_child(sun)
	sun.rotation_degrees = Vector3(-58.0, 32.0, 0.0)
	sun.light_energy = 1.15
	sun.light_color = MapDefs.get_map(map_id).get("env", {}).get("sun", Color(1.0, 0.97, 0.92))
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	_sun = sun      # 画质自适应要能关它的阴影

	var fill := DirectionalLight3D.new()
	fill.name = "Fill"
	add_child(fill)
	fill.rotation_degrees = Vector3(-35.0, -140.0, 0.0)
	fill.light_energy = 0.35
	fill.light_color = Color(0.6, 0.7, 1.0)


# ---------------------------------------------------------------- 帧时间日志

## 「整台电脑慢动作」这类问题，游戏内的 fps 常常还显示得挺正常，肉眼判断没意义。
## 这里把「每秒摘要」和「每次 >100ms 的长帧」连同系统时间写进工程根目录的 perf.log，
## 出问题时把文件发出来，就能和系统事件（驱动重置 / 内存换页 / 磁盘打满 / 别的程序抢卡）
## 对上时间点。文件很小：正常玩一小时几百 KB。
##
## 为什么默认写进 res://（工程目录）而不是 user://：这个文件是要跟工程一起提交进仓库的
## （课程作业/小组共享），放在 AppData 里找不到也不好给。
## 导出成 exe 后 res:// 是只读的，open 会失败，那时自动退到 user://perf.log。
const PERF_LOG_PATH := "res://perf.log"
const PERF_LOG_FALLBACK := "user://perf.log"
const PERF_LOG_LONG_MS := 100.0
## 摘要行先在内存里攒着，每 3 秒才落一次盘。
## 原因：游戏常从编辑器里跑，工程目录每秒被改一次会让编辑器的文件系统监视器反复扫描，
## 反而给编辑器添乱。长帧 / 画质变化 / 失焦这些关键行会立即 flush，最多只丢 3 秒。
const PERF_LOG_FLUSH := 3.0

var _perf_file: FileAccess
var _perf_acc := 0.0
var _perf_flush := 0.0
var _perf_worst := 0.0
var _perf_over := 0
var _perf_path := ""


func _start_perf_log() -> void:
	_perf_file = FileAccess.open(PERF_LOG_PATH, FileAccess.WRITE)
	_perf_path = PERF_LOG_PATH
	if _perf_file == null:
		_perf_file = FileAccess.open(PERF_LOG_FALLBACK, FileAccess.WRITE)
		_perf_path = PERF_LOG_FALLBACK
	if _perf_file == null:
		return
	var mem_total := 0
	if OS.has_method("get_memory_info"):
		mem_total = int(OS.get_memory_info().get("physical", 0)) / 1048576
	var win := DisplayServer.window_get_size()
	_perf_file.store_line("# 终焉水晶 性能日志 %s" % Time.get_datetime_string_from_system())
	# 用「当前实际在用的」渲染器，不是工程设置里的默认值：命令行 --rendering-method 可以覆盖它
	_perf_file.store_line("# 渲染器 %s / 驱动 %s / 显卡 %s（%s）/ 接口 %s" % [
		RenderingServer.get_current_rendering_method(),
		RenderingServer.get_current_rendering_driver_name(),
		RenderingServer.get_video_adapter_name(),
		RenderingServer.get_video_adapter_vendor(),
		RenderingServer.get_video_adapter_api_version()])
	_perf_file.store_line("# 窗口 %dx%d / 刷新率 %.0f Hz / CPU %d 核 / 内存 %d MB / 画质基准 %d" % [
		win.x, win.y, DisplayServer.screen_get_refresh_rate(),
		OS.get_processor_count(), mem_total, _q_base])
	_perf_file.flush()
	print("[Main] 性能日志: ", ProjectSettings.globalize_path(_perf_path))


## 统一的写入口：关键行立即落盘，摘要行攒着（见 PERF_LOG_FLUSH 的说明）
func _perf_write(line: String, flush_now: bool = false) -> void:
	if _perf_file == null:
		return
	_perf_file.store_line(line)
	if flush_now:
		_perf_file.flush()
		_perf_flush = 0.0


## delta 传**真实**帧间隔（已经除掉 time_scale），2 倍速下的 0.2 秒不算长帧
func _log_frame(delta: float) -> void:
	# 前 2 秒不记：进图那一帧要把场景全建出来，必然是几百毫秒的长帧，记了只会误导
	if _perf_file == null or _q_age < 2.0:
		return
	var ms := delta * 1000.0
	_perf_worst = maxf(_perf_worst, ms)
	if ms >= PERF_LOG_LONG_MS:
		_perf_over += 1
		_perf_write("[%s] 长帧 %6.0f ms（fps %d，画质档 %d，绘制 %d，波次 %d，敌 %d）" % [
			Time.get_time_string_from_system(), ms, Engine.get_frames_per_second(), _q_level,
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			GameState.wave, get_tree().get_nodes_in_group("enemies").size()], true)
	_perf_acc += delta
	if _perf_acc < 1.0:
		return
	# 可用内存也记一笔：整机慢动作有一类原因是内存被挤到换页，这时候游戏自己的帧时间
	# 只会「偏高一点点」，但可用内存会明显掉下去，两者一对就能看出来
	var avail := 0
	if OS.has_method("get_memory_info"):
		# 用 free（Windows 的 ullAvailPhys，等于任务管理器的「可用」）；
		# available 那一项在 Windows 上含提交上限，会大到没有参考价值
		avail = int(OS.get_memory_info().get("free", 0)) / 1048576
	_perf_write("[%s] fps %3d 帧 %5.1fms 最差 %6.1f 长帧 %2d draw %4d 节点 %4d mem %.0fMB 可用 %4dMB 波次 %d 敌 %d 档 %d" % [
		Time.get_time_string_from_system(), Engine.get_frames_per_second(),
		1000.0 / maxf(float(Engine.get_frames_per_second()), 1.0), _perf_worst, _perf_over,
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		avail, GameState.wave, get_tree().get_nodes_in_group("enemies").size(), _q_level])
	_perf_flush += 1.0
	if _perf_flush >= PERF_LOG_FLUSH:
		_perf_file.flush()
		_perf_flush = 0.0
	_perf_acc = 0.0
	_perf_worst = 0.0
	_perf_over = 0


## 压力自测：命令行 `-- --soak[=秒数]` 触发。满编塔 + 无敌 + 2 倍速 + 从第 20 波起连续开波，
## 每 2 分钟把塔升满，跑够时间自动退出并打印统计。目的只有一个：
## 让「玩到途中才卡」能够**无人值守**地复现，而不是让人坐着打一局碰运气。
func _start_soak() -> void:
	_soak = true
	_soak_left = _soak_want
	_soak_gap = 2.0
	GameState.crystal_invincible = true
	GameState.gold = 999999
	var kinds := [Tower.Kind.ARROW, Tower.Kind.CANNON, Tower.Kind.FROST,
		Tower.Kind.TESLA, Tower.Kind.FLAME, Tower.Kind.POISON, Tower.Kind.MINER]
	var i := 0
	for s in grid.build_slots:
		_place_tower(kinds[i % kinds.size()], s)
		i += 1
	debug_jump_wave(20)
	game_speed = 2.0
	Engine.time_scale = 2.0
	if ui != null:
		ui.update_speed(game_speed)
	print("[Soak] 压力自测开始：%.0f 秒 / %d 座塔 / 第 %d 波起连续开波 / 2 倍速 / 渲染器 %s" % [
		_soak_want, grid.build_slots.size(), GameState.wave,
		RenderingServer.get_current_rendering_method()])


func _tick_soak(dt: float) -> void:
	if not _soak:
		return
	_soak_t += dt
	_soak_left -= dt
	_soak_frames += 1
	_soak_worst = maxf(_soak_worst, dt * 1000.0)
	if dt >= 0.1:
		_soak_long += 1
	if _soak_left <= 0.0:
		_finish_soak()
		return
	if _soak_t >= _soak_report:
		_soak_report += 60.0
		print("[Soak] %4.0f 秒：fps %d，本分钟最差帧 %.0fms，长帧 %d，波次 %d，敌 %d，塔 %d，绘制 %d，内存 %.0fMB，画质档 %d" % [
			_soak_t, Engine.get_frames_per_second(), _soak_worst, _soak_long,
			GameState.wave, get_tree().get_nodes_in_group("enemies").size(),
			grid.towers.size(),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, _q_level])
		_soak_worst = 0.0
		_soak_long = 0
	if _soak_t >= _soak_upgrade:
		_soak_upgrade += 120.0
		_upgrade_all_towers()
	if get_tree().paused or game_over:
		return
	if not wave_active:
		_soak_gap -= dt
		if _soak_gap <= 0.0:
			start_wave(true)      # 性能压测不弹首领介绍页
			_soak_gap = 1.5


## 不升级的话 20 波以后塔打不动，敌人会全堆在入口，反而不像「后期」的负载
func _upgrade_all_towers() -> void:
	var n := 0
	for t in grid.towers.values():
		if t != null and is_instance_valid(t) and int(t.level) < Tower.MAX_LEVEL:
			t.level_up()
			n += 1
	GameState.gold = 999999
	if n > 0:
		print("[Soak] 全塔升级 %d 座" % n)


func _finish_soak() -> void:
	_soak = false
	var secs := maxf(_soak_t, 0.001)
	print("[Soak] ===== 结束：%.0f 秒 / %d 帧 / 平均 %.1f fps / 最差帧 %.0f ms / 长帧(>100ms) %d 次 =====" % [
		_soak_t, _soak_frames, float(_soak_frames) / secs, _soak_worst, _soak_long])
	print("[Soak] 波次 %d，内存 %.0f MB，画质档 %d，渲染器 %s" % [
		GameState.wave, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		_q_level, RenderingServer.get_current_rendering_method()])
	print("[Soak] 日志: ", ProjectSettings.globalize_path(PERF_LOG_PATH))
	get_tree().quit()


func _exit_tree() -> void:
	if _perf_file != null:
		_perf_file.flush()
		_perf_file = null


## 暂停面板「保存并返回主界面」：存好当前进度后回标题页，下次点「继续游戏」接着打
func save_and_return_title() -> void:
	_save_run()
	get_tree().paused = false
	Engine.time_scale = 1.0
	MapDefs.pending_id = ""
	get_tree().change_scene_to_file("res://scenes/Title.tscn")


## 把当前地图的进度（地图 / 波次 / 资源 / 遗物 / 塔）写成一局快照。
## 战斗中退出时把波次回退 1，避免跳过正在打的这一波直接拿下一波的奖励。
func _save_run() -> void:
	if _soak or ui == null or grid == null:
		return
	var towers_data := []
	for t in grid.towers.values():
		if t == null or not is_instance_valid(t):
			continue
		towers_data.append({
			"kind": int(t.kind), "cx": t.cell.x, "cy": t.cell.y,
			"level": int(t.level), "value": int(t.value),
			"priority": int(t.priority), "mutation": str(t.mutation),
		})
	var save_wave := maxi(GameState.wave - (1 if wave_active else 0), 0)
	GameState.write_run_save({
		"version": 1,
		"map_id": map_id,
		"wave": save_wave,
		"gold": GameState.gold,
		"lives": GameState.lives,
		"buffs": GameState.buffs.duplicate(true),
		"taken_cards": taken_cards.duplicate(true),
		"towers": towers_data,
		"ice_opened": GameState.ice_opened,
	})


## 从标题页「继续游戏」进来的还原：重建塔（含等级 / 变异 / 目标优先级）与资源、遗物
func _apply_run_restore(snap: Dictionary) -> void:
	# 合并而不是直接替换：兼容旧存档 / 缺字段的 buff，避免 UI 读到不存在的键
	var merged_buffs := GameState.buffs.duplicate(true)
	var saved_buffs = snap.get("buffs", {})
	if saved_buffs is Dictionary:
		for k in saved_buffs.keys():
			merged_buffs[k] = saved_buffs[k]
	GameState.buffs = merged_buffs
	taken_cards = snap.get("taken_cards", {})
	GameState.gold = int(snap.get("gold", GameState.START_GOLD))
	GameState.lives = maxi(int(snap.get("lives", GameState.START_LIVES)), 1)
	GameState.set_wave(clampi(int(snap.get("wave", 0)), 0, Waves.TOTAL))
	GameState.ice_opened = bool(snap.get("ice_opened", false))
	_last_lives = GameState.lives
	for td in snap.get("towers", []):
		if not td is Dictionary:
			continue
		var k := int(td.get("kind", Tower.Kind.ARROW))
		if not Tower.DATA.has(k):
			continue
		var c := Vector2i(int(td.get("cx", 0)), int(td.get("cy", 0)))
		if not grid.in_bounds(c) or not grid.is_build_slot(c) or grid.towers.has(grid.idx(c)):
			continue
		_place_tower(k, c)
		var t = grid.towers[grid.idx(c)]
		var lv := clampi(int(td.get("level", 1)), 1, Tower.MAX_LEVEL)
		while int(t.level) < lv:
			t.level_up()
		t.priority = clampi(int(td.get("priority", Tower.Priority.FRONT)), 0, 3)
		t.value = int(td.get("value", 0))
		var mut := str(td.get("mutation", ""))
		if mut != "" and t.can_mutate():
			t.apply_mutation(mut)
	GameState.gold_changed.emit(GameState.gold)
	GameState.lives_changed.emit(GameState.lives)
	ui.refresh()


func _build_hover_marker() -> void:
	hover_marker = MeshInstance3D.new()
	hover_marker.name = "HoverMarker"
	var m := PlaneMesh.new()
	m.size = Vector2(GameGrid.CELL * 0.9, GameGrid.CELL * 0.9)
	hover_marker.mesh = m
	# PlaneMesh 在 Godot 4 里已经是水平的，不需要再旋转
	hover_mat = StandardMaterial3D.new()
	hover_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hover_mat.albedo_color = Color(0.35, 1.0, 0.55, 0.35)
	hover_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hover_marker.material_override = hover_mat
	hover_marker.visible = false
	add_child(hover_marker)


## 选好塔类型后，在鼠标格上画一个「射程预览圈」，建之前就能看清能打到哪
func _build_range_preview() -> void:
	range_preview = Node3D.new()
	range_preview.name = "RangePreview"
	range_preview.visible = false
	add_child(range_preview)

	var disc := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 1.0
	cm.height = 0.02
	cm.radial_segments = 48
	disc.mesh = cm
	range_preview_mat = StandardMaterial3D.new()
	range_preview_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	range_preview_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	range_preview_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	range_preview_mat.albedo_color = Color(0.35, 1.0, 0.55, 0.14)
	disc.material_override = range_preview_mat
	disc.position.y = 0.12
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	range_preview.add_child(disc)

	var edge := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.98
	tm.outer_radius = 1.0
	tm.rings = 56
	tm.ring_segments = 6
	edge.mesh = tm
	range_preview_edge_mat = StandardMaterial3D.new()
	range_preview_edge_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	range_preview_edge_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	range_preview_edge_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	range_preview_edge_mat.albedo_color = Color(0.45, 1.0, 0.65, 0.65)
	edge.material_override = range_preview_edge_mat
	edge.position.y = 0.13
	edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	range_preview.add_child(edge)

# ---------------------------------------------------------------- 输入

## F11 / Alt+Enter 切换全屏
func _toggle_fullscreen() -> void:
	_fullscreen = not _fullscreen
	var wid := get_window().get_window_id()
	if _fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN, wid)
	else:
		# 切回窗口：恢复成 1600×900 并居中，和全屏有明显区别
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED, wid)
		var target := Vector2i(1600, 900)
		var screen := DisplayServer.screen_get_size(DisplayServer.window_get_current_screen(wid))
		DisplayServer.window_set_size(target, wid)
		DisplayServer.window_set_position(Vector2i((screen.x - target.x) / 2, (screen.y - target.y) / 2), wid)
	print("[Main] 全屏切换 -> ", "全屏" if _fullscreen else "窗口")


## 切换暂停
func toggle_pause() -> void:
	if game_over or (ui != null and ui.boss_intro_visible()):
		return
	var p := not get_tree().paused
	get_tree().paused = p
	if ui != null:
		ui.show_pause(p)


## 切换 1x / 2x 游戏速度
func toggle_speed() -> void:
	# 终章心脏融合过场强制 1x，别让 2x 把慢镜头冲掉
	if _finale_active:
		return
	game_speed = 2.0 if game_speed < 1.5 else 1.0
	Engine.time_scale = game_speed
	if ui != null:
		ui.update_speed(game_speed)


## 强制回到一倍速（第三关 boss 死亡触发，保证过场按正常节奏播放）
func _force_speed_one() -> void:
	game_speed = 1.0
	Engine.time_scale = 1.0
	if ui != null:
		ui.update_speed(game_speed)


func _unhandled_input(event: InputEvent) -> void:
	# 图鉴 / 卡牌 / 结算 / 暂停 / 变异这些全屏面板打开时，鼠标事件一律不再带动地图：
	# 否则在图鉴里滚列表的同时镜头也会缩放（滚轮事件没被某个 Control accept 时
	# 会一路漏到 _unhandled_input）。键盘仍然照常处理，ESC 才能关面板。
	if ui != null and ui.is_modal_open() and event is InputEventMouse:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		# 相机控制：中键拖拽 + 滚轮缩放（任何时候都可用）
		if mb.button_index == MOUSE_BUTTON_MIDDLE:
			if mb.pressed:
				_on_middle_press(mb.position)
			else:
				panning = false
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_zoom(1.0 / ZOOM_STEP)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_zoom(ZOOM_STEP)
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			# 左键：空白处按住拖动平移视角；点击=建造/选塔/取消（内部区分 game_over）
			if mb.pressed:
				_on_left_press()
			else:
				_on_left_release()
		elif not game_over:
			# 右键：只用来取消建造（出售已改为塔面板上的按钮，防止误点拆塔）
			if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
				_on_right_press()
	elif event is InputEventMouseMotion:
		if panning:
			_on_middle_drag(event.position)
		elif left_panning:
			_on_left_drag(event.position)
		elif not game_over:
			_update_hover(event.position)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F11 or event.physical_keycode == KEY_F11:
			_toggle_fullscreen()
		elif event.keycode == KEY_ENTER and event.alt_pressed:
			_toggle_fullscreen()
		elif event.keycode == KEY_ESCAPE:
			if ui != null and ui.mutation_visible():
				ui.hide_mutations()
			elif ui != null and ui.boss_intro_visible():
				ui.hide_boss_intro()
			elif ui != null and ui.codex_visible():
				ui.hide_codex()
			elif ui != null and ui.map_switch_visible():
				ui.toggle_map_switch()
			elif ui != null and ui.god_visible():
				ui.toggle_god()
			elif build_kind >= 0:
				set_build_kind(-1)
			else:
				toggle_pause()
		elif event.keycode == KEY_F1:
			if ui != null:
				ui.toggle_map_switch()
		elif event.keycode == KEY_F2:
			if ui != null:
				ui.toggle_god()
		elif event.keycode == KEY_F3:
			# 画质：高 → 中 → 低 轮换（会存进存档）。整台电脑被拖卡时先按它
			cycle_quality_preset()
		elif event.keycode == KEY_F4:
			_perf_snapshot()
		elif event.keycode == KEY_Q:
			if selected != null and is_instance_valid(selected):
				selected.cycle_priority()
				if ui != null:
					ui.set_info(selected.info_text())
				Sound.play("click")
		elif event.keycode == KEY_U:
			upgrade_selected()
		elif event.keycode == KEY_P:
			# 变异三选一 / 首领介绍页自己会暂停游戏，此时再按 P 会在弹窗背后把战场放开，直接忽略
			if ui == null or (not ui.mutation_visible() and not ui.boss_intro_visible()):
				toggle_pause()
		elif event.keycode == KEY_F:
			toggle_speed()


func _mouse_world(screen_pos: Vector2) -> Vector3:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return Vector3.ZERO
	var from := cam.project_ray_origin(screen_pos)
	var dir := cam.project_ray_normal(screen_pos)
	var hit = Plane(Vector3.UP, GameGrid.SURFACE_Y).intersects_ray(from, dir)
	if hit == null:
		return Vector3.ZERO
	return Vector3(hit)


func _update_hover(screen_pos: Vector2) -> void:
	var p := _mouse_world(screen_pos)
	var c := grid.world_to_cell(p)
	# 鼠标压在某座塔上时，临时显示它的射程圈
	_set_hover_tower(_tower_at_world(p) if grid.in_bounds(c) else null)
	if grid.in_bounds(c):
		hover_cell = c
		hover_marker.visible = true
		# 抬起 0.10：高于路面（路面顶在 SURFACE_Y + 0.09），否则悬停在路格上会被路面盖住
		hover_marker.global_position = grid.cell_to_world(c) + Vector3(0.0, 0.10, 0.0)
		var ok: bool = build_kind >= 0 and grid.can_place(c) and GameState.gold >= int(Tower.DATA[build_kind]["cost"])
		if build_kind >= 0:
			hover_mat.albedo_color = Color(0.35, 1.0, 0.55, 0.35) if ok else Color(1.0, 0.35, 0.35, 0.28)
		else:
			# 没在建造时：布防台高亮成蓝色，普通格子只给一层很淡的白，避免满地红灯；
			# 被岩浆封死的塔位改亮橙色 —— 那格已经是熔岩口，不能再暗示「这里能建塔」
			if grid.is_sealed(c):
				hover_mat.albedo_color = Color(1.0, 0.45, 0.16, 0.20)
			elif grid.is_build_slot(c):
				hover_mat.albedo_color = Color(0.45, 0.85, 1.0, 0.22)
			else:
				hover_mat.albedo_color = Color(1.0, 1.0, 1.0, 0.08)
		_update_range_preview(c, ok)
	else:
		hover_cell = Vector2i(-1, -1)
		hover_marker.visible = false
		_update_range_preview(c, false)


## 切换「当前悬停的塔」，把上一座的射程圈关掉
func _set_hover_tower(t) -> void:
	if hover_tower == t:
		return
	if hover_tower != null and is_instance_valid(hover_tower):
		hover_tower.set_hovered(false)
	hover_tower = t
	if hover_tower != null and is_instance_valid(hover_tower):
		hover_tower.set_hovered(true)


## 建造模式下：在鼠标格上预览所选塔的射程（绿色可建 / 红色不可建）
func _update_range_preview(c: Vector2i, ok: bool) -> void:
	if range_preview == null:
		return
	if build_kind < 0 or not grid.in_bounds(c):
		range_preview.visible = false
		return
	var r: float = float(Tower.DATA[build_kind]["range"]) * float(GameState.buffs["range"])
	range_preview.visible = true
	range_preview.global_position = grid.cell_to_world(c)
	range_preview.scale = Vector3(r, 1.0, r)
	var col := Color(0.35, 1.0, 0.55) if ok else Color(1.0, 0.35, 0.35)
	range_preview_mat.albedo_color = Color(col.r, col.g, col.b, 0.14)
	range_preview_edge_mat.albedo_color = Color(col.r, col.g, col.b, 0.65)


func _tower_at_world(p: Vector3):
	var c := grid.world_to_cell(p)
	return grid.tower_at(c)


func _on_left_press() -> void:
	var mp := get_viewport().get_mouse_position()
	var p := _mouse_world(mp)
	var c := grid.world_to_cell(p)

	if game_over:
		# 游戏结束：左键只用于平移视角
		left_panning = true
		left_dragging = false
		_left_press_pos = mp
		_left_anchor = p
		return

	# 上帝模式：面板开着时左键 = 在点到的格子上刷怪。这里**先于**建造 / 选中处理，
	# 也不进入平移拖动 —— 一次点击就是一发出怪，拖拽平移交给中键。
	if ui != null and ui.god_visible():
		if grid.in_bounds(c):
			debug_spawn_at(ui.god_kind(), c, ui.god_count, ui.god_hp)
		return

	if build_kind >= 0:
		var existing = grid.tower_at(c) if grid.in_bounds(c) else null
		if existing != null and is_instance_valid(existing):
			# 建造模式下点到已有的塔：退出建造，改为选中它（弹出升级 / 出售）
			set_build_kind(-1)
		elif grid.in_bounds(c) and grid.can_place(c):
			# 左键点蓝色布防台就是建造（保持建造模式，可以连续放置）
			_try_build(c)
			return
		else:
			# 不合法位置：按住可以拖动平移，单击（没拖动）= 取消建造
			left_panning = true
			left_dragging = false
			_left_press_pos = mp
			_left_anchor = p
			return

	var t = _tower_at_world(p)
	if t != null:
		# 塔上按下：选中 + 弹出升级 / 出售面板
		_clear_selection()
		selected = t
		t.set_selected(true)
		if ui != null:
			ui.show_tower_popup(t)
			ui.set_info(t.info_text())
	else:
		# 空白处按下：可平移视角
		_clear_selection()
		left_panning = true
		left_dragging = false
		_left_press_pos = mp
		_left_anchor = p


## 左键在空白处拖动：超过阈值后进入平移视角模式
func _on_left_drag(pos: Vector2) -> void:
	if not left_panning:
		return
	if not left_dragging:
		if _left_press_pos.distance_to(pos) < 5.0:
			return
		left_dragging = true
	var p := _mouse_world(pos)
	cam_target += _left_anchor - p
	_left_anchor = p
	_apply_camera()


func _on_left_release() -> void:
	if left_panning:
		left_panning = false
		var was_drag := left_dragging
		left_dragging = false
		if not was_drag and build_kind >= 0:
			# 建造模式下左键点击（没拖动）= 取消建造
			set_build_kind(-1)


func _on_right_press() -> void:
	# 右键只用于取消建造（出售已收归塔面板里的「出售」按钮，避免误点拆塔）
	if build_kind >= 0:
		set_build_kind(-1)


## 左键建造入口：金币够就放塔，不够就提示，不改变当前建造类型（可连续放置）
func _try_build(c: Vector2i) -> void:
	if build_kind < 0:
		return
	# 兜底：跳波等操作后可能残留一个「已重新上锁」的建造类型
	if not Tower.is_unlocked(build_kind):
		set_build_kind(-1)
		Sound.play("click")
		return
	var d: Dictionary = Tower.DATA[build_kind]
	var cost := int(d["cost"])
	if not GameState.spend(cost):
		Sound.play("click")
		_flash_info("金币不足：建造 %s 需要 %d 金（还差 %d）" % [d["name"], cost, cost - GameState.gold])
		return
	_place_tower(build_kind, c)
	_update_hover(get_viewport().get_mouse_position())


func _clear_selection() -> void:
	if selected != null and is_instance_valid(selected):
		selected.set_selected(false)
	selected = null
	if hover_tower != null and is_instance_valid(hover_tower):
		hover_tower.set_hovered(false)
	hover_tower = null
	if range_preview != null:
		range_preview.visible = false
	if ui != null:
		ui.hide_tower_popup()

# ---------------------------------------------------------------- 建造 / 出售

func _place_tower(k: int, c: Vector2i) -> void:
	var t := Tower.new()
	towers_root.add_child(t)
	t.setup(k, c)
	grid.set_blocked(c, true)
	grid.towers[grid.idx(c)] = t
	grid.refresh()
	_repath_all()
	Sound.play("place")
	Fx.flash(towers_root, t.global_position, Color(0.5, 1.0, 0.7), 0.5, 0.22)


func _sell(t) -> void:
	if t == null or not is_instance_valid(t):
		return
	var pos: Vector3 = t.global_position
	# 返还比例基础 50%，「废料回收」卡会往上加（封顶 90%，免得卖塔变成套利）
	var refund := clampf(float(GameState.buffs.get("refund", 0.5)), 0.0, 0.9)
	GameState.add_gold(int(float(t.value) * refund))
	grid.towers.erase(grid.idx(t.cell))
	grid.set_blocked(t.cell, false)
	t.queue_free()
	grid.refresh()
	_repath_all()
	Sound.play("sell")
	Fx.flash(towers_root, pos, Color(0.5, 0.6, 1.0), 0.4, 0.2)


func _repath_all() -> void:
	# 固定路线：建塔 / 出售不会改变敌人行进路线，无需重新寻路
	pass


func refresh_towers() -> void:
	for t in grid.towers.values():
		if t != null and is_instance_valid(t):
			t.recalc_and_rebuild()


## 花金币给当前选中的塔升一级（U 键 / 信息面板「升级」按钮）
func upgrade_selected() -> void:
	var t = selected
	if t == null or not is_instance_valid(t):
		return
	var cost: int = t.upgrade_cost()
	if cost < 0:
		# 满级了：还没变异就弹出三选一，已变异则只是提示
		if t.can_mutate():
			open_mutation_panel()
		else:
			_flash_info("已达最高等级 Lv.%d（已变异）" % Tower.MAX_LEVEL)
		return
	if not GameState.spend(cost):
		Sound.play("click")
		_flash_info("金币不足：升级需要 %d 金（还差 %d）" % [cost, cost - GameState.gold])
		return
	t.value += cost
	t.level_up()
	Sound.play("levelup")
	Fx.flash(towers_root, t.global_position, Color(0.55, 0.90, 1.0), 0.6, 0.25)
	Fx.ring(towers_root, t.global_position, Color(0.55, 0.90, 1.0), 0.5, 0.30)
	if ui != null:
		ui.set_info(t.info_text())
	if t.can_mutate():
		# 刚升到满级：直接把玩家的注意力引到「变异」上，别让他们以为没得升了
		_flash_info("已升到 Lv.%d 满级 —— 点浮窗「变异」选择最终形态" % Tower.MAX_LEVEL)


## 满级塔的「变异」入口：打开三选一面板。
## 面板打开时会暂停游戏（见 GameUI.show_mutations），关掉 / 选完由 UI 恢复暂停状态。
func open_mutation_panel() -> void:
	var t = selected
	if t == null or not is_instance_valid(t):
		return
	if not t.can_mutate():
		_flash_info("这座塔已经变异过了")
		return
	var mc: int = t.mutation_cost()
	if mc > 0 and GameState.gold < mc:
		Sound.play("click")
		_flash_info("变异需要 %d 金（还差 %d）" % [mc, mc - GameState.gold])
		return
	if ui != null:
		ui.show_mutations(t, Tower.mutations_for(t.kind))


## 玩家在变异面板里选定了方向 —— 一次性生效，之后不能再改
func apply_mutation(id: String) -> void:
	var t = selected
	if t == null or not is_instance_valid(t):
		return
	if not t.can_mutate():
		return
	var mc: int = t.mutation_cost()
	if mc < 0:
		return
	if not GameState.spend(mc):
		Sound.play("click")
		_flash_info("金币不足：变异需要 %d 金" % mc)
		return
	t.apply_mutation(id)
	t.value += mc          # 计入投入，出售时按比例返还
	var md: Dictionary = t.mutation_def()
	if md.is_empty():
		return
	var tint: Color = md["tint"]
	Sound.play("levelup")
	Fx.flash(towers_root, t.global_position, tint, 0.9, 0.4)
	Fx.ring(towers_root, t.global_position, tint, 0.7, 0.45)
	if ui != null:
		ui.show_tower_popup(t)
	_flash_info("%s 变异为「%s」" % [str(Tower.DATA[t.kind]["name"]), str(md["name"])])


## 出售当前选中的塔（信息面板「出售」按钮）
func sell_selected() -> void:
	var t = selected
	if t == null or not is_instance_valid(t):
		return
	_clear_selection()
	_sell(t)


## 在信息面板上短暂显示一条提示（避免被每帧刷新的 _update_info 立刻覆盖）
func _flash_info(text: String) -> void:
	_info_hold = 1.4
	if ui != null:
		ui.set_info(text)


## 公开给敌人（熔心之主）调用的一次性信息提示
func flash_info(text: String) -> void:
	_flash_info(text)


## 熔心之主召唤小怪：从两条古道的入口交替生成，血量 / 速度按倍率缩放
func spawn_lava_minion(kind: int, hp_mul: float = 1.0, speed_mul: float = 1.0) -> bool:
	if game_over or grid == null:
		return false
	if get_tree().get_nodes_in_group("enemies").size() >= MAX_LIVE_ENEMIES:
		return false
	var spawns := grid.reachable_spawns()
	if spawns.is_empty():
		return false
	spawn_cursor += 1
	var c: Vector2i = spawns[spawn_cursor % spawns.size()]
	var cells := grid.path_home_cells_from(c)
	if cells.is_empty():
		return false
	var start_pos: Vector3 = grid.spawn_world_for(c)
	var e := Enemy.new()
	enemies_root.add_child(e)
	# 熔心之主的召唤物不给击杀金币（reward_override = 0），并打标记用于统计召唤物上限
	e.set_meta("lava_summon", true)
	e.spawn(kind, start_pos, grid.cells_to_world(cells),
		Waves.hp_scale(GameState.wave, _wave_opts()) * hp_mul, GameState.wave,
		Vector2i(-1, -1), 0.0, 0.0, speed_mul, 0)
	Fx.ring(enemies_root, start_pos, Color(1.0, 0.45, 0.15), 1.8, 0.38)
	Fx.flash(enemies_root, start_pos + Vector3(0.0, 0.5, 0.0), Color(1.0, 0.48, 0.16), 1.0, 0.30)
	return true


## 熔心之主二阶段「岩浆团」：砸落销毁指定塔（不退金币，塔位恢复可建造）
func destroy_tower_by_lava(t) -> bool:
	if t == null or not is_instance_valid(t) or grid == null:
		return false
	var i: int = grid.idx(t.cell)
	if not grid.towers.has(i) or grid.towers[i] != t:
		return false
	if selected == t or hover_tower == t:
		_clear_selection()
	var pos: Vector3 = t.global_position
	grid.towers.erase(i)
	grid.set_blocked(t.cell, false)
	t.queue_free()
	grid.refresh()
	_repath_all()
	Sound.play("explosion")
	Fx.burst(towers_root, pos + Vector3(0.0, 0.8, 0.0), "fx_explosion", 2.4, 0.55)
	Fx.flash(towers_root, pos + Vector3(0.0, 1.0, 0.0), Color(1.0, 0.36, 0.08), 2.2, 0.55)
	Fx.ring(towers_root, pos + Vector3(0.0, 0.15, 0.0), Color(1.0, 0.42, 0.10), 1.8, 0.65)
	Fx.ring(towers_root, pos + Vector3(0.0, 0.20, 0.0), Color(1.0, 0.78, 0.30), 1.0, 0.45)
	_flash_info("熔心之主掷出的岩浆团砸落！一座塔被岩浆吞没了")
	return true


## 熔心之主充能进度：水晶处一圈逐渐变大的能量波纹（由敌人调用）
func crystal_energy_pulse(ratio: float) -> void:
	if grid != null and grid.has_method("crystal_energy_pulse"):
		grid.crystal_energy_pulse(ratio)


## 水晶能量充满爆发时的大特效（由敌人调用）
func crystal_burst_fx() -> void:
	if grid != null and grid.has_method("crystal_burst_fx"):
		grid.crystal_burst_fx()


func set_build_kind(k: int) -> void:
	# 未解锁的塔不能选（商店按钮本身已禁用，这里再兜一层）
	if k >= 0 and not Tower.is_unlocked(k):
		var d: Dictionary = Tower.DATA[k]
		_flash_info("%s 尚未解锁：第 %d 波开放" % [d["name"], Tower.unlock_wave(k)])
		return
	if build_kind == k:
		build_kind = -1
	else:
		build_kind = k
	if ui != null:
		ui.update_shop_highlight(build_kind)
		_update_hover(get_viewport().get_mouse_position())

# ---------------------------------------------------------------- 波次

## 熔心之主是否仍存活（在场上且未进入死亡流程）：终波无限出怪靠它决定是否继续补怪
func _lava_boss_alive() -> bool:
	for b in get_tree().get_nodes_in_group("lava_boss"):
		if b != null and is_instance_valid(b) and not bool(b.get("_dying")):
			return true
	return false

func start_wave(skip_boss_intro: bool = false) -> void:
	if wave_active or game_over:
		return
	# 每 10 波（第 10 波 / 无尽每 10 波）：开战前先弹本图压轴首领的机制介绍页，
	# 玩家点「开始战斗」后才带 skip_boss_intro = true 真正开波（返回整备则不开波）。
	var next_wave := GameState.wave + 1
	if not skip_boss_intro and Waves.is_big_boss_wave(next_wave) \
			and ui != null and ui.has_method("show_boss_intro"):
		var intro_opts := _wave_opts()
		ui.show_boss_intro(Waves.big_boss_kind(intro_opts), next_wave, intro_opts)
		return
	# 先标记「战斗中」再改波次：set_wave 会触发 UI 刷新，
	# 这样商店按「当前波」而不是「下一波」判断解锁，避免按钮提前亮起。
	wave_active = true
	GameState.wave_active = true
	GameState.set_wave(GameState.wave + 1)
	# 熔心喷发（只有声明了 erupt_waves 的图）：开波瞬间先封掉这次要烧的布防台（1 座或左右各 1 座），再放怪 ——
	# 塔没了这一波就只能靠剩下的扛，所以放在出怪队列之前，和「敌人到塔前」隔开一段时间。
	_erupt_lava_if_due()
	_wave_kills_start = GameState.total_kills
	_wave_leaks_start = GameState.total_leaks
	spawn_queue = Waves.plan(GameState.wave, _wave_opts())
	spawn_interval = Waves.spawn_interval(GameState.wave, spawn_queue.size(), _wave_opts())
	spawn_infinite = Waves.is_endless_wave(GameState.wave, _wave_opts())
	spawn_timer = 0.7
	spawn_cursor = randi()
	# 大首领的雾先铺好、它本人才会在这一波过半时出发（见 Waves.plan 的插入位置）
	_spawn_fog()
	_clear_selection()
	ui.set_wave_busy(true)
	Sound.play("wave")


func _spawn_next() -> void:
	if spawn_queue.is_empty():
		return
	# 固定路线：两条 lane 各有一个入口（右上 / 右下），出怪时交替走两条线，
	# 保证每一波都能同时压两边，玩家必须分兵防守。
	var spawns := grid.reachable_spawns()
	if spawns.is_empty():
		return
	var k: int = spawn_queue.pop_front()
	# 熔心之主：不走进口路线，直接现身在地图数据指定的熔岩湖格（boss_cell）
	if k == Enemy.Kind.VOLCANO_BOSS and grid.map_def.has("boss_cell"):
		var boss_cell: Vector2i = Vector2i(grid.map_def["boss_cell"])
		var boss_path: Array[Vector3] = []
		var b := Enemy.new()
		enemies_root.add_child(b)
		var boss_pos := grid.cell_to_world(boss_cell)
		b.spawn(k, boss_pos, boss_path,
			Waves.hp_scale(GameState.wave, _wave_opts()), GameState.wave,
			Vector2i(-1, -1), 0.0, 2.2)
		_play_boss_eruption(boss_pos, b)
		_flash_info("整湖火山喷发！熔心之主随火柱破浆而出。它平时无敌并不断召唤小怪，本波小怪会按固定节奏无限补充直到它被击败；它还会定时战吼让场上所有小怪加速 —— 击杀小怪积攒水晶能量，能量满时水晶爆发：它会眩晕并显形，所有塔无视射程都能攻击它！半血后立刻恢复无敌进入二阶段：召唤物更强，并会伸手从湖里抓起岩浆团砸毁 1~2 座塔")
		return
	# 大部分时候两条线交替出怪（保证两边都有人压），偶尔连发同一侧，制造「一边倒」的冲锋
	if spawns.size() > 1 and randf() > 0.25:
		spawn_cursor += 1
	var c: Vector2i = spawns[spawn_cursor % spawns.size()]
	# 碎冰者不走雪径：它自己挑一条「穿过湖面」的最短路，
	# swim 告诉 Enemy 哪一段在水里（下标按 cells 算，Enemy 内部再 +1 对上 path_world）。
	# 霜崽自己砸不开冰面：只有这张图的冰湖已经被碎冰者凿开过，它才跟着走水下段。
	var cells := grid.path_home_cells_from(c)
	var swim := Vector2i(-1, -1)
	if k == Enemy.Kind.ICEBREAKER or (k == Enemy.Kind.FROSTLING and GameState.ice_opened):
		var route := grid.swim_route_home(c)
		if not route.is_empty() and int(route.get("from", -1)) >= 0:
			cells = route["cells"]
			swim = Vector2i(int(route["from"]), int(route["to"]))
	# 火翼蝠魔不走出怪点：从中央熔岩湖岸破浆而出（没熔岩的图才回退到普通出怪点）。
	# 它先在湖面下待 FIREBAT_EMERGE 秒，喷发的火柱升到最高点时正好钻出来。
	var spawn_pos := grid.spawn_world_for(c)
	var emerge := 0.0
	var eruption := {}
	if k == Enemy.Kind.FIREBAT:
		eruption = _lava_emerge_spot()
		if not eruption.is_empty():
			spawn_pos = eruption["pos"]
			cells = eruption["cells"]
			emerge = float(EnemyData.FIREBAT_EMERGE)
	# 会「入口驻守」的首领（雪人王）由 Waves.plan 排到第一只：
	# 它一开波就在洞口蹲着，蹲满这一波出怪时长的一半才动身。
	var hold := 0.0
	if bool(Enemy.DATA[k].get("entrance_wait", false)):
		hold = Waves.entrance_hold(GameState.wave, spawn_queue.size() + 1)
	var e := Enemy.new()
	enemies_root.add_child(e)
	e.spawn(k, spawn_pos, grid.cells_to_world(cells),
		Waves.hp_scale(GameState.wave, _wave_opts()), GameState.wave, swim, hold, emerge)
	if not eruption.is_empty():
		_spawn_lava_eruption(spawn_pos)
	# 首领登场：信息面板闪现提示，玩家不会漏看
	if k == Enemy.Kind.BOSS:
		_flash_info("大首领出发了！它会给周围的敌人叠强化（更大、更肉、更快），半血后狂暴并召唤援军 —— 别让它贴着怪堆走")
		Sound.play("wave")
	elif k == Enemy.Kind.MINI_BOSS:
		_flash_info("小首领出现了！战吼会给周围小怪加速，半血召唤援军 —— 先集火它")
		Sound.play("wave")
	elif k == Enemy.Kind.SNOWKING:
		_flash_info("雪人王堵在入口滚雪球了！它把这波刚出门的杂兵卷进球里往前送，自己蹲到这一波出一半才动身 —— 别让它把整波都送过防线")
		Sound.play("wave")
	elif k == Enemy.Kind.ICEBREAKER and _ice_hint_wave != GameState.wave:
		# 每波只提示第一次，不然一次来 4 只会把信息面板刷屏
		_ice_hint_wave = GameState.wave
		_flash_info("碎冰者下水了！它会砸开冰面横穿冻湖，冰面上没有塔位 —— 把火力挪到它上岸的那一侧")
	elif k == Enemy.Kind.FROSTWEAVER and _weaver_hint_wave != GameState.wave:
		_weaver_hint_wave = GameState.wave
		_flash_info("霜语者出现了！它会给周围同伴套冰甲，护甲能吃下大量伤害 —— 先用喷火塔烧甲，或者直接点掉它")
	elif k == Enemy.Kind.FROSTLING and GameState.ice_opened and _spawnling_hint_wave != GameState.wave:
		# 冰面没通时它和小兵没区别，不值得提示；跟着冰洞下水才是这一只的特色
		_spawnling_hint_wave = GameState.wave
		_flash_info("霜崽跟着冰洞游过来了！冰面一旦被凿开，它们就会从水下抄近路过湖 —— 湖岸两侧都得留火力")
	elif k == Enemy.Kind.FIREBAT and _firebat_hint_wave != GameState.wave:
		# 每波只提示第一次：一波最多两只，同一条提示刷两遍只会占住信息面板
		_firebat_hint_wave = GameState.wave
		_flash_info("火翼蝠魔从熔岩湖里破浆而出了！它飞得快、血薄，记得优先点掉")
	elif k == Enemy.Kind.MAGMAGOLEM and _golem_hint_wave != GameState.wave:
		_golem_hint_wave = GameState.wave
		_flash_info("炎岩巨魔会顶出岩块封住附近的塔，让它哑火 4.5 秒 —— 看到「岩石封锁」就靠别处的塔补火力")


## 火翼蝠魔的破浆位置：从中央熔岩湖的岸格里挑一个，离水晶太近的不要
## （贴脸刷出来玩家没有反应时间）。
## 返回 {pos, cells}；没熔岩 / 没岸格时返回 {}，调用方回退到普通出怪点。
func _lava_emerge_spot() -> Dictionary:
	if grid == null or not grid.has_lava():
		return {}
	var shore := grid.lava_shore_cells()
	if shore.is_empty():
		return {}
	var cands: Array[Vector2i] = []
	for c in shore:
		var near_home := false
		for h in grid.home_cells:
			if absi(c.x - h.x) + absi(c.y - h.y) < 8:
				near_home = true
				break
		if not near_home:
			cands.append(c)
	if cands.is_empty():
		cands = shore
	var c: Vector2i = cands[randi() % cands.size()]
	var pos := grid.cell_to_world(c)
	pos.y = grid.lava_surface_y()
	return {"pos": pos, "cells": grid.path_home_cells_from(c)}


## 湖面喷发：和破浆的敌人同一帧生成，火柱升到最高点时蝠魔正好从火里钻出来。
## heavy = false 是小一号的「一柱顶穿一座塔位」，loud = false 用于同帧连喷多柱时只留一声爆炸。
func _spawn_lava_eruption(pos: Vector3, heavy: bool = true, loud: bool = true) -> void:
	var fx := LavaEruption.new()
	fx.name = "LavaEruption"
	fx.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(fx)
	fx.setup(pos, heavy)
	if loud:
		Sound.play("explosion", -5.0)


## 熔心之主登场演出：整湖连环火山大喷发，配合 Enemy._animate_lava_boss_emerge 的两段破浆 ——
## 前 3 柱先在湖心 + 双拳破浆的湖面位置炸开（石拳从岩浆里伸出），约 1.05 秒后湖心再炸一柱，
## 躯干与头骨随之升起。
func _play_boss_eruption(center: Vector3, boss: Node = null) -> void:
	var surf := grid.lava_surface_y()
	var p_left := Vector3(center.x - 3.9, surf, center.z + 2.9)
	var p_right := Vector3(center.x + 5.9, surf, center.z + 2.9)
	if boss != null and is_instance_valid(boss) and boss.get("_lava_model") != null:
		var hl = LavaBossModel.get_hand(boss.get("_lava_model"), -1)
		var hr = LavaBossModel.get_hand(boss.get("_lava_model"), 1)
		if hl is Node3D:
			p_left = Vector3((hl as Node3D).global_position.x, surf, (hl as Node3D).global_position.z)
		if hr is Node3D:
			p_right = Vector3((hr as Node3D).global_position.x, surf, (hr as Node3D).global_position.z)
	var pts := [
		Vector3(center.x, surf, center.z),
		p_left,
		p_right,
		Vector3(center.x, surf, center.z),
	]
	for i in range(pts.size()):
		if i > 0:
			await get_tree().create_timer(0.22 if i < 3 else 0.40).timeout
		if not is_instance_valid(self):
			return
		var fx := LavaEruption.new()
		fx.name = "BossEruption"
		fx.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(fx)
		fx.setup_wave(pts[i], 1.35 if i == 0 else (1.15 if i == 3 else 0.95))
		if i == 0:
			Fx.flash(self, pts[0] + Vector3(0.0, 2.0, 0.0), Color(1.0, 0.52, 0.10), 4.6, 0.85)
			Fx.ring(self, pts[0], Color(1.0, 0.38, 0.06), 7.2, 1.05)
			Fx.damage_number(self, pts[0] + Vector3(0.0, 5.0, 0.0),
				"熔心之主破岩而出!", Color(1.0, 0.58, 0.18), true)
			Sound.play("explosion", -3.0)
			Sound.play("wave")
			_shake_camera(0.55, 1.1)
		elif i == 3:
			# 双拳已扣住两岸，湖心再炸开，首领躯干破浆升起
			Fx.flash(self, pts[3] + Vector3(0.0, 1.6, 0.0), Color(1.0, 0.48, 0.08), 3.8, 0.75)
			Fx.ring(self, pts[3], Color(1.0, 0.36, 0.06), 6.2, 0.95)
			Sound.play("explosion", -4.0)
			_shake_camera(0.40, 0.85)


## 「熔心喷发」波次的专属演出：三个湖心喷口错峰爆开，每个都用整套大喷发特效
## （地表裂纹 + 六根副喷口 + 二次爆发 + 熔岩弹雨 + 落点溅痕），并给镜头一记震动。
func _play_lava_wave_fx(points: Array) -> void:
	for i in range(points.size()):
		if i > 0:
			await get_tree().create_timer(0.22).timeout
		var p: Vector3 = points[i]
		var fx := LavaEruption.new()
		fx.name = "LavaWaveEruption"
		fx.process_mode = Node.PROCESS_MODE_PAUSABLE
		add_child(fx)
		fx.setup_wave(p, 1.0)
		if i == 0:
			# 只在第一柱上标一次：三个喷口挨得近，逐个标字会叠成一团糊字
			Fx.damage_number(self, p + Vector3(0.0, 4.0, 0.0), "熔心喷发!",
				Color(1.0, 0.58, 0.18), true)
			Sound.play("explosion", -4.0)
			_shake_camera(0.38, 0.8)


## 镜头震动：只动 Camera3D 的 h_offset / v_offset，不改 cam_target，
## 所以玩家正在平移 / 缩放的视角不会被喷发演出抢走。
func _shake_camera(strength: float, duration: float) -> void:
	if cam == null or not is_instance_valid(cam):
		return
	var steps := 12
	var tw := create_tween()
	tw.set_parallel(true)
	for i in range(steps):
		var s := strength * (1.0 - float(i) / float(steps))
		var step_t := duration / float(steps)
		tw.tween_property(cam, "h_offset", randf_range(-s, s), step_t)
		tw.tween_property(cam, "v_offset", randf_range(-s, s), step_t)
	tw.chain().tween_property(cam, "h_offset", 0.0, 0.06)
	tw.parallel().tween_property(cam, "v_offset", 0.0, 0.06)


## 收集未封布防台与覆盖表：cover[k] = 能打到第 k 个路线格的布防台下标（空数组代表本来就够不到）
func _erupt_cover() -> Dictionary:
	var slots: Array[Vector2i] = []
	for c in grid.build_slots:
		if not grid.is_sealed(c):
			slots.append(c)
	var spos: Array[Vector3] = []
	for c in slots:
		spos.append(grid.cell_to_world(c))
	var cover_range := float(Tower.DATA[Tower.Kind.ARROW]["range"])
	var cover: Array = []
	for pc in grid.path_cells:
		var pp := grid.cell_to_world(pc)
		var ids: Array = []
		for si in range(spos.size()):
			if spos[si].distance_to(pp) <= cover_range:
				ids.append(si)
		cover.append(ids)
	return {"slots": slots, "cover": cover}


## 挑一座布防台来烧：**优先空台（没有塔）**，其次才烧有塔的台；同档内 prefer_left
## 控制优先左半还是右半，另一侧兜底，并保证烧完后原本能打到的路线格仍然打得到。
## 覆盖标准取箭塔基础射程（常规塔里最长）；入口 / 水晶边那种从任何布防台都够不到的格子
## 本来就不参与比较，否则火山图永远过不了校验。
func _erupt_slot_one(prefer_left: bool) -> Array:
	var info := _erupt_cover()
	var slots: Array = info["slots"]
	var cover: Array = info["cover"]
	var mid := float(GameGrid.COLS) * 0.5

	# 0=优先侧空台、1=另一侧空台、2=优先侧有塔、3=另一侧有塔
	var pools: Array = [[], [], [], []]
	for i in range(slots.size()):
		if not _keeps_cover(cover, i, -1):
			continue
		var on_pref := (float(slots[i].x) < mid) == prefer_left
		var has_tower := grid.tower_at(slots[i]) != null
		var bucket := (0 if on_pref else 1) + (2 if has_tower else 0)
		pools[bucket].append(slots[i])
	for pool in pools:
		if not pool.is_empty():
			return [pool[randi() % pool.size()]]
	return []


## 某一次喷发左右各烧一座（erupt_pair_waves）：同样优先没有塔的空台，且整体仍要保住全线覆盖。
func _erupt_slot_pair() -> Array:
	var info := _erupt_cover()
	var slots: Array = info["slots"]
	var cover: Array = info["cover"]
	var mid := float(GameGrid.COLS) * 0.5
	var left: Array = []
	var right: Array = []
	for i in range(slots.size()):
		if float(slots[i].x) < mid:
			left.append(i)
		else:
			right.append(i)
	var best_empty := -1
	var best: Array = []
	for li in left:
		for ri in right:
			if not _keeps_cover(cover, int(li), int(ri)):
				continue
			var empty_n := (1 if grid.tower_at(slots[int(li)]) == null else 0) \
				+ (1 if grid.tower_at(slots[int(ri)]) == null else 0)
			if empty_n > best_empty:
				best_empty = empty_n
				best = [[slots[int(li)], slots[int(ri)]]]
			elif empty_n == best_empty:
				best.append([slots[int(li)], slots[int(ri)]])
	if best.is_empty():
		return []
	return best[randi() % best.size()]


## 去掉 li / ri 两座布防台（ri 传 -1 表示只去掉一座）后，每个路线格仍至少有一座能打到
func _keeps_cover(cover: Array, li: int, ri: int) -> bool:
	for item in cover:
		var ids: Array = item
		if ids.is_empty():
			continue
		var hit := false
		for si in ids:
			var idx := int(si)
			if idx != li and idx != ri:
				hit = true
				break
		if not hit:
			return false
	return true


## 烧掉一个布防台：台上有塔就走吞塔流程（连塔带台一起封），空台则直接封死 + 留岩浆口。
func _burn_build_slot(c: Vector2i) -> void:
	var t = grid.tower_at(c)
	if t != null and is_instance_valid(t):
		_swallow_tower(t)
		return
	if grid.is_sealed(c):
		return
	grid.seal_slot(c)
	var pos: Vector3 = grid.cell_to_world(c)
	_spawn_lava_eruption(pos, false, false)
	_spawn_lava_scar(c)
	Fx.flash(self, pos + Vector3(0.0, 0.6, 0.0), Color(1.0, 0.48, 0.12), 0.9, 0.30)
	Fx.sparks(self, pos + Vector3(0.0, 0.2, 0.0), Vector3.UP,
		Color(1.0, 0.62, 0.18), 12, 0.5, 4.0, 0.2, 0.4)
	grid.refresh()


## 熔心喷发：火山图在 MapDefs 声明过的波次开波时整湖暴动，每次烧掉一座布防台
## （3 / 9 波左右交替各 1 座；erupt_pair_waves 里的第 6 波左右各烧 1 座，全图合计 4 个），
## 没有不破坏路线覆盖的位置时宁可不封台。
func _erupt_lava_if_due() -> int:
	var waves: Array = _erupt_waves()
	if waves.is_empty() or not waves.has(GameState.wave):
		return 0
	var idx := waves.find(GameState.wave)
	var pair_waves: Array = grid.map_def.get("erupt_pair_waves", [])
	var prefer_left := idx % 2 == 0
	var picked: Array = []
	if pair_waves.has(GameState.wave):
		picked = _erupt_slot_pair()
	else:
		picked = _erupt_slot_one(prefer_left)
	_clear_selection()
	for c in picked:
		_burn_build_slot(c)
	# 湖面错峰炸开三柱「熔心喷发」专属大特效：地表裂纹、副喷口、二次爆发和熔岩弹雨
	# 都放在 LavaEruption 的 wave 模式里，被烧的布防台另有轻版喷口 + 常驻岩浆口。
	var lake: Array[Vector2i] = grid.lava_cells()
	lake.shuffle()
	var pts: Array[Vector3] = []
	for i in range(mini(3, lake.size())):
		var p := grid.cell_to_world(lake[i])
		p.y = grid.lava_surface_y()
		pts.append(p)
	_play_lava_wave_fx(pts)
	if picked.is_empty():
		_flash_info("熔心喷发了！湖面翻涌，但为了保住全线覆盖，这次没有封死布防台")
	elif picked.size() >= 2:
		_flash_info("熔心喷发了！左右各烧掉一座布防台（台上的炮塔一并吞没，不退钱）；剩余布防台仍能覆盖整条路线")
	else:
		var c: Vector2i = picked[0]
		var side := "左侧" if float(c.x) < float(GameGrid.COLS) * 0.5 else "右侧"
		_flash_info("熔心喷发了！%s烧掉一座布防台（台上的炮塔一并吞没，不退钱）；剩余布防台仍能覆盖整条路线" % side)
	return picked.size()


## 一张塔被岩浆从底下顶穿：从网格里摘掉（不退金币，这不是玩家主动拆塔），
## 这一格**永久封死**并留下一个常驻的岩浆口 —— 玩家不能在这里补塔。
func _swallow_tower(t) -> void:
	if t == null or not is_instance_valid(t):
		return
	var pos: Vector3 = t.global_position
	var c: Vector2i = t.cell
	grid.towers.erase(grid.idx(c))
	grid.set_blocked(c, false)
	grid.seal_slot(c)
	t.queue_free()
	grid.refresh()
	_repath_all()
	_spawn_lava_eruption(pos, false, false)
	_spawn_lava_scar(c)
	Fx.flash(towers_root, pos, Color(1.0, 0.52, 0.10), 1.1, 0.32)
	Fx.sparks(towers_root, pos + Vector3(0.0, 0.3, 0.0), Vector3.UP,
		Color(1.0, 0.68, 0.20), 10, 0.6, 4.5, 0.22, 0.45)


## 在被封死的塔位上留一个常驻岩浆口。同一个格子只留一个（重复封不动它）。
func _spawn_lava_scar(c: Vector2i) -> void:
	if scars_root == null:
		return
	var n := "Scar_%d_%d" % [c.x, c.y]
	if scars_root.has_node(n):
		return
	var scar := LavaScar.new()
	scar.name = n
	scars_root.add_child(scar)
	scar.setup(grid.cell_to_world(c))


## 本图的喷发波次（只有火山图在 MapDefs 里写了 erupt_waves）
func _erupt_waves() -> Array:
	var a = grid.map_def.get("erupt_waves", [])
	if a is Array:
		var out: Array = a
		return out
	return []


## 大首领的迷雾：开波时铺在路上，整波存在，收波 / 清场时消失。
## 只有「会放雾」的首领（默认的烬冠祭司 BOSS）才铺 —— 霜渊的雪人王已经有滚雪球
## 那套「收进无敌球」的规则了，再叠一层雾会让玩家分不清是哪种"打不到"。
func _spawn_fog() -> void:
	_clear_fog()
	if fog_root == null:
		return
	if not Waves.is_big_boss_wave(GameState.wave):
		return
	if Waves.big_boss_kind(_wave_opts()) != Enemy.Kind.BOSS:
		return

	# 候选点：每条路线在 FOG_RATIO_MIN ~ MAX 之间等分取 FOG_SAMPLES_PER_ROUTE 个点。
	# 太靠入口 = 白送一段无敌路；太靠家 = 玩家来不及反应，所以两头都夹住。
	var cands: Array = []
	var route_count := 0
	for c in grid.reachable_spawns():
		var cells := grid.path_home_cells_from(c)
		if cells.size() < 6:
			continue
		var route_idx := route_count
		route_count += 1
		var samples := int(EnemyData.FOG_SAMPLES_PER_ROUTE)
		for i in range(samples):
			var t := float(i) / float(maxi(samples - 1, 1))
			var r := lerpf(float(EnemyData.FOG_RATIO_MIN), float(EnemyData.FOG_RATIO_MAX), t)
			var idx := clampi(int(round(float(cells.size() - 1) * r)), 1, cells.size() - 2)
			cands.append({"pos": grid.cell_to_world(cells[idx]), "route": route_idx})
	cands.shuffle()

	# 雾团之间必须隔开：叠在一起只会变成一大团，起不到「分多段拦路」的作用。
	# 同时按路线平摊上限：3 团在两路图上最多 2+1，不会全挤在同一侧。
	var want := int(EnemyData.FOG_BANK_COUNT)
	var per_route := int(ceil(float(want) / float(maxi(route_count, 1))))
	var min_gap := float(EnemyData.FOG_RADIUS) * 1.7
	var picked: Array[Vector3] = []
	var picked_per_route := {}
	for cand in cands:
		if picked.size() >= want:
			break
		var ri := int(cand["route"])
		if int(picked_per_route.get(ri, 0)) >= per_route:
			continue
		var p: Vector3 = cand["pos"]
		var ok := true
		for q in picked:
			if Vector2(p.x - q.x, p.z - q.z).length() < min_gap:
				ok = false
				break
		if not ok:
			continue
		picked.append(p)
		picked_per_route[ri] = int(picked_per_route.get(ri, 0)) + 1

	for p in picked:
		var bank := FogBank.new()
		bank.name = "FogBank"
		bank.position = p
		fog_root.add_child(bank)

	if not picked.is_empty():
		_flash_info("大首领在路上铺了白雾！雾里的敌人看不见、也打不到 —— 等它们自己走出来再集火")
		Sound.play("wave", -6.0)


func _clear_fog() -> void:
	if fog_root == null:
		return
	for c in fog_root.get_children():
		fog_root.remove_child(c)
		c.queue_free()


## 冰洞去重：同一个入口格只播一次碎冰特效、只留一个冰洞（返回 true 表示首次破冰）
func register_ice_hole(key: String) -> bool:
	if _ice_hole_keys.has(key):
		return false
	_ice_hole_keys[key] = true
	return true


## 收波时解除炎岩巨魔的岩石封锁，别把上一波的封塔带进休整 / 下一波
func _clear_rock_seals() -> void:
	for t in get_tree().get_nodes_in_group("towers"):
		if t != null and is_instance_valid(t) and t.has_method("clear_rock_seal"):
			t.call("clear_rock_seal")


## 本图的波次开关（喂给 Waves.plan / Waves.preview）：完全由地图数据决定。
## 不写死地图 id —— 以后再加一张有冰湖的图，只要在 MapDefs 里打个标记就行。
func _wave_opts() -> Dictionary:
	var opts := {}
	if grid == null:
		return opts
	var md: Dictionary = grid.map_def
	# 碎冰者要有水面才成立（没水的图它连「抄近路」都无从谈起）
	if bool(md.get("icebreaker", false)) and grid.has_water():
		opts["icebreaker"] = true
		# 霜崽是碎冰者的「跟班」：它得等冰面被凿开才能下水，所以只在同一张冰图上出现
		opts["frostling"] = true
	if bool(md.get("frostweaver", false)):
		opts["frostweaver"] = true
	# 炎龙洞穴的专属精英：熔岩恶魔从第 6 波起混入
	if bool(md.get("hellfire", false)):
		opts["hellfire"] = true
	# 炎龙洞穴的常规小怪：火苗小鬼从第 1 波就混编
	if bool(md.get("fireimp", false)):
		opts["fireimp"] = true
	# 炎龙洞穴的岩石重甲：炎岩巨魔从第 6 波起出现
	if bool(md.get("magmagolem", false)):
		opts["magmagolem"] = true
	# 炎龙洞穴的飞行辅助：火翼蝠魔从第 4 波起出现
	if bool(md.get("firebat", false)):
		opts["firebat"] = true
	# 本图的压轴首领：霜渊是雪人王（丢雪球压塔攻速），没配置就还是通用大首领
	if bool(md.get("snowking", false)):
		opts["big_boss"] = Enemy.Kind.SNOWKING
	# 本图的小首领：霜渊是霜松（第 5 波），没配置就还是通用小首领
	if bool(md.get("pineboss", false)):
		opts["mini_boss"] = Enemy.Kind.PINELORD
	# 第三关不设小首领：第 5 波不弹「首领波」，第 10 波也不带小首领护卫
	if bool(md.get("no_mini_boss", false)):
		opts["no_mini_boss"] = true
	# 本图的压轴首领：炎龙洞穴是熔心之主（熔岩湖固定 boss，召唤 + 水晶能量爆发 + 二阶段抓岩浆砸塔）
	if bool(md.get("lavaboss", false)):
		opts["big_boss"] = Enemy.Kind.VOLCANO_BOSS
	# 地图级血量倍率：跨关保留的遗物会逐关累积，后两关靠它补偿一点难度
	opts["hp_mul"] = float(md.get("hp_mul", 1.0))
	return opts


func _end_wave() -> void:
	wave_active = false
	spawn_infinite = false
	GameState.wave_active = false
	_clear_fog()
	_clear_rock_seals()
	# 波间休整时刷新一次商店：这一波结束后新解锁的塔要立刻可点
	if ui != null:
		ui.refresh()

	# 波间收入 = 利息（要封顶，否则本金越大利息越多，越到后期越不缺钱）
	var interest := mini(int(float(GameState.gold) * float(GameState.buffs["interest"])), INTEREST_CAP)
	if interest > 0:
		GameState.add_gold(interest)

	# 「守夜人」：每波结束回复生命（最多不超过开局上限，避免无限叠甲）
	var regen := int(GameState.buffs.get("life_regen", 0))
	if regen > 0 and GameState.lives < GameState.START_LIVES:
		GameState.lives = mini(GameState.lives + regen, maxi(GameState.START_LIVES, GameState.lives))
		GameState.lives_changed.emit(GameState.lives)

	var kills := GameState.total_kills - _wave_kills_start
	var leaks := GameState.total_leaks - _wave_leaks_start

	var relic_due := RELIC_WAVES.has(GameState.wave)
	ui.set_wave_busy(false)

	if GameState.wave == Waves.TOTAL:
		won = true
		game_over = true
		GameState.running = false
		GameState.best_wave = maxi(GameState.best_wave, GameState.wave)
		GameState.save_best()
		# 前两章第十波先选完遗物再自动前往下一章；
		# 终章打完熔心之主不再给遗物，心脏融合 + 光波清场后直接恭喜通关
		if relic_due and MapDefs.next_id(map_id) != "":
			var final_cards := Cards.offer(3, taken_cards)
			if final_cards.size() > 0:
				_pending_end_after_cards = true
				ui.show_wave_result(kills, leaks, final_cards)
				return
		_finish_chapter()
		return

	# 只有第 5 / 10 波结束才给遗物；其余波次不再弹三选一
	if not relic_due:
		_save_run()
		_show_pending_unlock()
		return

	# 下一波解锁的新塔：等卡牌面板关掉后再提示，避免被面板挡住
	var next_wave := GameState.wave + 1
	var fresh := Tower.unlocked_at(next_wave)
	if not fresh.is_empty():
		var names: Array[String] = []
		for k in fresh:
			names.append(str(Tower.DATA[k]["name"]))
		_pending_unlock_msg = "新解锁：%s（下波可建造）" % "、".join(names)

	var cards := Cards.offer(3, taken_cards)
	if cards.size() > 0:
		ui.show_wave_result(kills, leaks, cards)
	else:
		_show_pending_unlock()


## 显示波次结束后暂存的「新解锁」提示（卡牌面板关闭后调用）
func _show_pending_unlock() -> void:
	if _pending_unlock_msg == "":
		return
	_flash_info(_pending_unlock_msg)
	_pending_unlock_msg = ""


## 第十波打完调用：前两章选完遗物后自动切图，终章心脏融合 / 光波清场后直接弹「恭喜通关」结算
func _finish_chapter() -> void:
	if MapDefs.next_id(map_id) != "":
		go_to_next_map()
		return
	GameState.clear_run_save()
	if ui != null:
		ui.show_end(true)


# ---------------------------------------------------------------- 第三关 boss 死亡过场
#
# 熔心之主死亡后缓缓沉入岩浆（Enemy._sink_into_lava，约 2.55 秒），
# 随后它的赤红熔火心脏从湖底升起、飞向基地水晶并慢慢融合：
# 水晶被强化、焰心回补，光波清除所有残敌，世界得救；过场结束后才结算第 10 波并进入通关流程。
# 整个过场强制 1x 速度播放。

## 由 Enemy._sink_into_lava() 调用；origin 是熔岩湖中心（boss 格修正后的世界坐标）
func play_lava_boss_heart_finale(origin: Vector3) -> void:
	if _finale_active or game_over or grid == null:
		return
	_finale_active = true
	# 终章过场期间停止一切出怪：清掉主队列里还没刷完的怪并关掉无限补充
	spawn_infinite = false
	spawn_queue.clear()
	spawn_timer = 0.0
	_heart_t = 0.0
	_force_speed_one()
	_flash_info("熔心之主缓缓沉入岩浆……湖底有一股赤红的光正在升起")
	_info_hold = 3.2
	var target := grid.crystal_world_position() + Vector3(0.0, 1.55, 0.0)
	var rise_end := origin + Vector3(0.0, 2.35, 0.0)
	var arc_mid := origin.lerp(target, 0.5) + Vector3(0.0, 3.4, 0.0)
	# 先造好心脏藏在湖面之下，这样后面的补间链能直接绑定节点（延迟再创建会拿到 null）
	var heart := _spawn_boss_heart(origin)
	if heart == null:
		_finale_active = false
		return
	var tw := create_tween()
	# 等 boss 沉得差不多，心脏才破浆而出
	tw.tween_interval(2.05)
	tw.tween_callback(func() -> void:
		if not is_instance_valid(heart):
			return
		heart.visible = true
		Fx.flash(enemies_root, origin + Vector3(0.0, 0.4, 0.0), Color(1.0, 0.34, 0.14), 2.6, 0.55)
		Fx.ring(enemies_root, origin, Color(1.0, 0.45, 0.10), 3.2, 0.70)
		Fx.ring(enemies_root, origin, Color(0.95, 0.18, 0.18), 2.4, 0.60)
		Sound.play("wave")
	)
	tw.tween_property(heart, "global_position", rise_end, 1.90) \
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_property(heart, "scale", Vector3.ONE * 1.05, 1.90)
	tw.parallel().tween_property(heart, "rotation:y", 1.8, 1.90)
	tw.tween_callback(func() -> void:
		_flash_info("熔心之主的心脏破浆而出！赤红晶心与熔火交织，正缓缓飞向终焉水晶……")
		_info_hold = 2.6
		if enemies_root != null and is_instance_valid(enemies_root):
			Fx.ring(enemies_root, origin, Color(1.0, 0.26, 0.14), 3.6, 0.8)
			Fx.flash(enemies_root, rise_end, Color(1.0, 0.42, 0.20), 1.8, 0.45)
		Sound.play("levelup")
	)
	# 先抬升划出一道弧线，再缓缓扑向基地水晶
	tw.tween_property(heart, "global_position", arc_mid, 1.25).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(heart, "rotation:y", 3.6, 1.25)
	tw.tween_property(heart, "global_position", target, 1.35) \
		.set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.parallel().tween_property(heart, "rotation:y", 5.2, 1.35)
	# 抵达水晶后慢慢融进去，融完才爆发光波清场
	tw.tween_callback(func() -> void:
		_start_heart_fusion(heart, target)
	)
	tw.tween_interval(2.60)
	tw.tween_callback(func() -> void:
		_finale_active = false
		if not game_over and wave_active and get_tree().get_nodes_in_group("enemies").is_empty():
			_end_wave()
	)


func _spawn_boss_heart(origin: Vector3) -> Node3D:
	if game_over or not is_instance_valid(self) or enemies_root == null:
		return null
	var heart := LavaBossHeart.build(1.15)
	heart.name = "LavaBossHeart"
	enemies_root.add_child(heart)
	heart.global_position = origin + Vector3(0.0, -2.6, 0.0)
	heart.scale = Vector3.ONE * 0.35
	heart.rotation.y = -0.5
	heart.visible = false
	_heart_node = heart
	return heart


## 心脏贴合水晶后慢慢熔入晶核（约 1.45 秒），融完才由 _absorb_boss_heart 爆发光波清场
func _start_heart_fusion(heart: Node3D, target: Vector3) -> void:
	if heart == null or not is_instance_valid(heart):
		return
	_flash_info("赤红心脏贴上了终焉水晶……正在一点点融进晶核")
	_info_hold = 2.4
	Sound.play("levelup", -6.0)
	var tw := heart.create_tween()
	tw.tween_property(heart, "global_position", target - Vector3(0.0, 0.85, 0.0), 1.45) \
		.set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(heart, "scale", Vector3.ONE * 0.55, 1.45)
	tw.parallel().tween_property(heart, "rotation:y", 7.2, 1.45)
	tw.tween_callback(func() -> void:
		if enemies_root != null and is_instance_valid(enemies_root):
			Fx.ring(enemies_root, target, Color(1.0, 0.30, 0.12), 2.6, 0.8)
			Fx.flash(enemies_root, target, Color(1.0, 0.45, 0.18), 1.4, 0.45)
	)
	tw.tween_callback(_absorb_boss_heart)


func _absorb_boss_heart() -> void:
	var heart := _heart_node
	_heart_node = null
	if grid == null or not is_instance_valid(grid):
		return
	var p := grid.crystal_world_position()
	grid.empower_crystal()
	Fx.flash(self, p, Color(1.0, 0.52, 0.28), 3.8, 0.75)
	Fx.flash(self, p, grid._crystal_glow, 3.0, 0.65)
	Fx.ring(self, p, Color(1.0, 0.78, 0.30), 6.8, 1.25)
	Fx.ring(self, p, Color(1.0, 0.26, 0.14), 5.4, 1.05)
	Fx.bolt_burst(self, p, Color(1.0, 0.38, 0.16), 4.0, 0.55)
	Sound.play("levelup")
	Sound.play("wave")
	# 水晶被心脏强化：顺带回补一点焰心（生命），并给出清晰提示
	var heal := mini(5, maxi(0, GameState.START_LIVES - GameState.lives))
	if heal > 0:
		GameState.lives += heal
		GameState.lives_changed.emit(GameState.lives)
		Fx.damage_number(self, p + Vector3(0.0, 2.4, 0.0), "水晶强化 +%d 焰心" % heal,
			Color(0.80, 1.0, 0.82), true)
	_play_victory_light_wave(p)
	_purge_all_enemies()
	Fx.damage_number(self, p + Vector3(0.0, 3.2, 0.0), "恭喜通关!",
		Color(1.0, 0.92, 0.55), true)
	_flash_info("恭喜通关！净化光波清除了地图上所有蚀者，熔心之主的赤红心脏已融入终焉水晶，世界得救了")
	_info_hold = 5.5
	if heart != null and is_instance_valid(heart):
		var melt := heart.create_tween()
		melt.tween_property(heart, "scale", Vector3.ONE * 0.02, 0.35) \
			.set_ease(Tween.EASE_IN)
		melt.tween_callback(heart.queue_free)


## 心脏融合时的净化光波：一记铺满全图的白金色光环从水晶向外扩散
func _play_victory_light_wave(p: Vector3) -> void:
	var wave := MeshInstance3D.new()
	wave.name = "VictoryLightWave"
	var cm := CylinderMesh.new()
	cm.top_radius = 1.0
	cm.bottom_radius = 1.0
	cm.height = 0.06
	cm.radial_segments = 48
	wave.mesh = cm
	var wm := StandardMaterial3D.new()
	wm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wm.albedo_color = Color(1.0, 0.92, 0.72, 0.72)
	wm.emission_enabled = true
	wm.emission = Color(1.0, 0.85, 0.55)
	wm.emission_energy_multiplier = 1.4
	wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wm.cull_mode = BaseMaterial3D.CULL_DISABLED
	wave.material_override = wm
	wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(wave)
	wave.global_position = Vector3(p.x, grid.lava_surface_y() + 0.15, p.z)
	var tw := wave.create_tween()
	tw.set_parallel(true)
	tw.tween_property(wave, "scale", Vector3(60.0, 1.0, 60.0), 0.95) \
		.set_ease(Tween.EASE_OUT)
	tw.tween_property(wm, "albedo_color:a", 0.0, 0.95)
	tw.chain().tween_callback(wave.queue_free)
	Fx.flash(self, p, Color(1.0, 0.95, 0.82), 7.0, 0.75)
	Fx.ring(self, p, Color(1.0, 0.88, 0.50), 22.0, 1.10)
	Fx.ring(self, p, Color(1.0, 0.34, 0.16), 32.0, 1.30)
	Sound.play("explosion", -6.0)
	Sound.play("wave")
	_shake_camera(0.28, 0.65)


## 光波清场：直接结算地图上所有残存敌人（不吃无敌 / 护盾 / 隐身），让通关演出干净收尾
func _purge_all_enemies() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		if e == null or not is_instance_valid(e) or bool(e.get("_dying")):
			continue
		Fx.flash(self, e.global_position + Vector3(0.0, 0.6, 0.0),
			Color(0.98, 0.86, 1.0), 0.9, 0.30)
		e.call("_die")


func choose_card(id: String) -> void:
	taken_cards[id] = int(taken_cards.get(id, 0)) + 1
	Cards.apply(id, self)
	refresh_towers()
	ui.hide_cards()
	ui.refresh()
	_show_pending_unlock()
	Sound.play("levelup")
	if _pending_end_after_cards:
		_pending_end_after_cards = false
		_finish_chapter()
		return
	# 地图切换补选遗物：一次选完继续弹下一张，全部补完再提示
	if _backfill_picks_left > 0:
		_backfill_picks_left -= 1
		if _backfill_picks_left > 0:
			call_deferred("_offer_backfill_card")
		else:
			_flash_info("已补齐前面章节缺失的遗物（共补选 %d 张）" % _backfill_total)
			_backfill_total = 0
	_save_run()


## 地图切换补选遗物：每选一张少一张，直到把前面章节缺的次数补满
func _offer_backfill_card() -> void:
	if _backfill_picks_left <= 0 or ui == null:
		return
	var cards := Cards.offer(3, taken_cards)
	if cards.is_empty():
		_backfill_picks_left = 0
		return
	ui.show_cards(cards, "补选遗物（还差 %d 张）—— 选择一张强化卡" % _backfill_picks_left)


## 目标章节之前「本该已经拿到」的遗物数量：前面每张地图各给 RELIC_WAVES.size() 次
func _expected_relics_before(id: String) -> int:
	var n := 0
	for mid in MapDefs.ids():
		if mid == id:
			break
		n += RELIC_WAVES.size()
	return n


## 当前已拿遗物数量（taken_cards 各卡次数之和）
func _owned_relic_count() -> int:
	var n := 0
	for v in taken_cards.values():
		n += int(v)
	return n

# ---------------------------------------------------------------- 地图切换

## 切换到指定地图：重载唯一的游戏场景，目标地图靠 MapDefs.pending_id 传递。
## 金币 / 焰心 / 波次 / 塔都从头开始，但遗物（buff + 已拿卡牌计数）打包进 GameState 带走。
## 如果是靠地图切换工具跳到后面的章节、前面章节的遗物没拿够，新地图开场会用三选一逐次补选。
func go_to_map(id: String) -> void:
	if not MapDefs.has(id):
		push_warning("Main: 未知地图 id = %s" % id)
		return
	GameState.carry_relics(GameState.buffs, taken_cards)
	GameState.pending_relic_picks = maxi(_expected_relics_before(id) - _owned_relic_count(), 0)
	MapDefs.pending_id = id
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().change_scene_to_file(MapDefs.MAIN_SCENE)


## 第十波守住后自动前往下一章（局内资源从零开始，遗物保留）
func go_to_next_map() -> void:
	var nid: String = MapDefs.next_id(map_id)
	if nid == "":
		_flash_info("已经是最后一张地图了")
		return
	go_to_map(nid)


# ---------------------------------------------------------------- 测试工具

## 测试用：跳到指定波次并立即开战（直接测某一波的首领 / 阵容）
func debug_jump_wave(target: int) -> void:
	_debug_prepare(target)
	start_wave(true)      # 测试直接开战，不弹首领介绍页


## 测试用：只把波次指针挪到目标波（下一波就是该波），不立刻开战
func debug_set_wave(target: int) -> void:
	_debug_prepare(target)
	if ui != null:
		ui.refresh()


## 清场 + 复位结算状态，再把波次设成 target - 1（开战后正好是 target）
func _debug_prepare(target: int) -> void:
	var wave := clampi(target, 1, 999)
	wave_active = false
	GameState.wave_active = false
	_pending_unlock_msg = ""
	spawn_queue.clear()
	spawn_timer = 0.0
	spawn_interval = 0.0
	spawn_infinite = false
	game_over = false
	won = false
	GameState.running = true
	_clear_selection()
	_debug_clear_units()
	# 关掉暂停 / 结算 / 卡牌 / 波次结算 / 变异这些会挡住操作的弹窗
	get_tree().paused = false
	if ui != null:
		ui.close_mutation_panel()
		ui.show_pause(false)
		ui.hide_end()
		ui.hide_cards()
		ui.hide_wave_result()
	GameState.set_wave(wave - 1)
	_last_lives = GameState.lives
	if ui != null:
		ui.refresh()


## 测试用：一键清怪。清空场上敌人 + 本波还没刷出来的队列；
## 如果正在战斗中，这一波会直接结算并弹出三选一卡。
func debug_clear_enemies() -> void:
	_debug_clear_units()
	spawn_queue.clear()
	spawn_timer = 0.0
	spawn_interval = 0.0
	spawn_infinite = false
	_flash_info("测试：已清空场上敌人")


## 直接移除场上所有敌人与飞行中的子弹（不走伤害结算，不给金币 / 击杀数）
func _debug_clear_units() -> void:
	_clear_fog()
	_clear_rock_seals()
	for e in get_tree().get_nodes_in_group("enemies"):
		if e != null and is_instance_valid(e):
			e.queue_free()
	if towers_root != null:
		for c in towers_root.get_children():
			if c is Bullet:
				c.queue_free()


## 上帝模式：在**任意格子**刷怪（面板由 GameUI 提供，F2 开关）。
##
## 不需要路线格：path_home_cells_from() 对非路线格会挑「离它最近的那一格路线」，
## 从那里顺着 lane 回家，所以点水面 / 岩石 / 塔旁边都能出怪。
## 血量 = 当前波次成长 × 面板上的倍率，用来现场压测某座塔的输出够不够。
func debug_spawn_at(kind: int, c: Vector2i, count: int = 1, hp_mult: float = 1.0) -> int:
	if grid == null or game_over or not grid.in_bounds(c):
		return 0
	var cells := grid.path_home_cells_from(c)
	if cells.is_empty():
		return 0
	# 碎冰者沿雪径走、只在湖面那一段砸冰抄近道 —— 路线由 swim_route_home() 给。
	# 没水的图，或者这条线根本不经过水，就老老实实走雪径：别为了「会游泳的怪」
	# 算出一条横穿草坪的直线路径。
	# **霜崽自己不碎冰**：冰面没被碎冰者凿开之前，上帝模式刷出来的霜崽也走大路
	# （和正式波次用同一条规则，测试时看到的就是玩家看到的行为）。
	var swim := Vector2i(-1, -1)
	var can_swim := kind == Enemy.Kind.ICEBREAKER \
		or (kind == Enemy.Kind.FROSTLING and GameState.ice_opened)
	if can_swim and grid.has_water():
		var route := grid.swim_route_home(c)
		if not route.is_empty() and int(route.get("from", -1)) >= 0:
			cells = route["cells"]
			swim = Vector2i(int(route["from"]), int(route["to"]))
	var path := grid.cells_to_world(cells)
	var base_pos := grid.cell_to_world(c)
	var n := clampi(count, 1, 12)
	for i in n:
		# 多只时在格子里摊成一小圈，否则它们会完全重叠、看起来只出了一只
		var off := Vector3.ZERO
		if n > 1:
			var a := TAU * float(i) / float(n)
			off = Vector3(cos(a), 0.0, sin(a)) * (GameGrid.CELL * 0.30)
		var e := Enemy.new()
		enemies_root.add_child(e)
		e.spawn(kind, base_pos + off, path,
			Waves.hp_scale(GameState.wave, _wave_opts()) * hp_mult, GameState.wave, swim)
	Fx.flash(enemies_root, base_pos, Color(1.0, 0.55, 0.45), 0.55, 0.25)
	Sound.play("place")
	return n


func _on_lives_changed(v: int) -> void:
	if ui != null:
		ui.refresh()
	if v < _last_lives and grid != null:
		grid.on_base_hit()
	_last_lives = v
	if v <= 0 and not game_over:
		game_over = true
		wave_active = false
		GameState.wave_active = false
		GameState.running = false
		GameState.best_wave = maxi(GameState.best_wave, GameState.wave)
		GameState.save_best()
		GameState.clear_run_save()
		ui.show_end(false)

# ---------------------------------------------------------------- 主循环

## 路线箭头只是「准备阶段」的行进方向提示：开波后敌人自己会走，箭头留在路上反而挡视线。
## 每帧同步一次（GameGrid 内部有变化才真的赋值），所以开波 / 收波 / 跳波 / 重开 / 结算
## 都不需要额外的显隐调用，状态永远跟着 wave_active 走。
func _refresh_flow_hint() -> void:
	if grid != null:
		grid.set_flow_visible(not wave_active and not game_over)


func _process(delta: float) -> void:
	_refresh_flow_hint()
	_update_camera_pan(delta / game_speed)
	_update_quality(delta)
	var real_delta := delta / maxf(Engine.time_scale, 0.001)
	_watch_stall(real_delta)
	_log_frame(real_delta)
	if _info_hold > 0.0:
		_info_hold = maxf(_info_hold - delta, 0.0)

	if get_tree().paused:
		_tick_soak(real_delta)      # 暂停也要记时长，但不会去开新波
		return

	_tick_soak(real_delta)

	if _heart_node != null and is_instance_valid(_heart_node):
		_heart_t += delta
		LavaBossHeart.animate(_heart_node, _heart_t)

	if wave_active and not game_over:
		# 第三关终波：熔心之主还活着且主队列出完时，立刻补下一批常规怪（无限出怪）；
		# 它倒下 / 终章过场开始后不再补，等过场结束由 _end_wave() 收尾
		if not _finale_active and spawn_infinite and spawn_queue.is_empty() and _lava_boss_alive():
			spawn_queue = Waves.endless_batch(GameState.wave, _wave_opts())
		if spawn_queue.size() > 0 and not _finale_active:
			spawn_timer -= delta
			if spawn_timer <= 0.0:
				if get_tree().get_nodes_in_group("enemies").size() >= MAX_LIVE_ENEMIES:
					# 场上已经堆满：先不出新怪，队列原样留着，等场上消化掉再继续
					spawn_timer = SPAWN_RETRY
				else:
					_spawn_next()
					spawn_timer = spawn_interval
		else:
			# 第三关 boss 的沉没 / 心脏过场期间先别结算波次，等演出放完
			if not _finale_active and get_tree().get_nodes_in_group("enemies").size() == 0:
				_end_wave()

	_update_info()


func _update_info() -> void:
	if ui == null:
		return
	if _info_hold > 0.0:
		return
	ui.set_selected_tower(selected if (selected != null and is_instance_valid(selected)) else null)
	if selected != null and is_instance_valid(selected):
		ui.set_info(selected.info_text())
		return
	if hover_cell.x >= 0:
		var t = grid.tower_at(hover_cell)
		if t != null and is_instance_valid(t):
			ui.set_info(t.info_text())
			return
		if grid.is_sealed(hover_cell):
			ui.set_info("这一格布防台已经被熔心喷发的岩浆顶穿封死，不能再建塔 —— 换旁边的塔位")
			return
		if build_kind >= 0:
			var d: Dictionary = Tower.DATA[build_kind]
			ui.set_info("建造 %s（%d 金）\n%s\n左键点击发光的布防台放置（可连续放置），右键 / ESC 取消" % [d["name"], d["cost"], d["desc"]])
			return
	# 预告只在波次变化时重算一次：Waves.preview() 会新建数组 + 洗牌 + 拼字符串，
	# 放在每帧的 _update_info() 里会造成大量无谓分配
	if _preview_wave != GameState.wave:
		_preview_wave = GameState.wave
		_preview_text = Waves.preview(GameState.wave + 1, _wave_opts())
	# 地图说明来自 MapDefs，换地图不用改这里
	var hint := str(grid.map_def.get("hint", "守住左侧水晶！敌人沿古道压上，中途汇成一路。"))
	ui.set_info("%s\n下一波：%s" % [hint, _preview_text])
