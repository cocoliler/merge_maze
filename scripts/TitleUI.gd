extends Control
## 独立开始页面（project.godot 的 run/main_scene），版式参考 Dead Cells 主菜单：
## 左上大标题 + 左侧竖排菜单（蓝色高亮）+ 底部左右箭头切换背景风格。
##
## 背景风格可以自由切换（裂谷 / 霜渊 / 炎龙三张关卡氛围图），但**只是视觉**，
## 不影响关卡选择：点「开始游戏」永远从第一关 MapDefs.DEFAULT_ID（裂谷）打起。

const GOLD := Color(0.960784, 0.858824, 0.407843)
const BLUE_HI := Color(0.08, 0.56, 0.95, 0.92)
const BLUE_LINE := Color(0.45, 0.88, 1.0, 0.95)
const TEXT := Color(0.96, 0.97, 1.0)

## 三张标题背景与 MapDefs 的三张地图一一对应（按 order），但仅作背景用
const BG_STYLES := [
	{"id": "rift", "name": "裂谷 · 暮色", "path": "res://textures/title/title_rift.png"},
	{"id": "frost", "name": "霜渊 · 冰窟", "path": "res://textures/title/title_frost.png"},
	{"id": "volcano", "name": "炎龙 · 熔心", "path": "res://textures/title/title_volcano.png"},
]
## 有没有局内进度存档决定首页是否多出「继续游戏」/「放弃存档」两项
var menu_items: Array[String] = []

var bg: TextureRect
var bg_idx: int = 0
var menu_box: VBoxContainer
var menu_btns: Array[Button] = []
var menu_idx: int = 0
var bg_name_lbl: Label
var help_root: Control

var _font_bold: Font = null
var _menu_normal: StyleBoxFlat
var _menu_selected: StyleBoxFlat
var _menu_hover: StyleBoxFlat


func _ready() -> void:
	GameState.load_save()
	var skip_title := false
	var force_title := false
	for a in OS.get_cmdline_user_args():
		var s := str(a)
		if s == "--show-title":
			force_title = true
		elif s == "--skip-title" or s == "--soak" or s.begins_with("--soak="):
			skip_title = true
	if not force_title and (skip_title or DisplayServer.get_name() == "headless"):
		# 无头测试 / 压测直接进主场景；必须延后到 _ready() 结束后再切
		call_deferred("_start_game")
		return

	_rebuild_menu_items()
	_build()
	_select_bg(0)
	_refresh_menu()


func _bold_font(weight: int = 700) -> Font:
	if not ClassDB.class_exists("SystemFont"):
		return null
	var f = ClassDB.instantiate("SystemFont")
	f.font_names = PackedStringArray(["Microsoft YaHei", "SimHei", "Noto Sans CJK SC", "Arial"])
	f.font_weight = weight
	return f


