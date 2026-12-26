extends Control
## 首领机制介绍页里的动态示意图：纯 _draw() 绘制的 2D 循环小动画，不依赖场景 / 资源。
## 介绍页打开时游戏树是暂停的；UI 继承 CanvasLayer 的 PROCESS_MODE_ALWAYS，
## 所以这里的 _process / _draw 在暂停时照常推进。
## demo_id 由 GameUI._boss_intro_data() 给每条机制指定，一图一循环。

const DEMO_HEIGHT := 92.0

const COL_BG := Color(0.035, 0.05, 0.085, 0.94)
const COL_BORDER := Color(0.30, 0.37, 0.52, 0.55)
const COL_ROAD := Color(0.20, 0.23, 0.31)
const COL_TEXT := Color(0.80, 0.85, 0.94)
const COL_DIM := Color(0.52, 0.58, 0.70)
const COL_MINION := Color(0.88, 0.44, 0.46)
const COL_TOWER := Color(0.50, 0.80, 0.98)
const COL_GOLD := Color(1.0, 0.86, 0.45)
const COL_CRYSTAL := Color(0.45, 0.95, 0.82)
const COL_FROST := Color(0.72, 0.92, 1.0)
const COL_LAVA := Color(0.98, 0.42, 0.12)
const COL_PURPLE := Color(0.74, 0.46, 1.0)
const COL_WARN := Color(1.0, 0.30, 0.12)
const COL_SHIELD := Color(0.70, 0.87, 1.0)

var demo_id: String = ""
var accent: Color = COL_GOLD
var _t: float = 0.0
var _font: Font = null
var _bg: StyleBoxFlat = null


func setup(id: String, tint: Color) -> void:
	demo_id = id
	accent = tint
	_t = 0.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	custom_minimum_size = Vector2(0, DEMO_HEIGHT)
	if _bg == null:
		_bg = StyleBoxFlat.new()
		_bg.bg_color = COL_BG
		_bg.border_color = COL_BORDER
		_bg.set_border_width_all(1)
		_bg.set_corner_radius_all(5)
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	queue_redraw()


func _draw() -> void:
	if _bg == null:
		return
	draw_style_box(_bg, Rect2(Vector2.ZERO, size))
	if _font == null:
		_font = get_theme_default_font()
	var w := size.x
	var h := size.y
	if w < 80.0 or h < 48.0:
		return
	match demo_id:
		"fog": _draw_fog(w, h)
		"ambush": _draw_ambush(w, h)
		"aura": _draw_aura(w, h)
		"enrage": _draw_enrage(w, h)
		"entrance": _draw_entrance(w, h)
		"snowball": _draw_snowball(w, h)
		"blizzard": _draw_blizzard(w, h)
		"roll": _draw_roll(w, h)
		"lava_immune": _draw_lava_immune(w, h)
		"lava_summon": _draw_lava_summon(w, h)
		"lava_stun": _draw_lava_stun(w, h)
		"lava_p2": _draw_lava_p2(w, h)
		"lava_erupt": _draw_lava_erupt(w, h)
		"lava_finale": _draw_lava_finale(w, h)
		_:
			_draw_generic(w, h)


# ---------------------------------------------------------------- 绘制小工具

func _label(x: float, y: float, text: String, fs: int, col: Color) -> void:
	if _font == null:
		return
	draw_string(_font, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs, col)


func _circle(c: Vector2, r: float, col: Color) -> void:
	if r <= 0.05:
		return
	draw_circle(c, r, col)


func _ring(c: Vector2, r: float, col: Color, width: float = 1.5) -> void:
	if r <= 0.1:
		return
	draw_arc(c, r, 0.0, TAU, 28, col, width, true)


func _line(a: Vector2, b: Vector2, col: Color, width: float = 2.0) -> void:
	draw_line(a, b, col, width, true)


func _road(x0: float, x1: float, y: float, thick: float = 9.0) -> void:
	draw_rect(Rect2(x0, y - thick * 0.5, x1 - x0, thick), COL_ROAD)
	var x := x0 + 6.0
	while x < x1 - 6.0:
		draw_rect(Rect2(x, y - 1.0, 5.0, 2.0), Color(0.40, 0.45, 0.58, 0.7))
		x += 14.0


func _ellipse(c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(24):
		var a := TAU * float(i) / 24.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)


