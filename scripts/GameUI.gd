extends CanvasLayer
class_name GameUI

const BossSkillDemoScript := preload("res://scripts/BossSkillDemo.gd")

## 全部 UI 用代码构建：HUD、塔商店、悬停信息、Roguelike 三选一卡牌、结算界面。

var main = null           # Main.gd 实例
var ui_root: Control

var lbl_wave: Label
var lbl_lives: Label
var lbl_gold: Label
var lbl_buff: Label
var lbl_info: Label
var info_scroll: ScrollContainer
var info_panel: Panel
var info_show_btn: Button
var lbl_hint: Label
var hint_panel: Panel
var hint_show_btn: Button
var _hint_fit_pending: bool = false
var btn_wave: Button
var btn_fullscreen: Button
var btn_speed: Button
var btn_pause: Button
var btn_quality: Button
var pause_root: Control
var shop_btns: Array = []
var shop_name_lbls: Array = []
var shop_cost_lbls: Array = []
var shop_sel_frames: Array = []
var _shop_viewports: Array[SubViewport] = []   # 商店卡片里的 3D 塔模型预览
var wave_icon: Control            # 程序化播放徽章（不再是灰色 play.png）
var wave_title: Label
var wave_sub: Label
var _bold_font: Font = null
var _wave_style_gold: StyleBoxTexture
var _wave_style_red: StyleBoxTexture
var _wave_style_wood: StyleBoxTexture
var _wave_style_locked: StyleBoxTexture
var _wave_style_variants: Dictionary = {}   # 基础样式 -> 悬停 / 按下用的着色副本（缓存，避免每次刷新都重画）

var _was_paused_before_mutation: bool = false

var card_root: Control
var card_box: HBoxContainer

var mutation_root: Control
var mutation_box: HBoxContainer
var mutation_title: Label
var end_root: Control
var end_title: Label
var end_sub: Label

var btn_codex: Button
var codex_root: Control
var _was_paused_before_codex: bool = false
var _codex_viewports: Array = []      # 图鉴里每个敌人一个 SubViewport（3D 模型预览）

# 测试工具：跳到指定波次（方便直接测某个波次 / 首领）
var btn_debug: Button
var debug_root: Panel
var debug_spin: SpinBox

# 测试工具：上帝模式（F2）—— 左键点地图任意格直接刷怪
## 面板开着的时候左键就是「出怪」，这样不需要额外的「已启用」状态，
## 面板本身就是提示：看得见它，就知道左键在放怪。
var btn_god: Button
var god_root: Panel
var god_kinds: Array = []              # Enemy.DATA 的键，顺序 = Kind 枚举顺序
var god_idx: int = 0                   # 当前选中的敌人类型（god_kinds 的下标）
var god_count: int = 1                 # 一次放几只
var god_hp: float = 1.0                # 血量倍率（叠在波次成长上）
var god_type_list: GridContainer       # 怪列表（每个按钮一种怪）
var god_type_btns: Array = []          # 和 god_kinds 同下标
var god_count_btns: Array = []
var god_hp_btns: Array = []
var god_crystal_btn: Button            # 水晶无敌开关（不扣生命）
var _god_count_idx: int = 0
var _god_hp_idx: int = 0

# 开发用地图切换器（右上角按钮 / F1）
var btn_map: Button
var map_root: Control
var map_list: VBoxContainer
var _was_paused_before_map: bool = false

var lbl_best: Label

var wave_result_root: Control
var wave_result_stats: Label
var _pending_cards: Array = []

# 第 10 波（无尽每 10 波）开战前的「首领机制介绍」页：确认后才真正开波
var boss_intro_root: Control
var _boss_intro_tag: Label
var _boss_intro_title: Label
var _boss_intro_sub: Label
var _boss_intro_stats: Label
var _boss_intro_note: Label
var _boss_intro_scroll: ScrollContainer
var _boss_intro_sections: GridContainer
var _boss_intro_start: Button
var _was_paused_before_boss_intro: bool = false

var _preview_cache: Dictionary = {}   # 波次 -> 预告文本（避免每次刷新都重新洗牌）

var info_actions: HBoxContainer
var btn_upgrade: Button
var btn_sell_tower: Button
var _sel_tower = null                 # 信息面板当前对应的塔（按钮用）
var _sel_key: String = ""             # 按钮状态签名，避免每帧重设 Button 文本

# 屏幕最顶部的 boss 血条（熔心之主）：跟随场上的 lava_boss 组显示 / 隐藏
var boss_bar_root: Panel
var boss_bar_name: Label
var boss_bar_status: Label
var boss_bar_hp: Label
var boss_bar_fill: ColorRect
var _boss_bar_state: int = -1         # 0 普通 / 1 二阶段 / 2 眩晕，配色只在状态变化时重设

const BOSS_BAR_WIDTH := 620.0
const BOSS_BAR_HEIGHT := 78.0
const BOSS_BAR_BAR_H := 18.0
const BOSS_BAR_FILL_W := BOSS_BAR_WIDTH - 28.0   # 面板左右内边距 24 + 血条边框 4

# 点击塔后浮在塔顶的「升级 / 出售」小面板
var tower_popup: Panel
var popup_title: Label
var popup_upgrade: Button
var popup_sell: Button
var _popup_tower = null
var _popup_key: String = ""

const POPUP_SIZE := Vector2(226, 98)
const POPUP_HEIGHT := 2.7             # 面板锚在塔顶上方多少世界单位

# --- 上帝模式面板：怪列表的列数 / 数量与血量档位 ---
const GOD_COLUMNS := 4
const GOD_COUNTS := [1, 3, 5, 10]
const GOD_HPS := [1.0, 3.0, 10.0]
const GOD_PICK_COLOR := Color(1.0, 0.86, 0.45)     # 当前选中项的文字色
const GOD_IDLE_COLOR := Color(0.88, 0.92, 1.0)

# --- 布局常量：集中管理，改一处即可联动（避免魔法数字散落各处） ---
const HUD_LEFT := 16
const HUD_TOP := 14
const HUD_WIDTH := 324
const HUD_HEIGHT := 186
const HUD_BOTTOM := HUD_TOP + HUD_HEIGHT
const SCREEN_MARGIN := 16

const GOLD_PANEL_SIZE := Vector2(240, 72)
const GOLD_ICON_SIZE := 48
const GOLD_COLOR := Color(0.960784, 0.858824, 0.407843)  # #F5DB68，与金币图标主色一致

const SHOP_PANEL_SIZE := Vector2(1320, 132)
const SHOP_BTN_SIZE := Vector2(120, 96)
const WAVE_BTN_SIZE := Vector2(272, 104)
const SHOP_KINDS := [
	Tower.Kind.ARROW, Tower.Kind.CANNON, Tower.Kind.MINER, Tower.Kind.FROST,
	Tower.Kind.TESLA, Tower.Kind.FLAME, Tower.Kind.POISON,
]
const SHOP_ART := {
	Tower.Kind.ARROW: "res://textures/ui/tower_arrow.png",
	Tower.Kind.CANNON: "res://textures/ui/tower_cannon.png",
	Tower.Kind.MINER: "res://textures/ui/tower_miner.png",
	Tower.Kind.FROST: "res://textures/ui/tower_frost.png",
	Tower.Kind.TESLA: "res://textures/ui/tower_tesla.png",
	Tower.Kind.FLAME: "res://textures/ui/tower_flame.png",
	Tower.Kind.POISON: "res://textures/ui/tower_poison.png",
}

const HINT_GAP := 12                  # 提示面板与 HUD 面板的间距
const HINT_WIDTH := 484
const HINT_MAX_HEIGHT := 480        # 上限放宽：让内容真正决定高度，不再卡死在 330
const HINT_MIN_HEIGHT := 150
const HINT_BOTTOM_RESERVE := 160      # 底部给商店按钮预留的空间（商店加高后同步上移提示面板）

const RIGHT_COL_TOP := 262            # 右上角按钮列起始 Y
const RIGHT_COL_WIDTH := 134
const RIGHT_BTN_HEIGHT := 44
const RIGHT_BTN_GAP := 8

const CODEX_PREVIEW_SIZE := 76        # 图鉴里 3D 预览的像素尺寸
const CODEX_PREVIEW_HEIGHT := 1.7     # 预览里模型归一化后的世界高度
const SHOP_PREVIEW_SIZE := 128        # 商店卡片 3D 预览像素尺寸（超采样，缩到 96 显示更清晰）
const SHOP_PREVIEW_HEIGHT := 2.0      # 塔模型归一化后的世界高度

# 操作提示：一行一条，每条控制在 22 字以内（17px 字号 / 面板内宽约 452px ≈ 一行 26 字），
# 这样 10 条 + 标题刚好放进 HINT_MAX_HEIGHT，不会自动换行把文字顶到面板外面。
# 想加内容就加一条，同时确认总行数仍能装下（或调大 HINT_MAX_HEIGHT）。
const HINT_LINES := [
	"左键点发光的布防台建塔，可连续放置",
	"左键点塔：升级 / 出售 · 悬停看射程",
	"出售走塔浮窗按钮，返还 50% 投入",
	"拖动空白处平移视角 · 滚轮缩放",
	"右键：取消建造（不会误拆塔）",
	"Q 切目标优先级 · U 升级选中塔",
	"ESC：取消建造 / 关闭当前面板",
	"塔随波次解锁，商店标注解锁波次",
	"蓝光地砖可建塔 · 棕色土路是敌线",
	"目标：守住水晶，别让敌人冲到跟前",
]


func setup(m) -> void:
	main = m
	process_mode = Node.PROCESS_MODE_ALWAYS   # 暂停时 UI 仍可交互
	_build()
	refresh()


func _build() -> void:
	var theme := Theme.new()
	if ClassDB.class_exists("SystemFont"):
		var sf = ClassDB.instantiate("SystemFont")
		sf.font_names = PackedStringArray(["Microsoft YaHei", "SimHei", "Noto Sans CJK SC", "Arial"])
		theme.default_font = sf
	theme.default_font_size = 17
	_bold_font = _new_system_font(700)

	ui_root = Control.new()
	ui_root.name = "UIRoot"
	ui_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE   # 空白处让 3D 接收点击
	ui_root.theme = theme
	add_child(ui_root)

	_build_hud()
	_build_boss_bar()
	_build_gold_display()
	_build_info()
	_build_shop()
	_build_tower_popup()
	_build_fullscreen_btn()
	_build_speed_pause_btns()
	_build_hint()
	_build_debug()
	_build_god()
	_build_codex()
	_build_cards()
	_build_mutations()
	_build_wave_result()
	_build_boss_intro()
	_build_end()
	_build_pause()
	_build_map_switch()      # 放最后：切换器面板要盖在其他面板之上


func _new_system_font(weight: int) -> Font:
	if not ClassDB.class_exists("SystemFont"):
		return null
	var f = ClassDB.instantiate("SystemFont")
	f.font_names = PackedStringArray(["Microsoft YaHei", "SimHei", "Noto Sans CJK SC", "Arial"])
	f.font_weight = weight
	return f


## 用素材图做九宫格底板；margin 越大，四角保留得越多、中间拉伸越少。
func _texture_box(path: String, margin: int, tint: Color = Color.WHITE) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load(path)
	sb.texture_margin_left = margin
	sb.texture_margin_top = margin
	sb.texture_margin_right = margin
	sb.texture_margin_bottom = margin
	sb.modulate_color = tint
	return sb


func _style_panel(p: Panel) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.08, 0.12, 0.88)
	sb.border_color = Color(0.32, 0.48, 0.72, 0.85)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	p.add_theme_stylebox_override("panel", sb)


func _fill(ctl: Control, l: float, t: float, r: float, b: float) -> void:
	ctl.set_anchors_preset(Control.PRESET_FULL_RECT)
	ctl.offset_left = l
	ctl.offset_top = t
	ctl.offset_right = r
	ctl.offset_bottom = b


## 右上角按钮列：按槽位自动堆叠。新增按钮只要给一个 slot，
## 不用再去手工平移后面所有按钮的 offset。
func _place_right_col(ctl: Control, slot: int) -> float:
	var top := RIGHT_COL_TOP + slot * (RIGHT_BTN_HEIGHT + RIGHT_BTN_GAP)
	ctl.anchor_left = 1.0
	ctl.anchor_right = 1.0
	ctl.anchor_top = 0.0
	ctl.anchor_bottom = 0.0
	ctl.offset_left = -(RIGHT_COL_WIDTH + SCREEN_MARGIN)
	ctl.offset_right = -SCREEN_MARGIN
	ctl.offset_top = top
	ctl.offset_bottom = top + RIGHT_BTN_HEIGHT
	return top + RIGHT_BTN_HEIGHT


func _build_hud() -> void:
	var p := Panel.new()
	p.anchor_left = 0.0
	p.anchor_top = 0.0
	p.anchor_right = 0.0
	p.anchor_bottom = 0.0
	p.offset_left = HUD_LEFT
	p.offset_top = HUD_TOP
	p.offset_right = HUD_LEFT + HUD_WIDTH
	p.offset_bottom = HUD_BOTTOM
	_style_panel(p)
	ui_root.add_child(p)

	var vb := VBoxContainer.new()
	_fill(vb, 16, 12, -16, -12)
	vb.add_theme_constant_override("separation", 6)
	p.add_child(vb)

	lbl_wave = Label.new(); vb.add_child(lbl_wave)
	lbl_lives = Label.new(); vb.add_child(lbl_lives)
	lbl_best = Label.new()
	lbl_best.add_theme_color_override("font_color", Color(0.95, 0.80, 0.45))
	vb.add_child(lbl_best)
	lbl_buff = Label.new()
	lbl_buff.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_buff.add_theme_color_override("font_color", Color(0.65, 0.90, 1.0))
	vb.add_child(lbl_buff)

	for l in [lbl_wave, lbl_lives, lbl_best, lbl_buff]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE


## 屏幕最顶部的 boss 血条：居中贴顶，显示名字 / 状态读数 / 血量数值与血条。
## 平时隐藏，场上有熔心之主（lava_boss 组）时由 _update_boss_bar() 显示并实时刷新。
func _build_boss_bar() -> void:
	boss_bar_root = Panel.new()
	boss_bar_root.name = "BossBar"
	boss_bar_root.anchor_left = 0.5
	boss_bar_root.anchor_right = 0.5
	boss_bar_root.anchor_top = 0.0
	boss_bar_root.anchor_bottom = 0.0
	boss_bar_root.offset_left = -BOSS_BAR_WIDTH * 0.5
	boss_bar_root.offset_right = BOSS_BAR_WIDTH * 0.5
	boss_bar_root.offset_top = 10
	boss_bar_root.offset_bottom = 10 + BOSS_BAR_HEIGHT
	boss_bar_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.045, 0.045, 0.88)
	sb.border_color = Color(0.95, 0.42, 0.16, 0.90)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	boss_bar_root.add_theme_stylebox_override("panel", sb)
	boss_bar_root.visible = false
	ui_root.add_child(boss_bar_root)

	var vb := VBoxContainer.new()
	_fill(vb, 12, 6, -12, -8)
	vb.add_theme_constant_override("separation", 4)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_bar_root.add_child(vb)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(head)

	boss_bar_name = Label.new()
	boss_bar_name.text = str(Enemy.DATA[Enemy.Kind.VOLCANO_BOSS]["name"])
	boss_bar_name.add_theme_font_size_override("font_size", 20)
	boss_bar_name.add_theme_color_override("font_color", Color(1.0, 0.66, 0.32))
	boss_bar_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(boss_bar_name)

	boss_bar_status = Label.new()
	boss_bar_status.add_theme_font_size_override("font_size", 16)
	boss_bar_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	boss_bar_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_bar_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(boss_bar_status)

	boss_bar_hp = Label.new()
	boss_bar_hp.add_theme_font_size_override("font_size", 16)
	boss_bar_hp.add_theme_color_override("font_color", Color(0.95, 0.95, 0.95))
	boss_bar_hp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(boss_bar_hp)

	var bg := Panel.new()
	bg.custom_minimum_size = Vector2(0, BOSS_BAR_BAR_H)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(0.02, 0.025, 0.035, 0.95)
	bsb.border_color = Color(0.35, 0.30, 0.28, 0.90)
	bsb.set_border_width_all(1)
	bsb.set_corner_radius_all(4)
	bg.add_theme_stylebox_override("panel", bsb)
	vb.add_child(bg)

	boss_bar_fill = ColorRect.new()
	boss_bar_fill.color = Color(1.0, 0.52, 0.14)
	boss_bar_fill.position = Vector2(2, 2)
	boss_bar_fill.size = Vector2(BOSS_BAR_FILL_W, BOSS_BAR_BAR_H - 4.0)
	boss_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_child(boss_bar_fill)

	# 半血分界线：标出进入二阶段的血量阈值（和 EnemyData.SUMMON_HP_RATIO 一致）
	var mid := ColorRect.new()
	mid.color = Color(1.0, 0.92, 0.72, 0.70)
	mid.position = Vector2(2.0 + BOSS_BAR_FILL_W * float(EnemyData.SUMMON_HP_RATIO) - 1.0, 2)
	mid.size = Vector2(2, BOSS_BAR_BAR_H - 4.0)
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_child(mid)