func _flat_style(bg_col: Color, border: Color, border_w: int = 0, radius: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	return sb


func _build() -> void:
	var theme := Theme.new()
	if ClassDB.class_exists("SystemFont"):
		var sf = ClassDB.instantiate("SystemFont")
		sf.font_names = PackedStringArray(["Microsoft YaHei", "SimHei", "Noto Sans CJK SC", "Arial"])
		theme.default_font = sf
	theme.default_font_size = 17
	theme.set_font_size("font_size", "Button", 20)
	self.theme = theme
	_font_bold = _bold_font()

	# —— 背景图：生成的完整原图（2000×1143）原样放入，不裁剪、不缩放变形、不调色 ——
	# 等比完整显示；16:9 画布下左右各留约 15px 深色底（原图比例 1.75 与 16:9 的差异）
	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.01, 0.015, 0.03, 1.0)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)

	bg = TextureRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	# 左侧暗角渐变：保证亮色背景（裂谷黄昏）下菜单依然清晰
	var grad := Gradient.new()
	grad.set_color(0, Color(0.01, 0.02, 0.04, 0.72))
	grad.set_color(1, Color(0.01, 0.02, 0.04, 0.0))
	var grad_tex := GradientTexture2D.new()
	grad_tex.gradient = grad
	grad_tex.fill_from = Vector2.ZERO
	grad_tex.fill_to = Vector2(1, 0)
	var shade := TextureRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.texture = grad_tex
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	# —— 左上大标题 ——
	var title := Label.new()
	title.text = "终焉水晶"
	title.anchor_left = 0.0
	title.anchor_top = 0.0
	title.offset_left = 72
	title.offset_top = 36
	title.offset_right = 780
	title.offset_bottom = 172
	title.add_theme_font_size_override("font_size", 96)
	title.add_theme_color_override("font_color", Color(0.86, 0.95, 1.0))
	title.add_theme_color_override("font_outline_color", Color(0.03, 0.09, 0.16, 0.95))
	title.add_theme_constant_override("outline_size", 10)
	if _font_bold != null:
		title.add_theme_font_override("font", _font_bold)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(title)

	var ribbon := Panel.new()
	ribbon.anchor_left = 0.0
	ribbon.anchor_top = 0.0
	ribbon.offset_left = 78
	ribbon.offset_top = 172
	ribbon.offset_right = 600
	ribbon.offset_bottom = 220
	ribbon.add_theme_stylebox_override("panel",
		_flat_style(Color(0.05, 0.20, 0.28, 0.88), GOLD, 2, 4))
	add_child(ribbon)

	var sub := Label.new()
	sub.set_anchors_preset(Control.PRESET_FULL_RECT)
	sub.text = "LAST CRYSTAL  ·  十波围城，守住最后一枚水晶"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 21)
	sub.add_theme_color_override("font_color", Color(0.93, 0.87, 0.62))
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ribbon.add_child(sub)

	# —— 左侧竖排菜单（选中项蓝色横条） ——
	_menu_normal = _flat_style(Color(0, 0, 0, 0), Color(0, 0, 0, 0))
	_menu_hover = _flat_style(Color(0.10, 0.38, 0.65, 0.40), Color(0.45, 0.78, 1.0, 0.35), 1, 2)
	_menu_selected = _flat_style(BLUE_HI, BLUE_LINE, 2, 3)

	menu_box = VBoxContainer.new()
	menu_box.anchor_left = 0.0
	menu_box.anchor_top = 0.44
	menu_box.offset_left = 72
	menu_box.offset_top = 0
	menu_box.offset_right = 492
	menu_box.offset_bottom = 0
	menu_box.add_theme_constant_override("separation", 16)
	add_child(menu_box)
	_populate_menu()

	# —— 最底部：左右箭头切换背景（无缩略图、无背景说明） ——
	var switcher := HBoxContainer.new()
	switcher.anchor_left = 0.5
	switcher.anchor_right = 0.5
	switcher.anchor_top = 1.0
	switcher.anchor_bottom = 1.0
	switcher.offset_left = -246
	switcher.offset_right = 246
	switcher.offset_top = -104
	switcher.offset_bottom = -44
	switcher.add_theme_constant_override("separation", 24)
	add_child(switcher)

	var prev := Button.new()
	prev.text = "◀"
	prev.custom_minimum_size = Vector2(62, 60)
	prev.focus_mode = Control.FOCUS_NONE
	prev.add_theme_font_size_override("font_size", 30)
	prev.add_theme_stylebox_override("normal", _flat_style(Color(0.03, 0.06, 0.10, 0.55), Color(0.45, 0.66, 0.88, 0.6), 1, 6))
	prev.add_theme_stylebox_override("hover", _flat_style(Color(0.10, 0.38, 0.62, 0.75), BLUE_LINE, 1, 6))
	prev.add_theme_stylebox_override("pressed", _flat_style(BLUE_HI, BLUE_LINE, 1, 6))
	prev.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	prev.pressed.connect(_shift_bg.bind(-1))
	switcher.add_child(prev)

	bg_name_lbl = Label.new()
	bg_name_lbl.text = "裂谷 · 暮色"
	bg_name_lbl.custom_minimum_size = Vector2(320, 60)
	bg_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bg_name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bg_name_lbl.add_theme_font_size_override("font_size", 27)
	bg_name_lbl.add_theme_color_override("font_color", TEXT)
	bg_name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	switcher.add_child(bg_name_lbl)

	var next := Button.new()
	next.text = "▶"
	next.custom_minimum_size = Vector2(62, 60)
	next.focus_mode = Control.FOCUS_NONE
	next.add_theme_font_size_override("font_size", 30)
	next.add_theme_stylebox_override("normal", _flat_style(Color(0.03, 0.06, 0.10, 0.55), Color(0.45, 0.66, 0.88, 0.6), 1, 6))
	next.add_theme_stylebox_override("hover", _flat_style(Color(0.10, 0.38, 0.62, 0.75), BLUE_LINE, 1, 6))
	next.add_theme_stylebox_override("pressed", _flat_style(BLUE_HI, BLUE_LINE, 1, 6))
	next.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	next.pressed.connect(_shift_bg.bind(1))
	switcher.add_child(next)

	_build_help()


