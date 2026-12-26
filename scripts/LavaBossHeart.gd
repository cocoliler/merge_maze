extends RefCounted
class_name LavaBossHeart
## 熔心之主的心脏：第三关 boss 沉入岩浆后从湖底升起的 3D 过场模型。
##
## 参考用户给的紫红双角心脏像素图，但不是照搬：改用 LavaBossModel 同一套
## 低面数 3D 造型语言重新组合 —— 赤红晶心（带暗紫余韵，贴着火山的炽热环境）+
## 黑曜石背甲与棱刺 + 铜金弯角与箍环 + 熔岩裂缝与炽热核心 + 两侧晶刺触须 + 尖底晶柱，
## 和骷髅熔心之主是一套东西。
## 入场 / 升空 / 飞向水晶 / 融合由 Main.play_lava_boss_heart_finale() 驱动。

const HEART := Color(0.80, 0.14, 0.18)
const HEART_LIGHT := Color(1.0, 0.44, 0.34)
const HEART_DEEP := Color(0.44, 0.06, 0.14)
const HEART_SHADOW := Color(0.20, 0.03, 0.07)
const OBSIDIAN := Color(0.13, 0.14, 0.20)
const BRONZE := Color(0.36, 0.21, 0.10)
const BRONZE_LIGHT := Color(0.58, 0.36, 0.16)
const GOLD := Color(0.86, 0.58, 0.22)
const FISSURE := Color(0.98, 0.24, 0.04)
const GLOW := Color(1.0, 0.36, 0.04)
const GLOW_HOT := Color(1.0, 0.72, 0.20)
const CORE_RED := Color(1.0, 0.14, 0.20)