## 每帧同步顶部 boss 血条：血量比例 / 数值、能量或眩晕读数、普通 / 二阶段 / 眩晕配色。
## 没有熔心之主（或上帝模式面板挡住顶部区域）时隐藏。
func _update_boss_bar() -> void:
	if boss_bar_root == null:
		return
	var boss = null
	for b in get_tree().get_nodes_in_group("lava_boss"):
		if b != null and is_instance_valid(b):
			boss = b
			break
	if boss == null or (god_root != null and god_root.visible):
		if boss_bar_root.visible:
			boss_bar_root.visible = false
		return
	if not boss_bar_root.visible:
		boss_bar_root.visible = true
		_boss_bar_state = -1
	var ratio := clampf(float(boss.hp) / maxf(float(boss.max_hp), 1.0), 0.0, 1.0)
	boss_bar_fill.size.x = maxf(BOSS_BAR_FILL_W * ratio, 0.0)
	var txt := str(boss.lava_boss_status_text())
	if boss_bar_status.text != txt:
		boss_bar_status.text = txt
	var stunned: bool = bool(boss.is_lava_boss_stunned())
	var enraged: bool = bool(boss.is_lava_boss_enraged())
	var state := 2 if stunned else (1 if enraged else 0)
	if state != _boss_bar_state:
		_boss_bar_state = state
		var fill_col := Color(1.0, 0.52, 0.14)
		var status_col := Color(1.0, 0.78, 0.45)
		if stunned:
			fill_col = Color(0.40, 0.82, 1.0)
			status_col = Color(0.60, 0.92, 1.0)
		elif enraged:
			fill_col = Color(1.0, 0.24, 0.10)
			status_col = Color(1.0, 0.45, 0.32)
		boss_bar_fill.color = fill_col
		boss_bar_status.add_theme_color_override("font_color", status_col)
	var hp_txt := "%d / %d" % [int(ceil(float(boss.hp))), int(ceil(float(boss.max_hp)))]
	if boss_bar_hp.text != hp_txt:
		boss_bar_hp.text = hp_txt
## 左下角金币显示：图标在左，数量在右；数量用图标主色并加粗放大。
func _build_gold_display() -> void:
	var p := Panel.new()
	p.anchor_left = 0.0
	p.anchor_top = 1.0
	p.anchor_right = 0.0
	p.anchor_bottom = 1.0
	p.offset_left = SCREEN_MARGIN
	p.offset_right = SCREEN_MARGIN + GOLD_PANEL_SIZE.x
	p.offset_top = -SCREEN_MARGIN - GOLD_PANEL_SIZE.y
	p.offset_bottom = -SCREEN_MARGIN
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style_panel(p)
	ui_root.add_child(p)

	var hb := HBoxContainer.new()
	_fill(hb, 12, 8, -12, -8)
	hb.add_theme_constant_override("separation", 10)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(hb)

	var icon := TextureRect.new()
	icon.texture = load("res://textures/score_gold.png")
	icon.custom_minimum_size = Vector2(GOLD_ICON_SIZE, GOLD_ICON_SIZE)
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(icon)

	lbl_gold = Label.new()
	lbl_gold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_gold.add_theme_color_override("font_color", GOLD_COLOR)
	lbl_gold.add_theme_font_size_override("font_size", 36)
	lbl_gold.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if _bold_font != null:
		lbl_gold.add_theme_font_override("font", _bold_font)
	hb.add_child(lbl_gold)


func _build_info() -> void:
	info_panel = Panel.new()
	info_panel.anchor_left = 1.0
	info_panel.anchor_top = 0.0
	info_panel.anchor_right = 1.0
	info_panel.anchor_bottom = 0.0
	info_panel.offset_left = -380
	info_panel.offset_top = 14
	info_panel.offset_right = -16
	# 选中塔时信息有 7~9 行（伤害 / 描述 / 优先级 / 升级提示 / 联动），这里留足高度
	info_panel.offset_bottom = 250
	info_panel.clip_contents = true
	_style_panel(info_panel)
	ui_root.add_child(info_panel)

	var vb := VBoxContainer.new()
	_fill(vb, 16, 10, -16, -10)
	vb.add_theme_constant_override("separation", 6)
	info_panel.add_child(vb)

	# 标题行：和左上角「操作提示」保持同一套收放逻辑
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	vb.add_child(head)

	var title := Label.new()
	title.text = "情报"
	title.add_theme_color_override("font_color", Color(0.72, 0.85, 1.0))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(title)

	var hide_btn := Button.new()
	hide_btn.text = "收起"
	hide_btn.custom_minimum_size = Vector2(64, 28)
	hide_btn.pressed.connect(_toggle_info_panel)
	head.add_child(hide_btn)

	# 情报正文单独包一层竖向滚动：标题行和「升级 / 出售」按钮保持固定，
	# 文字多时只滚正文，不再因为超出 250 高被裁掉看不全。
	info_scroll = ScrollContainer.new()
	info_scroll.name = "InfoScroll"
	info_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	info_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	vb.add_child(info_scroll)

	var vbar := info_scroll.get_v_scroll_bar()
	vbar.custom_minimum_size = Vector2(8, 0)
	vbar.add_theme_stylebox_override("scroll",
		_round_style(Color(0.06, 0.09, 0.14, 0.92), Color(0.28, 0.42, 0.64, 0.85), 1, 4))
	vbar.add_theme_stylebox_override("grabber",
		_round_style(Color(0.34, 0.52, 0.78, 0.95), Color(0.58, 0.76, 1.0, 0.9), 1, 3))

	lbl_info = Label.new()
	lbl_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_scroll.add_child(lbl_info)

	# 选中塔时才出现的两个操作按钮：花金币升级 / 出售
	info_actions = HBoxContainer.new()
	info_actions.add_theme_constant_override("separation", 8)
	info_actions.visible = false
	vb.add_child(info_actions)

	btn_upgrade = Button.new()
	btn_upgrade.custom_minimum_size = Vector2(0, 34)
	btn_upgrade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_upgrade.pressed.connect(_on_upgrade_pressed)
	info_actions.add_child(btn_upgrade)

	btn_sell_tower = Button.new()
	btn_sell_tower.custom_minimum_size = Vector2(0, 34)
	btn_sell_tower.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_sell_tower.pressed.connect(_on_sell_pressed)
	info_actions.add_child(btn_sell_tower)

	# 收起后右上角留一个小按钮，点开恢复
	info_show_btn = Button.new()
	info_show_btn.text = "情报"
	info_show_btn.anchor_left = 1.0
	info_show_btn.anchor_top = 0.0
	info_show_btn.anchor_right = 1.0
	info_show_btn.anchor_bottom = 0.0
	info_show_btn.offset_left = -80
	info_show_btn.offset_top = 14
	info_show_btn.offset_right = -16
	info_show_btn.offset_bottom = 48
	info_show_btn.visible = false
	info_show_btn.pressed.connect(_show_info_panel)
	ui_root.add_child(info_show_btn)


func _toggle_info_panel() -> void:
	Sound.play("click")
	info_panel.visible = false
	info_show_btn.visible = true


func _show_info_panel() -> void:
	Sound.play("click")
	info_panel.visible = true
	info_show_btn.visible = false


func _build_shop() -> void:
	var p := Panel.new()
	p.anchor_left = 0.5
	p.anchor_right = 0.5
	p.anchor_top = 1.0
	p.anchor_bottom = 1.0
	p.offset_left = -SHOP_PANEL_SIZE.x * 0.5
	p.offset_top = -SHOP_PANEL_SIZE.y - SCREEN_MARGIN
	p.offset_right = SHOP_PANEL_SIZE.x * 0.5
	p.offset_bottom = -SCREEN_MARGIN
	p.add_theme_stylebox_override("panel", _texture_box(
		"res://textures/ui/shop_bar.png", 32, Color(0.78, 0.78, 0.80)))
	ui_root.add_child(p)

	var hb := HBoxContainer.new()
	_fill(hb, 18, 16, -18, -16)
	hb.add_theme_constant_override("separation", 8)
	p.add_child(hb)

	var slot_normal := _texture_box("res://textures/ui/slot.png", 18)
	var slot_hover := _texture_box("res://textures/ui/slot.png", 18, Color(1.08, 1.08, 1.08))
	var slot_pressed := _texture_box("res://textures/ui/slot.png", 18, Color(0.82, 0.82, 0.86))
	var slot_disabled := _texture_box("res://textures/ui/slot.png", 18, Color(0.48, 0.48, 0.52))
	var sel_style := StyleBoxFlat.new()
	sel_style.bg_color = Color(0, 0, 0, 0)
	sel_style.border_color = GOLD_COLOR
	sel_style.set_border_width_all(3)
	sel_style.set_corner_radius_all(7)

	for k in SHOP_KINDS:
		var b := Button.new()
		b.text = ""
		b.custom_minimum_size = SHOP_BTN_SIZE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b.clip_contents = true
		b.add_theme_stylebox_override("normal", slot_normal)
		b.add_theme_stylebox_override("hover", slot_hover)
		b.add_theme_stylebox_override("pressed", slot_pressed)
		b.add_theme_stylebox_override("disabled", slot_disabled)
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.pressed.connect(_on_shop_pressed.bind(k))
		hb.add_child(b)
		shop_btns.append(b)

		_shop_art(b, k)

		# 立绘很花，名称/价格各压一条半透明暗带，保证小字号也能读清
		var top_band := ColorRect.new()
		top_band.color = Color(0.02, 0.03, 0.05, 0.70)
		top_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_band.set_anchors_preset(Control.PRESET_TOP_WIDE)
		top_band.offset_left = 5
		top_band.offset_top = 5
		top_band.offset_right = -5
		top_band.offset_bottom = 32
		b.add_child(top_band)

		var bottom_band := ColorRect.new()
		bottom_band.color = Color(0.02, 0.03, 0.05, 0.70)
		bottom_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bottom_band.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		bottom_band.offset_left = 5
		bottom_band.offset_top = -31
		bottom_band.offset_right = -5
		bottom_band.offset_bottom = -5
		b.add_child(bottom_band)

		var name_lbl := Label.new()
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.add_theme_font_size_override("font_size", 16)
		name_lbl.add_theme_color_override("font_color", Color(1.0, 0.98, 0.92))
		name_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.05, 0.96))
		name_lbl.add_theme_constant_override("outline_size", 4)
		if _bold_font != null:
			name_lbl.add_theme_font_override("font", _bold_font)
		name_lbl.set_anchors_preset(Control.PRESET_TOP_WIDE)
		name_lbl.offset_top = 6
		name_lbl.offset_bottom = 30
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(name_lbl)
		shop_name_lbls.append(name_lbl)

		var cost_lbl := Label.new()
		cost_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cost_lbl.add_theme_font_size_override("font_size", 15)
		cost_lbl.add_theme_color_override("font_color", GOLD_COLOR)
		cost_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.05, 0.96))
		cost_lbl.add_theme_constant_override("outline_size", 3)
		if _bold_font != null:
			cost_lbl.add_theme_font_override("font", _bold_font)
		cost_lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		cost_lbl.offset_top = -28
		cost_lbl.offset_bottom = -5
		cost_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(cost_lbl)
		shop_cost_lbls.append(cost_lbl)

		var sel := Panel.new()
		sel.set_anchors_preset(Control.PRESET_FULL_RECT)
		sel.offset_left = 2
		sel.offset_top = 2
		sel.offset_right = -2
		sel.offset_bottom = -2
		sel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sel.add_theme_stylebox_override("panel", sel_style)
		sel.visible = false
		b.add_child(sel)
		shop_sel_frames.append(sel)

	btn_wave = Button.new()
	btn_wave.text = ""
	btn_wave.custom_minimum_size = WAVE_BTN_SIZE
	btn_wave.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_wave.size_flags_vertical = Control.SIZE_EXPAND_FILL
	btn_wave.size_flags_stretch_ratio = 1.9
	btn_wave.clip_contents = true
	btn_wave.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	btn_wave.pressed.connect(_on_start_wave)
	hb.add_child(btn_wave)

	_wave_style_gold = _texture_box("res://textures/ui/btn_gold.png", 22)
	_wave_style_red = _texture_box("res://textures/ui/btn_red.png", 22)
	_wave_style_wood = _texture_box("res://textures/ui/btn_wood.png", 22, Color(0.80, 0.80, 0.84))
	_wave_style_locked = _texture_box("res://textures/ui/slot.png", 18, Color(0.55, 0.55, 0.60))
	_set_wave_style(_wave_style_gold)
	btn_wave.add_theme_stylebox_override("disabled", _wave_style_locked)

	var wave_row := HBoxContainer.new()
	_fill(wave_row, 18, 10, -18, -10)
	wave_row.add_theme_constant_override("separation", 12)
	wave_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn_wave.add_child(wave_row)

	_build_wave_badge(wave_row)

	var wave_col := VBoxContainer.new()
	wave_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wave_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	wave_col.alignment = BoxContainer.ALIGNMENT_CENTER
	wave_col.add_theme_constant_override("separation", 2)
	wave_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wave_row.add_child(wave_col)

	wave_title = Label.new()
	wave_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	wave_title.add_theme_font_size_override("font_size", 18)
	wave_title.add_theme_color_override("font_color", Color(1.0, 0.98, 0.92))
	wave_title.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.05, 0.96))
	wave_title.add_theme_constant_override("outline_size", 4)
	if _bold_font != null:
		wave_title.add_theme_font_override("font", _bold_font)
	wave_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wave_col.add_child(wave_title)

	wave_sub = Label.new()
	wave_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	wave_sub.add_theme_font_size_override("font_size", 14)
	wave_sub.add_theme_color_override("font_color", GOLD_COLOR)
	wave_sub.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.05, 0.96))
	wave_sub.add_theme_constant_override("outline_size", 3)
	wave_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wave_col.add_child(wave_sub)

	# 按钮上下各一条高光 / 暗边，金色底图立刻有厚度；流光只走一层低透明度渐变
	var top_line := ColorRect.new()
	top_line.color = Color(1.0, 0.98, 0.86, 0.32)
	top_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_line.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_line.offset_top = 3
	top_line.offset_bottom = 5
	btn_wave.add_child(top_line)
	var bottom_line := ColorRect.new()
	bottom_line.color = Color(0.22, 0.10, 0.02, 0.30)
	bottom_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_line.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_line.offset_top = -5
	bottom_line.offset_bottom = -3
	btn_wave.add_child(bottom_line)

	var grad := Gradient.new()
	grad.add_point(0.0, Color(1, 1, 1, 0))
	grad.add_point(0.5, Color(1, 1, 1, 0.20))
	grad.add_point(1.0, Color(1, 1, 1, 0))
	var gtex := GradientTexture2D.new()
	gtex.gradient = grad
	gtex.width = 96
	gtex.height = 8
	gtex.fill_from = Vector2(0, 0)
	gtex.fill_to = Vector2(1, 0)
	var shine := TextureRect.new()
	shine.texture = gtex
	shine.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shine.stretch_mode = TextureRect.STRETCH_SCALE
	shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shine.set_anchors_preset(Control.PRESET_TOP_WIDE)
	shine.offset_left = -120
	shine.offset_right = -24
	shine.offset_top = 4
	shine.offset_bottom = 12
	btn_wave.add_child(shine)
	var st := shine.create_tween().set_loops()
	st.tween_property(shine, "offset_left", 262.0, 2.4).set_trans(Tween.TRANS_LINEAR)
	st.parallel().tween_property(shine, "offset_right", 358.0, 2.4).set_trans(Tween.TRANS_LINEAR)


