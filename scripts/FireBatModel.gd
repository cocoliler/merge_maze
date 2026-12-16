extends RefCounted
class_name FireBatModel
## 火翼蝠魔（第三张图「炎龙洞穴」的飞行怪）的 3D 造型。
## 参照用户给的原画：橙红蝠魔、两只奶白弯角、黄绿发光眼、獠牙宽嘴、
## 展开的蝙蝠翼（暗骨 + 橙膜）、下垂的带爪前肢、小短腿，翼缘有火星。
## 程序化几何拼成，底面贴 y = 0，正面朝 +Z；主材质通过 meta("body_mat") 交给 Enemy 染色。

const BODY := Color(0.88, 0.28, 0.05)
const BODY_LIGHT := Color(1.0, 0.46, 0.10)
const BODY_DARK := Color(0.50, 0.13, 0.03)
const WING := Color(0.82, 0.24, 0.04)
const BONE := Color(0.40, 0.10, 0.02)
const HORN := Color(0.94, 0.90, 0.74)
const MOUTH := Color(0.10, 0.03, 0.02)
const HOT := Color(1.0, 0.55, 0.10)


static func build(s: float, body_mat: StandardMaterial3D = null) -> Node3D:
	var root := Node3D.new()
	root.name = "FireBatBody"
	root.set_meta("body_mat", body_mat if body_mat != null else _make_mat(BODY, 0.72))

	var body: Material = root.get_meta("body_mat")
	var light := _make_mat(BODY_LIGHT, 0.66)
	var dark := _make_mat(BODY_DARK, 0.82)
	var bone := _make_mat(BONE, 0.86)
	# 翼膜带一点自发光：俯视角下它是全图最亮的一片橙，蝙蝠的轮廓才立得住
	var wing := _make_mat(WING, 0.84, Color(1.0, 0.28, 0.02), 0.35)
	var horn := _make_mat(HORN, 0.55)
	var mouth := _make_mat(MOUTH, 0.95)
	var eye := _make_mat(Color(0.10, 0.12, 0.02), 0.25, Color(0.85, 1.0, 0.10), 3.2)
	var hot := _make_mat(HOT, 0.30, HOT, 2.0)

	# 躯干：小身板、前凸的浅色胸腹；蝙蝠的体量全在翼展上，不在厚度上
	_ball(root, body, Vector3(0.0, 0.52 * s, 0.0), 0.27 * s, 1.05)
	_ball(root, light, Vector3(0.0, 0.46 * s, 0.13 * s), 0.18 * s, 0.85)
	for i in range(2):
		var sx: float = 1.0 if i == 0 else -1.0
		_ball(root, body, Vector3(0.22 * s * sx, 0.62 * s, 0.02 * s), 0.12 * s, 0.90)

	# 短腿 + 三趾爪：脚爪尖端落在 y = 0，模型底面才是真的贴地
	for i in range(2):
		var sx1: float = 1.0 if i == 0 else -1.0
		_taper(root, dark, Vector3(0.16 * s * sx1, 0.36 * s, -0.02 * s),
			Vector3(0.20 * s * sx1, 0.16 * s, 0.04 * s), 0.065 * s, 0.045 * s)
		_taper(root, dark, Vector3(0.20 * s * sx1, 0.16 * s, 0.04 * s),
			Vector3(0.21 * s * sx1, 0.04 * s, 0.10 * s), 0.045 * s, 0.035 * s)
		_ball(root, dark, Vector3(0.21 * s * sx1, 0.04 * s, 0.12 * s), 0.055 * s, 0.70)
		for j in range(3):
			var spread: float = (float(j) - 1.0) * 0.045 * s
			_spike(root, bone, Vector3(0.21 * s * sx1 + spread, 0.045 * s, 0.16 * s),
				Vector3(0.22 * s * sx1 + spread * 1.6, 0.005 * s, 0.24 * s), 0.017 * s)

	# 下垂的前肢：原画里两条细长手臂一直垂到脚边，末端是三根长爪
	for i in range(2):
		var sx2: float = 1.0 if i == 0 else -1.0
		var shoulder := Vector3(0.24 * s * sx2, 0.58 * s, 0.06 * s)
		var elbow := Vector3(0.33 * s * sx2, 0.34 * s, 0.16 * s)
		var wrist := Vector3(0.34 * s * sx2, 0.14 * s, 0.28 * s)
		_ball(root, body, shoulder, 0.11 * s, 0.95)
		_taper(root, body, shoulder, elbow, 0.075 * s, 0.055 * s)
		_ball(root, body, elbow, 0.060 * s, 0.90)
		_taper(root, body, elbow, wrist, 0.055 * s, 0.042 * s)
		_ball(root, body, wrist, 0.055 * s, 0.90)
		for j in range(3):
			var spread2: float = (float(j) - 1.0) * 0.050 * s
			_spike(root, bone, Vector3(0.34 * s * sx2 + spread2, 0.12 * s, 0.30 * s),
				Vector3(0.35 * s * sx2 + spread2 * 1.5, 0.030 * s, 0.38 * s), 0.016 * s)

	# 头：比躯干还大一圈，压在胸口上方
	_ball(root, body, Vector3(0.0, 0.86 * s, 0.10 * s), 0.30 * s, 0.95)
	# 压低的眉骨（内低外高），把眼睛挤成一副凶相
	_box(root, dark, Vector3(0.14 * s, 1.00 * s, 0.30 * s), Vector3(0.22 * s, 0.06 * s, 0.12 * s), 0.38)
	_box(root, dark, Vector3(-0.14 * s, 1.00 * s, 0.30 * s), Vector3(0.22 * s, 0.06 * s, 0.12 * s), -0.38)
	# 眼窝 + 发光的黄绿眼：眼球要**凸出眼窝**才看得见，否则俯视角下只剩两个黑坑
	for i in range(2):
		var sx3: float = 1.0 if i == 0 else -1.0
		_ball(root, mouth, Vector3(0.135 * s * sx3, 0.925 * s, 0.300 * s), 0.072 * s, 0.90)
		_ball(root, eye, Vector3(0.135 * s * sx3, 0.925 * s, 0.368 * s), 0.062 * s, 1.0)
	# 口鼻 + 咧开的嘴：一条收在口鼻轮廓里的深色横缝，上下各一排奶白獠牙
	_ball(root, light, Vector3(0.0, 0.775 * s, 0.32 * s), 0.175 * s, 0.72)
	_box(root, mouth, Vector3(0.0, 0.718 * s, 0.448 * s), Vector3(0.28 * s, 0.070 * s, 0.05 * s), 0.0)
	# 嘴角：两颗深色小球把方缝的两头收圆，正面看不会像贴了一条黑胶带
	_ball(root, mouth, Vector3(0.140 * s, 0.720 * s, 0.440 * s), 0.050 * s, 0.85)
	_ball(root, mouth, Vector3(-0.140 * s, 0.720 * s, 0.440 * s), 0.050 * s, 0.85)
	for i in range(4):
		var tx: float = (float(i) - 1.5) * 0.075 * s
		_spike(root, horn, Vector3(tx, 0.752 * s, 0.474 * s),
			Vector3(tx, 0.690 * s, 0.492 * s), 0.019 * s)
	for i in range(3):
		var bx: float = (float(i) - 1.0) * 0.078 * s
		_spike(root, horn, Vector3(bx, 0.690 * s, 0.470 * s),
			Vector3(bx, 0.736 * s, 0.490 * s), 0.015 * s)
	_ball(root, mouth, Vector3(0.055 * s, 0.815 * s, 0.478 * s), 0.016 * s, 1.0)
	_ball(root, mouth, Vector3(-0.055 * s, 0.815 * s, 0.478 * s), 0.016 * s, 1.0)

	# 两只向后上方弯的奶白角：原画最醒目的识别点
	for i in range(2):
		var sx4: float = 1.0 if i == 0 else -1.0
		var ha := Vector3(0.17 * s * sx4, 1.00 * s, 0.10 * s)
		var hb := Vector3(0.25 * s * sx4, 1.17 * s, 0.02 * s)
		var hc := Vector3(0.33 * s * sx4, 1.32 * s, -0.09 * s)
		_taper(root, horn, ha, hb, 0.078 * s, 0.052 * s)
		_taper(root, horn, hb, hc, 0.052 * s, 0.0)

	# 尾巴：短、向上翘一点
	_taper(root, dark, Vector3(0.0, 0.44 * s, -0.22 * s),
		Vector3(0.0, 0.40 * s, -0.48 * s), 0.045 * s, 0.028 * s)
	_taper(root, dark, Vector3(0.0, 0.40 * s, -0.48 * s),
		Vector3(0.0, 0.50 * s, -0.60 * s), 0.028 * s, 0.0)

	# 展开的双翼：膜 + 骨
	_wing(root, s, 1.0, wing, bone)
	_wing(root, s, -1.0, wing, bone)

	# 翼缘火星：三点一组的亮橙小珠，远看像翅膀在冒火
	var sparks: Array[Vector3] = [
		Vector3(1.60, 1.16, -0.36), Vector3(1.26, 0.72, -0.42), Vector3(0.92, 0.46, -0.36),
	]
	for q in sparks:
		_ball(root, hot, Vector3(q.x * s, q.y * s, q.z * s), 0.035 * s, 1.0)
		_ball(root, hot, Vector3(-q.x * s, q.y * s, q.z * s), 0.035 * s, 1.0)

	return root