static func build(s: float = 1.0) -> Node3D:
	var root := Node3D.new()
	root.name = "BossHeart"
	var mats := {
		"heart": _make_mat(HEART, 0.28, Color(0.86, 0.10, 0.16), 0.52),
		"heart_light": _make_mat(HEART_LIGHT, 0.20, Color(1.0, 0.34, 0.20), 0.90),
		"heart_deep": _make_mat(HEART_DEEP, 0.42, Color(0.60, 0.06, 0.12), 0.28),
		"heart_shadow": _make_mat(HEART_SHADOW, 0.72),
		"obsidian": _make_mat(OBSIDIAN, 0.24, Color(0.52, 0.12, 0.06), 0.28),
		"bronze": _make_mat(BRONZE, 0.62, Color(0.30, 0.10, 0.02), 0.10),
		"bronze_light": _make_mat(BRONZE_LIGHT, 0.48, Color(0.42, 0.15, 0.03), 0.16),
		"gold": _make_mat(GOLD, 0.32, Color(0.88, 0.44, 0.08), 0.42),
		"fissure": _make_mat(FISSURE, 0.45, Color(0.95, 0.20, 0.03), 1.15),
		"glow": _make_mat(GLOW, 0.30, GLOW, 1.80),
		"glow_hot": _make_mat(GLOW_HOT, 0.20, GLOW_HOT, 2.40),
		"core_red": _make_mat(CORE_RED, 0.25, CORE_RED, 1.65),
	}
	root.set_meta("mats", mats)
	root.set_meta("s", s)

	var center := Node3D.new()
	center.name = "HeartCenter"
	root.add_child(center)

	var heart: Material = mats["heart"]
	var heart_light: Material = mats["heart_light"]
	var heart_deep: Material = mats["heart_deep"]
	var heart_shadow: Material = mats["heart_shadow"]
	var obsidian: Material = mats["obsidian"]
	var bronze: Material = mats["bronze"]
	var bronze_light: Material = mats["bronze_light"]
	var gold: Material = mats["gold"]
	var fissure: Material = mats["fissure"]
	var glow: Material = mats["glow"]
	var glow_hot: Material = mats["glow_hot"]
	var core_red: Material = mats["core_red"]

	# ---------------------------------------------------------------- 黑曜石外壳（勾出心形暗边）
	# 比晶红心体略大一圈、略靠后，斜俯视时形成一圈深色轮廓
	var back_l := _ball(center, obsidian, Vector3(-0.43 * s, 0.38 * s, -0.16 * s), 0.55 * s, 1.02)
	var back_r := _ball(center, obsidian, Vector3(0.43 * s, 0.38 * s, -0.16 * s), 0.55 * s, 1.02)
	var back_shell := _taper(center, obsidian, Vector3(0.0, 0.20 * s, -0.16 * s),
		Vector3(0.0, -1.00 * s, -0.12 * s), 0.82 * s, 0.0, 6)
	# 低面数岩壳，不要圆滚滚的球
	for mi in [back_l, back_r, back_shell]:
		if mi != null:
			var sm := mi.mesh as SphereMesh
			if sm != null:
				sm.radial_segments = 8
				sm.rings = 4

	# ---------------------------------------------------------------- 赤红晶心：双瓣 + 倒棱锥尖端
	_ball(center, heart, Vector3(-0.42 * s, 0.36 * s, 0.0), 0.49 * s, 1.02)
	_ball(center, heart, Vector3(0.42 * s, 0.36 * s, 0.0), 0.49 * s, 1.02)
	_ball(center, heart, Vector3(0.0, 0.10 * s, 0.0), 0.52 * s, 0.96)
	_taper(center, heart, Vector3(0.0, 0.16 * s, 0.04 * s),
		Vector3(0.0, -0.92 * s, 0.04 * s), 0.74 * s, 0.0, 6)
	# 双瓣的亮赤高光棱面（对应参考图两瓣上的亮色方块）
	for i in range(2):
		var sx: float = 1.0 if i == 0 else -1.0
		_octa(center, heart_light, Vector3(0.42 * s * sx, 0.50 * s, 0.40 * s), 0.16 * s, 0.26 * s)
		_ball(center, heart_light, Vector3(0.44 * s * sx, 0.30 * s, 0.34 * s), 0.10 * s, 0.90)
	# 正中凹口 + 凹口里的熔火缝
	_octa(center, heart_shadow, Vector3(0.0, 0.72 * s, 0.28 * s), 0.10 * s, 0.26 * s)
	_box(center, fissure, Vector3(0.0, 0.58 * s, 0.36 * s), Vector3(0.05 * s, 0.18 * s, 0.06 * s))

	# ---------------------------------------------------------------- 熔火核心与正面裂纹
	# 核心红宝石 + 亮黄熔火心（把参考图中央那点红光做成 boss 的熔岩胸裂）
	_octa(center, core_red, Vector3(0.0, -0.06 * s, 0.43 * s), 0.26 * s, 0.44 * s)
	_octa(center, glow_hot, Vector3(0.0, -0.06 * s, 0.53 * s), 0.15 * s, 0.30 * s)
	# 参考图下腹三处红点：做成三粒嵌在晶红心体上的熔火宝石
	for spot in [[-0.24, -0.26, 0.44], [0.24, -0.24, 0.44], [0.0, -0.52, 0.34]]:
		var p := Vector3(float(spot[0]) * s, float(spot[1]) * s, float(spot[2]) * s)
		_ball(center, core_red, p, 0.085 * s, 1.0)
		_ball(center, glow, p + Vector3(0.0, 0.0, 0.05 * s), 0.045 * s, 1.0)
	# 从两瓣汇向核心的 Y 形熔岩裂纹
	for i in range(2):
		var sx2: float = 1.0 if i == 0 else -1.0
		_box(center, fissure, Vector3(0.34 * s * sx2, 0.18 * s, 0.42 * s),
			Vector3(0.055 * s, 0.42 * s, 0.06 * s), -0.42 * sx2)
		_box(center, fissure, Vector3(0.22 * s * sx2, -0.16 * s, 0.46 * s),
			Vector3(0.050 * s, 0.30 * s, 0.06 * s), 0.36 * sx2)
	_box(center, fissure, Vector3(0.0, -0.38 * s, 0.46 * s), Vector3(0.065 * s, 0.30 * s, 0.06 * s))

	# ---------------------------------------------------------------- 黑曜石背甲与尖刺（boss 的黑曜石语言）
	for i in range(2):
		var sx3: float = 1.0 if i == 0 else -1.0
		_box(center, obsidian, Vector3(0.44 * s * sx3, 0.72 * s, -0.12 * s),
			Vector3(0.60 * s, 0.13 * s, 0.56 * s), -0.24 * sx3)
		_taper(center, obsidian, Vector3(0.62 * s * sx3, 0.46 * s, -0.34 * s),
			Vector3(1.04 * s * sx3, 0.94 * s, -0.54 * s), 0.15 * s, 0.0, 5)
		_taper(center, glow_hot, Vector3(0.58 * s * sx3, 0.40 * s, -0.16 * s),
			Vector3(0.82 * s * sx3, 0.72 * s, -0.28 * s), 0.045 * s, 0.0, 5)
	_taper(center, obsidian, Vector3(0.0, 0.40 * s, -0.36 * s),
		Vector3(0.0, 1.12 * s, -0.56 * s), 0.19 * s, 0.0, 5)
	_box(center, fissure, Vector3(0.0, 0.66 * s, -0.18 * s), Vector3(0.07 * s, 0.34 * s, 0.06 * s))

	# ---------------------------------------------------------------- 双角：铜色弯角 + 金箍（boss 头冠的缩小版）
	for i in range(2):
		var sx4: float = 1.0 if i == 0 else -1.0
		var h0 := Vector3(0.76 * s * sx4, 0.46 * s, 0.02 * s)
		var h1 := Vector3(0.94 * s * sx4, 0.86 * s, -0.02 * s)
		var h2 := Vector3(0.78 * s * sx4, 1.18 * s, -0.08 * s)
		var h3 := Vector3(0.48 * s * sx4, 1.32 * s, -0.10 * s)
		_taper(center, bronze, h0, h1, 0.14 * s, 0.12 * s, 7)
		_taper(center, bronze_light, h1, h2, 0.12 * s, 0.095 * s, 7)
		_taper(center, bronze, h2, h3, 0.095 * s, 0.0, 7)
		_ball(center, gold, h1, 0.13 * s, 0.65)
		_ball(center, gold, h2, 0.105 * s, 0.65)
		_box(center, fissure, Vector3(0.90 * s * sx4, 0.84 * s, 0.12 * s),
			Vector3(0.045 * s, 0.20 * s, 0.05 * s), -0.20 * sx4)
		# 参考图弯角内侧那道亮色边
		_ball(center, heart_light, Vector3(0.72 * s * sx4, 0.80 * s, 0.16 * s), 0.06 * s, 1.0)

	# ---------------------------------------------------------------- 金爪箍 + 两侧晶刺触须 + 底尖
	for i in range(2):
		var sx5: float = 1.0 if i == 0 else -1.0
		_taper(center, gold, Vector3(0.64 * s * sx5, 0.02 * s, 0.24 * s),
			Vector3(0.42 * s * sx5, -0.36 * s, 0.44 * s), 0.085 * s, 0.03 * s, 5)
		_ball(center, bronze_light, Vector3(0.62 * s * sx5, 0.02 * s, 0.24 * s), 0.095 * s, 0.70)
		# 上 / 下两对小晶刺，对应像素图两侧伸出的尖突
		var t1 := Vector3(1.10 * s * sx5, 0.04 * s, -0.04 * s)
		var t2 := Vector3(0.92 * s * sx5, -0.70 * s, -0.04 * s)
		_taper(center, heart_deep, Vector3(0.74 * s * sx5, 0.06 * s, -0.02 * s), t1, 0.10 * s, 0.025 * s, 5)
		_taper(center, heart_deep, Vector3(0.50 * s * sx5, -0.42 * s, 0.0), t2, 0.09 * s, 0.02 * s, 5)
		_octa(center, heart_light, t1, 0.065 * s, 0.11 * s)
		_octa(center, heart_light, t2, 0.055 * s, 0.10 * s)
	# 底部尖柱：参考图的深色下垂尖端
	_taper(center, heart_shadow, Vector3(0.0, -0.84 * s, 0.02 * s),
		Vector3(0.0, -1.24 * s, 0.02 * s), 0.13 * s, 0.04 * s, 5)
	_octa(center, heart_deep, Vector3(0.0, -1.18 * s, 0.02 * s), 0.08 * s, 0.18 * s)

	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.26, 0.16)
	light.light_energy = 2.6
	light.omni_range = 7.0 * s
	light.position = Vector3(0.0, 0.10 * s, 0.45 * s)
	root.add_child(light)
	root.set_meta("light", light)

	return root


