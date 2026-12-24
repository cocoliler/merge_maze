extends RefCounted
class_name HellDemonModel
## 熔岩恶魔（第三张图「炎龙洞穴」的专属精英怪）的 3D 造型。
## 参照用户给的炎角牛魔原画：橙红壮硕躯体、白色巨角、金黄肩甲与护腕、
## 发光的黄眼、深色蹄子；仍然用程序化几何拼，底面贴在 y = 0，正面朝 +Z。
## 主躯干材质通过 meta("body_mat") 交给 Enemy，用于减速 / 中毒 / 受击染色。

const BODY := Color(0.84, 0.27, 0.05)
const BODY_DARK := Color(0.47, 0.11, 0.02)
const BODY_LIGHT := Color(1.0, 0.53, 0.10)
const GOLD := Color(1.0, 0.72, 0.12)
const IVORY := Color(0.95, 0.92, 0.84)
const HOOF := Color(0.20, 0.15, 0.14)
const MOUTH := Color(0.24, 0.05, 0.02)
const HOT := Color(1.0, 0.34, 0.02)


static func build(s: float, body_mat: StandardMaterial3D = null) -> Node3D:
	var root := Node3D.new()
	root.name = "HellDemonBody"
	root.set_meta("body_mat", body_mat if body_mat != null else _make_mat(BODY, 0.68))

	var skin: Material = root.get_meta("body_mat")
	var dark := _make_mat(BODY_DARK, 0.80)
	var light := _make_mat(BODY_LIGHT, 0.56, Color(0.45, 0.10, 0.0), 0.18)
	var gold := _make_mat(GOLD, 0.30, Color(0.9, 0.42, 0.04), 0.40)
	var ivory := _make_mat(IVORY, 0.40)
	var hoof := _make_mat(HOOF, 0.92)
	var mouth := _make_mat(MOUTH, 0.86)
	var hot := _make_mat(HOT, 0.35, HOT, 1.8)
	var eye := _make_mat(Color(0.14, 0.07, 0.0), 0.22, Color(1.0, 0.80, 0.05), 4.6)

	# 腰腹 → 宽胸：上宽下窄的橙红躯干，胸口两块亮面胸肌
	_ball(root, dark, Vector3(0.0, 0.44 * s, 0.02 * s), 0.34 * s, 0.82)
	_ball(root, skin, Vector3(0.0, 0.70 * s, 0.0), 0.46 * s, 0.92)
	_ball(root, skin, Vector3(0.0, 0.95 * s, 0.0), 0.52 * s, 0.95)
	for i in range(2):
		var sx: float = 1.0 if i == 0 else -1.0
		_ball(root, light, Vector3(0.21 * s * sx, 1.02 * s, 0.32 * s), 0.22 * s, 0.70)
	# 腹肌横缝：三道压深的短槽，正面看不是一整块圆肚子
	for i in range(3):
		_box(root, dark, Vector3(0.0, (0.56 + 0.10 * float(i)) * s, 0.435 * s),
			Vector3(0.30 * s - 0.03 * float(i) * s, 0.026 * s, 0.020 * s))
	# 胸口两道熔岩缝：把「橙红皮肤」和「熔岩」的主题连起来
	_box(root, hot, Vector3(-0.11 * s, 0.72 * s, 0.455 * s),
		Vector3(0.030 * s, 0.22 * s, 0.020 * s), 0.26)
	_box(root, hot, Vector3(0.15 * s, 0.64 * s, 0.445 * s),
		Vector3(0.026 * s, 0.16 * s, 0.020 * s), -0.32)

	# 短脖子：头直接陷进肩膀之间，不做出细长脖颈
	_ball(root, dark, Vector3(0.0, 1.22 * s, 0.06 * s), 0.21 * s, 0.82)
	# 头骨 + 宽吻部 + 压深的下颌
	_ball(root, skin, Vector3(0.0, 1.40 * s, 0.16 * s), 0.30 * s, 0.95)
	_box(root, skin, Vector3(0.0, 1.31 * s, 0.42 * s), Vector3(0.36 * s, 0.23 * s, 0.26 * s))
	_box(root, dark, Vector3(0.0, 1.19 * s, 0.44 * s), Vector3(0.30 * s, 0.055 * s, 0.22 * s))
	# 鼻梁、鼻孔
	_box(root, light, Vector3(0.0, 1.41 * s, 0.47 * s), Vector3(0.15 * s, 0.07 * s, 0.16 * s))
	for i in range(2):
		var nx: float = 0.072 * s if i == 0 else -0.072 * s
		_box(root, mouth, Vector3(nx, 1.355 * s, 0.536 * s), Vector3(0.045 * s, 0.035 * s, 0.020 * s))
	# 咧嘴：一条暗缝 + 下排四颗象牙色小牙
	_box(root, mouth, Vector3(0.0, 1.225 * s, 0.536 * s), Vector3(0.26 * s, 0.028 * s, 0.020 * s))
	for i in range(4):
		var tx: float = (float(i) - 1.5) * 0.062 * s
		_spike(root, ivory, Vector3(tx, 1.215 * s, 0.532 * s),
			Vector3(tx, 1.255 * s, 0.545 * s), 0.016 * s)

	# 深眼窝 + 发光的黄眼 + 内压的眉骨：正面一眼能认出「瞪着人的牛脸」
	for i in range(2):
		var sx2: float = 1.0 if i == 0 else -1.0
		_ball(root, dark, Vector3(0.145 * s * sx2, 1.445 * s, 0.375 * s), 0.085 * s, 0.85)
		_ball(root, eye, Vector3(0.145 * s * sx2, 1.445 * s, 0.420 * s), 0.048 * s, 0.95)
		_box(root, skin, Vector3(0.155 * s * sx2, 1.510 * s, 0.375 * s),
			Vector3(0.19 * s, 0.055 * s, 0.10 * s), -0.26 * sx2)
		# 耳：向两侧平伸的小尖耳
		_spike(root, dark, Vector3(0.28 * s * sx2, 1.40 * s, 0.10 * s),
			Vector3(0.46 * s * sx2, 1.44 * s, 0.02 * s), 0.055 * s)
		# 颊侧的黄金獠牙板
		_spike(root, gold, Vector3(0.24 * s * sx2, 1.28 * s, 0.36 * s),
			Vector3(0.36 * s * sx2, 1.22 * s, 0.46 * s), 0.050 * s)

	# 白色巨角：两节向上外弧，角尖收细
	for i in range(2):
		var sx3: float = 1.0 if i == 0 else -1.0
		var base := Vector3(0.19 * s * sx3, 1.55 * s, 0.11 * s)
		var mid := Vector3(0.37 * s * sx3, 1.67 * s, 0.05 * s)
		var tip := Vector3(0.41 * s * sx3, 1.94 * s, -0.05 * s)
		_taper(root, ivory, base, mid, 0.095 * s, 0.070 * s)
		_taper(root, ivory, mid, tip, 0.070 * s, 0.0)
		# 角的根环：一圈金箍压住角座
		_taper(root, gold, base + Vector3(0.0, -0.01 * s, 0.0),
			base + Vector3(0.06 * s * sx3, 0.03 * s, -0.01 * s), 0.105 * s, 0.090 * s)

	# 肩甲 + 上臂 + 前臂 + 巨拳：肩膀比头还宽，正面看像两座金顶小山
	for i in range(2):
		var sx4: float = 1.0 if i == 0 else -1.0
		var shoulder := Vector3(0.50 * s * sx4, 1.00 * s, 0.0)
		var elbow := Vector3(0.74 * s * sx4, 0.68 * s, 0.10 * s)
		var wrist := Vector3(0.82 * s * sx4, 0.45 * s, 0.16 * s)
		var fist := Vector3(0.84 * s * sx4, 0.31 * s, 0.20 * s)
		_ball(root, skin, shoulder, 0.28 * s, 0.92)
		# 金色肩甲：半球壳 + 三根上翘的尖刺
		_ball(root, gold, shoulder + Vector3(0.04 * s * sx4, 0.14 * s, 0.0), 0.25 * s, 0.56)
		_spike(root, gold, shoulder + Vector3(0.10 * s * sx4, 0.18 * s, 0.06 * s),
			shoulder + Vector3(0.30 * s * sx4, 0.40 * s, 0.04 * s), 0.070 * s)
		_spike(root, gold, shoulder + Vector3(0.17 * s * sx4, 0.14 * s, -0.03 * s),
			shoulder + Vector3(0.40 * s * sx4, 0.28 * s, -0.10 * s), 0.060 * s)
		_spike(root, gold, shoulder + Vector3(0.02 * s * sx4, 0.20 * s, 0.13 * s),
			shoulder + Vector3(0.10 * s * sx4, 0.38 * s, 0.24 * s), 0.050 * s)

		_taper(root, skin, shoulder, elbow, 0.205 * s, 0.170 * s)
		_taper(root, skin, elbow, wrist, 0.170 * s, 0.150 * s)
		# 小臂上的熔岩纹
		_box(root, hot, elbow + Vector3(0.06 * s * sx4, -0.02 * s, 0.150 * s),
			Vector3(0.025 * s, 0.14 * s, 0.020 * s), -0.40 * sx4)
		# 金色护腕 + 巨拳
		_taper(root, gold, wrist + Vector3(0.0, 0.05 * s, 0.0),
			wrist + Vector3(0.0, -0.05 * s, 0.0), 0.175 * s, 0.165 * s)
		_ball(root, skin, fist, 0.24 * s, 0.95)
		# 拳背三根金刺：朝前上方翘，像拳套上的棘
		for j in range(3):
			var spread: float = float(j) - 1.0
			var kb := fist + Vector3(spread * 0.085 * s, 0.04 * s, 0.16 * s)
			var kt := kb + Vector3(spread * 0.045 * s, 0.10 * s, 0.18 * s)
			_spike(root, gold, kb, kt, 0.042 * s)

	# 短腿 + 深色蹄：腿只占身高的两成，重心全压在上半身
	for i in range(2):
		var sx5: float = 1.0 if i == 0 else -1.0
		var hip := Vector3(0.24 * s * sx5, 0.42 * s, 0.0)
		var ankle := Vector3(0.27 * s * sx5, 0.14 * s, 0.05 * s)
		_taper(root, dark, hip, ankle, 0.160 * s, 0.125 * s)
		_box(root, hoof, Vector3(0.27 * s * sx5, 0.075 * s, 0.13 * s),
			Vector3(0.26 * s, 0.15 * s, 0.34 * s))
		# 分趾缝
		_box(root, dark, Vector3(0.27 * s * sx5, 0.075 * s, 0.302 * s),
			Vector3(0.020 * s, 0.11 * s, 0.012 * s))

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