## 一侧的翅膀。sx = 1 右翼、-1 左翼。
## 翼形用一个从腕关节发散的三角扇拼出来：肩根 → 肘 → 腕是前缘，
## 腕再分出三根指骨连着翼膜的后缘，后缘一路收回到胯部。
## 原画的翼展几乎和身高一样夸张，而且高过头顶 —— 这里按同样比例放大、抬高。
static func _wing(parent: Node3D, s: float, sx: float, wing: Material, bone: Material) -> void:
	var pts := [
		Vector3(0.20 * s * sx, 0.72 * s, 0.06 * s),    # 0 肩根
		Vector3(0.58 * s * sx, 1.02 * s, -0.08 * s),   # 1 肘
		Vector3(1.00 * s * sx, 1.22 * s, -0.22 * s),   # 2 腕
		Vector3(1.62 * s * sx, 1.18 * s, -0.36 * s),   # 3 翼尖
		Vector3(1.28 * s * sx, 0.72 * s, -0.40 * s),   # 4 外侧指端
		Vector3(0.94 * s * sx, 0.46 * s, -0.34 * s),   # 5 内侧指端
		Vector3(0.50 * s * sx, 0.32 * s, -0.18 * s),   # 6 后缘根部
	]
	# 后缘三处凹口：把每段后缘的中点往腕关节拉一点，做出蝙蝠翼特有的扇形缺口
	for pair in [[3, 4], [4, 5], [5, 6]]:
		var a: Vector3 = pts[int(pair[0])]
		var b: Vector3 = pts[int(pair[1])]
		var mid := (a + b) * 0.5
		var wrist: Vector3 = pts[2]
		mid += (wrist - mid).normalized() * 0.13 * s
		pts.append(mid)
	var tris := [[2, 3, 7], [2, 7, 4], [2, 4, 8], [2, 8, 5],
		[2, 5, 9], [2, 9, 6], [2, 6, 0], [2, 0, 1]]
	_tris(parent, wing, pts, tris)

	# 前缘骨（肩 → 肘 → 腕）+ 三根指骨
	_taper(parent, bone, pts[0], pts[1], 0.045 * s, 0.038 * s)
	_taper(parent, bone, pts[1], pts[2], 0.038 * s, 0.028 * s)
	_taper(parent, bone, pts[2], pts[3], 0.028 * s, 0.010 * s)
	_taper(parent, bone, pts[2], pts[4], 0.022 * s, 0.008 * s)
	_taper(parent, bone, pts[2], pts[5], 0.022 * s, 0.008 * s)
	_ball(parent, bone, pts[2], 0.045 * s, 1.0)
	# 翼尖的小爪钩
	_spike(parent, bone, pts[3], pts[3] + Vector3(0.05 * s * sx, 0.06 * s, -0.02 * s), 0.018 * s)