func _build_help() -> void:
	help_root = Control.new()
	help_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	help_root.mouse_filter = Control.MOUSE_FILTER_STOP
	help_root.visible = false
	add_child(help_root)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.0, 0.0, 0.0, 0.65)
	help_root.add_child(dim)

	var wrap := Panel.new()
	wrap.anchor_left = 0.5
	wrap.anchor_right = 0.5
	wrap.anchor_top = 0.5
	wrap.anchor_bottom = 0.5
	wrap.offset_left = -380
	wrap.offset_right = 380
	wrap.offset_top = -290
	wrap.offset_bottom = 290
	wrap.add_theme_stylebox_override("panel",
		_flat_style(Color(0.05, 0.07, 0.11, 0.96), Color(0.36, 0.54, 0.78, 0.85), 2, 8))
	help_root.add_child(wrap)

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 36
	vb.offset_top = 30
	vb.offset_right = -36
	vb.offset_bottom = -30
	vb.add_theme_constant_override("separation", 18)
	wrap.add_child(vb)

	var h := Label.new()
	h.text = "操作说明"
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_theme_font_size_override("font_size", 34)
	h.add_theme_color_override("font_color", GOLD)
	vb.add_child(h)

	var body := Label.new()
	body.text = "左键点发光布防台建塔，可连续放置\n左键点塔：升级 / 出售 · 悬停看射程\n满级 Lv.3 花金币变异，从 3 个方向里选一个\n拖动空白处平移视角 · 滚轮缩放\n右键取消建造 · Q 切目标优先级 · U 升级\nESC 暂停 · P 暂停 · F 倍速 · F11 全屏\n\n塔随波次解锁；第 5 / 10 波结束三选一遗物，\n遗物跨大关卡保留，后两关敌人血量更高。"
	body.add_theme_font_size_override("font_size", 22)
	body.add_theme_color_override("font_color", TEXT)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(body)

	var close := Button.new()
	close.text = "返回"
	close.custom_minimum_size = Vector2(0, 58)
	close.add_theme_font_size_override("font_size", 26)
	close.pressed.connect(func() -> void: help_root.visible = false)
	vb.add_child(close)


## 按当前是否存在局内存档重建菜单文本列表：有存档时依次是
## 「继续游戏」「放弃存档」，否则直接从「开始游戏」开始
func _rebuild_menu_items() -> void:
	menu_items = []
	if GameState.has_saved_run():
		menu_items.append("继续游戏")
		menu_items.append("放弃存档")
	menu_items.append("开始游戏")
	menu_items.append("操作说明")
	menu_items.append("退出游戏")