## 商店卡片的「立绘」换成场上真实塔模型的实时 3D 预览。
## 和图鉴预览同一套路：独立 SubViewport + UPDATE_ONCE，模型按包围盒归一化并居中贴地。
## GLB 缺失时退回原来的插画贴图，不让商店出现空卡片。
func _shop_art(btn: Button, k: int) -> void:
	var suffix := _shop_suffix(k)
	var model := ModelLib.instance_path("res://models/towers/tower_%s_l2.glb" % suffix)
	if model == null:
		var art := TextureRect.new()
		art.texture = load(str(SHOP_ART[k]))
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.set_anchors_preset(Control.PRESET_FULL_RECT)
		art.offset_left = 5
		art.offset_top = 5
		art.offset_right = -5
		art.offset_bottom = -5
		btn.add_child(art)
		return

	# 卡牌底纹偏亮，先压一层暗底，低模的亮面才不会糊在木框里
	var shade := ColorRect.new()
	shade.color = Color(0.04, 0.06, 0.09, 0.42)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.offset_left = 5
	shade.offset_top = 5
	shade.offset_right = -5
	shade.offset_bottom = -5
	btn.add_child(shade)

	var vpc := SubViewportContainer.new()
	vpc.stretch = true
	vpc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vpc.set_anchors_preset(Control.PRESET_FULL_RECT)
	vpc.offset_left = 5
	vpc.offset_top = 5
	vpc.offset_right = -5
	vpc.offset_bottom = -5
	btn.add_child(vpc)

	var vp := SubViewport.new()
	vp.size = Vector2i(SHOP_PREVIEW_SIZE, SHOP_PREVIEW_SIZE)
	vp.transparent_bg = true
	vp.own_world_3d = true          # 独立世界，不然会拍到主战场
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	vpc.add_child(vp)

	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.70, 0.85)
	env.ambient_light_energy = 0.85
	we.environment = env
	vp.add_child(we)

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-42, 38, 0)
	key.light_energy = 1.35
	vp.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-18, -135, 0)
	fill.light_energy = 0.55
	vp.add_child(fill)

	var box := ModelLib.aabb_of(model)
	var s := SHOP_PREVIEW_HEIGHT / maxf(box.size.y, 0.001)
	var c := box.get_center()
	model.scale = Vector3(s, s, s)
	model.position = Vector3(-c.x * s, -box.position.y * s, -c.z * s)
	model.rotation_degrees.y = 28.0
	vp.add_child(model)

	var cam := Camera3D.new()
	cam.fov = 34.0
	cam.position = Vector3(0.0, 1.25, 3.5)
	cam.look_at_from_position(cam.position, Vector3(0.0, SHOP_PREVIEW_HEIGHT * 0.5, 0.0), Vector3.UP)
	vp.add_child(cam)
	_shop_viewports.append(vp)


## 塔类型 → 模型文件名后缀，与 Tower.kind_suffix() 保持一致
func _shop_suffix(k: int) -> String:
	match k:
		Tower.Kind.CANNON:
			return "cannon"
		Tower.Kind.MINER:
			return "miner"
		Tower.Kind.FROST:
			return "frost"
		Tower.Kind.TESLA:
			return "tesla"
		Tower.Kind.FLAME:
			return "flame"
		Tower.Kind.POISON:
			return "poison"
		_:
			return "arrow"


## 以中心为锚点摆放一个控件（播放徽章的圆环 / 星星都用它）
func _center_control(node: Control, w: float, h: float, dx: float = 0.0, dy: float = 0.0) -> void:
	node.set_anchors_preset(Control.PRESET_CENTER)
	node.offset_left = -w * 0.5 + dx
	node.offset_top = -h * 0.5 + dy
	node.offset_right = w * 0.5 + dx
	node.offset_bottom = h * 0.5 + dy


func _round_style(bg: Color, border: Color, border_w: int, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.draw_center = true
	return sb


## 点击塔时浮在塔顶的小面板：升级 / 出售，两个按钮直接操作当前选中的塔
func _build_tower_popup() -> void:
	tower_popup = Panel.new()
	tower_popup.name = "TowerPopup"
	tower_popup.mouse_filter = Control.MOUSE_FILTER_STOP
	tower_popup.custom_minimum_size = POPUP_SIZE
	tower_popup.size = POPUP_SIZE
	tower_popup.visible = false
	_style_panel(tower_popup)
	ui_root.add_child(tower_popup)

	var vb := VBoxContainer.new()
	_fill(vb, 10, 8, -10, -8)
	vb.add_theme_constant_override("separation", 6)
	tower_popup.add_child(vb)

	popup_title = Label.new()
	popup_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	popup_title.add_theme_font_size_override("font_size", 16)
	popup_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(popup_title)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	vb.add_child(hb)

	popup_upgrade = Button.new()
	popup_upgrade.custom_minimum_size = Vector2(0, 34)
	popup_upgrade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	popup_upgrade.pressed.connect(_on_popup_upgrade)
	hb.add_child(popup_upgrade)

	popup_sell = Button.new()
	popup_sell.custom_minimum_size = Vector2(0, 34)
	popup_sell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	popup_sell.pressed.connect(_on_popup_sell)
	hb.add_child(popup_sell)


func _build_fullscreen_btn() -> void:
	btn_fullscreen = Button.new()
	btn_fullscreen.text = "全屏 F11"
	_place_right_col(btn_fullscreen, 0)
	btn_fullscreen.pressed.connect(_on_fullscreen_pressed)
	ui_root.add_child(btn_fullscreen)


func _build_speed_pause_btns() -> void:
	# 暂停按钮（右上角，全屏按钮下方）
	btn_pause = Button.new()
	btn_pause.text = "暂停 P"
	_place_right_col(btn_pause, 1)
	btn_pause.pressed.connect(_on_pause_pressed)
	ui_root.add_child(btn_pause)

	# 倍速按钮
	btn_speed = Button.new()
	btn_speed.text = "速度 1x (F)"
	_place_right_col(btn_speed, 2)
	btn_speed.pressed.connect(_on_speed_pressed)
	ui_root.add_child(btn_speed)


func _build_hint() -> void:
	# 放在左上角 HUD 面板下方。具体位置和高度由 _layout_hint() 按当前视口算出，
	# 窗口变小 / 全屏切换时会自动收缩，不会压到 HUD 或底部中央的商店按钮。
	hint_panel = Panel.new()
	hint_panel.clip_contents = true    # 极端小窗口下宁可按框裁掉，也不让文字爬到框外
	_style_panel(hint_panel)
	ui_root.add_child(hint_panel)

	var vb := VBoxContainer.new()
	_fill(vb, 16, 10, -16, -10)
	vb.add_theme_constant_override("separation", 8)
	hint_panel.add_child(vb)

	var hb := HBoxContainer.new()
	vb.add_child(hb)
	var title := Label.new()
	title.text = "操作提示"
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(title)
	var hide_btn := Button.new()
	hide_btn.text = "收起"
	hide_btn.custom_minimum_size = Vector2(64, 30)
	hide_btn.pressed.connect(_toggle_hint)
	hb.add_child(hide_btn)

	lbl_hint = Label.new()
	lbl_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_hint.add_theme_color_override("font_color", Color(0.72, 0.78, 0.90))
	lbl_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var txt := ""
	for line in HINT_LINES:
		txt += str(line) + "\n"
	lbl_hint.text = txt.strip_edges()
	vb.add_child(lbl_hint)

	# 收起后左上角留一个小的「提示」按钮，点击可重新展开
	hint_show_btn = Button.new()
	hint_show_btn.text = "提示"
	hint_show_btn.size = Vector2(64, 34)
	hint_show_btn.visible = false
	hint_show_btn.pressed.connect(_show_hint)
	ui_root.add_child(hint_show_btn)

	_layout_hint()
	if not get_viewport().size_changed.is_connected(_layout_hint):
		get_viewport().size_changed.connect(_layout_hint)


func _toggle_hint() -> void:
	hint_panel.visible = false
	hint_show_btn.visible = true


func _show_hint() -> void:
	hint_panel.visible = true
	hint_show_btn.visible = false


## 按当前视口高度重新摆放提示面板：上沿紧贴 HUD 下方，高度按提示条数算出，
## 底部给商店按钮留出空间。窗口太矮时自动降一级字号，尽量让 10 条提示完整显示。
func _layout_hint() -> void:
	var vh: float = get_viewport().get_visible_rect().size.y
	var top: float = float(HUD_BOTTOM + HINT_GAP)
	var avail: float = vh - top - HINT_BOTTOM_RESERVE

	var fs: int = 17
	var need: float = _hint_need_height(fs)
	# 装不下（窗口太矮）或超过面板上限时，降一级字号再算
	if (need > avail or need > float(HINT_MAX_HEIGHT)) and avail > 0.0:
		fs = 15
		need = _hint_need_height(fs)
	if lbl_hint != null:
		lbl_hint.add_theme_font_size_override("font_size", fs)

	var h: float = clampf(minf(need * 1.04, maxf(avail, float(HINT_MIN_HEIGHT))), float(HINT_MIN_HEIGHT), float(HINT_MAX_HEIGHT))

	hint_panel.anchor_left = 0.0
	hint_panel.anchor_top = 0.0
	hint_panel.anchor_right = 0.0
	hint_panel.anchor_bottom = 0.0
	hint_panel.offset_left = HUD_LEFT
	hint_panel.offset_top = top
	hint_panel.offset_right = HUD_LEFT + HINT_WIDTH
	hint_panel.offset_bottom = top + h

	hint_show_btn.position = Vector2(HUD_LEFT, top)

	# 兜底校正：等布局跑完一帧后，用 Label 的真实最小高度再量一次。
	# 字体度量算出来的值偶有偏差，量错了就是「文字被裁一半」，这里保证以实际渲染为准。
	if not _hint_fit_pending:
		_hint_fit_pending = true
		_fit_hint_after_layout(top)


func _fit_hint_after_layout(top: float):
	await get_tree().process_frame
	await get_tree().process_frame
	_hint_fit_pending = false
	if lbl_hint == null or not is_instance_valid(lbl_hint):
		return
	if hint_panel == null or not hint_panel.visible:
		return
	# 只增不减：万一 Label 还没算出宽度、实测值偏小，也不会把面板压扁去裁字。
	var cur: float = hint_panel.offset_bottom - hint_panel.offset_top
	var need: float = 58.0 + lbl_hint.get_combined_minimum_size().y + 8.0
	if need > cur + 0.5:
		hint_panel.offset_bottom = top + clampf(need, float(HINT_MIN_HEIGHT), float(HINT_MAX_HEIGHT))


## 提示面板需要的高度：按「每行能放几个全角字」估算，并且**宁可偏高**。
## 真实高度会在 _fit_hint_after_layout() 里用 Label 的实测值再校正一次，
## 所以这里只要求「别算小」，算大了不会裁字。
func _hint_need_height(fs: int) -> float:
	var pad := 58.0                                              # 标题行 30 + 间距 8 + 上下内边距 20
	var inner_w := float(HINT_WIDTH - 32)
	var per_line: int = maxi(1, int(inner_w / (float(fs) * 1.05)))   # 保守：全角字宽 ≈ 1.05 倍字号
	var rows := 1                                                # 额外留一行余量
	for line in HINT_LINES:
		var n := str(line).length()
		rows += maxi(1, ceili(float(n) / float(per_line)))
	return pad + float(rows) * float(fs) * 1.5


## 测试工具：右上角「跳波测试」按钮 + 指定波次面板。
## 开发期验证某一波（比如直接跳到第 5 / 10 波看小首领 / 大首领）用，不影响正常流程。
func _build_debug() -> void:
	btn_debug = Button.new()
	btn_debug.text = "跳波测试"
	var dbg_bottom := _place_right_col(btn_debug, 4)
	btn_debug.pressed.connect(_on_debug_pressed)
	ui_root.add_child(btn_debug)

	debug_root = Panel.new()
	debug_root.anchor_left = 1.0
	debug_root.anchor_right = 1.0
	debug_root.anchor_top = 0.0
	debug_root.anchor_bottom = 0.0
	# 下方还给「地图切换」按钮（slot 5）留一行，面板整体再往下挪一格
	var panel_top := dbg_bottom + RIGHT_BTN_GAP + RIGHT_BTN_HEIGHT + RIGHT_BTN_GAP
	debug_root.offset_left = -320
	debug_root.offset_top = panel_top
	debug_root.offset_right = -SCREEN_MARGIN
	debug_root.offset_bottom = panel_top + 304
	debug_root.visible = false
	_style_panel(debug_root)
	ui_root.add_child(debug_root)

	var vb := VBoxContainer.new()
	_fill(vb, 14, 10, -14, -10)
	vb.add_theme_constant_override("separation", 8)
	debug_root.add_child(vb)

	var title := Label.new()
	title.text = "测试工具 · 跳波"
	title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.45))
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(title)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	vb.add_child(row)

	var lbl := Label.new()
	lbl.text = "目标波次"
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(lbl)

	debug_spin = SpinBox.new()
	debug_spin.min_value = 1
	debug_spin.max_value = 30      # 再往上敌人数量会爆炸，测试没必要
	debug_spin.step = 1
	debug_spin.value = 5
	debug_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(debug_spin)

	var jump := Button.new()
	jump.text = "跳到该波并开战"
	jump.custom_minimum_size = Vector2(0, 36)
	jump.pressed.connect(_on_debug_jump)
	vb.add_child(jump)

	var only := Button.new()
	only.text = "仅设置波次（不开战）"
	only.custom_minimum_size = Vector2(0, 30)
	only.pressed.connect(_on_debug_set_wave)
	vb.add_child(only)

	var gold := Button.new()
	gold.text = "测试金币 +1000"
	gold.custom_minimum_size = Vector2(0, 30)
	gold.pressed.connect(_on_debug_gold)
	vb.add_child(gold)

	var clear := Button.new()
	clear.text = "一键清怪（结束本波）"
	clear.custom_minimum_size = Vector2(0, 30)
	clear.pressed.connect(_on_debug_clear)
	vb.add_child(clear)

	var close := Button.new()
	close.text = "关闭"
	close.custom_minimum_size = Vector2(0, 28)
	close.pressed.connect(func(): debug_root.visible = false)
	vb.add_child(close)