## 升空 / 飞行时的光效脉动（由 Main._process 调用）
static func animate(root: Node3D, t: float) -> void:
	if root == null or not is_instance_valid(root):
		return
	var mats: Dictionary = root.get_meta("mats", {})
	var pulse := 0.5 + 0.5 * sin(t * 5.2)
	for key in ["glow", "glow_hot", "core_red"]:
		var mat = mats.get(key, null)
		if mat is StandardMaterial3D:
			var base := 1.80 if key == "glow" else (2.40 if key == "glow_hot" else 1.65)
			(mat as StandardMaterial3D).emission_energy_multiplier = base + 0.55 * pulse
	var light = root.get_meta("light", null)
	if light is OmniLight3D:
		(light as OmniLight3D).light_energy = 2.4 + 1.2 * pulse


static func _make_mat(albedo: Color, roughness: float, emission: Color = Color.BLACK,
		energy: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.roughness = roughness
	if energy > 0.0:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = energy
	return m


static func _ball(parent: Node3D, mat: Material, pos: Vector3, radius: float,
		squash: float = 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0 * squash
	sm.radial_segments = 10
	sm.rings = 5
	mi.mesh = sm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


static func _box(parent: Node3D, mat: Material, pos: Vector3, size: Vector3,
		rot_z: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation.z = rot_z
	parent.add_child(mi)
	return mi


static func _octa(parent: Node3D, mat: Material, pos: Vector3, radius: float,
		height: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = height
	sm.radial_segments = 4
	sm.rings = 2
	mi.mesh = sm
	mi.material_override = mat
	mi.position = pos
	mi.rotation.y = PI * 0.25
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func _taper(parent: Node3D, mat: Material, a: Vector3, b: Vector3, r1: float, r2: float,
		segments: int = 6) -> MeshInstance3D:
	var dir := b - a
	var length := dir.length()
	if length <= 0.0001:
		return null
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r2
	cm.bottom_radius = r1
	cm.height = length
	cm.radial_segments = segments
	mi.mesh = cm
	mi.material_override = mat
	mi.position = (a + b) * 0.5
	var up := dir / length
	var axis := Vector3.UP.cross(up)
	if axis.length() > 0.0001:
		mi.basis = Basis(axis.normalized(), Vector3.UP.angle_to(up))
	elif up.y < 0.0:
		mi.basis = Basis(Vector3.RIGHT, PI)
	parent.add_child(mi)
	return mi