func _diamond(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array([
		c + Vector2(0.0, -r), c + Vector2(r * 0.68, -r * 0.12),
		c + Vector2(0.0, r), c + Vector2(-r * 0.68, -r * 0.12),
	])
	draw_colored_polygon(pts, col)


## 小怪圆点（带一圈暗边，和首领区分）
func _enemy_dot(c: Vector2, r: float, col: Color = COL_MINION) -> void:
	_circle(c, r + 1.2, Color(0.08, 0.10, 0.15, 0.85))
	_circle(c, r, col)


## 霜崽（冰蓝小圆点 + 两只亮眼）
func _frostling(c: Vector2, r: float) -> void:
	_circle(c, r + 1.0, Color(0.08, 0.12, 0.18, 0.8))
	_circle(c, r, COL_FROST)
	_circle(c + Vector2(-r * 0.3, -r * 0.2), maxf(r * 0.18, 0.8), Color.WHITE)
	_circle(c + Vector2(r * 0.3, -r * 0.2), maxf(r * 0.18, 0.8), Color.WHITE)


## 炮塔示意：底座 + 塔身 + 顶部法球；c 为塔脚（地面）位置
func _tower(c: Vector2, col: Color = COL_TOWER) -> void:
	draw_rect(Rect2(c.x - 10.0, c.y - 3.0, 20.0, 3.0), Color(0.16, 0.19, 0.26))
	draw_colored_polygon(PackedVector2Array([
		Vector2(c.x - 6.0, c.y - 3.0), Vector2(c.x + 6.0, c.y - 3.0),
		Vector2(c.x + 4.0, c.y - 15.0), Vector2(c.x - 4.0, c.y - 15.0),
	]), col.darkened(0.35))
	_circle(Vector2(c.x, c.y - 18.0), 5.0, col)
	_ring(Vector2(c.x, c.y - 18.0), 6.6, Color(col.r, col.g, col.b, 0.45), 1.0)


## 雪人王示意：白色身体 + 头 + 蓝边；c 身体中心
func _snowman(c: Vector2, s: float = 1.0) -> void:
	_circle(c + Vector2(0.0, 2.0 * s), 7.8 * s, Color(0.86, 0.93, 1.0))
	_ring(c + Vector2(0.0, 2.0 * s), 8.2 * s, Color(0.52, 0.76, 1.0, 0.85), 1.2)
	_circle(c + Vector2(0.0, -6.0 * s), 5.2 * s, Color(0.92, 0.97, 1.0))
	_ring(c + Vector2(0.0, -6.0 * s), 5.5 * s, Color(0.52, 0.76, 1.0, 0.85), 1.1)
	_circle(c + Vector2(-1.8 * s, -6.4 * s), 1.1 * s, Color(0.15, 0.22, 0.35))
	_circle(c + Vector2(1.8 * s, -6.4 * s), 1.1 * s, Color(0.15, 0.22, 0.35))


## 入口龙门示意
func _portal(x: float, y: float, col: Color) -> void:
	draw_rect(Rect2(x - 5.0, y - 14.0, 10.0, 22.0), Color(col.r, col.g, col.b, 0.55))
	draw_rect(Rect2(x - 2.5, y - 10.0, 5.0, 17.0), Color(col.r, col.g, col.b, 0.95))
	_ring(Vector2(x, y - 4.0), 9.0, Color(col.r, col.g, col.b, 0.35), 1.0)


## 基地水晶示意
func _crystal(c: Vector2, r: float, col: Color) -> void:
	_diamond(c, r, col)
	draw_colored_polygon(PackedVector2Array([
		c + Vector2(0.0, -r), c + Vector2(r * 0.30, -r * 0.12),
		c + Vector2(0.0, r * 0.15), c + Vector2(-r * 0.30, -r * 0.12),
	]), Color(col.r * 0.7 + 0.3, col.g * 0.7 + 0.3, col.b * 0.7 + 0.3, 0.55))


## 简易首领圆标（旋涡 / 光环感）
func _boss_dot(c: Vector2, r: float, col: Color) -> void:
	_circle(c, r, col.darkened(0.25))
	_circle(c, r * 0.72, col)
	_circle(c + Vector2(0.0, -r * 0.22), r * 0.42, col.lightened(0.42))


# ---------------------------------------------------------------- 裂谷 · 烬冠祭司

## 迷雾封锁：3 团白雾铺在路中，怪进雾就消失（只剩问号），出雾才重新显形。
func _draw_fog(w: float, h: float) -> void:
	var period := 4.4
	var k := fposmod(_t, period) / period
	var road_y := h * 0.66
	_label(10.0, 16.0, "白雾 ×3：雾中不可锁定 · 免疫伤害 · 看不见", 12, COL_TEXT)
	_road(w * 0.04, w * 0.96, road_y, 10.0)
	var fog_r := h * 0.34
	var centers: Array[Vector2] = []
	for i in range(3):
		var cx := w * (0.30 + 0.20 * float(i)) + sin(_t * 0.9 + float(i) * 1.7) * 3.0
		centers.append(Vector2(cx, road_y - 9.0))
	for i in range(3):
		var fc: Vector2 = centers[i]
		for j in range(4):
			var ang := float(j) * TAU / 4.0 + _t * 0.4 + float(i)
			var off := Vector2(cos(ang), sin(ang) * 0.62) * fog_r * 0.34
			_circle(fc + off, fog_r * 0.62, Color(0.82, 0.86, 0.94, 0.20))
		_circle(fc, fog_r * 0.52, Color(0.86, 0.89, 0.96, 0.25))
		_label(fc.x - 11.0, 30.0 + float(i % 2) * 9.0, "白雾", 10, Color(0.88, 0.92, 1.0, 0.75))
	for i in range(4):
		var u := fposmod(k + float(i) * 0.25, 1.0)
		var pos := Vector2(lerpf(w * 0.06, w * 0.94, u), road_y - 1.0)
		var hidden := false
		for fc in centers:
			if pos.distance_to(Vector2(fc.x, road_y)) < fog_r * 0.86:
				hidden = true
				break
		if hidden:
			_label(pos.x - 3.0, road_y + 4.0, "?", 11, Color(0.92, 0.94, 1.0, 0.42))
		else:
			_enemy_dot(pos, 4.6, Color(0.95, 0.56, 0.46))


## 半程登场：上方进度条走到一半，首领才从入口现身并往外走。
func _draw_ambush(w: float, h: float) -> void:
	var period := 4.2
	var k := fposmod(_t, period) / period
	var road_y := h * 0.72
	_label(10.0, 16.0, "排在本波队列正中：出怪过半才现身", 12, COL_TEXT)
	var bx := w * 0.54
	var bx1 := w * 0.96
	draw_rect(Rect2(bx, 8.0, bx1 - bx, 5.0), Color(0.16, 0.19, 0.26))
	draw_rect(Rect2(bx, 8.0, (bx1 - bx) * clampf(k, 0.0, 1.0), 5.0), Color(0.72, 0.48, 0.95, 0.9))
	var mid := (bx + bx1) * 0.5
	draw_line(Vector2(mid, 5.0), Vector2(mid, 17.0), COL_GOLD, 1.5)
	_label(mid - 11.0, 29.0, "过半", 10, COL_GOLD)
	_road(w * 0.04, w * 0.96, road_y, 10.0)
	_portal(w * 0.075, road_y, Color(0.72, 0.48, 0.95, 0.85))
	for i in range(3):
		var u := fposmod(k * 1.15 + float(i) * 0.32, 1.0)
		_enemy_dot(Vector2(lerpf(w * 0.10, w * 0.92, u), road_y - 1.0), 4.0, Color(0.95, 0.56, 0.46))
	if k >= 0.5:
		var u2 := clampf((k - 0.5) / 0.32, 0.0, 1.0)
		var pos := Vector2(lerpf(w * 0.12, w * 0.56, u2), road_y - 5.0)
		_ring(pos, 12.0 + 10.0 * (1.0 - u2), Color(accent.r, accent.g, accent.b, 0.6), 2.0)
		_boss_dot(pos, 9.5, accent)
		_label(pos.x - 13.0, pos.y - 15.0, "首领", 11, accent.lightened(0.3))


## 虚空赐福：每 1/3 个循环放一圈紫环，周围 3 只小怪各叠一层（变大、变紫 + 头顶圆点）。
func _draw_aura(w: float, h: float) -> void:
	var period := 4.8
	var pt := fposmod(_t, period)
	var road_y := h * 0.72
	_label(10.0, 16.0, "虚空赐福：每 7 秒叠 1 层，最多 3 层（体型 / 血量 / 移速 +）", 12, COL_TEXT)
	_road(w * 0.04, w * 0.96, road_y, 10.0)
	var pulse_iv := 1.2
	var stacks := mini(int(pt / pulse_iv), 3)
	var pulse_k := fposmod(pt, pulse_iv) / pulse_iv
	var boss_p := Vector2(w * 0.14, road_y - 15.0)
	var pr := lerpf(12.0, w * 0.17, pulse_k)
	_ring(boss_p, pr, Color(COL_PURPLE.r, COL_PURPLE.g, COL_PURPLE.b, 0.62 * (1.0 - pulse_k)), 2.0)
	_boss_dot(boss_p, 9.5, accent)
	_label(boss_p.x - 12.0, road_y + 12.0, "首领", 10, accent.lightened(0.3))
	for i in range(3):
		var mpos := Vector2(w * (0.40 + 0.16 * float(i)), road_y - 4.0 + sin(_t * 2.2 + float(i)) * 1.5)
		var r := 4.5 + 2.0 * float(stacks)
		var mc := COL_MINION.lerp(COL_PURPLE, float(stacks) / 3.0 * 0.8)
		_ring(mpos, r + 2.5, Color(COL_PURPLE.r, COL_PURPLE.g, COL_PURPLE.b, 0.22 + 0.2 * float(stacks)), 1.2)
		_enemy_dot(mpos, r, mc)
		for s in range(stacks):
			_circle(mpos + Vector2(-6.0 + float(s) * 6.0, -r - 6.0), 2.0, Color(0.84, 0.64, 1.0))


## 狂暴：血条掉到一半 → 首领红化 + 速度线 + 冒出 3 只小兵。
func _draw_enrage(w: float, h: float) -> void:
	var period := 4.2
	var pt := fposmod(_t, period)
	var trigger := 1.25
	var enraged := pt >= trigger
	var road_y := h * 0.74
	_label(10.0, 16.0, "半血狂暴：移速 +35% · 护甲 15%→25% · 召 3 小兵", 12, COL_TEXT)
	var bx := w * 0.66
	var bw := w * 0.30
	draw_rect(Rect2(bx, 8.0, bw, 6.0), Color(0.16, 0.19, 0.26))
	var frac := 1.0 - 0.55 * clampf(pt / trigger, 0.0, 1.0)
	draw_rect(Rect2(bx, 8.0, bw * frac, 6.0),
		Color(0.95, 0.36, 0.36).lerp(Color(1.0, 0.52, 0.22), 1.0 if enraged else 0.0))
	draw_line(Vector2(bx + bw * 0.5, 5.0), Vector2(bx + bw * 0.5, 17.0), COL_DIM, 1.0)
	_road(w * 0.04, w * 0.96, road_y, 10.0)
	var bp := Vector2(w * 0.16, road_y - 15.0)
	if enraged:
		for i in range(3):
			var sy := bp.y - 11.0 + float(i) * 10.0
			var sx := bp.x - 24.0 - float(i) * 5.0 + fposmod(pt * 46.0, 12.0)
			_line(Vector2(sx, sy), Vector2(sx + 11.0, sy), Color(1.0, 0.58, 0.30, 0.75), 2.0)
		_ring(bp, 14.0 + sin(pt * 9.0) * 1.6, Color(1.0, 0.45, 0.2, 0.75), 2.0)
	_circle(bp, 10.0, accent.lerp(Color(1.0, 0.35, 0.2), 0.75 if enraged else 0.0))
	_circle(bp + Vector2(0.0, -2.0), 4.4, accent.lightened(0.4))
	_label(bp.x - 12.0, road_y + 11.0, "首领", 10, accent.lightened(0.3))
	if enraged:
		_label(bp.x + 15.0, bp.y - 12.0, "狂暴!", 12, Color(1.0, 0.62, 0.36))
		var dt := pt - trigger
		for i in range(3):
			var pop := clampf((dt - float(i) * 0.07) / 0.25, 0.0, 1.0)
			var mx := w * 0.42 + float(i) * 24.0 + dt * 8.0
			_enemy_dot(Vector2(mx, road_y - 3.0 + sin(_t * 4.0 + float(i)) * 1.2), 4.4 * pop)


# ---------------------------------------------------------------- 霜渊 · 雪人王

## 入口驻守：进度条前半段雪人蹲在入口不动，过半才开始往右走。
func _draw_entrance(w: float, h: float) -> void:
	var period := 4.4
	var k := fposmod(_t, period) / period
	var road_y := h * 0.74
	_label(10.0, 16.0, "入口驻守：开波先蹲在入口，出怪过半才动身", 12, COL_TEXT)
	var bx := w * 0.56
	var bx1 := w * 0.96
	draw_rect(Rect2(bx, 8.0, bx1 - bx, 5.0), Color(0.16, 0.19, 0.26))
	draw_rect(Rect2(bx, 8.0, (bx1 - bx) * clampf(k, 0.0, 1.0), 5.0), Color(0.58, 0.82, 1.0, 0.9))
	var mid := (bx + bx1) * 0.5
	draw_line(Vector2(mid, 5.0), Vector2(mid, 17.0), COL_GOLD, 1.5)
	_label(mid - 11.0, 29.0, "过半", 10, COL_GOLD)
	_road(w * 0.04, w * 0.96, road_y, 10.0)
	_portal(w * 0.065, road_y, Color(0.55, 0.80, 1.0, 0.85))
	var moving := k >= 0.5
	var boss_x := w * 0.12
	if moving:
		boss_x = lerpf(w * 0.12, w * 0.47, clampf((k - 0.5) / 0.30, 0.0, 1.0))
	var bob := sin(_t * 3.0) * 1.0 if not moving else 0.0
	_snowman(Vector2(boss_x, road_y - 13.0 + bob), 1.0)
	if moving:
		_label(boss_x + 13.0, road_y - 16.0, "动身", 11, COL_GOLD)
	else:
		_label(boss_x - 11.0, road_y - 26.0, "驻守", 10, COL_DIM)
	for i in range(3):
		var u := fposmod(k * 1.3 + float(i) * 0.33, 1.0)
		_frostling(Vector2(lerpf(w * 0.14, w * 0.93, u), road_y - 3.0), 3.8)


## 雪球：雪人抛出一道抛物线，命中塔后塔变冰蓝、上方「攻速条」明显变慢。
func _draw_snowball(w: float, h: float) -> void:
	var period := 3.4
	var pt := fposmod(_t, period)
	var ground_y := h - 14.0
	_label(10.0, 16.0, "雪球：命中塔攻速 -60% · 持续 5 秒（塔不会被摧毁）", 12, COL_TEXT)
	draw_line(Vector2(w * 0.04, ground_y), Vector2(w * 0.96, ground_y), Color(0.26, 0.31, 0.42), 1.0)
	var king := Vector2(w * 0.12, ground_y - 12.0)
	_snowman(king, 1.0)
	var tower := Vector2(w * 0.78, ground_y)
	var hit_t := 1.35
	var hit := pt >= hit_t
	_tower(tower, COL_TOWER.lerp(COL_FROST, 0.75) if hit else COL_TOWER)
	var cyc := 1.25 if hit else 0.5
	var fill := 0.0
	if hit:
		fill = fposmod(pt - hit_t, cyc) / cyc
	else:
		fill = fposmod(pt, cyc) / cyc
	var bar_w := 46.0
	draw_rect(Rect2(tower.x - bar_w * 0.5, ground_y - 47.0, bar_w, 5.0), Color(0.14, 0.17, 0.24))
	draw_rect(Rect2(tower.x - bar_w * 0.5, ground_y - 47.0, bar_w * fill, 5.0),
		Color(1.0, 0.62, 0.35) if hit else Color(0.65, 0.9, 1.0))
	_label(tower.x - 26.0, ground_y - 52.0, "攻速 -60%" if hit else "攻速", 10,
		Color(1.0, 0.65, 0.4) if hit else COL_DIM)
	if pt >= 0.55 and pt < hit_t:
		var a := (pt - 0.55) / (hit_t - 0.55)
		var p0 := king + Vector2(14.0, -8.0)
		var p1 := tower + Vector2(0.0, -12.0)
		var pos := p0.lerp(p1, a) + Vector2(0.0, -30.0 * sin(PI * a))
		_circle(pos, 5.4, Color(0.93, 0.97, 1.0))
		_ring(pos, 7.0, Color(0.65, 0.88, 1.0, 0.6), 1.0)
	elif pt >= hit_t and pt < hit_t + 0.4:
		var b := (pt - hit_t) / 0.4
		var c := tower + Vector2(0.0, -12.0)
		_ring(c, 8.0 + 20.0 * b, Color(0.78, 0.94, 1.0, 0.85 * (1.0 - b)), 2.0)
		for i in range(6):
			var ang := float(i) * TAU / 6.0
			_circle(c + Vector2(cos(ang), sin(ang)) * (10.0 + 18.0 * b), 2.0, Color(0.9, 0.97, 1.0, 1.0 - b))


## 暴雪：血条半血触发 → 冰环爆开 + 5 只霜崽依次弹出 + 雪球 CD 环变快。
func _draw_blizzard(w: float, h: float) -> void:
	var period := 4.6
	var pt := fposmod(_t, period)
	var trigger := 1.25
	var enraged := pt >= trigger
	_label(10.0, 16.0, "暴雪（半血）：雪球冷却 60%（3.6 秒）· 召 5 只霜崽", 12, COL_TEXT)
	var bx := w * 0.65
	var bw := w * 0.31
	draw_rect(Rect2(bx, 8.0, bw, 6.0), Color(0.16, 0.19, 0.26))
	var frac := 1.0 - 0.55 * clampf(pt / trigger, 0.0, 1.0)
	draw_rect(Rect2(bx, 8.0, bw * frac, 6.0), Color(0.92, 0.56, 0.62))
	draw_line(Vector2(bx + bw * 0.5, 5.0), Vector2(bx + bw * 0.5, 17.0), COL_GOLD, 1.0)
	var ground_y := h - 13.0
	draw_line(Vector2(w * 0.04, ground_y), Vector2(w * 0.96, ground_y), Color(0.26, 0.31, 0.42), 1.0)
	var king := Vector2(w * 0.11, ground_y - 12.0)
	_snowman(king, 1.0)
	var cyc := 1.2 if enraged else 2.0
	var ring_p := fposmod(_t, cyc) / cyc
	draw_arc(Vector2(king.x + 20.0, king.y - 22.0), 7.0, -PI * 0.5, -PI * 0.5 + TAU * ring_p,
		16, Color(0.9, 0.96, 1.0), 2.0, true)
	_label(king.x + 30.0, king.y - 18.0, "雪球 CD 3.6s" if enraged else "雪球 CD 6s", 10,
		COL_FROST if enraged else COL_DIM)
	if enraged:
		var dt := pt - trigger
		if dt < 0.45:
			_ring(king + Vector2(6.0, -6.0), 10.0 + 70.0 * (dt / 0.45),
				Color(0.75, 0.93, 1.0, 1.0 - dt / 0.45), 2.0)
		for i in range(5):
			var pop := clampf((dt - float(i) * 0.05) / 0.22, 0.0, 1.0)
			var mx := w * 0.36 + float(i) * 27.0 + clampf(dt, 0.0, 0.8) * 8.0
			_frostling(Vector2(mx, ground_y - 4.0 + sin(_t * 5.0 + float(i)) * 1.5), 4.2 * pop)


## 滚雪球：先把附近 3 只卷成球 → 球沿路滚到 1/2 路程、沿途再吞 3 只 → 炸开把 6 只全放出。
func _draw_roll(w: float, h: float) -> void:
	var period := 5.4
	var pt := fposmod(_t, period)
	var ground_y := h - 16.0
	_label(10.0, 16.0, "滚雪球：先卷 ≤3 只 → 沿路滚 1/2 路程，沿途碰到的怪全卷入", 12, COL_TEXT)
	_road(w * 0.04, w * 0.96, ground_y - 2.0, 7.0)
	var mid_x := w * 0.53
	draw_dashed_line(Vector2(mid_x, ground_y - 15.0), Vector2(mid_x, ground_y + 2.0),
		Color(COL_GOLD.r, COL_GOLD.g, COL_GOLD.b, 0.8), 1.5, 3.0)
	_label(mid_x - 22.0, 31.0, "路线 1/2", 10, COL_GOLD)
	var king := Vector2(w * 0.085, ground_y - 10.0)
	_snowman(king, 0.86)
	var guest_pts: Array[Vector2] = [
		Vector2(w * 0.21, ground_y - 5.0), Vector2(w * 0.27, ground_y - 5.0),
		Vector2(w * 0.33, ground_y - 5.0), Vector2(w * 0.41, ground_y - 5.0),
		Vector2(w * 0.46, ground_y - 5.0), Vector2(w * 0.50, ground_y - 5.0),
	]
	var gather_end := 0.95
	var roll_end := 3.5
	var gather_times: Array[float] = [0.30, 0.55, 0.80]
	var ball_x := w * 0.15
	if pt >= gather_end and pt < roll_end:
		ball_x = lerpf(w * 0.15, w * 0.54, clampf((pt - gather_end) / (roll_end - gather_end), 0.0, 1.0))
	elif pt >= roll_end:
		ball_x = w * 0.54
	var ball_pos := Vector2(ball_x, ground_y - 8.0)
	var absorbed := 0
	# 聚球阶段：身边 3 只被依次拉进球里
	for i in range(3):
		var t_i: float = gather_times[i]
		if pt >= t_i + 0.12:
			absorbed += 1
			continue
		var gp: Vector2 = guest_pts[i]
		if pt >= t_i - 0.18:
			var a := clampf((pt - (t_i - 0.18)) / 0.30, 0.0, 1.0)
			gp = gp.lerp(ball_pos, a)
			_circle(gp, 4.0 * (1.0 - a * 0.5), COL_MINION)
		else:
			_enemy_dot(gp, 4.0)
	# 途中 3 只：球滚到才被吞
	for i in range(3, 6):
		var gp2: Vector2 = guest_pts[i]
		if pt >= gather_end and (ball_x >= gp2.x - 5.0 or pt >= roll_end):
			absorbed += 1
			continue
		_enemy_dot(gp2, 4.0)
	if pt < roll_end + 0.15:
		var br := 6.0 + 2.0 * float(absorbed)
		_circle(ball_pos, br, Color(0.93, 0.97, 1.0))
		_ring(ball_pos, br + 1.6, Color(0.65, 0.88, 1.0, 0.8), 1.2)
		_circle(ball_pos + Vector2(-br * 0.3, -br * 0.3), br * 0.28, Color(1.0, 1.0, 1.0, 0.7))
	if pt >= roll_end:
		var dt := pt - roll_end
		var burst_pos := Vector2(w * 0.54, ground_y - 8.0)
		if dt < 0.45:
			_ring(burst_pos, 8.0 + 36.0 * (dt / 0.45), Color(0.82, 0.95, 1.0, 1.0 - dt / 0.45), 2.0)
		for i in range(6):
			var ang := float(i) * TAU / 6.0
			var rel := burst_pos + Vector2(cos(ang) * (9.0 + minf(dt, 0.6) * 10.0), sin(ang) * 6.0)
			rel.x += minf(dt, 1.3) * 7.0
			_enemy_dot(rel, 3.6)


# ---------------------------------------------------------------- 炎龙 · 熔心之主

## 平时无敌：两座塔一直朝它射，子弹到护盾边缘就碎（免疫）。
func _draw_lava_immune(w: float, h: float) -> void:
	var period := 3.2
	var pt := fposmod(_t, period)
	_label(10.0, 16.0, "盘踞熔岩湖：平时无敌 · 不可锁定 · 免疫伤害与异常", 12, COL_TEXT)
	var lake := Vector2(w * 0.32, h * 0.68)
	_ellipse(lake, 62.0, 15.0, Color(0.42, 0.13, 0.06, 0.95))
	_ellipse(lake + Vector2(0.0, -2.0), 54.0, 10.0, Color(0.85, 0.35, 0.08, 0.5))
	var boss := lake + Vector2(0.0, -9.0 + sin(_t * 2.2) * 1.5)
	var pulse := 0.5 + 0.5 * sin(_t * 3.6)
	_ring(boss, 23.0 + pulse * 3.0, Color(COL_SHIELD.r, COL_SHIELD.g, COL_SHIELD.b, 0.34 + 0.24 * pulse), 2.0)
	_ring(boss, 17.0, Color(COL_SHIELD.r, COL_SHIELD.g, COL_SHIELD.b, 0.5), 1.2)
	_boss_dot(boss, 10.0, accent)
	_label(boss.x + 25.0, boss.y - 5.0, "免疫", 11, COL_SHIELD)
	var t1 := Vector2(w * 0.68, h * 0.80)
	var t2 := Vector2(w * 0.90, h * 0.60)
	_tower(t1, COL_TOWER)
	_tower(t2, COL_TOWER)
	for i in range(2):
		var tp: Vector2 = t1 if i == 0 else t2
		var sp := fposmod(pt + float(i) * 0.55, 1.1) / 1.1
		var start := tp + Vector2(0.0, -18.0)
		var dir := boss - start
		var dist := maxf(dir.length(), 1.0)
		var u := clampf(sp / 0.62, 0.0, 1.0)
		var reach := maxf(dist - 24.0, 0.0) / dist
		if sp < 0.62:
			_circle(start + dir * (u * reach), 2.6, Color(0.80, 0.95, 1.0))
		else:
			var hit_t := (sp - 0.62) / 0.38
			var hp := boss + dir.normalized() * 24.0
			_ring(hp, 4.0 + 7.0 * hit_t, Color(COL_SHIELD.r, COL_SHIELD.g, COL_SHIELD.b, 0.85 * (1.0 - hit_t)), 1.5)


## 召唤与能量：熔心之主不断从两条入口放小怪，每杀 1 只就点亮 1 格能量（满 12 爆发）。
func _draw_lava_summon(w: float, h: float) -> void:
	var period := 4.8
	var pt := fposmod(_t, period)
	_label(10.0, 16.0, "每 2.6 秒召 2 只 · 击杀非首领 +1 能量 · 满 12 爆发", 12, COL_TEXT)
	var lake := Vector2(w * 0.115, h * 0.66)
	_ellipse(lake, 42.0, 14.0, Color(0.42, 0.13, 0.06, 0.95))
	_ellipse(lake + Vector2(0.0, -2.0), 36.0, 9.0, Color(0.85, 0.35, 0.08, 0.5))
	_boss_dot(lake + Vector2(0.0, -9.0), 9.0, accent)
	var lane_y1 := h * 0.44
	var lane_y2 := h * 0.74
	draw_line(Vector2(w * 0.22, lane_y1), Vector2(w * 0.92, lane_y1), COL_ROAD, 5.0)
	draw_line(Vector2(w * 0.22, lane_y2), Vector2(w * 0.92, lane_y2), COL_ROAD, 5.0)
	_portal(w * 0.235, lane_y1, Color(1.0, 0.56, 0.2, 0.8))
	_portal(w * 0.235, lane_y2, Color(1.0, 0.56, 0.2, 0.8))
	var filled := 0
	var kill_x := w * 0.87
	var lifespan := 0.85
	for i in range(12):
		var kill_t := (float(i) + 0.6) * period / 12.0
		if pt >= kill_t:
			filled += 1
		var spawn_t := kill_t - lifespan
		var age := pt - spawn_t
		if age < 0.0 or pt > kill_t + 0.12:
			continue
		var y := lane_y1 if (i % 2) == 0 else lane_y2
		if pt <= kill_t:
			var u := clampf(age / lifespan, 0.0, 1.0)
			_enemy_dot(Vector2(lerpf(w * 0.26, kill_x, u), y), 3.8)
		else:
			var b := clampf((pt - kill_t) / 0.12, 0.0, 1.0)
			_ring(Vector2(kill_x, y), 4.0 + 10.0 * b, Color(0.65, 0.93, 1.0, 1.0 - b), 1.5)
			_label(kill_x - 32.0, y - 8.0, "+1", 10, Color(0.65, 0.93, 1.0, 1.0 - b))
	# 能量格：右上角 12 小格
	var pips_x := w - 12.0 - 120.0
	for i in range(12):
		var px := pips_x + float(i) * 10.0
		var on := i < filled
		draw_rect(Rect2(px, 6.0, 7.0, 9.0),
			Color(0.56, 0.92, 1.0, 0.95) if on else Color(0.17, 0.21, 0.29))
	if filled >= 12:
		_ring(Vector2(pips_x + 54.0, 10.5), 12.0 + sin(_t * 10.0) * 1.5,
			Color(0.65, 0.95, 1.0, 0.85), 1.8)


## 能量爆发：水晶充能爆开 → 熔心之主眩晕显形（倒计时环）+ 场上小怪冻结 + 左右塔无视射程集火。
func _draw_lava_stun(w: float, h: float) -> void:
	var period := 4.2
	var pt := fposmod(_t, period)
	var k := pt / period
	_label(10.0, 16.0, "能量爆发：眩晕 %.0f 秒 · 小怪同晕 · 所有塔无视射程集火" % float(EnemyData.LAVA_BOSS_STUN_TIME), 12, COL_TEXT)
	var lake := Vector2(w * 0.50, h * 0.68)
	_ellipse(lake, 54.0, 14.0, Color(0.42, 0.13, 0.06, 0.95))
	_ellipse(lake + Vector2(0.0, -2.0), 46.0, 9.0, Color(0.85, 0.35, 0.08, 0.5))
	var boss := lake + Vector2(0.0, -9.0)
	if pt < 0.5:
		var b := pt / 0.5
		_ring(boss, 12.0 + 62.0 * b, Color(0.62, 0.93, 1.0, 1.0 - b), 2.5)
	draw_arc(boss, 20.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - k), 28,
		Color(0.62, 0.93, 1.0, 0.9), 2.5, true)
	_boss_dot(boss, 10.0, accent)
	for i in range(2):
		var ang := _t * 4.0 + float(i) * PI
		_circle(boss + Vector2(cos(ang) * 13.0, -14.0 + sin(ang) * 3.0), 2.2, COL_GOLD)
	_label(boss.x - 23.0, boss.y + 31.0, "眩晕 %.0fs" % float(EnemyData.LAVA_BOSS_STUN_TIME), 11, Color(0.68, 0.95, 1.0))
	var t1 := Vector2(w * 0.12, h * 0.84)
	var t2 := Vector2(w * 0.88, h * 0.84)
	_tower(t1, COL_TOWER)
	_tower(t2, COL_TOWER)
	for i in range(2):
		var tp: Vector2 = t1 if i == 0 else t2
		var start := tp + Vector2(0.0, -18.0)
		_line(start, boss, Color(0.55, 0.78, 1.0, 0.16), 1.0)
		for j in range(2):
			var sp := fposmod(pt * 1.7 + float(j) * 0.5 + float(i) * 0.25, 1.0)
			_circle(start.lerp(boss, sp), 2.5, Color(1.0, 0.88, 0.55, 0.9))
	var hit_sp := fposmod(_t * 2.2, 1.0)
	_ring(boss, 11.0 + 6.0 * hit_sp, Color(1.0, 0.70, 0.35, 0.7 * (1.0 - hit_sp)), 1.5)
	for i in range(3):
		var mp := Vector2(w * (0.30 + 0.20 * float(i)), h * 0.36)
		_circle(mp, 4.2, Color(0.55, 0.72, 0.88))
		draw_line(mp + Vector2(-2.4, -9.0), mp + Vector2(-2.4, -4.0), Color(0.86, 0.95, 1.0), 1.8)
		draw_line(mp + Vector2(2.4, -9.0), mp + Vector2(2.4, -4.0), Color(0.86, 0.95, 1.0), 1.8)


