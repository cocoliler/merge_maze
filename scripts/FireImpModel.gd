extends RefCounted
class_name FireImpModel
## 火苗小鬼（第三张图「炎龙洞穴」的常规小怪）的 3D 造型。
## 参照用户给的小恶魔原画：橙红小身板、白角、发光的黄绿大眼、咧嘴獠牙、
## 一只手举着火球、另一只手前伸、火焰尾尖。程序化几何拼成，底面贴 y = 0，正面朝 +Z。
## 主材质通过 meta("body_mat") 交给 Enemy，用于减速 / 中毒 / 受击染色。

const SKIN := Color(0.95, 0.42, 0.06)
const SKIN_DARK := Color(0.62, 0.20, 0.02)
const BELLY := Color(1.0, 0.66, 0.18)
const IVORY := Color(0.95, 0.91, 0.78)
const HOOF := Color(0.28, 0.16, 0.10)
const MOUTH := Color(0.28, 0.06, 0.02)
const GOLD := Color(1.0, 0.72, 0.12)
const FLAME := Color(1.0, 0.40, 0.02)
const FLAME_HOT := Color(1.0, 0.86, 0.22)


static func build(s: float, body_mat: StandardMaterial3D = null) -> Node3D:
	var root := Node3D.new()
	root.name = "FireImpBody"
	root.set_meta("body_mat", body_mat if body_mat != null else _make_mat(SKIN, 0.66))

	var skin: Material = root.get_meta("body_mat")
	var dark := _make_mat(SKIN_DARK, 0.78)
	var belly := _make_mat(BELLY, 0.62, Color(0.55, 0.16, 0.0), 0.16)
	var ivory := _make_mat(IVORY, 0.42)
	var hoof := _make_mat(HOOF, 0.90)
	var mouth := _make_mat(MOUTH, 0.86)
	var gold := _make_mat(GOLD, 0.35, Color(0.9, 0.45, 0.04), 0.30)
	var flame := _make_mat(FLAME, 0.28, FLAME, 2.4)
	var flame_hot := _make_mat(FLAME_HOT, 0.22, FLAME_HOT, 2.8)
	var eye := _make_mat(Color(0.16, 0.10, 0.0), 0.22, Color(0.88, 1.0, 0.16), 4.0)

	# 小身板：圆肚子 + 窄胸口，腰上压一条金带
	_ball(root, skin, Vector3(0.0, 0.54 * s, 0.0), 0.28 * s, 1.0)
	_ball(root, belly, Vector3(0.0, 0.48 * s, 0.09 * s), 0.19 * s, 0.92)
	_ball(root, skin, Vector3(0.0, 0.68 * s, 0.0), 0.24 * s, 0.85)
	_box(root, gold, Vector3(0.0, 0.40 * s, 0.0), Vector3(0.44 * s, 0.045 * s, 0.34 * s))

	# 大脑袋 + 宽下颌：脸占身高的一半，远看先认出这张脸
	_ball(root, skin, Vector3(0.0, 0.98 * s, 0.05 * s), 0.29 * s, 0.95)
	_box(root, skin, Vector3(0.0, 0.90 * s, 0.24 * s), Vector3(0.42 * s, 0.18 * s, 0.20 * s))
	_box(root, dark, Vector3(0.0, 0.855 * s, 0.245 * s), Vector3(0.36 * s, 0.045 * s, 0.18 * s))
	# 咧嘴：一道暗缝 + 下排四颗象牙色小牙
	_box(root, mouth, Vector3(0.0, 0.885 * s, 0.345 * s), Vector3(0.30 * s, 0.040 * s, 0.020 * s))
	for i in range(4):
		var tx: float = (float(i) - 1.5) * 0.070 * s
		_spike(root, ivory, Vector3(tx, 0.872 * s, 0.344 * s),
			Vector3(tx, 0.912 * s, 0.356 * s), 0.018 * s)
	# 小尖鼻
	_box(root, mouth, Vector3(0.0, 0.958 * s, 0.340 * s), Vector3(0.055 * s, 0.040 * s, 0.020 * s))

	# 发光的黄绿大眼 + 内压眉骨 + 招风尖耳
	for i in range(2):
		var sx: float = 1.0 if i == 0 else -1.0
		_ball(root, dark, Vector3(0.115 * s * sx, 1.02 * s, 0.225 * s), 0.075 * s, 0.90)
		_ball(root, eye, Vector3(0.115 * s * sx, 1.02 * s, 0.258 * s), 0.052 * s, 1.0)
		_box(root, skin, Vector3(0.120 * s * sx, 1.075 * s, 0.235 * s),
			Vector3(0.19 * s, 0.050 * s, 0.080 * s), -0.30 * sx)
		_spike(root, dark, Vector3(0.25 * s * sx, 1.00 * s, 0.02 * s),
			Vector3(0.42 * s * sx, 1.05 * s, 0.0), 0.055 * s)

	# 白色短角：两节上外弧，比牛魔的角短一截（角根加粗，远看是明显的两只角）
	for i in range(2):
		var sx2: float = 1.0 if i == 0 else -1.0
		var base := Vector3(0.11 * s * sx2, 1.20 * s, 0.02 * s)
		var mid := Vector3(0.19 * s * sx2, 1.35 * s, -0.01 * s)
		var tip := Vector3(0.23 * s * sx2, 1.50 * s, -0.05 * s)
		_taper(root, ivory, base, mid, 0.078 * s, 0.055 * s)
		_taper(root, ivory, mid, tip, 0.055 * s, 0.0)

	# 右臂高举火球，左手前伸抓人
	var r_shoulder := Vector3(0.22 * s, 0.68 * s, 0.02 * s)
	var r_elbow := Vector3(0.38 * s, 0.88 * s, 0.06 * s)
	var r_wrist := Vector3(0.36 * s, 1.14 * s, 0.10 * s)
	_taper(root, skin, r_shoulder, r_elbow, 0.080 * s, 0.065 * s)
	_taper(root, skin, r_elbow, r_wrist, 0.065 * s, 0.050 * s)
	_ball(root, dark, Vector3(0.36 * s, 1.18 * s, 0.11 * s), 0.070 * s, 0.95)
	# 火球：橙色外焰 + 小亮芯 + 两撮上窜的火舌（别做成一整颗黄球）
	_ball(root, flame, Vector3(0.36 * s, 1.33 * s, 0.11 * s), 0.145 * s, 1.20)
	_ball(root, flame_hot, Vector3(0.36 * s, 1.35 * s, 0.11 * s), 0.078 * s, 1.05)
	_spike(root, flame, Vector3(0.36 * s, 1.43 * s, 0.11 * s),
		Vector3(0.40 * s, 1.63 * s, 0.10 * s), 0.085 * s)
	_spike(root, flame, Vector3(0.33 * s, 1.41 * s, 0.11 * s),
		Vector3(0.29 * s, 1.57 * s, 0.10 * s), 0.055 * s)

	var l_shoulder := Vector3(-0.22 * s, 0.66 * s, 0.02 * s)
	var l_elbow := Vector3(-0.40 * s, 0.58 * s, 0.05 * s)
	var l_wrist := Vector3(-0.50 * s, 0.50 * s, 0.12 * s)
	_taper(root, skin, l_shoulder, l_elbow, 0.080 * s, 0.065 * s)
	_taper(root, skin, l_elbow, l_wrist, 0.065 * s, 0.050 * s)
	_ball(root, dark, Vector3(-0.52 * s, 0.48 * s, 0.14 * s), 0.070 * s, 0.95)
	for j in range(3):
		var spread: float = float(j) - 1.0
		_spike(root, ivory, Vector3(-0.52 * s + spread * 0.045 * s, 0.48 * s, 0.19 * s),
			Vector3(-0.52 * s + spread * 0.055 * s, 0.44 * s, 0.31 * s), 0.016 * s)

	# 细腿 + 深色小脚爪
	for i in range(2):
		var sx3: float = 1.0 if i == 0 else -1.0
		_taper(root, dark, Vector3(0.13 * s * sx3, 0.34 * s, 0.0),
			Vector3(0.15 * s * sx3, 0.10 * s, 0.03 * s), 0.075 * s, 0.055 * s)
		_box(root, hoof, Vector3(0.15 * s * sx3, 0.05 * s, 0.09 * s),
			Vector3(0.17 * s, 0.10 * s, 0.22 * s))
		for j in range(2):
			var toe: float = (float(j) - 0.5) * 0.055 * s
			_spike(root, hoof, Vector3(0.15 * s * sx3 + toe, 0.05 * s, 0.19 * s),
				Vector3(0.15 * s * sx3 + toe, 0.02 * s, 0.28 * s), 0.018 * s)

	# 火焰尾巴：先垂下去再翘起，尾尖是一小团火
	_taper(root, skin, Vector3(0.0, 0.45 * s, -0.20 * s),
		Vector3(0.06 * s, 0.38 * s, -0.40 * s), 0.050 * s, 0.034 * s)
	_taper(root, skin, Vector3(0.06 * s, 0.38 * s, -0.40 * s),
		Vector3(0.16 * s, 0.50 * s, -0.52 * s), 0.034 * s, 0.020 * s)
	_ball(root, flame, Vector3(0.16 * s, 0.53 * s, -0.53 * s), 0.060 * s, 1.20)
	_ball(root, flame_hot, Vector3(0.16 * s, 0.54 * s, -0.53 * s), 0.034 * s, 1.10)

	return root


static func _make_mat(albedo: Color, roughness: float, emission: Color = Color.BLACK, energy: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.roughness = roughness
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