## 测试工具：上帝模式（右上角按钮 / F2）。
## 面板挂在**顶部正中**而不是右上角按钮列下方 —— 按钮列已经顶到屏幕底，放不下第二块；
## 中间顶部这块一直空着，也正好不挡左右两侧的信息栏。
## 怪的选项做成**列表**（而不是「点一下换一种」的循环按钮）：十几种怪循环一轮既费劲，
## 也看不出到底有哪些。列表直接由 Enemy.DATA 生成，加新怪不用回来改这里。
func _build_god() -> void:
	btn_god = Button.new()
	btn_god.text = "上帝模式 F2"
	_place_right_col(btn_god, 6)
	btn_god.pressed.connect(_on_god_pressed)
	ui_root.add_child(btn_god)

	god_root = Panel.new()
	god_root.anchor_left = 0.5
	god_root.anchor_right = 0.5
	god_root.anchor_top = 0.0
	god_root.anchor_bottom = 0.0
	god_root.offset_left = -262
	god_root.offset_right = 262
	god_root.offset_top = 12
	god_root.offset_bottom = 400        # 占位值，真实高度由 _fit_god_panel() 按内容算
	god_root.visible = false
	_style_panel(god_root)
	ui_root.add_child(god_root)

	var vb := VBoxContainer.new()
	_fill(vb, 12, 8, -12, -8)
	vb.add_theme_constant_override("separation", 6)
	god_root.add_child(vb)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	vb.add_child(head)

	var title := Label.new()
	title.text = "上帝模式 · 左键点地图放怪"
	title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.45))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(title)

	# 水晶无敌：开着的时候漏怪只记数、不扣生命 —— 压测后期波次时不用一直重开
	god_crystal_btn = Button.new()
	god_crystal_btn.text = "水晶无敌"
	god_crystal_btn.toggle_mode = true
	god_crystal_btn.custom_minimum_size = Vector2(96, 28)
	god_crystal_btn.tooltip_text = "开着时：敌人漏进基地照常消失、照常记漏怪数，但不扣生命（换图 / 重开会自动关闭）"
	god_crystal_btn.toggled.connect(_on_god_crystal_toggled)
	head.add_child(god_crystal_btn)

	var close := Button.new()
	close.text = "关闭"
	close.custom_minimum_size = Vector2(64, 28)
	close.pressed.connect(_on_god_pressed)
	head.add_child(close)

	# 怪列表：点哪个就是哪个，选中的那个高亮
	god_type_list = GridContainer.new()
	god_type_list.columns = GOD_COLUMNS
	god_type_list.add_theme_constant_override("h_separation", 6)
	god_type_list.add_theme_constant_override("v_separation", 4)
	vb.add_child(god_type_list)

	god_kinds.clear()
	god_type_btns.clear()
	for k in Enemy.DATA.keys():
		var d: Dictionary = Enemy.DATA[k]
		var i := god_kinds.size()
		god_kinds.append(int(k))
		var b := Button.new()
		# 首领前面加星：列表里一眼能认出是哪几档强度
		b.text = "%s%s" % ["★" if _god_is_boss(int(k)) else "", str(d.get("name", "?"))]
		b.tooltip_text = "HP %.0f · 速度 %.2f\n%s" % [
			float(d.get("hp", 0.0)), float(d.get("speed", 0.0)), str(d.get("desc", ""))]
		b.custom_minimum_size = Vector2(0, 28)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.toggle_mode = true
		b.pressed.connect(_on_god_type_pick.bind(i))
		god_type_list.add_child(b)
		god_type_btns.append(b)

	god_count_btns.clear()
	vb.add_child(_god_option_row("数量", GOD_COUNTS, _god_count_idx, god_count_btns, _on_god_count_pick))
	god_hp_btns.clear()
	vb.add_child(_god_option_row("血量", GOD_HPS, _god_hp_idx, god_hp_btns, _on_god_hp_pick))

	var tip := Label.new()
	# 这里**不能**用 AUTOWRAP：自动换行的 Label 在宽度还没确定时报出的最小高度
	# 是「每个字一行」，会把面板撑到 1000+ 像素。手动分行，两行都短到放得下。
	tip.text = "左键点地图放怪（水面 / 岩石 / 路线外都行）\n波间休整时刷的怪要等开波才会走"
	tip.add_theme_color_override("font_color", Color(0.72, 0.78, 0.90))
	tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(tip)

	_fit_god_panel()
	_refresh_god_ui()


## 面板高度按内容撑开：怪的种类一变行数就变，写死高度迟早对不上
func _fit_god_panel() -> void:
	if god_root == null or god_root.get_child_count() == 0:
		return
	var vb := god_root.get_child(0) as Control
	if vb == null:
		return
	god_root.offset_bottom = god_root.offset_top + vb.get_combined_minimum_size().y + 16.0


func _god_is_boss(k: int) -> bool:
	return k == Enemy.Kind.BOSS or k == Enemy.Kind.MINI_BOSS \
		or k == Enemy.Kind.SNOWKING or k == Enemy.Kind.PINELORD \
		or k == Enemy.Kind.VOLCANO_BOSS


## 一行档位按钮（数量 / 血量）：每个按钮对应一个固定值，选中的高亮。
## 和怪列表同一个理由 —— 轮换按钮看不出有哪几档、也看不出现在在第几档。
func _god_option_row(label_text: String, opts: Array, cur: int, btns: Array, cb: Callable) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var l := Label.new()
	l.text = label_text
	l.custom_minimum_size = Vector2(44, 0)
	l.add_theme_color_override("font_color", Color(0.72, 0.78, 0.90))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(l)
	for i in range(opts.size()):
		var b := Button.new()
		b.text = "×%d" % int(opts[i])
		b.custom_minimum_size = Vector2(58, 26)
		b.toggle_mode = true
		b.button_pressed = (i == cur)
		b.pressed.connect(cb.bind(i))
		row.add_child(b)
		btns.append(b)
	return row


func _on_god_pressed() -> void:
	toggle_god()


func toggle_god() -> void:
	if god_root == null:
		return
	god_root.visible = not god_root.visible
	# 每次打开都重算一次高度：字体 / 行数变化时不用重启就对齐
	if god_root.visible:
		_fit_god_panel()
	Sound.play("click")
	if god_root.visible and main != null:
		# 进上帝模式先把建造模式退掉：否则一次左键既要放怪又要建塔
		main.call("set_build_kind", -1)


func god_visible() -> bool:
	return god_root != null and god_root.visible


## 当前面板选中的敌人类型（Enemy.Kind）
func god_kind() -> int:
	if god_kinds.is_empty():
		return Enemy.Kind.GRUNT
	return int(god_kinds[clampi(god_idx, 0, god_kinds.size() - 1)])


func _on_god_type_pick(i: int) -> void:
	Sound.play("click")
	god_idx = clampi(i, 0, maxi(god_kinds.size() - 1, 0))
	_refresh_god_ui()


func _on_god_count_pick(i: int) -> void:
	Sound.play("click")
	_god_count_idx = clampi(i, 0, GOD_COUNTS.size() - 1)
	god_count = int(GOD_COUNTS[_god_count_idx])
	_refresh_god_ui()


func _on_god_hp_pick(i: int) -> void:
	Sound.play("click")
	_god_hp_idx = clampi(i, 0, GOD_HPS.size() - 1)
	god_hp = float(GOD_HPS[_god_hp_idx])
	_refresh_god_ui()


func _on_god_crystal_toggled(on: bool) -> void:
	Sound.play("click")
	GameState.crystal_invincible = on
	_god_select(god_crystal_btn, on)
	refresh()


## 选中项高亮：按下底纹 + 文字色一起用 —— 默认主题的 pressed 底纹太淡，
## 只看底纹几乎分辨不出当前选的是哪一种怪。
func _refresh_god_ui() -> void:
	for i in range(god_type_btns.size()):
		_god_select(god_type_btns[i], i == god_idx)
	if god_crystal_btn != null:
		_god_select(god_crystal_btn, GameState.crystal_invincible)
	for i in range(god_count_btns.size()):
		_god_select(god_count_btns[i], i == _god_count_idx)
	for i in range(god_hp_btns.size()):
		_god_select(god_hp_btns[i], i == _god_hp_idx)


func _god_select(b: Button, on: bool) -> void:
	b.button_pressed = on
	var col := GOD_PICK_COLOR if on else GOD_IDLE_COLOR
	b.add_theme_color_override("font_color", col)
	b.add_theme_color_override("font_pressed_color", col)
	b.add_theme_color_override("font_hover_pressed_color", col)
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.95, 0.80))


## 开发用地图切换器（右上角按钮 / F1）：列出 MapDefs 里的所有地图，点一下重载场景过去。
## 纯开发工具，不做解锁限制 —— 任何一张图随时能进。
func _build_map_switch() -> void:
	btn_map = Button.new()
	btn_map.text = "地图切换 F1"
	_place_right_col(btn_map, 5)
	btn_map.pressed.connect(_on_map_pressed)
	ui_root.add_child(btn_map)

	map_root = Control.new()
	map_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	map_root.mouse_filter = Control.MOUSE_FILTER_STOP
	map_root.visible = false
	ui_root.add_child(map_root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.0, 0.0, 0.0, 0.55)
	map_root.add_child(dim)

	var wrap := Panel.new()
	wrap.anchor_left = 0.5
	wrap.anchor_right = 0.5
	wrap.anchor_top = 0.5
	wrap.anchor_bottom = 0.5
	wrap.offset_left = -330
	wrap.offset_right = 330
	wrap.offset_top = -220
	wrap.offset_bottom = 220
	_style_panel(wrap)
	map_root.add_child(wrap)

	var vb := VBoxContainer.new()
	_fill(vb, 22, 20, -22, -20)
	vb.add_theme_constant_override("separation", 10)
	wrap.add_child(vb)

	var title := Label.new()
	title.text = "地图切换 · 开发用"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(0.55, 0.92, 1.0))
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(title)

	var sub := Label.new()
	sub.text = "点一下立即切换（重载场景）。金币 / 生命按新开一局算，不继承；跳到后面的章节会自动补选前面章节缺的遗物。"
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_color_override("font_color", Color(0.72, 0.80, 0.90))
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(sub)

	map_list = VBoxContainer.new()
	map_list.add_theme_constant_override("separation", 8)
	map_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(map_list)

	var close := Button.new()
	close.text = "关闭 (F1)"
	close.custom_minimum_size = Vector2(0, 40)
	close.pressed.connect(func(): map_root.visible = false)
	vb.add_child(close)


## 重建地图列表：当前地图标「当前」（仍然可点 = 重新载入），其余直接切过去
func _refresh_map_list() -> void:
	if map_list == null:
		return
	for c in map_list.get_children():
		map_list.remove_child(c)
		c.queue_free()
	var cur := ""
	if main != null:
		cur = str(main.get("map_id"))
	if cur == "":
		cur = MapDefs.DEFAULT_ID
	for id in MapDefs.ids():
		var d: Dictionary = MapDefs.get_map(id)
		var b := Button.new()
		var tag: String = "（当前 · 点击重载）" if id == cur else ""
		b.text = "%s%s\n%s" % [str(d.get("name", id)), tag, str(d.get("desc", ""))]
		b.custom_minimum_size = Vector2(0, 62)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.tooltip_text = "地图 id: %s" % id
		b.pressed.connect(_on_map_pick.bind(id))
		map_list.add_child(b)


func toggle_map_switch() -> void:
	if map_root == null:
		return
	if map_root.visible:
		_close_map_switch()
		return
	_refresh_map_list()
	map_root.visible = true
	# 面板打开时暂停战场（和暂停 / 图鉴一致），免得在挑地图的时候家被拆了
	_was_paused_before_map = get_tree().paused
	get_tree().paused = true
	Sound.play("click")


func _close_map_switch() -> void:
	if map_root == null or not map_root.visible:
		return
	map_root.visible = false
	get_tree().paused = _was_paused_before_map


func map_switch_visible() -> bool:
	return map_root != null and map_root.visible


func _on_map_pressed() -> void:
	toggle_map_switch()


func _on_map_pick(id: String) -> void:
	Sound.play("click")
	_close_map_switch()
	if main != null:
		main.call("go_to_map", id)


func _build_codex() -> void:
	# 图鉴按钮（右上角按钮列最下方）
	btn_codex = Button.new()
	btn_codex.text = "图鉴"
	_place_right_col(btn_codex, 3)
	btn_codex.pressed.connect(_on_codex_pressed)
	ui_root.add_child(btn_codex)

	# 图鉴面板（全屏遮罩，点关闭或 ESC 退出）
	codex_root = Control.new()
	codex_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	codex_root.mouse_filter = Control.MOUSE_FILTER_STOP
	codex_root.visible = false
	ui_root.add_child(codex_root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.0, 0.0, 0.0, 0.62)
	codex_root.add_child(dim)

	var wrap := Panel.new()
	wrap.anchor_left = 0.5
	wrap.anchor_right = 0.5
	wrap.anchor_top = 0.5
	wrap.anchor_bottom = 0.5
	wrap.offset_left = -500
	wrap.offset_right = 500
	wrap.offset_top = -340
	wrap.offset_bottom = 340
	_style_panel(wrap)
	codex_root.add_child(wrap)

	var vb := VBoxContainer.new()
	_fill(vb, 24, 20, -24, -20)
	vb.add_theme_constant_override("separation", 14)
	wrap.add_child(vb)

	var head := HBoxContainer.new()
	vb.add_child(head)

	var title := Label.new()
	title.text = "敌人图鉴"
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "关闭"
	close_btn.custom_minimum_size = Vector2(90, 40)
	close_btn.pressed.connect(_on_codex_close)
	head.add_child(close_btn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)

	# 飞行怪（FLYER）暂时停用，先不进图鉴
	var kinds := [
		Enemy.Kind.GRUNT, Enemy.Kind.RUNNER, Enemy.Kind.TANK,
		Enemy.Kind.SHIELD, Enemy.Kind.HEALER, Enemy.Kind.SPLITTER, Enemy.Kind.CLOAK,
		Enemy.Kind.FROSTLING, Enemy.Kind.ICEBREAKER, Enemy.Kind.FROSTWEAVER,
		Enemy.Kind.FIREIMP, Enemy.Kind.MAGMAGOLEM, Enemy.Kind.HELLDEMON, Enemy.Kind.FIREBAT,
		Enemy.Kind.MINI_BOSS, Enemy.Kind.PINELORD, Enemy.Kind.SNOWKING, Enemy.Kind.VOLCANO_BOSS, Enemy.Kind.BOSS,
	]
	_codex_viewports.clear()
	for k in kinds:
		list.add_child(_codex_row(int(k)))