## 把一组三角形拼成一张薄片：翼膜是零厚度面，材质双面可见，不需要实体盒子。
static func _tris(parent: Node3D, mat: Material, pts: Array, idx: Array) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in idx:
		st.add_vertex(pts[int(t[0])])
		st.add_vertex(pts[int(t[1])])
		st.add_vertex(pts[int(t[2])])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func _make_mat(albedo: Color, roughness: float, emission: Color = Color.BLACK,
		energy: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.roughness = roughness
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if energy > 0.0:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = energy
	return m


static func _ball(parent: Node3D, mat: Material, pos: Vector3, radius: float, squash: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0 * squash
	sm.radial_segments = 12
	sm.rings = 6
	mi.mesh = sm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


static func _box(parent: Node3D, mat: Material, pos: Vector3, size: Vector3, rot_z: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation.z = rot_z
	parent.add_child(mi)
	return mi


## 两点之间的锥形圆柱：r1 在 a 端，r2 在 b 端。
static func _taper(parent: Node3D, mat: Material, a: Vector3, b: Vector3, r1: float, r2: float) -> void:
	var dir := b - a
	var length := dir.length()
	if length <= 0.0001:
		return
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r2
	cm.bottom_radius = r1
	cm.height = length
	cm.radial_segments = 6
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


## 尖刺：a 端粗、b 端尖。
static func _spike(parent: Node3D, mat: Material, a: Vector3, b: Vector3, radius: float) -> void:
	_taper(parent, mat, a, b, radius, 0.0)