## 半血二阶段：血条跌半 → 眩晕窗口被打断、护盾重新罩上、召唤物变大变快并混入重甲。
func _draw_lava_p2(w: float, h: float) -> void:
	var period := 4.4
	var pt := fposmod(_t, period)
	var trigger := 1.25
	var enraged := pt >= trigger
	_label(10.0, 16.0, "半血二阶段：恢复无敌 · 召唤物血×1.6 速×1.35 · 加重甲", 12, COL_TEXT)
	var bx := w * 0.72
	var bw := w * 0.24
	draw_rect(Rect2(bx, 8.0, bw, 6.0), Color(0.16, 0.19, 0.26))
	var frac := 1.0 - 0.55 * clampf(pt / trigger, 0.0, 1.0)
	draw_rect(Rect2(bx, 8.0, bw * frac, 6.0),
		Color(0.95, 0.40, 0.30).lerp(Color(1.0, 0.52, 0.22), 1.0 if enraged else 0.0))
	draw_line(Vector2(bx + bw * 0.5, 5.0), Vector2(bx + bw * 0.5, 17.0), COL_DIM, 1.0)
	var lake := Vector2(w * 0.20, h * 0.68)
	_ellipse(lake, 56.0, 15.0, Color(0.42, 0.13, 0.06, 0.95))
	_ellipse(lake + Vector2(0.0, -2.0), 48.0, 10.0, Color(0.85, 0.35, 0.08, 0.5))
	var boss := lake + Vector2(0.0, -9.0)
	_circle(boss, 10.0, accent.lerp(Color(1.0, 0.35, 0.2), 0.6 if enraged else 0.0))
	_circle(boss + Vector2(0.0, -2.0), 4.4, accent.lightened(0.4))
	if enraged:
		var dt := pt - trigger
		if dt < 0.45:
			_ring(boss, 12.0 + 66.0 * (dt / 0.45), Color(1.0, 0.5, 0.2, 1.0 - dt / 0.45), 2.0)
		var pulse := 0.5 + 0.5 * sin(_t * 5.0)
		_ring(boss, 21.0 + pulse * 2.0, Color(COL_SHIELD.r, COL_SHIELD.g, COL_SHIELD.b, 0.65), 2.0)
		_label(boss.x - 24.0, boss.y - 25.0, "恢复无敌", 11, COL_SHIELD)
	else:
		_label(boss.x - 20.0, boss.y - 25.0, "眩晕中断…", 10, COL_DIM)
	if enraged:
		var dt2 := pt - trigger
		_label(w * 0.40, h - 6.0, "召唤物：血量 ×1.6 · 速度 ×1.35", 11, COL_GOLD)
		for i in range(3):
			var mx := w * 0.43 + float(i) * 30.0
			var my := h * 0.60
			var pop := clampf((dt2 - float(i) * 0.05) / 0.25, 0.0, 1.0)
			_ring(Vector2(mx, my), 7.0 + 4.0 * pop, Color(1.0, 0.62, 0.32, 0.6), 1.2)
			_enemy_dot(Vector2(mx, my), 4.2 * (1.0 + 0.45 * pop),
				COL_MINION.lerp(Color(1.0, 0.55, 0.3), 0.5 * pop))
		var tank_p := Vector2(w * 0.78, h * 0.60)
		var tpop := clampf((dt2 - 0.15) / 0.28, 0.0, 1.0)
		_circle(tank_p, 9.0 * tpop, Color(0.62, 0.36, 0.78))
		_ring(tank_p, 11.5 * tpop, Color(0.78, 0.55, 0.95, 0.65), 1.5)
		_label(tank_p.x - 11.0, tank_p.y + 22.0, "重甲", 10, Color(0.80, 0.65, 0.95))
	else:
		for i in range(3):
			var mx0 := w * 0.43 + float(i) * 30.0
			_enemy_dot(Vector2(mx0, h * 0.60), 4.2)