## 图鉴里的小 3D 预览：一个独立 SubViewport 里放归一化后的敌方模型。
## 没有对应 GLB 时：有原画精灵（enemy_<后缀>.png）就显示精灵，否则回退成色块。
func _codex_preview(k: int, d: Dictionary) -> Control:
	var model := ModelLib.instance_path("res://models/enemies/enemy_%s.glb" % _codex_suffix(k))
	# 霜崽 / 雪人王没有 GLB：图鉴里直接用场上的程序化 3D 造型，而不是贴一张立绘
	if model == null:
		if k == Enemy.Kind.SNOWKING:
			model = SnowkingModel.build(1.0)
		elif k == Enemy.Kind.FROSTLING:
			model = FrostlingModel.build(1.0)
		elif k == Enemy.Kind.PINELORD:
			model = PineBossModel.build(1.0)
		elif k == Enemy.Kind.HELLDEMON:
			model = HellDemonModel.build(1.0)
		elif k == Enemy.Kind.FIREIMP:
			model = FireImpModel.build(1.0)
		elif k == Enemy.Kind.MAGMAGOLEM:
			model = MagmaGolemModel.build(1.0)
		elif k == Enemy.Kind.FIREBAT:
			model = FireBatModel.build(1.0)
		elif k == Enemy.Kind.VOLCANO_BOSS:
			model = LavaBossModel.build(1.0)
	if model == null:
		var tex := TextureLib.get_texture("enemy_%s" % _codex_suffix(k))
		if tex != null:
			var pic := TextureRect.new()
			pic.texture = tex
			pic.custom_minimum_size = Vector2(CODEX_PREVIEW_SIZE, CODEX_PREVIEW_SIZE)
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			return pic
		var swatch := ColorRect.new()
		swatch.custom_minimum_size = Vector2(30, 30)
		swatch.color = d["color"]
		swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return swatch

	# 归一化：按包围盒缩放到固定世界高度，水平居中、底部贴 y=0。
	# 熔心之主的双手撑在两侧岸上，模型比高更宽 —— 改按最长边归一，否则双手会被裁掉。
	var box := ModelLib.aabb_of(model)
	var span: float = maxf(box.size.y, box.size.x) if k == Enemy.Kind.VOLCANO_BOSS else box.size.y
	var s: float = CODEX_PREVIEW_HEIGHT / maxf(span, 0.001)
	var c := box.get_center()
	model.scale = Vector3(s, s, s)
	model.position = Vector3(-c.x * s, -box.position.y * s, -c.z * s)
	model.rotation_degrees.y = 24.0
	# 隐身怪整体半透明，和图鉴里的「隐身」标签对应
	if bool(d.get("cloak", false)):
		for mi in model.find_children("*", "MeshInstance3D", true, false):
			(mi as GeometryInstance3D).transparency = 0.55

	var vpc := SubViewportContainer.new()
	vpc.custom_minimum_size = Vector2(CODEX_PREVIEW_SIZE, CODEX_PREVIEW_SIZE)
	vpc.stretch = true
	vpc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vpc.mouse_filter = Control.MOUSE_FILTER_IGNORE   # 别抢 ScrollContainer 的滚轮

	var vp := SubViewport.new()
	vp.size = Vector2i(CODEX_PREVIEW_SIZE, CODEX_PREVIEW_SIZE)
	vp.transparent_bg = true
	vp.own_world_3d = true          # 必须独立世界，否则相机会拍到主战场
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	vpc.add_child(vp)

	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.70, 0.85)
	env.ambient_light_energy = 0.85
	we.environment = env
	vp.add_child(we)

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-42, 38, 0)
	key.light_energy = 1.35
	vp.add_child(key)

	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-18, -135, 0)
	fill.light_energy = 0.55
	vp.add_child(fill)

	vp.add_child(model)

	var cam := Camera3D.new()
	cam.fov = 32.0
	cam.position = Vector3(0.0, 1.05, 3.3)
	cam.look_at_from_position(cam.position, Vector3(0.0, CODEX_PREVIEW_HEIGHT * 0.48, 0.0), Vector3.UP)
	vp.add_child(cam)

	_codex_viewports.append(vp)
	return vpc


## 敌人类型 → 模型文件名后缀（与 Enemy.slot_suffix 保持一致）
func _codex_suffix(k: int) -> String:
	match k:
		Enemy.Kind.RUNNER:
			return "runner"
		Enemy.Kind.TANK:
			return "tank"
		Enemy.Kind.BOSS:
			return "boss"
		Enemy.Kind.MINI_BOSS:
			return "miniboss"
		Enemy.Kind.FLYER:
			return "flyer"
		Enemy.Kind.SHIELD:
			return "shield"
		Enemy.Kind.HEALER:
			return "healer"
		Enemy.Kind.SPLITTER:
			return "splitter"
		Enemy.Kind.ICEBREAKER:
			return "icebreaker"
		Enemy.Kind.FROSTWEAVER:
			return "frostweaver"
		Enemy.Kind.FROSTLING:
			return "frostling"
		Enemy.Kind.SNOWKING:
			return "snowking"
		Enemy.Kind.PINELORD:
			return "pinelord"
		Enemy.Kind.HELLDEMON:
			return "helldemon"
		Enemy.Kind.FIREIMP:
			return "fireimp"
		Enemy.Kind.MAGMAGOLEM:
			return "magmagolem"
		Enemy.Kind.FIREBAT:
			return "firebat"
		Enemy.Kind.VOLCANO_BOSS:
			return "volcanoboss"
		_:
			return "grunt"


func _codex_row(k: int) -> Control:
	var d: Dictionary = Enemy.DATA[k]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)

	row.add_child(_codex_preview(k, d))

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 2)
	row.add_child(info)

	var name_lbl := Label.new()
	name_lbl.text = str(d["name"])
	name_lbl.add_theme_font_size_override("font_size", 18)
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(name_lbl)

	var tags: Array[String] = []
	if bool(d.get("flying", false)): tags.append("飞行")
	if float(d.get("armor", 0.0)) > 0.0: tags.append("护盾减伤")
	if float(d.get("heal", 0.0)) > 0.0: tags.append("治疗友军")
	if int(d.get("split", 0)) > 0: tags.append("死亡分裂")
	if bool(d.get("cloak", false)): tags.append("隐身")
	if float(d.get("slow_cap", 1.0)) < 1.0: tags.append("减速抗性")
	var stats := "生命 %.0f · 速度 %.2f · 奖励 %d" % [d["hp"], d["speed"], d["reward"]]
	if tags.size() > 0:
		stats += " · [%s]" % " / ".join(tags)

	var stats_lbl := Label.new()
	stats_lbl.text = stats
	stats_lbl.add_theme_color_override("font_color", Color(0.72, 0.85, 1.0))
	stats_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(stats_lbl)

	var desc_lbl := Label.new()
	desc_lbl.text = str(d.get("desc", ""))
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.add_theme_color_override("font_color", Color(0.72, 0.78, 0.90))
	desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(desc_lbl)

	return row


func _on_codex_pressed() -> void:
	Sound.play("click")
	if codex_root != null:
		_was_paused_before_codex = get_tree().paused
		get_tree().paused = true
		codex_root.visible = true
		# 预览是一次性渲染的，每次打开重绘一遍（模型/材质可能刚被换过）
		for vp in _codex_viewports:
			if is_instance_valid(vp):
				vp.render_target_update_mode = SubViewport.UPDATE_ONCE


func _on_codex_close() -> void:
	Sound.play("click")
	_close_codex()


# ---------------------------------------------------------------- 测试工具回调

func _on_debug_pressed() -> void:
	Sound.play("click")
	debug_root.visible = not debug_root.visible
	if debug_root.visible:
		debug_spin.value = clampi(GameState.wave + 1, 1, 999)


func _on_debug_jump() -> void:
	Sound.play("click")
	debug_root.visible = false
	if main != null:
		main.call("debug_jump_wave", int(debug_spin.value))


func _on_debug_set_wave() -> void:
	Sound.play("click")
	debug_root.visible = false
	if main != null:
		main.call("debug_set_wave", int(debug_spin.value))


func _on_debug_gold() -> void:
	Sound.play("click")
	GameState.add_gold(1000)


func _on_debug_clear() -> void:
	Sound.play("click")
	if main != null:
		main.call("debug_clear_enemies")


func codex_visible() -> bool:
	return codex_root != null and codex_root.visible


func hide_codex() -> void:
	_close_codex()


func _close_codex() -> void:
	if codex_root != null:
		codex_root.visible = false
	if not _was_paused_before_codex:
		get_tree().paused = false


func _build_cards() -> void:
	card_root = Control.new()
	card_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	card_root.mouse_filter = Control.MOUSE_FILTER_STOP
	card_root.visible = false
	ui_root.add_child(card_root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.0, 0.0, 0.0, 0.55)
	card_root.add_child(dim)

	var wrap := Panel.new()
	wrap.anchor_left = 0.5
	wrap.anchor_right = 0.5
	wrap.anchor_top = 0.5
	wrap.anchor_bottom = 0.5
	wrap.offset_left = -470
	wrap.offset_right = 470
	wrap.offset_top = -230
	wrap.offset_bottom = 200
	_style_panel(wrap)
	card_root.add_child(wrap)

	var vb := VBoxContainer.new()
	_fill(vb, 24, 20, -24, -20)
	vb.add_theme_constant_override("separation", 16)
	wrap.add_child(vb)

	var title := Label.new()
	title.text = "第 %d 波结束 —— 选择一张强化卡"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(title)
	title.name = "Title"
	card_root.set_meta("title", title)

	card_box = HBoxContainer.new()
	card_box.alignment = BoxContainer.ALIGNMENT_CENTER
	card_box.add_theme_constant_override("separation", 20)
	vb.add_child(card_box)


## 满级塔的变异三选一面板：和卡牌面板同一套视觉，但选择结果不可更改。
## 打开时**暂停游戏**（和卡牌三选一一致），玩家可以慢慢读三个方向的说明，
## 不会因为读字的时间被敌人白推一段路；关闭 / 选完自动恢复原来的暂停状态。
func _build_mutations() -> void:
	mutation_root = Control.new()
	mutation_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	mutation_root.mouse_filter = Control.MOUSE_FILTER_STOP
	mutation_root.visible = false
	ui_root.add_child(mutation_root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	# 面板已经暂停游戏，遮罩用卡牌面板同一档（0.55），把战场压暗、视线集中到选项上
	dim.color = Color(0.02, 0.03, 0.07, 0.55)
	mutation_root.add_child(dim)

	var wrap := Panel.new()
	wrap.anchor_left = 0.5
	wrap.anchor_right = 0.5
	wrap.anchor_top = 0.5
	wrap.anchor_bottom = 0.5
	wrap.offset_left = -470
	wrap.offset_right = 470
	wrap.offset_top = -215
	wrap.offset_bottom = 195
	_style_panel(wrap)
	mutation_root.add_child(wrap)

	var vb := VBoxContainer.new()
	_fill(vb, 24, 20, -24, -20)
	vb.add_theme_constant_override("separation", 12)
	wrap.add_child(vb)

	mutation_title = Label.new()
	mutation_title.text = "选择变异方向"
	mutation_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mutation_title.add_theme_font_size_override("font_size", 24)
	mutation_title.add_theme_color_override("font_color", Color(0.86, 0.72, 1.0))
	mutation_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(mutation_title)

	var tip := Label.new()
	tip.text = "游戏已暂停 —— 变异一次定终身，选定后这座塔的最终形态就固定了"
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.add_theme_color_override("font_color", Color(0.66, 0.72, 0.85))
	tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(tip)

	mutation_box = HBoxContainer.new()
	mutation_box.alignment = BoxContainer.ALIGNMENT_CENTER
	mutation_box.add_theme_constant_override("separation", 18)
	mutation_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(mutation_box)

	var cancel := Button.new()
	cancel.text = "再想想（关闭）"
	cancel.custom_minimum_size = Vector2(180, 36)
	cancel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cancel.pressed.connect(hide_mutations)
	vb.add_child(cancel)


func _build_end() -> void:
	end_root = Control.new()
	end_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	end_root.mouse_filter = Control.MOUSE_FILTER_STOP
	end_root.visible = false
	ui_root.add_child(end_root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.0, 0.0, 0.0, 0.72)
	end_root.add_child(dim)

	var wrap := Panel.new()
	wrap.anchor_left = 0.5
	wrap.anchor_right = 0.5
	wrap.anchor_top = 0.5
	wrap.anchor_bottom = 0.5
	wrap.offset_left = -350
	wrap.offset_right = 350
	wrap.offset_top = -200
	wrap.offset_bottom = 200
	_style_panel(wrap)
	end_root.add_child(wrap)

	var vb := VBoxContainer.new()
	_fill(vb, 24, 24, -24, -24)
	vb.add_theme_constant_override("separation", 18)
	wrap.add_child(vb)

	end_title = Label.new()
	end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_title.add_theme_font_size_override("font_size", 30)
	end_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(end_title)

	end_sub = Label.new()
	end_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	end_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(end_sub)

	# 胜利 / 失败结算都只留「重新开始」；第十波选完遗物会自动前往下一章，不再手动点跳转
	var b := Button.new()
	b.text = "重新开始"
	b.custom_minimum_size = Vector2(0, 52)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(_on_restart)
	vb.add_child(b)


func _build_wave_result() -> void:
	wave_result_root = Control.new()
	wave_result_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	wave_result_root.mouse_filter = Control.MOUSE_FILTER_STOP
	wave_result_root.visible = false
	ui_root.add_child(wave_result_root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.0, 0.0, 0.0, 0.55)
	wave_result_root.add_child(dim)

	var wrap := Panel.new()
	wrap.anchor_left = 0.5
	wrap.anchor_right = 0.5
	wrap.anchor_top = 0.5
	wrap.anchor_bottom = 0.5
	wrap.offset_left = -220
	wrap.offset_right = 220
	wrap.offset_top = -140
	wrap.offset_bottom = 140
	_style_panel(wrap)
	wave_result_root.add_child(wrap)

	var vb := VBoxContainer.new()
	_fill(vb, 24, 22, -24, -22)
	vb.add_theme_constant_override("separation", 16)
	wrap.add_child(vb)

	var title := Label.new()
	title.text = "第 %d 波结束" % GameState.wave
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.name = "Title"
	vb.add_child(title)
	wave_result_root.set_meta("title", title)

	wave_result_stats = Label.new()
	wave_result_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wave_result_stats.add_theme_font_size_override("font_size", 20)
	wave_result_stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(wave_result_stats)

	var continue_btn := Button.new()
	continue_btn.text = "继续"
	continue_btn.custom_minimum_size = Vector2(0, 52)
	continue_btn.pressed.connect(_on_wave_result_continue)
	vb.add_child(continue_btn)


## 第 10 波（无尽模式每 10 波）开战前的「首领机制介绍」页：
## 进页即暂停，摆出首领面板属性 + 逐条机制；确认「开始战斗」才真正开波，
## 「返回整备 / ESC」只关页面、不开波，玩家可以先回去调整阵型。
func _build_boss_intro() -> void:
	boss_intro_root = Control.new()
	boss_intro_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	boss_intro_root.mouse_filter = Control.MOUSE_FILTER_STOP
	boss_intro_root.visible = false
	ui_root.add_child(boss_intro_root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.03, 0.07, 0.72)
	boss_intro_root.add_child(dim)

	var wrap := Panel.new()
	wrap.anchor_left = 0.5
	wrap.anchor_right = 0.5
	wrap.anchor_top = 0.5
	wrap.anchor_bottom = 0.5
	wrap.offset_left = -600
	wrap.offset_right = 600
	wrap.offset_top = -460
	wrap.offset_bottom = 460
	_style_panel(wrap)
	boss_intro_root.add_child(wrap)

	var vb := VBoxContainer.new()
	_fill(vb, 36, 24, -36, -26)
	vb.add_theme_constant_override("separation", 8)
	wrap.add_child(vb)

	_boss_intro_tag = Label.new()
	_boss_intro_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_intro_tag.add_theme_font_size_override("font_size", 18)
	_boss_intro_tag.add_theme_color_override("font_color", Color(1.0, 0.72, 0.42))
	_boss_intro_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_boss_intro_tag)

	_boss_intro_title = Label.new()
	_boss_intro_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_intro_title.add_theme_font_size_override("font_size", 36)
	if _bold_font != null:
		_boss_intro_title.add_theme_font_override("font", _bold_font)
	_boss_intro_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_boss_intro_title)

	_boss_intro_sub = Label.new()
	_boss_intro_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_intro_sub.add_theme_font_size_override("font_size", 16)
	_boss_intro_sub.add_theme_color_override("font_color", Color(0.72, 0.78, 0.90))
	_boss_intro_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_boss_intro_sub)

	_boss_intro_stats = Label.new()
	_boss_intro_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_intro_stats.add_theme_font_size_override("font_size", 17)
	_boss_intro_stats.add_theme_color_override("font_color", GOLD_COLOR)
	_boss_intro_stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_boss_intro_stats)

	vb.add_child(HSeparator.new())

	_boss_intro_scroll = ScrollContainer.new()
	_boss_intro_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_boss_intro_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boss_intro_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(_boss_intro_scroll)

	_boss_intro_sections = GridContainer.new()
	_boss_intro_sections.columns = 2        # 双列卡片：每条机制下方带动态示意图
	_boss_intro_sections.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boss_intro_sections.add_theme_constant_override("h_separation", 12)
	_boss_intro_sections.add_theme_constant_override("v_separation", 10)
	_boss_intro_scroll.add_child(_boss_intro_sections)

	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 14)
	vb.add_child(footer)

	_boss_intro_note = Label.new()
	_boss_intro_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boss_intro_note.add_theme_font_size_override("font_size", 14)
	_boss_intro_note.add_theme_color_override("font_color", Color(0.62, 0.68, 0.80))
	_boss_intro_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	footer.add_child(_boss_intro_note)

	var back_btn := Button.new()
	back_btn.text = "返回整备 (ESC)"
	back_btn.custom_minimum_size = Vector2(190, 48)
	back_btn.add_theme_stylebox_override("normal",
		_round_style(Color(0.10, 0.13, 0.19, 0.95), Color(0.35, 0.45, 0.62, 0.9), 1, 8))
	back_btn.add_theme_stylebox_override("hover",
		_round_style(Color(0.16, 0.20, 0.29, 0.98), Color(0.55, 0.68, 0.90, 0.95), 1, 8))
	back_btn.add_theme_stylebox_override("pressed",
		_round_style(Color(0.08, 0.10, 0.15, 0.98), Color(0.40, 0.52, 0.74, 0.95), 1, 8))
	back_btn.add_theme_color_override("font_color", Color(0.82, 0.86, 0.94))
	back_btn.pressed.connect(_on_boss_intro_back)
	footer.add_child(back_btn)

	_boss_intro_start = Button.new()
	_boss_intro_start.text = "开始战斗"
	_boss_intro_start.custom_minimum_size = Vector2(230, 48)
	_boss_intro_start.add_theme_font_size_override("font_size", 20)
	if _bold_font != null:
		_boss_intro_start.add_theme_font_override("font", _bold_font)
	_boss_intro_start.add_theme_stylebox_override("normal",
		_round_style(Color(0.62, 0.16, 0.08, 0.97), Color(1.0, 0.70, 0.34, 0.95), 2, 8))
	_boss_intro_start.add_theme_stylebox_override("hover",
		_round_style(Color(0.78, 0.22, 0.10, 0.98), Color(1.0, 0.82, 0.48, 1.0), 2, 8))
	_boss_intro_start.add_theme_stylebox_override("pressed",
		_round_style(Color(0.50, 0.12, 0.06, 0.98), Color(1.0, 0.62, 0.28, 1.0), 2, 8))
	_boss_intro_start.add_theme_color_override("font_color", Color(1.0, 0.95, 0.86))
	_boss_intro_start.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.92))
	_boss_intro_start.pressed.connect(_on_boss_intro_confirm)
	footer.add_child(_boss_intro_start)