## 按 menu_items 重建菜单按钮（放弃存档后菜单项会变少，必须重新生成并重新绑定下标）
func _populate_menu() -> void:
	for b in menu_btns:
		if b != null and is_instance_valid(b):
			menu_box.remove_child(b)
			b.queue_free()
	menu_btns.clear()
	for label_text in menu_items:
		var b := Button.new()
		b.text = label_text
		b.custom_minimum_size = Vector2(420, 64)
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 34)
		b.add_theme_color_override("font_color", TEXT)
		b.add_theme_color_override("font_hover_color", TEXT)
		b.add_theme_color_override("font_pressed_color", TEXT)
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		if _font_bold != null:
			b.add_theme_font_override("font", _font_bold)
		b.pressed.connect(_on_menu_pressed.bind(menu_btns.size()))
		menu_box.add_child(b)
		menu_btns.append(b)


## 放弃已保存的局内进度：只清 run 段，最高波次等其它数据保留；菜单回到无存档状态
func _abandon_save() -> void:
	Sound.play("click")
	GameState.clear_run_save()
	_rebuild_menu_items()
	_populate_menu()
	menu_idx = 0
	_refresh_menu()


func _refresh_menu() -> void:
	for i in range(menu_btns.size()):
		var b := menu_btns[i]
		var style := _menu_selected if i == menu_idx else _menu_normal
		b.add_theme_stylebox_override("normal", style)
		b.add_theme_stylebox_override("hover", _menu_hover if i != menu_idx else style)
		b.add_theme_stylebox_override("pressed", style)
		var txt := ("▸ " if i == menu_idx else "  ") + menu_items[i]
		b.text = txt


func _select_bg(i: int) -> void:
	if i < 0 or i >= BG_STYLES.size():
		return
	bg_idx = i
	var item: Dictionary = BG_STYLES[i]
	bg.texture = load(str(item["path"]))
	bg_name_lbl.text = str(item["name"])


func _shift_bg(step: int) -> void:
	_select_bg((bg_idx + step + BG_STYLES.size()) % BG_STYLES.size())


func _on_menu_pressed(idx: int) -> void:
	menu_idx = idx
	_refresh_menu()
	if idx < 0 or idx >= menu_items.size():
		return
	match menu_items[idx]:
		"继续游戏":
			_continue_game()
		"放弃存档":
			_abandon_save()
		"开始游戏":
			_start_game()
		"操作说明":
			help_root.visible = true
		"退出游戏":
			get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if help_root != null and help_root.visible:
		if event is InputEventKey and event.pressed and (event.keycode == KEY_ESCAPE or event.keycode == KEY_ENTER):
			help_root.visible = false
			get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode == KEY_UP or event.keycode == KEY_W:
		menu_idx = (menu_idx - 1 + menu_btns.size()) % menu_btns.size()
		_refresh_menu()
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_DOWN or event.keycode == KEY_S:
		menu_idx = (menu_idx + 1) % menu_btns.size()
		_refresh_menu()
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_LEFT or event.keycode == KEY_A:
		_shift_bg(-1)
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_RIGHT or event.keycode == KEY_D:
		_shift_bg(1)
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_ENTER or event.keycode == KEY_SPACE:
		_on_menu_pressed(menu_idx)
		get_viewport().set_input_as_handled()


## 断点续玩入口：把存好的局内快照交给 Main._ready() 还原（含地图、波次、塔与遗物）
func _continue_game() -> void:
	var snap := GameState.read_run_save()
	if snap.is_empty():
		_start_game()
		return
	GameState.pending_run_restore = snap
	MapDefs.pending_id = str(snap.get("map_id", MapDefs.DEFAULT_ID))
	get_tree().change_scene_to_file(MapDefs.MAIN_SCENE)


## 新开一局：清掉旧存档，固定从第一关 MapDefs.DEFAULT_ID（裂谷）打起
func _start_game() -> void:
	GameState.clear_run_save()
	GameState.carried_buffs.clear()
	GameState.carried_cards.clear()
	MapDefs.pending_id = MapDefs.DEFAULT_ID
	get_tree().change_scene_to_file(MapDefs.MAIN_SCENE)