## 岩浆团砸塔：红圈预警倒计时 → 石拳抓岩浆团 → 抛物线砸落 → 塔位清空（可重建）。
func _draw_lava_erupt(w: float, h: float) -> void:
	var period := 4.6
	var pt := fposmod(_t, period)
	var ground_y := h - 15.0
	var warn_start := 0.5
	var grab_t := warn_start + 0.28
	var throw_t := warn_start + 0.74
	var impact_t := warn_start + 1.5
	_label(10.0, 16.0, "岩浆团砸塔：红圈预警 1.5 秒 → 毁塔（不退金币 · 塔位可重建）", 12, COL_TEXT)
	var lake := Vector2(w * 0.16, ground_y - 5.0)
	_ellipse(lake, 44.0, 13.0, Color(0.42, 0.13, 0.06, 0.95))
	_ellipse(lake + Vector2(0.0, -2.0), 37.0, 8.0, Color(0.85, 0.35, 0.08, 0.5))
	var boss := lake + Vector2(-2.0, -16.0)
	_boss_dot(boss, 9.5, accent)
	var tower_p := Vector2(w * 0.68, ground_y)
	var hand := Vector2(w * 0.24, ground_y - 22.0)
	var destroyed := pt >= impact_t
	# 红圈预警（1.5 秒倒计时）
	if pt >= warn_start and pt < impact_t:
		var wk := clampf((pt - warn_start) / 1.5, 0.0, 1.0)
		var tc := tower_p + Vector2(0.0, -10.0)
		_circle(tc, 21.0, Color(COL_WARN.r, COL_WARN.g, COL_WARN.b, 0.10 + 0.12 * wk))
		draw_arc(tc, 20.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - wk), 26, COL_WARN, 2.2, true)
		_ring(tc, 21.0, Color(COL_WARN.r, COL_WARN.g, COL_WARN.b, 0.55), 1.2)
		_label(tc.x - 27.0, tc.y - 26.0, "岩浆来袭!", 11, Color(1.0, 0.56, 0.34))
	if not destroyed:
		_tower(tower_p, COL_TOWER)
	else:
		# 塔位已空：虚线框 + 可重建提示
		draw_dashed_line(Vector2(tower_p.x - 13.0, ground_y), Vector2(tower_p.x + 13.0, ground_y),
			Color(0.55, 0.62, 0.74, 0.6), 1.2, 3.0)
		draw_rect(Rect2(tower_p.x - 12.0, ground_y - 20.0, 24.0, 20.0), Color(0.45, 0.52, 0.65, 0.35), false, 1.2)
		_label(tower_p.x - 8.0, ground_y - 6.0, "+", 16, Color(0.70, 0.78, 0.90, 0.75))
		_label(tower_p.x - 35.0, ground_y - 26.0, "塔位清空 · 可重建", 10, Color(0.74, 0.82, 0.94, 0.85))
	# 石臂抓取 + 岩浆团成形 / 飞行
	if pt >= warn_start and pt < impact_t:
		_line(boss + Vector2(6.0, 8.0), hand, Color(0.78, 0.62, 0.48), 4.0)
		_circle(hand, 4.0, Color(0.84, 0.70, 0.54))
		if pt >= grab_t and pt < throw_t:
			var g := clampf((pt - grab_t) / maxf(throw_t - grab_t, 0.01), 0.0, 1.0)
			_circle(hand, 4.0 + 3.0 * g, Color(1.0, 0.46, 0.12))
			_ring(hand, 5.0 + 5.0 * g, Color(1.0, 0.62, 0.25, 0.75), 1.5)
		elif pt >= throw_t:
			var a := clampf((pt - throw_t) / maxf(impact_t - throw_t, 0.01), 0.0, 1.0)
			var target := tower_p + Vector2(0.0, -10.0)
			var blob := hand.lerp(target, a) + Vector2(0.0, -34.0 * sin(PI * a))
			_circle(blob, 6.2, Color(1.0, 0.48, 0.12))
			_circle(blob + Vector2(-1.6, -1.6), 2.2, Color(1.0, 0.80, 0.36))
			_ring(blob, 8.5, Color(1.0, 0.52, 0.18, 0.55), 1.2)
	if destroyed:
		var dt := pt - impact_t
		if dt < 0.45:
			var b := dt / 0.45
			var c := tower_p + Vector2(0.0, -8.0)
			_ring(c, 10.0 + 34.0 * b, Color(1.0, 0.52, 0.20, 1.0 - b), 2.5)
			for i in range(6):
				var ang := float(i) * TAU / 6.0 + 0.4
				_circle(c + Vector2(cos(ang), sin(ang)) * (12.0 + 24.0 * b), 2.2,
					Color(1.0, 0.66, 0.28, 1.0 - b))