## 一条机制：编号 + 加粗小标题 + 说明文字 + 下方动态示意图。双列卡片，超高时整页可滚动。
func _boss_intro_section(idx: int, title: String, text: String, accent: Color,
		demo_id: String) -> PanelContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := _round_style(Color(0.10, 0.13, 0.19, 0.72),
		Color(accent.r, accent.g, accent.b, 0.28), 1, 6)
	sb.content_margin_left = 16
	sb.content_margin_right = 16
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	card.add_theme_stylebox_override("panel", sb)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	card.add_child(hb)

	var num := Label.new()
	num.text = "%02d" % idx
	num.custom_minimum_size = Vector2(30, 0)
	num.add_theme_font_size_override("font_size", 20)
	if _bold_font != null:
		num.add_theme_font_override("font", _bold_font)
	num.add_theme_color_override("font_color", Color(accent.r, accent.g, accent.b, 0.95))
	num.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(num)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 4)
	hb.add_child(col)

	var t := Label.new()
	t.text = title
	t.add_theme_font_size_override("font_size", 19)
	if _bold_font != null:
		t.add_theme_font_override("font", _bold_font)
	t.add_theme_color_override("font_color", accent.lightened(0.35))
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(t)

	var d := Label.new()
	d.text = text
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d.add_theme_font_size_override("font_size", 16)
	d.add_theme_color_override("font_color", Color(0.86, 0.89, 0.95))
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(d)

	# 技能说明下方：循环播放的 2D 动态示意（暂停时仍会动，见 BossSkillDemo.gd）
	var demo = BossSkillDemoScript.new()
	demo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(demo)
	demo.setup(demo_id, accent)
	return card


## 本图压轴首领的属性与全部机制文案。数值直接读 EnemyData 常量，
## 以后调平衡时介绍页会跟着自动更新，不会和实际技能脱节。
func _boss_intro_data(kind: int, wave: int, opts: Dictionary) -> Dictionary:
	var d: Dictionary = Enemy.DATA[kind]
	var map_name := ""
	if main != null:
		map_name = MapDefs.name_of(str(main.get("map_id")))
	var hp := float(d["hp"]) * Waves.hp_scale(wave, opts)
	var armor_pct := int(round(float(d.get("armor", 0.0)) * 100.0))
	var slow_pct := int(round((1.0 - float(d.get("slow_cap", 1.0))) * 100.0))
	var reward := int(round(float(d["reward"]) * Waves.reward_scale(wave)))
	var accent: Color = (d["color"] as Color).lightened(0.22)
	var stats: Array[String] = ["生命 %d" % int(round(hp))]
	if armor_pct > 0:
		stats.append("护甲 %d%%" % armor_pct)
	if slow_pct > 0:
		stats.append("减速上限 -%d%%" % slow_pct)
	stats.append("击杀奖励 %d 金" % reward)

	var sections: Array = []
	match kind:
		Enemy.Kind.BOSS:
			sections.append({
				"demo": "fog",
				"title": "迷雾封锁（开波即生效）",
				"text": "开波时在两条路线的中段铺 %d 团白雾（两路 2+1 团，每团半径约 %.1f 格）。雾里的敌人不可锁定、免疫伤害，连身影和血条都看不见，只能等它自己走出雾；收波 / 清场时白雾一并消失。" % [
					int(EnemyData.FOG_BANK_COUNT),
					float(EnemyData.FOG_RADIUS) / float(GameGrid.CELL)],
			})
			sections.append({
				"demo": "ambush",
				"title": "半程登场",
				"text": "它不会在开波时出现：排在出怪队列正中，等这一波已经出一半才从入口出发 —— 先铺雾，后现身。",
			})
			sections.append({
				"demo": "aura",
				"title": "技能① 虚空赐福",
				"text": "每 %.0f 秒给半径 %.1f 内的友军叠 1 层强化：体型 +%d%%、生命上限 +%d%%、移速 +%d%%，最多 %d 层（叠满明显大一圈并泛紫）。" % [
					float(EnemyData.BOSS_AURA_INTERVAL), float(EnemyData.BOSS_AURA_RADIUS),
					int(round(float(EnemyData.EMPOWER_SIZE) * 100.0)),
					int(round(float(EnemyData.EMPOWER_HP) * 100.0)),
					int(round(float(EnemyData.EMPOWER_SPEED) * 100.0)),
					int(EnemyData.BOSS_AURA_STACKS)],
			})
			sections.append({
				"demo": "enrage",
				"title": "技能② 狂暴（半血触发）",
				"text": "生命首次降到 50%% 时：移速 +%d%%、护甲 %d%%→%d%%，并召唤 %d 只小兵（召唤物击杀不掉金币，只计入击杀数）。" % [
					int(round(float(EnemyData.BOSS_ENRAGE_HASTE) * 100.0)),
					armor_pct,
					int(round((float(d["armor"]) + float(EnemyData.BOSS_ENRAGE_ARMOR)) * 100.0)),
					int(EnemyData.BOSS_SUMMON)],
			})
		Enemy.Kind.SNOWKING:
			var snow_enrage_pct := int(round(float(EnemyData.SNOWBALL_ENRAGE_COEF) * 100.0))
			var snow_enrage_interval := float(EnemyData.SNOWBALL_INTERVAL) * float(EnemyData.SNOWBALL_ENRAGE_COEF)
			var roll_enrage := float(EnemyData.ROLL_INTERVAL) * float(EnemyData.ROLL_ENRAGE_COEF)
			sections.append({
				"demo": "entrance",
				"title": "入口驻守",
				"text": "开波第一只登场，但先蹲在入口不出来：只放技能、不走路线，直到这一波出怪时间过半才动身 —— 先滚的正是这波刚出门的杂兵。",
			})
			sections.append({
				"demo": "snowball",
				"title": "技能① 雪球",
				"text": "每 %.0f 秒朝射程 %.1f 内等级最高的一座塔扔雪球；命中后那座塔攻速 -%d%%、持续 %.0f 秒，塔不会被摧毁。优先压制你的主力塔。" % [
					float(EnemyData.SNOWBALL_INTERVAL), float(EnemyData.SNOWBALL_RANGE),
					int(round(float(EnemyData.SNOWBALL_SLOW) * 100.0)),
					float(EnemyData.SNOWBALL_TIME)],
			})
			sections.append({
				"demo": "blizzard",
				"title": "技能② 暴雪（半血触发）",
				"text": "生命首次降到 50%% 时：雪球冷却缩短到 %d%%（每 %.1f 秒一颗），并立刻召唤 %d 只霜崽（击杀不掉金币）。" % [
					snow_enrage_pct, snow_enrage_interval, int(EnemyData.SNOWBALL_SUMMON)],
			})
			sections.append({
				"demo": "roll",
				"title": "技能③ 滚雪球",
				"text": "首次 %.0f 秒后、之后每 %.0f 秒（暴雪后半血冷却 ×%.1f = %.1f 秒）：先在身边半径约 %.0f 格内把至多 %d 只普通杂兵卷成雪球，再沿路线向前滚约整条路线的 %d%%；滚动途中把路径两侧 %.0f 格内碰到的所有怪物一并卷入（不限种类与数量，首领 / 霜崽 / 水面下的怪都收）。被卷的怪全程无敌、不可锁定、也不移动，雪球炸开才放出；它自己走过一半路程后不再滚雪球。" % [
					float(EnemyData.ROLL_FIRST_DELAY), float(EnemyData.ROLL_INTERVAL),
					float(EnemyData.ROLL_ENRAGE_COEF), roll_enrage,
					float(EnemyData.ROLL_RADIUS) / float(GameGrid.CELL),
					int(EnemyData.ROLL_MAX_GUESTS),
					int(round(float(EnemyData.ROLL_PATH_RATIO) * 100.0)),
					float(EnemyData.ROLL_PICKUP_RADIUS) / float(GameGrid.CELL)],
			})
		Enemy.Kind.VOLCANO_BOSS:
			sections.append({
				"demo": "lava_immune",
				"title": "盘踞熔岩湖 · 平时无敌",
				"text": "固定在熔岩湖中央，不沿路线移动、也不会漏进基地。平时完全无敌且不可锁定：所有塔都选不到它，溅射 / 链式 / 持续伤害和异常状态也全部无效。",
			})
			sections.append({
				"demo": "lava_summon",
				"title": "召唤小怪与水晶能量",
				"text": "登场 %.1f 秒后首次召唤，之后每 %.1f 秒从两条入口交替放出 %d 只小怪（小鬼 / 疾行者 / 盾卫）。每击杀 1 只非首领敌人（波次小怪和召唤物都算）水晶能量 +1，满 %d 只触发「水晶能量爆发」；召唤物击杀不掉金币，但计入充能。第 10 波的小怪会按固定节奏无限补充（每批构成同第 10 波、不含首领），直到熔心之主被击败才停止。此外它从一阶段起每 %.0f 秒「熔火战吼」一次，让场上所有怪物（不限距离）移速 +%.0f%% 持续 %.0f 秒（二阶段间隔 ×%.2f）。" % [
					float(EnemyData.LAVA_BOSS_FIRST_SUMMON), float(EnemyData.LAVA_BOSS_SUMMON_INTERVAL),
					int(EnemyData.LAVA_BOSS_SUMMON_COUNT), int(EnemyData.LAVA_BOSS_KILLS_REQUIRED),
					float(EnemyData.LAVA_BOSS_WARCRY_INTERVAL),
					float(EnemyData.LAVA_BOSS_WARCRY_HASTE) * 100.0,
					float(EnemyData.LAVA_BOSS_WARCRY_TIME),
					float(EnemyData.LAVA_BOSS_P2_WARCRY_COEF)],
			})
			sections.append({
				"demo": "lava_stun",
				"title": "水晶能量爆发 · 眩晕显形",
				"text": "能量充满时：熔心之主眩晕 %.0f 秒并显形，所有塔无视射程都能锁定集火它；场上所有小怪同时被眩晕（期间新刷出的怪也会眩晕）。眩晕结束后它清除自身异常、恢复无敌并继续召唤，能量清零重新充能。" % float(EnemyData.LAVA_BOSS_STUN_TIME),
			})
			sections.append({
				"demo": "lava_p2",
				"title": "半血二阶段",
				"text": "生命首次降到 50%% 时：立刻结束当前眩晕窗口并恢复无敌，清除自身异常；召唤物血量 ×%.1f、移速 ×%.2f，并混入重甲巨魔。" % [
					float(EnemyData.LAVA_BOSS_P2_HP_MUL), float(EnemyData.LAVA_BOSS_P2_SPEED_MUL)],
			})
			sections.append({
				"demo": "lava_erupt",
				"title": "岩浆团砸塔（二阶段）",
				"text": "进入二阶段立刻并每 %.0f 秒随机选 %d~%d 座塔，目标位置出现红圈「岩浆来袭!」，%.1f 秒后岩浆团砸落摧毁该塔：不退金币，但塔位清空可重新建塔。把主力输出分散开，别全押在红圈里的塔上。" % [
					float(EnemyData.LAVA_BOSS_ERUPT_INTERVAL), int(EnemyData.LAVA_BOSS_ERUPT_MIN),
					int(EnemyData.LAVA_BOSS_ERUPT_MAX), float(EnemyData.LAVA_BOSS_ERUPT_WARN)],
			})
			sections.append({
				"demo": "lava_finale",
				"title": "击败与终章",
				"text": "击败后它沉入岩浆，紫晶心脏飞入终焉水晶，净化光波清除全图残敌并直接通关（终章不再选遗物）。",
			})
		_:
			sections.append({"demo": "generic", "title": "首领机制", "text": str(d.get("desc", ""))})

	return {
		"name": str(d["name"]),
		"map_name": map_name,
		"accent": accent,
		"stats": " · ".join(stats),
		"sections": sections,
	}


