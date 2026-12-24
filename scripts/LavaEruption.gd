extends Node3D
class_name LavaEruption
## 熔岩喷发：火翼蝠魔从中央熔岩湖里破浆而出时的登场演出。
## 一次喷涌 = 湖面被顶开的亮环 + 中心上冲的火柱 + 带重力的熔岩球 + 上升的黑烟。
## 全部程序化几何，2.2 秒后自毁；挂在 Main 下并设成 PAUSABLE，暂停时跟着停。

const LAVA := Color(1.0, 0.36, 0.02)
const HOT := Color(1.0, 0.76, 0.16)
const CRUST := Color(0.42, 0.10, 0.03)
const SMOKE := Color(0.26, 0.17, 0.13)

const LIFE := 2.2
const WAVE_LIFE := 3.2         # 「熔心喷发」波次：多段喷发 + 二次爆发，需要更长存活时间

var _t := 0.0
var _life := LIFE
var _blobs: Array = []
var _heavy := true             # 整湖暴动的重喷发 / 塔位被顶穿的轻喷发
var _wave := false             # 「熔心喷发」波次的整湖大暴动（地表裂纹 + 二次喷发 + 熔岩弹雨）
var _hot_mat: StandardMaterial3D
var _lava_mat: StandardMaterial3D
var _crust_mat: StandardMaterial3D


## pos 用熔岩面（或地面）的世界坐标，局部 y = 0 就是落脚面。
## heavy = false 是小一号的版本：塔被岩浆吞掉时一座塔一柱就够，
## 重喷发（整湖暴动的 3 柱、火翼蝠魔破浆）才用默认的满配。
func setup(pos: Vector3, heavy: bool = true) -> void:
	_heavy = heavy
	global_position = pos
	_build()


## 「熔心喷发」波次专用：比普通重喷发多一层地表裂纹、环形副喷口和一次延迟二次爆发。
## s 是整体缩放，让同一套几何既能做湖心主喷口，也能做岸边小喷口。
func setup_wave(pos: Vector3, s: float = 1.0) -> void:
	_wave = true
	_heavy = true
	_life = WAVE_LIFE
	global_position = pos
	scale = Vector3(s, s, s)
	_build()


func _process(delta: float) -> void:
	_t += delta
	for b in _blobs:
		var n = b["n"]
		if n == null or not is_instance_valid(n):
			continue
		if bool(b["landed"]):
			continue
		var v: Vector3 = b["v"]
		v.y -= 24.0 * delta
		n.position += v * delta
		b["v"] = v
		if n.position.y <= 0.02:
			# 落回湖面：压扁、缩没，像岩浆又拍回岩浆里
			b["landed"] = true
			n.position.y = 0.02
			if _wave:
				_land_splat(n.position)
			var tw := create_tween()
			tw.tween_property(n, "scale", Vector3(1.8, 0.22, 1.8), 0.16)
			tw.tween_callback(n.queue_free)
	if _t >= _life:
		queue_free()