## 击败与终章：沉入岩浆 → 紫晶心脏升起飞向水晶 → 水晶强化 + 净化光波清场 → 恭喜通关。
func _draw_lava_finale(w: float, h: float) -> void:
	var period := 5.2
	var pt := fposmod(_t, period)
	_label(10.0, 16.0, "击败：沉入岩浆 → 心脏融入终焉水晶 → 净化光波 → 恭喜通关", 12, COL_TEXT)
	var ground_y := h - 16.0
	var lake := Vector2(w * 0.16, ground_y - 5.0)
	_ellipse(lake, 48.0, 13.0, Color(0.42, 0.13, 0.06, 0.95))
	_ellipse(lake + Vector2(0.0, -2.0), 41.0, 8.0, Color(0.85, 0.35, 0.08, 0.5))
	var boss := lake + Vector2(0.0, -13.0)
	var sink := clampf(pt / 1.1, 0.0, 1.0)
	if sink < 1.0:
		_circle(boss + Vector2(0.0, 15.0 * sink), 10.0 * (1.0 - sink * 0.55),
			Color(accent.r, accent.g, accent.b, 1.0 - sink * 0.75))
	# 心脏：0.8~1.8 从湖底升起，1.8~3.0 沿弧线飞向水晶
	var heart_start := lake + Vector2(0.0, -4.0)
	var heart_up := heart_start + Vector2(0.0, -26.0)
	var crystal_pos := Vector2(w * 0.82, ground_y - 17.0)
	var heart_pos := heart_start
	var show_heart := false
	if pt >= 0.8 and pt < 1.8:
		show_heart = true
		heart_pos = heart_start.lerp(heart_up, (pt - 0.8) / 1.0)
	elif pt >= 1.8 and pt < 3.0:
		show_heart = true
		var u := (pt - 1.8) / 1.2
		var ctrl := Vector2((heart_up.x + crystal_pos.x) * 0.5, minf(heart_up.y, crystal_pos.y) - 22.0)
		heart_pos = heart_up.lerp(ctrl, u).lerp(ctrl.lerp(crystal_pos, u), u)
	if show_heart:
		_diamond(heart_pos, 6.5, Color(0.86, 0.48, 1.0))
		_ring(heart_pos, 9.0 + sin(_t * 8.0) * 1.5, Color(0.84, 0.52, 1.0, 0.6), 1.2)
	# 融合后的水晶强化 / 光波清场
	var glow := clampf((pt - 3.0) / 0.5, 0.0, 1.0) if pt >= 3.0 else 0.0
	if pt >= 3.0:
		var dt := pt - 3.0
		if dt < 0.7:
			_ring(crystal_pos, 12.0 + 58.0 * (dt / 0.7), Color(0.86, 0.62, 1.0, 1.0 - dt / 0.7), 2.5)
		var wave_k := clampf((pt - 3.3) / 1.1, 0.0, 1.0)
		if pt >= 3.3:
			_ring(crystal_pos, wave_k * w * 0.85, Color(0.75, 0.95, 1.0, 0.65 * (1.0 - clampf((pt - 3.3) / 1.4, 0.0, 1.0))), 2.0)
	var cr := 9.0 + 4.0 * glow
	_crystal(crystal_pos + Vector2(0.0, -cos(_t * 3.0) * 1.0), cr, COL_CRYSTAL.lightened(glow * 0.4))
	_ring(crystal_pos, cr + 5.0 + glow * 6.0, Color(0.45, 0.95, 0.82, 0.25 + 0.35 * glow), 1.5)
	var wave_x := crystal_pos.x - clampf((pt - 3.3) / 1.1, 0.0, 1.0) * w * 0.85
	for i in range(3):
		var mx := w * (0.42 + 0.11 * float(i))
		if pt < 3.3 or mx < wave_x:
			_enemy_dot(Vector2(mx, ground_y - 5.0), 4.2)
		else:
			var fp := clampf((mx - wave_x) / 34.0, 0.0, 1.0)
			if fp < 1.0:
				_circle(Vector2(mx, ground_y - 5.0), 4.2 * (1.0 - fp), Color(0.75, 0.95, 1.0, 1.0 - fp))
	if pt >= 4.2:
		var a := clampf((pt - 4.2) / 0.4, 0.0, 1.0)
		_label(crystal_pos.x - 86.0, 34.0, "恭喜通关！", 14, Color(1.0, 0.90, 0.55, a))


# ---------------------------------------------------------------- 兜底

func _draw_generic(w: float, h: float) -> void:
	var p := fposmod(_t, 2.4) / 2.4
	_ring(Vector2(w * 0.5, h * 0.58), 10.0 + 24.0 * p, Color(accent.r, accent.g, accent.b, 0.5 * (1.0 - p)), 2.0)
	_boss_dot(Vector2(w * 0.5, h * 0.58), 10.0, accent)
	_label(10.0, h - 8.0, "首领机制示意", 12, COL_TEXT)