## 由 Main.start_wave() 在首领波开战前调用：填充内容、暂停并显示。
func show_boss_intro(kind: int, wave: int, opts: Dictionary = {}) -> void:
	if boss_intro_root == null:
		return
	close_mutation_panel()
	var info := _boss_intro_data(kind, wave, opts)
	var accent: Color = info["accent"]
	_boss_intro_tag.text = "⚠ 第 %d 波 · 压轴首领战前须知" % wave
	_boss_intro_title.text = str(info["name"])
	_boss_intro_title.add_theme_color_override("font_color", accent.lightened(0.18))
	_boss_intro_sub.text = "%s · 第 %d 波压轴首领" % [str(info["map_name"]), wave]
	_boss_intro_stats.text = str(info["stats"])
	_boss_intro_note.text = "确认后立即开始第 %d 波；返回整备 (ESC) 可先调整阵型" % wave
	for c in _boss_intro_sections.get_children():
		c.free()
	var idx := 1
	for sec in info["sections"]:
		_boss_intro_sections.add_child(
			_boss_intro_section(idx, str(sec["title"]), str(sec["text"]), accent,
				str(sec.get("demo", "generic"))))
		idx += 1
	_boss_intro_scroll.scroll_vertical = 0
	if not boss_intro_root.visible:
		_was_paused_before_boss_intro = get_tree().paused
		get_tree().paused = true
	boss_intro_root.visible = true
	Sound.play("wave")
	if _boss_intro_start != null:
		_boss_intro_start.grab_focus()


func boss_intro_visible() -> bool:
	return boss_intro_root != null and boss_intro_root.visible


## 关闭页面并恢复打开前的暂停状态；页面本来没开时什么都不做
func _close_boss_intro() -> void:
	if boss_intro_root == null or not boss_intro_root.visible:
		return
	boss_intro_root.visible = false
	if not _was_paused_before_boss_intro:
		get_tree().paused = false
	_was_paused_before_boss_intro = false


## ESC 返回整备：只关页面、不开波
func hide_boss_intro() -> void:
	if not boss_intro_visible():
		return
	Sound.play("click")
	_close_boss_intro()


## 确认开战：先恢复暂停并关页面，再让 Main 跳过介绍直接开这一波
func _on_boss_intro_confirm() -> void:
	if not boss_intro_visible():
		return
	Sound.play("click")
	_close_boss_intro()
	if main != null:
		main.call("start_wave", true)


func _on_boss_intro_back() -> void:
	hide_boss_intro()


func _build_pause() -> void:
	pause_root = Control.new()
	pause_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_root.mouse_filter = Control.MOUSE_FILTER_STOP
	pause_root.visible = false
	ui_root.add_child(pause_root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.0, 0.0, 0.0, 0.6)
	pause_root.add_child(dim)

	var wrap := Panel.new()
	wrap.anchor_left = 0.5
	wrap.anchor_right = 0.5
	wrap.anchor_top = 0.5
	wrap.anchor_bottom = 0.5
	wrap.offset_left = -220
	wrap.offset_right = 220
	wrap.offset_top = -235
	wrap.offset_bottom = 235
	_style_panel(wrap)
	pause_root.add_child(wrap)

	var vb := VBoxContainer.new()
	_fill(vb, 24, 24, -24, -24)
	vb.add_theme_constant_override("separation", 18)
	wrap.add_child(vb)

	var title := Label.new()
	title.text = "游戏已暂停"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(title)

	var resume := Button.new()
	resume.text = "继续 (ESC/P)"
	resume.custom_minimum_size = Vector2(0, 56)
	resume.pressed.connect(_on_resume_pressed)
	vb.add_child(resume)

	var restart := Button.new()
	restart.text = "重新开始"
	restart.custom_minimum_size = Vector2(0, 56)
	restart.pressed.connect(_on_restart)
	vb.add_child(restart)

	var save_quit := Button.new()
	save_quit.text = "保存并返回主界面"
	save_quit.custom_minimum_size = Vector2(0, 56)
	save_quit.pressed.connect(_on_save_and_quit)
	vb.add_child(save_quit)

	# 画质档：卡到整台电脑都发涩的时候，这里直接把阴影 / 特效 / 3D 分辨率降下来
	btn_quality = Button.new()
	btn_quality.custom_minimum_size = Vector2(0, 56)
	btn_quality.pressed.connect(_on_quality_pressed)
	vb.add_child(btn_quality)
	update_quality_text(0)

# ---------------------------------------------------------------- 刷新

func refresh() -> void:
	# HUD 第一行带上当前地图短名，切图后一眼能看出在哪（"裂谷 · 波次 3 / 10"）
	var map_short := ""
	if main != null:
		map_short = MapDefs.short_of(str(main.get("map_id")))
	if map_short != "":
		map_short += " · "
	lbl_wave.text = "%s波次  %d / %d" % [map_short, GameState.wave, Waves.TOTAL]
	# 水晶无敌时给个常驻标记：面板关掉以后也要一眼看出现在扣不扣血
	lbl_lives.text = "生命  %d%s" % [
		GameState.lives, "  ∞ 无敌" if GameState.crystal_invincible else ""]
	lbl_gold.text = "%d" % GameState.gold
	lbl_best.text = "最高  %d 波" % GameState.best_wave

	var parts: Array[String] = []
	var b := GameState.buffs
	if b["damage"] > 1.001: parts.append("伤害×%.2f" % b["damage"])
	if b["rate"] > 1.001: parts.append("攻速×%.2f" % b["rate"])
	if b["range"] > 1.001: parts.append("射程×%.2f" % b["range"])
	if b["slow"] > 1.001: parts.append("减速×%.2f" % b["slow"])
	if b["splash"] > 1.001: parts.append("溅射×%.2f" % b["splash"])
	if b["crit"] > 0.001: parts.append("暴击%d%%" % int(b["crit"] * 100.0))
	if b["interest"] > 0.001: parts.append("利息%d%%" % int(b["interest"] * 100.0))
	# 塔专属遗物（箭术精通 / 重炮强化 / 雷电增幅 / 淬毒工坊）：只改某一类塔的伤害。
	# 这一行必须显示 —— 否则拿完卡，状态栏还是「暂无强化」，玩家会以为卡没生效。
	var tdmg: Dictionary = b.get("tower_dmg", {})
	for k in [Tower.Kind.ARROW, Tower.Kind.CANNON, Tower.Kind.TESLA, Tower.Kind.POISON]:
		var tv := float(tdmg.get(k, 0.0))
		if tv > 0.001:
			parts.append("%s +%d%%" % [str(Tower.DATA[k]["name"]), int(round(tv * 100.0))])
	# 新增的「状态 / 反应 / 触发」类遗物也要在状态栏里有名字，否则玩家不知道自己在吃什么加成
	if float(b.get("melt_dmg", 0.0)) > 0.001: parts.append("融化+%d%%" % int(float(b["melt_dmg"]) * 100.0))
	if float(b.get("overload_dmg", 0.0)) > 0.001: parts.append("超载+%d%%" % int(float(b["overload_dmg"]) * 100.0))
	if float(b.get("poison_dps", 0.0)) > 0.001: parts.append("中毒%d/s" % int(float(b["poison_dps"])))
	if float(b.get("poison_pool_r", 0.0)) > 0.001: parts.append("毒池 +%.1f" % float(b["poison_pool_r"]))
	if float(b.get("poison_rot", 0.0)) > 0.001: parts.append("毒蚀 %d%%" % int(float(b["poison_rot"]) * 100.0))
	if float(b.get("bleed_dps", 0.0)) > 0.001: parts.append("流血%d/s" % int(float(b["bleed_dps"])))
	if float(b.get("armor_break", 0.0)) > 0.001: parts.append("破甲%d%%" % int(minf(float(b["armor_break"]), 1.0) * 100.0))
	if float(b.get("vuln", 0.0)) > 0.001: parts.append("易伤%d%%" % int(float(b["vuln"]) * 100.0))
	if float(b.get("execute", 0.0)) > 0.001: parts.append("处决+%d%%" % int(float(b["execute"]) * 100.0))
	if float(b.get("death_blast", 0.0)) > 0.001: parts.append("尸爆%d%%" % int(float(b["death_blast"]) * 100.0))
	if int(b.get("life_regen", 0)) > 0: parts.append("每波+%d命" % int(b["life_regen"]))
	if float(b.get("refund", 0.5)) > 0.501: parts.append("回收%d%%" % int(float(b["refund"]) * 100.0))
	lbl_buff.text = " ".join(parts) if parts.size() > 0 else "暂无强化"

	var picked: int = int(main.get("build_kind")) if main != null else -1
	for i in range(SHOP_KINDS.size()):
		var k: int = SHOP_KINDS[i]
		var d: Dictionary = Tower.DATA[k]
		var sb: Button = shop_btns[i]
		var name_lbl: Label = shop_name_lbls[i]
		var cost_lbl: Label = shop_cost_lbls[i]
		var sel: Panel = shop_sel_frames[i]
		sel.visible = false
		if Tower.is_unlocked(k):
			sb.disabled = false
			name_lbl.text = str(d["name"])
			cost_lbl.text = "%d 金" % int(d["cost"])
			sb.tooltip_text = "%s：%s" % [d["name"], d["desc"]]
			sb.modulate = Color(1, 1, 1)
			sel.visible = (k == picked)
		else:
			# 未解锁：灰掉并写明解锁波次，玩家能提前规划金币
			sb.disabled = true
			name_lbl.text = "未解锁"
			cost_lbl.text = "第 %d 波" % Tower.unlock_wave(k)
			sb.tooltip_text = "%s 将在第 %d 波解锁" % [d["name"], Tower.unlock_wave(k)]
			sb.modulate = Color(0.55, 0.55, 0.55)

	_refresh_wave_button()

	# 金币变化会让「升级」按钮的可点状态变化，顺手刷新一次
	if info_actions != null:
		if _sel_tower != null and is_instance_valid(_sel_tower):
			set_selected_tower(_sel_tower)
		else:
			set_selected_tower(null)


## 开始键左侧的播放徽章：呼吸金晕 + 深蓝圆徽 + 金属内圈 + 金色三角，
## 替代原来灰扑扑的 play.png；禁用时整枚徽章会跟着按钮一起变暗。
func _build_wave_badge(parent: Control) -> void:
	var badge := Control.new()
	badge.custom_minimum_size = Vector2(70, 70)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(badge)
	wave_icon = badge

	var halo := Panel.new()
	halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_center_control(halo, 72, 72)
	halo.add_theme_stylebox_override("panel", _round_style(
		Color(1.0, 0.78, 0.26, 0.26), Color(1.0, 0.86, 0.45, 0.55), 2, 36))
	badge.add_child(halo)
	var pulse := halo.create_tween().set_loops()
	pulse.tween_property(halo, "modulate:a", 0.95, 1.1).from(0.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	pulse.tween_property(halo, "modulate:a", 0.25, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	var disc := Panel.new()
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_center_control(disc, 58, 58)
	var disc_style := _round_style(Color(0.07, 0.09, 0.15, 0.98), Color(1.0, 0.82, 0.36), 3, 29)
	disc_style.shadow_color = Color(0, 0, 0, 0.55)
	disc_style.shadow_size = 6
	disc_style.shadow_offset = Vector2(0, 3)
	disc.add_theme_stylebox_override("panel", disc_style)
	badge.add_child(disc)

	var inner := Panel.new()
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_center_control(inner, 44, 44)
	inner.add_theme_stylebox_override("panel", _round_style(
		Color(0.15, 0.18, 0.26), Color(0.58, 0.48, 0.22, 0.85), 1, 22))
	badge.add_child(inner)

	var glyph := Label.new()
	glyph.text = "▶"
	glyph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	glyph.add_theme_font_size_override("font_size", 27)
	glyph.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48))
	glyph.add_theme_color_override("font_outline_color", Color(0.08, 0.07, 0.04, 0.95))
	glyph.add_theme_constant_override("outline_size", 3)
	if _bold_font != null:
		glyph.add_theme_font_override("font", _bold_font)
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_center_control(glyph, 44, 44, 2, -1)
	badge.add_child(glyph)

	for spec in [[22, -22, "✦", 15], [-23, 21, "✧", 11]]:
		var star := Label.new()
		star.text = str(spec[2])
		star.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		star.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		star.add_theme_font_size_override("font_size", int(spec[3]))
		star.add_theme_color_override("font_color", Color(1.0, 0.92, 0.62, 0.9))
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_center_control(star, 20, 20, float(spec[0]), float(spec[1]))
		badge.add_child(star)


## StyleBoxTexture 没有 modulate，悬停 / 按下只能靠预着色的贴图副本。
func _tinted_style(base: StyleBoxTexture, tint: Color) -> StyleBoxTexture:
	var copy := base.duplicate() as StyleBoxTexture
	if base.texture != null:
		var img := base.texture.get_image().duplicate()
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		for y in range(img.get_height()):
			for x in range(img.get_width()):
				var c: Color = img.get_pixel(x, y)
				img.set_pixel(x, y, Color(
					minf(c.r * tint.r, 1.0), minf(c.g * tint.g, 1.0),
					minf(c.b * tint.b, 1.0), c.a * tint.a))
		copy.texture = ImageTexture.create_from_image(img)
	return copy


func _set_wave_style(style: StyleBoxTexture) -> void:
	if not _wave_style_variants.has(style):
		_wave_style_variants[style] = {
			"hover": _tinted_style(style, Color(1.12, 1.12, 1.12)),
			"pressed": _tinted_style(style, Color(0.82, 0.82, 0.82)),
		}
	var v: Dictionary = _wave_style_variants[style]
	btn_wave.add_theme_stylebox_override("normal", style)
	btn_wave.add_theme_stylebox_override("hover", v["hover"])
	btn_wave.add_theme_stylebox_override("pressed", v["pressed"])


func _refresh_wave_button() -> void:
	if btn_wave == null or main == null:
		return
	# 每次重刷先恢复默认状态，首领波 / 忙碌 / 通关再单独覆盖
	btn_wave.modulate = Color(1.0, 1.0, 1.0)
	wave_icon.modulate = Color(1.0, 1.0, 1.0)
	wave_title.remove_theme_color_override("font_color")
	wave_sub.add_theme_color_override("font_color", GOLD_COLOR)
	_set_wave_style(_wave_style_gold)
	btn_wave.add_theme_stylebox_override("disabled", _wave_style_locked)

	if GameState.wave >= Waves.TOTAL:
		wave_title.text = "已通关"
		wave_title.add_theme_color_override("font_color", Color(0.62, 0.64, 0.68))
		wave_sub.text = ""
		wave_icon.modulate = Color(0.55, 0.55, 0.55)
		btn_wave.disabled = true
		btn_wave.tooltip_text = ""
		return
	var busy: bool = bool(main.get("wave_active"))
	btn_wave.disabled = busy
	if busy:
		btn_wave.add_theme_stylebox_override("disabled", _wave_style_wood)
		wave_title.text = "战斗进行中…"
		wave_title.add_theme_color_override("font_color", Color(0.72, 0.74, 0.78))
		wave_sub.text = ""
		wave_icon.modulate = Color(0.55, 0.55, 0.55)
		btn_wave.tooltip_text = ""
		return

	var next := GameState.wave + 1
	# 首领名要跟着地图走（霜渊第 10 波是雪人王，不是通用大首领）
	var wave_opts := {}
	if main != null:
		wave_opts = main._wave_opts()
	var boss := Waves.boss_name(next, wave_opts)
	var full := _preview(next)
	btn_wave.tooltip_text = "下一波：" + full
	if boss != "":
		# 首领波：按钮本身直接预警，玩家在开战前就能调整阵型
		_set_wave_style(_wave_style_red)
		wave_title.text = "⚠ 首领波 · %s" % boss
		wave_sub.text = "开始第 %d 波" % next
		wave_title.add_theme_color_override("font_color", Color(1.0, 0.94, 0.90))
		wave_sub.add_theme_color_override("font_color", Color(1.0, 0.82, 0.62))
	else:
		wave_title.text = "开始第 %d 波" % next
		wave_sub.text = _preview_short(full)