func _build() -> void:
	_hot_mat = _mat(HOT, HOT, 2.6)
	_lava_mat = _mat(LAVA, LAVA, 1.5)
	_crust_mat = _mat(CRUST, CRUST, 0.35)

	# 湖面被顶开的两圈冲击环：外圈更慢、颜色更暗，岩浆像被推开一样荡开。
	# 轻量版只罩住一座塔位，别把旁边的塔位也糊住。
	_flat_ring(0.0, (5.2 if _wave else 3.2) if _heavy else 1.5,
		0.62 if _wave else 0.55, Color(1.0, 0.62, 0.12))
	_flat_ring(0.10, (6.8 if _wave else 4.6) if _heavy else 2.1,
		0.85 if _wave else 0.72, Color(1.0, 0.36, 0.05))

	# 火柱：中间最高最粗，周围副喷口错开升起，喷发才有「汹涌」的层次。
	# 波次大喷发再加一圈副喷口和一次延迟二次爆发，不能只靠一根柱子表示「整湖暴动」。
	_column(0.0, 0.0, 5.2 if _wave else (3.6 if _heavy else 2.1),
		0.0, 0.55 if _wave else (0.42 if _heavy else 0.30))
	if _wave:
		for i in 6:
			var a := TAU * float(i) / 6.0 + randf_range(-0.18, 0.18)
			_column(cos(a) * 0.9, sin(a) * 0.9, randf_range(2.6, 3.8),
				0.08 + float(i) * 0.07, randf_range(0.22, 0.32))
		_cracks()
		_flat_ring(1.05, 5.6, 0.8, Color(1.0, 0.52, 0.10))
		_column(randf_range(-0.5, 0.5), randf_range(-0.5, 0.5), 3.4, 1.05, 0.32)
	elif _heavy:
		_column(0.34, 0.20, 2.6, 0.05, 0.30)
		_column(-0.30, -0.14, 2.5, 0.08, 0.28)
		_column(0.12, -0.36, 1.9, 0.13, 0.22)
		_column(-0.16, 0.34, 2.0, 0.16, 0.22)

	# 熔岩球：带重力，飞得最远的那几颗会砸回岸边；波次版更密、抛得更高
	for i in (30 if _wave else (18 if _heavy else 7)):
		_blob()

	# 黑烟：延迟升起、放大、淡出，给喷发一点重量。
	# 只能少量小团 —— 半透明的烟球一多，叠在亮橙的熔岩上会糊成一大块暗斑，
	# 看起来像有人往湖面上盖了张脏圆盘，还会把刚钻出来的蝠魔糊掉。
	for i in (8 if _wave else (5 if _heavy else 2)):
		_smoke(randf_range(-1.1, 1.1), randf_range(-1.1, 1.1),
			randf_range(2.4, 4.2) if _wave else (randf_range(2.0, 3.4) if _heavy else randf_range(1.3, 2.1)),
			randf_range(0.08, 0.34))

	# 大闪光 + 火星：和已有的 Fx 配合，补足相机方向的亮度。
	# 注意 Fx.flash / Fx.sparks 收的是**世界坐标**（内部写 global_position），
	# 这里必须自己加上海拔位置，否则整场特技会跑到地图原点去。
	# 也不用 Fx.ring —— 它的环会竖起来立在喷口上（半径再放大 2.2 倍），
	# 从斜俯视角看就是罩住半个湖的橙色大穹顶，和贴地扩散环完全打架。
	var wp := global_position
	Fx.flash(self, wp + Vector3(0.0, (1.4 if _wave else 0.9) if _heavy else 0.6, 0.0),
		Color(1.0, 0.66, 0.20), (1.4 if _wave else 0.95) if _heavy else 0.62, 0.26)
	if _heavy:
		Fx.sparks(self, wp + Vector3(0.0, 0.4, 0.0), Vector3.UP, Color(1.0, 0.70, 0.22),
			30 if _wave else 20, 0.8 if _wave else 0.65, 7.5 if _wave else 6.5, 0.24, 0.55)


## 熔岩湖面被顶开的发光裂缝：从喷口向外长出的细亮带，比圆环更能看出「地表被撕开」。
func _cracks() -> void:
	for i in 9:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(randf_range(0.05, 0.13), 0.03, randf_range(1.6, 3.0))
		mi.mesh = bm
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color = Color(1.0, 0.55, 0.12, 0.65)
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3(0.0, 0.05, 0.0)
		mi.rotation.y = TAU * float(i) / 9.0 + randf_range(-0.16, 0.16)
		mi.scale = Vector3(1.0, 1.0, 0.08)
		add_child(mi)
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(mi, "scale:z", 1.0, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(mat, "albedo_color:a", 0.0, 0.75).set_delay(0.32)
		tw.chain().tween_callback(mi.queue_free)


## 熔岩弹落回湖面的溅痕：一小圈铺开的亮斑，让「砸回去」有落点而不是凭空消失。
func _land_splat(pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.55
	cm.bottom_radius = 0.55
	cm.height = 0.02
	cm.radial_segments = 12
	mi.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.46, 0.08, 0.55)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(pos.x, 0.04, pos.z)
	mi.scale = Vector3(0.25, 1.0, 0.25)
	add_child(mi)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale:x", 1.2, 0.42).set_ease(Tween.EASE_OUT)
	tw.tween_property(mi, "scale:z", 1.2, 0.42).set_ease(Tween.EASE_OUT)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.62)
	tw.chain().tween_callback(mi.queue_free)