## 波次预告缓存：refresh() 每次金币变化都会调用，不能每次都重建数组再洗牌
func _preview(wave: int) -> String:
	if not _preview_cache.has(wave):
		# 地图专属怪（碎冰者 / 霜语者）的预告必须和实际出怪用同一套规则，
		# 所以直接问 Main 要那份「本图开关」，不要在这里重算一遍。
		var opts := {}
		if main != null:
			opts = main._wave_opts()
		_preview_cache[wave] = Waves.preview(wave, opts)
	return str(_preview_cache[wave])


## 按钮只有两行、宽度有限：只取前两种敌人，完整列表放在 tooltip 里
func _preview_short(full: String) -> String:
	var parts := full.split("、")
	if parts.size() <= 2:
		return full
	return "%s、%s 等" % [parts[0], parts[1]]


func set_info(text: String) -> void:
	if lbl_info != null and lbl_info.text != text:
		lbl_info.text = text
		# 换了新情报（悬停到别的塔 / 新的波次提示）就回到顶部，免得新内容藏在下方
		if info_scroll != null and is_instance_valid(info_scroll):
			info_scroll.scroll_vertical = 0


## 选中塔时刷新信息面板下方的「升级 / 出售」按钮；没选中就隐藏
func set_selected_tower(t) -> void:
	if info_actions == null:
		return
	if t == null or not is_instance_valid(t):
		_sel_tower = null
		_sel_key = ""
		info_actions.visible = false
		return
	_sel_tower = t
	info_actions.visible = true
	# 每帧都会调到这里，只在「塔 / 等级 / 金币」变化时才重设按钮文本
	var mut_id := str(t.get("mutation"))
	var key := "%d|%d|%d|%d|%s" % [t.get_instance_id(), int(t.level), GameState.gold, int(t.value), mut_id]
	if key == _sel_key:
		return
	_sel_key = key
	var cost: int = t.upgrade_cost()
	if cost < 0:
		if mut_id == "":
			var mc: int = int(t.mutation_cost())
			btn_upgrade.text = "变异（%d 金）" % mc
			btn_upgrade.disabled = GameState.gold < mc
		else:
			btn_upgrade.text = "已变异"
			btn_upgrade.disabled = true
	else:
		btn_upgrade.text = "升级 Lv.%d（%d 金）" % [int(t.level) + 1, cost]
		btn_upgrade.disabled = GameState.gold < cost
	btn_sell_tower.text = "出售（+%d 金）" % int(int(t.value) * 0.5)


func set_wave_busy(busy: bool) -> void:
	_refresh_wave_button()

# ---------------------------------------------------------------- 塔操作浮窗

func _process(_delta: float) -> void:
	_update_tower_popup()
	_update_boss_bar()


## 点击某座塔时调用：面板锚在塔顶上方，跟着相机移动实时刷新位置
func show_tower_popup(t) -> void:
	if tower_popup == null:
		return
	_popup_tower = t
	_popup_key = ""
	tower_popup.visible = t != null and is_instance_valid(t)
	_update_tower_popup()


func hide_tower_popup() -> void:
	_popup_tower = null
	_popup_key = ""
	if tower_popup != null:
		tower_popup.visible = false


func _update_tower_popup() -> void:
	if tower_popup == null or _popup_tower == null:
		return
	var t = _popup_tower
	if not is_instance_valid(t):
		hide_tower_popup()
		return
	if main != null and bool(main.get("game_over")):
		hide_tower_popup()
		return
	# 暂停 / 卡牌 / 结算 / 图鉴这些全屏遮罩打开时先收起来，关掉后自动恢复
	if _popup_blocked():
		tower_popup.visible = false
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	# 塔等级越高塔身越高，用枪口高度当锚点，面板始终浮在塔顶
	var top_y := POPUP_HEIGHT
	var my = t.get("muzzle_y")
	if my != null:
		top_y = maxf(POPUP_HEIGHT, float(my) + 0.4)
	var wp: Vector3 = t.global_position + Vector3(0.0, top_y, 0.0)
	if cam.is_position_behind(wp):
		tower_popup.visible = false
		return
	tower_popup.visible = true
	_refresh_tower_popup(t)
	var vp := get_viewport().get_visible_rect().size
	var sp := cam.unproject_position(wp)
	var sz := tower_popup.size
	var pos := Vector2(sp.x - sz.x * 0.5, sp.y - sz.y - 8.0)
	pos.x = clampf(pos.x, 8.0, maxf(vp.x - sz.x - 8.0, 8.0))
	pos.y = clampf(pos.y, 8.0, maxf(vp.y - sz.y - 8.0, 8.0))
	tower_popup.position = pos


## 是否有全屏面板正开着（图鉴 / 卡牌 / 结算 / 波次结算 / 暂停 / 变异）。
## Main 用它拦住鼠标事件，避免面板里的滚轮同时缩放地图。
func is_modal_open() -> bool:
	return _popup_blocked()


func _popup_blocked() -> bool:
	return (codex_root != null and codex_root.visible) \
		or (card_root != null and card_root.visible) \
		or (mutation_root != null and mutation_root.visible) \
		or (boss_intro_root != null and boss_intro_root.visible) \
		or (end_root != null and end_root.visible) \
		or (wave_result_root != null and wave_result_root.visible) \
		or (map_root != null and map_root.visible) \
		or (pause_root != null and pause_root.visible)


## 只在塔 / 等级 / 金币 / 投入金额变化时重设按钮文本（每帧都会被调用）
func _refresh_tower_popup(t) -> void:
	var mut_id := str(t.get("mutation"))
	var key := "%d|%d|%d|%d|%s" % [t.get_instance_id(), int(t.level), GameState.gold, int(t.value), mut_id]
	if key == _popup_key:
		return
	_popup_key = key
	var d: Dictionary = Tower.DATA[int(t.kind)]
	var md: Dictionary = t.mutation_def()
	var tname := str(d["name"])
	if not md.is_empty():
		tname += "·" + str(md["name"])
	popup_title.text = "%s  Lv.%d" % [tname, int(t.level)]
	var cost: int = t.upgrade_cost()
	if cost < 0:
		if mut_id == "":
			# 满级且还没变异：这里就是变异入口（浮窗按钮窄，文案压到「变异 + 价格」）
			var mc: int = int(t.mutation_cost())
			popup_upgrade.text = "变异 %d" % mc
			popup_upgrade.tooltip_text = "花 %d 金从 3 个方向里选一个，永久生效" % mc
			popup_upgrade.disabled = GameState.gold < mc
		else:
			popup_upgrade.text = "已变异"
			popup_upgrade.disabled = true
	else:
		popup_upgrade.text = "升级 %d 金" % cost
		popup_upgrade.disabled = GameState.gold < cost
	popup_sell.text = "出售 +%d 金" % int(int(t.value) * 0.5)


func _on_popup_upgrade() -> void:
	if main == null:
		return
	main.call("upgrade_selected")
	_popup_key = ""


func _on_popup_sell() -> void:
	if main == null:
		return
	main.call("sell_selected")
	hide_tower_popup()

# ---------------------------------------------------------------- 卡牌 / 结算

func show_cards(cards: Array, title_override: String = "") -> void:
	# 变异面板可能正开着（它也暂停游戏）：先正常收掉，避免两层遮罩叠在一起。
	# 用 close_mutation_panel 而不是直接改 visible，否则它留下的暂停状态没人恢复。
	close_mutation_panel()
	for c in card_box.get_children():
		c.free()
	for c in cards:
		var b := Button.new()
		b.custom_minimum_size = Vector2(270, 210)
		b.text = "%s\n\n%s" % [c["name"], c["desc"]]
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.pressed.connect(_on_card_picked.bind(c["id"]))
		card_box.add_child(b)
	var t = card_root.get_meta("title", null)
	if t != null:
		if title_override != "":
			t.text = title_override
		else:
			t.text = "第 %d 波结束 —— 选择一张强化卡" % GameState.wave
	card_root.visible = true


func hide_cards() -> void:
	card_root.visible = false


# ---------------------------------------------------------------- 变异

## 打开变异三选一。
## 打开期间**暂停游戏** —— 三个方向的说明要读完，不该用「敌人白推一段路」来收税。
## 记下打开前的暂停状态，关闭时还原，避免把玩家自己按的暂停也一起解掉。
func show_mutations(t, list: Array) -> void:
	if mutation_root == null or t == null or not is_instance_valid(t):
		return
	for c in mutation_box.get_children():
		c.free()
	var d: Dictionary = Tower.DATA[int(t.kind)]
	var mc: int = int(t.mutation_cost())
	mutation_title.text = "%s Lv.%d —— 选择变异方向（%d 金）" % [str(d["name"]), int(t.level), mc]
	for m in list:
		var b := Button.new()
		b.custom_minimum_size = Vector2(272, 226)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.text = "【%s】\n\n%s" % [str(m["name"]), str(m["desc"])]
		var tint: Color = m["tint"]
		b.add_theme_color_override("font_color", tint)
		b.pressed.connect(_on_mutation_picked.bind(str(m["id"])))
		mutation_box.add_child(b)
	# 已经开着（例如连按 U 又触发一次）：只刷新选项，不要重复记录暂停状态 ——
	# 否则第二次会把「已暂停」当成打开前的状态记下来，关掉后就再也解不开暂停。
	if not mutation_root.visible:
		_was_paused_before_mutation = get_tree().paused
		get_tree().paused = true
	mutation_root.visible = true
	Sound.play("click")


## 关闭面板并还原暂停状态；面板本来就没开时什么都不做（不会误解除别的暂停）
func close_mutation_panel() -> void:
	if mutation_root == null or not mutation_root.visible:
		return
	mutation_root.visible = false
	if not _was_paused_before_mutation:
		get_tree().paused = false
	_was_paused_before_mutation = false


func hide_mutations() -> void:
	close_mutation_panel()
	Sound.play("click")


func mutation_visible() -> bool:
	return mutation_root != null and mutation_root.visible


## ESC 关闭变异面板（Main 也会处理 ESC，这里先兜一层）
func _unhandled_input(event: InputEvent) -> void:
	if not mutation_visible():
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		hide_mutations()
		get_viewport().set_input_as_handled()


func _on_mutation_picked(id: String) -> void:
	if mutation_root == null:
		return
	# 先恢复暂停再让 Main 结算：变异成功的闪光 / 光环是挂在地图节点上的补间动画，
	# 树还停在 paused 状态的话补间不会推进，特效会「卡住不动」。
	close_mutation_panel()
	Sound.play("click")
	if main != null:
		main.call("apply_mutation", id)


## 胜利 / 失败结算：不再有「继续无尽模式」和「前往下一张地图」，第十波选完遗物已自动切章
func show_end(win: bool) -> void:
	close_mutation_panel()
	if win:
		end_title.text = "恭喜通关 · 黎明降临"
		end_title.add_theme_color_override("font_color", Color(0.45, 1.0, 0.60))
		end_sub.text = "熔心之主的心脏已与终焉水晶融为一体。\n你守住了全部 %d 波蚀潮，水晶被彻底强化，剩余焰心（生命）：%d\n蚀潮退去，世界得救，黎明降临。" % [Waves.TOTAL, GameState.lives]
	else:
		end_title.text = "水晶熄灭"
		end_title.add_theme_color_override("font_color", Color(1.0, 0.45, 0.45))
		end_sub.text = "在第 %d 波倒下 —— 永夜吞没了%s。\n再试一次吧。" % [GameState.wave, MapDefs.short_of(str(main.get("map_id")) if main != null else "")]
	end_root.visible = true


func hide_end() -> void:
	if end_root != null:
		end_root.visible = false


func hide_wave_result() -> void:
	if wave_result_root != null:
		wave_result_root.visible = false


func show_wave_result(kills: int, leaks: int, cards: Array) -> void:
	close_mutation_panel()
	_pending_cards = cards
	var t = wave_result_root.get_meta("title", null)
	if t != null:
		t.text = "第 %d 波结束" % GameState.wave
	wave_result_stats.text = "击杀 %d · 漏怪 %d" % [kills, leaks]
	wave_result_root.visible = true


func _on_wave_result_continue() -> void:
	Sound.play("click")
	wave_result_root.visible = false
	show_cards(_pending_cards)

# ---------------------------------------------------------------- 回调

func _on_shop_pressed(k: int) -> void:
	if main == null:
		return
	if not Tower.is_unlocked(k):
		Sound.play("click")
		return
	main.call("set_build_kind", k)
	Sound.play("click")


func _on_upgrade_pressed() -> void:
	if main == null:
		return
	main.call("upgrade_selected")


func _on_sell_pressed() -> void:
	if main == null:
		return
	main.call("sell_selected")


func _on_start_wave() -> void:
	if main == null:
		return
	main.call("start_wave")


func _on_fullscreen_pressed() -> void:
	if main == null:
		return
	main.call("_toggle_fullscreen")
	Sound.play("click")
	var wid := get_window().get_window_id()
	var m := DisplayServer.window_get_mode(wid)
	var full := (m == DisplayServer.WINDOW_MODE_FULLSCREEN or m == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
	btn_fullscreen.text = "窗口模式" if full else "全屏 F11"


func _on_card_picked(id: String) -> void:
	if main == null:
		return
	main.call("choose_card", id)
	Sound.play("click")


func _on_restart() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	GameState.reset()
	GameState.clear_run_save()
	GameState.pending_relic_picks = 0
	# 重开当前地图：场景文件里不存地图 id，必须把当前图写回 pending_id，
	# 否则 reload 后会掉回默认地图（第二张图重开会莫名其妙回到裂谷）
	if main != null:
		MapDefs.pending_id = str(main.get("map_id"))
	get_tree().reload_current_scene()


func _on_pause_pressed() -> void:
	Sound.play("click")
	if main != null:
		main.call("toggle_pause")


func _on_speed_pressed() -> void:
	Sound.play("click")
	if main != null:
		main.call("toggle_speed")


func _on_resume_pressed() -> void:
	Sound.play("click")
	if main != null:
		main.call("toggle_pause")


## 暂停面板的「画质」按钮：高 → 中 → 低 循环。选择由 Main 负责应用并存进存档。
func _on_quality_pressed() -> void:
	Sound.play("click")
	if main != null:
		main.call("cycle_quality_preset")


func update_quality_text(base: int) -> void:
	if btn_quality == null:
		return
	var names := ["高（144 帧·阴影开）", "中（60 帧·关阴影）", "低（30 帧·最低画质）"]
	btn_quality.text = "画质：%s" % names[clampi(base, 0, 2)]


## 暂停面板「保存并返回主界面」：保存这一局后回标题页（不是退出到桌面）
func _on_save_and_quit() -> void:
	Sound.play("click")
	if main != null:
		main.call("save_and_return_title")
	else:
		get_tree().change_scene_to_file("res://scenes/Title.tscn")


func show_pause(p: bool) -> void:
	if pause_root != null:
		pause_root.visible = p


func update_speed(s: float) -> void:
	if btn_speed != null:
		btn_speed.text = "速度 %.0fx (F)" % s


func update_shop_highlight(build_kind: int) -> void:
	for i in range(SHOP_KINDS.size()):
		var k: int = SHOP_KINDS[i]
		var b: Button = shop_btns[i]
		var sel: Panel = shop_sel_frames[i]
		if not Tower.is_unlocked(k):
			b.modulate = Color(0.55, 0.55, 0.55)
			sel.visible = false
		else:
			b.modulate = Color(1, 1, 1)
			sel.visible = (k == build_kind)