## 贴地扩散的亮环：一圈扁平的环带，边放大边淡出。
## 用 TorusMesh 而不是扁圆柱 —— 实心圆盘会整片盖在湖面上，看起来像一张橙色贴纸。
func _flat_ring(delay: float, radius: float, duration: float, col: Color) -> void:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.82
	tm.outer_radius = 1.0
	tm.rings = 36
	tm.ring_segments = 8
	mi.mesh = tm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# 加色混合：普通 alpha 铺在深色岩地上会变成一圈灰扑扑的"灰尘环"，
	# 加色才是「岩浆亮光扫过地面」的感觉；湖面本来就亮，环在熔岩上几乎看不出来也无妨。
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_color = Color(col.r, col.g, col.b, 0.30)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(0.0, 0.06, 0.0)
	mi.scale = Vector3(0.3, 0.28, 0.3)
	add_child(mi)
	var tw := create_tween()
	tw.set_parallel(true)
	# 先撑大再淡出：从头线性淡到 0 的话，环一路都是半透明，铺在深色岩地上就成了一圈
	# 灰扑扑的"灰尘环"；保持亮度扩到七成再收尾，才像岩浆光扫出去。
	var grow := duration * 0.7
	tw.tween_property(mi, "scale", Vector3(radius, 0.28, radius), grow).set_delay(delay)
	tw.tween_property(mat, "albedo_color:a", 0.0, duration - grow).set_delay(delay + grow)
	tw.chain().tween_callback(mi.queue_free)


## 一根上冲的火柱：以底部为轴先快速拉高，停一瞬再缩回去。
func _column(x: float, z: float, h: float, delay: float, wide: float) -> void:
	var pivot := Node3D.new()
	pivot.position = Vector3(x, 0.0, z)
	pivot.scale = Vector3(1.0, 0.05, 1.0)
	add_child(pivot)

	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.02
	cm.bottom_radius = wide
	cm.height = h
	cm.radial_segments = 8
	mi.mesh = cm
	mi.material_override = _hot_mat if randf() < 0.4 else _lava_mat
	mi.position = Vector3(0.0, h * 0.5, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(mi)

	# 柱脚一圈暗色碎浆：火柱看起来是从湖里「顶」出来的，而不是浮在面上
	var base := MeshInstance3D.new()
	var bm := SphereMesh.new()
	bm.radius = wide * 1.6
	bm.height = wide * 1.1
	bm.radial_segments = 8
	bm.rings = 4
	base.mesh = bm
	base.material_override = _crust_mat
	base.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	base.position = Vector3(0.0, 0.02, 0.0)
	pivot.add_child(base)

	var tw := create_tween()
	tw.tween_property(pivot, "scale:y", 1.0, 0.18).set_delay(delay) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.30 + randf() * 0.22)
	tw.tween_property(pivot, "scale:y", 0.02, 0.45).set_ease(Tween.EASE_IN)
	tw.tween_callback(pivot.queue_free)


## 一颗熔岩球：随机方向抛出，重力落回湖面。
func _blob() -> void:
	var r := randf_range(0.07, 0.17)
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 8
	sm.rings = 4
	mi.mesh = sm
	mi.material_override = _hot_mat if randf() < 0.5 else _lava_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(randf_range(-0.28, 0.28), randf_range(0.10, 0.35), randf_range(-0.28, 0.28))
	add_child(mi)
	var ang := randf() * TAU
	var side := randf_range(1.6, 5.8) if _wave else randf_range(1.1, 4.2)
	_blobs.append({
		"n": mi,
		"v": Vector3(cos(ang) * side,
			randf_range(7.5, 15.0) if _wave else randf_range(5.5, 11.0),
			sin(ang) * side),
		"landed": false,
	})


## 一缕黑烟：从火柱中段升起、放大、淡出。
func _smoke(x: float, z: float, h: float, delay: float) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	var r := randf_range(0.26, 0.46)
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 8
	sm.rings = 4
	mi.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(SMOKE.r, SMOKE.g, SMOKE.b, 0.34)
	mat.roughness = 1.0
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(x, 1.1, z)
	mi.scale = Vector3(0.4, 0.4, 0.4)
	add_child(mi)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "position:y", h, 0.9).set_delay(delay)
	tw.tween_property(mi, "scale", Vector3(1.7, 1.5, 1.7), 0.9).set_delay(delay)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.9).set_delay(delay)
	tw.chain().tween_callback(mi.queue_free)


func _mat(albedo: Color, emission: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.roughness = 0.45
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.emission_enabled = true
	m.emission = emission
	m.emission_energy_multiplier = energy
	return m
