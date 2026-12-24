extends RefCounted
class_name MagmaGolemModel
## 炎岩巨魔（第三张图「炎龙洞穴」的岩石重甲）的 3D 造型。
## 参照用户给的熔岩石人原画：灰色碎岩堆成的宽厚躯体、橙红熔岩裂缝、
## 头顶喷出的火冠、发光的黄眼、岩石巨拳与短粗腿。程序化几何拼成，
## 底面贴 y = 0，正面朝 +Z；主材质通过 meta("body_mat") 交给 Enemy 染色。

const ROCK := Color(0.27, 0.25, 0.24)
const ROCK_DARK := Color(0.15, 0.13, 0.12)
const ROCK_LIGHT := Color(0.40, 0.37, 0.35)
const LAVA := Color(1.0, 0.32, 0.02)
const LAVA_HOT := Color(1.0, 0.72, 0.12)
const MOUTH := Color(0.07, 0.05, 0.04)


static func build(s: float, body_mat: StandardMaterial3D = null) -> Node3D:
	var root := Node3D.new()
	root.name = "MagmaGolemBody"
	root.set_meta("body_mat", body_mat if body_mat != null else _make_mat(ROCK, 0.95))

	var rock: Material = root.get_meta("body_mat")
	var dark := _make_mat(ROCK_DARK, 0.98)
	var light := _make_mat(ROCK_LIGHT, 0.92)
	var lava := _make_mat(LAVA, 0.30, LAVA, 1.6)
	var hot := _make_mat(LAVA_HOT, 0.24, LAVA_HOT, 2.2)
	var mouth := _make_mat(MOUTH, 0.95)
	var eye := _make_mat(Color(0.15, 0.08, 0.0), 0.20, Color(1.0, 0.72, 0.05), 3.6)

	# 短粗腿：岩石腿柱 + 宽石脚，重心低、正面看像一座会走的石堆
	for i in range(2):
		var sx: float = 1.0 if i == 0 else -1.0
		_rock(root, dark, Vector3(0.24 * s * sx, 0.30 * s, 0.0), 0.17 * s, 0.95, 0.5 * sx)
		_taper(root, dark, Vector3(0.25 * s * sx, 0.30 * s, 0.0),
			Vector3(0.27 * s * sx, 0.10 * s, 0.03 * s), 0.14 * s, 0.12 * s)
		_box(root, dark, Vector3(0.27 * s * sx, 0.06 * s, 0.10 * s),
			Vector3(0.36 * s, 0.12 * s, 0.46 * s))
		# 脚背上的两块碎岩 + 脚趾
		_rock(root, rock, Vector3(0.27 * s * sx, 0.11 * s, 0.22 * s), 0.11 * s, 0.65, 0.8 * sx)
		for j in range(2):
			var toe: float = (float(j) - 0.5) * 0.10 * s
			_rock(root, light, Vector3(0.27 * s * sx + toe, 0.05 * s, 0.32 * s), 0.045 * s, 0.80, 0.0)

	# 腰腹 → 宽胸：一坨坨碎岩堆起来的躯干，块与块之间留出熔岩缝
	_rock(root, rock, Vector3(0.0, 0.44 * s, 0.02 * s), 0.37 * s, 0.82, 0.3)
	_rock(root, rock, Vector3(0.0, 0.64 * s, 0.02 * s), 0.46 * s, 0.92, 1.1)
	_rock(root, rock, Vector3(0.0, 0.88 * s, 0.0), 0.52 * s, 0.82, 0.2)
	# 胸腹前的碎岩凸起：打破「一个大球」的轮廓
	_rock(root, light, Vector3(0.26 * s, 0.74 * s, 0.30 * s), 0.16 * s, 0.85, 1.6)
	_rock(root, rock, Vector3(-0.30 * s, 0.80 * s, 0.26 * s), 0.18 * s, 0.80, 0.9)
	_rock(root, rock, Vector3(0.02 * s, 0.60 * s, 0.38 * s), 0.15 * s, 0.80, 2.2)

	# 头：直接嵌在胸口上方，低矮、宽大；下颌是一块前凸的碎岩
	_rock(root, rock, Vector3(0.0, 1.04 * s, 0.16 * s), 0.30 * s, 0.90, 0.4)
	_rock(root, dark, Vector3(0.0, 0.87 * s, 0.30 * s), 0.20 * s, 0.60, 1.2)
	# 大嘴：黑洞洞的裂口 + 上下两排岩石牙
	_box(root, mouth, Vector3(0.0, 0.955 * s, 0.455 * s), Vector3(0.34 * s, 0.13 * s, 0.05 * s))
	for i in range(5):
		var tx: float = (float(i) - 2.0) * 0.070 * s
		_spike(root, light, Vector3(tx, 1.005 * s, 0.470 * s),
			Vector3(tx + 0.01 * s, 0.965 * s, 0.480 * s), 0.024 * s)
	for i in range(4):
		var bx2: float = (float(i) - 1.5) * 0.075 * s
		_spike(root, light, Vector3(bx2, 0.905 * s, 0.465 * s),
			Vector3(bx2 - 0.01 * s, 0.948 * s, 0.478 * s), 0.021 * s)
	# 发光的黄眼 + 压低的眉骨
	for i in range(2):
		var sx2: float = 1.0 if i == 0 else -1.0
		_rock(root, dark, Vector3(0.135 * s * sx2, 1.10 * s, 0.408 * s), 0.085 * s, 0.88, 0.0)
		_ball(root, eye, Vector3(0.135 * s * sx2, 1.10 * s, 0.447 * s), 0.050 * s, 0.95)
		_rock(root, rock, Vector3(0.155 * s * sx2, 1.185 * s, 0.360 * s), 0.13 * s, 0.50, 0.0)

	# 头顶火冠：五簇大小不一的火舌，中间最高（base_x, tip_x, base_y, tip_y, z, r）
	var crest := [
		[-0.220, -0.265, 1.22, 1.34, 0.10, 0.055],
		[-0.110, -0.135, 1.24, 1.42, 0.08, 0.070],
		[0.000, 0.000, 1.25, 1.50, 0.06, 0.080],
		[0.110, 0.135, 1.24, 1.41, 0.08, 0.065],
		[0.220, 0.265, 1.22, 1.33, 0.10, 0.050],
	]
	for c in crest:
		var bx: float = float(c[0]) * s
		var tx: float = float(c[1]) * s
		var by: float = float(c[2]) * s
		var ty: float = float(c[3]) * s
		var bz: float = float(c[4]) * s
		var cr: float = float(c[5]) * s
		_taper(root, lava, Vector3(bx, by, bz), Vector3(tx, ty, bz), cr, 0.0)
		# 火冠根部的亮芯
		_spike(root, hot, Vector3(bx, by, bz),
			Vector3((bx + tx) * 0.5, by + (ty - by) * 0.62, bz), cr * 0.55)

	# 肩甲 + 岩臂 + 巨拳：肩比头高，拳背几乎贴地
	for i in range(2):
		var sx3: float = 1.0 if i == 0 else -1.0
		var shoulder := Vector3(0.62 * s * sx3, 0.96 * s, 0.02 * s)
		var elbow := Vector3(0.86 * s * sx3, 0.66 * s, 0.10 * s)
		var wrist := Vector3(0.92 * s * sx3, 0.40 * s, 0.16 * s)
		var fist := Vector3(0.94 * s * sx3, 0.29 * s, 0.20 * s)
		_rock(root, rock, shoulder, 0.32 * s, 0.90, 0.7 * sx3)
		# 肩上的岩刺
		_spike(root, rock, shoulder + Vector3(0.10 * s * sx3, 0.16 * s, -0.02 * s),
			shoulder + Vector3(0.26 * s * sx3, 0.38 * s, -0.06 * s), 0.085 * s)
		_spike(root, dark, shoulder + Vector3(-0.04 * s * sx3, 0.18 * s, 0.10 * s),
			shoulder + Vector3(0.02 * s * sx3, 0.36 * s, 0.20 * s), 0.060 * s)
		# 上臂 / 前臂：用几块岩石串起来，不做光滑圆柱
		_rock(root, rock, shoulder.lerp(elbow, 0.45), 0.22 * s, 0.90, 1.3 * sx3)
		_rock(root, rock, elbow, 0.20 * s, 0.88, 0.2 * sx3)
		_rock(root, dark, elbow.lerp(wrist, 0.55), 0.17 * s, 0.86, 2.0 * sx3)
		_taper(root, dark, shoulder, wrist, 0.13 * s, 0.10 * s)
		_rock(root, rock, fist, 0.30 * s, 0.92, 0.9 * sx3)
		# 拳背的三块碎岩 + 熔岩缝
		for j in range(3):
			var spread: float = float(j) - 1.0
			_rock(root, light, fist + Vector3(spread * 0.11 * s, 0.10 * s, 0.18 * s),
				0.075 * s, 0.80, 0.4 * float(j))
		_box(root, hot, fist + Vector3(0.0, 0.02 * s, 0.310 * s),
			Vector3(0.20 * s, 0.030 * s, 0.020 * s), 0.30 * sx3)

	# 熔岩裂缝：胸口、腰侧、腿根、肩甲各来一条，远看是「石头里烧着」
	_box(root, hot, Vector3(0.0, 0.80 * s, 0.545 * s),
		Vector3(0.045 * s, 0.18 * s, 0.020 * s), 0.16)
	_box(root, lava, Vector3(-0.30 * s, 0.70 * s, 0.385 * s),
		Vector3(0.030 * s, 0.22 * s, 0.020 * s), 0.38)
	_box(root, hot, Vector3(0.34 * s, 0.56 * s, 0.345 * s),
		Vector3(0.026 * s, 0.16 * s, 0.020 * s), -0.30)
	_box(root, hot, Vector3(0.62 * s, 1.06 * s, 0.345 * s),
		Vector3(0.18 * s, 0.028 * s, 0.020 * s), 0.40)
	_box(root, hot, Vector3(-0.62 * s, 1.06 * s, 0.345 * s),
		Vector3(0.18 * s, 0.028 * s, 0.020 * s), -0.40)
	_box(root, lava, Vector3(0.25 * s, 0.22 * s, 0.15 * s),
		Vector3(0.024 * s, 0.14 * s, 0.020 * s), 0.12)
	_box(root, lava, Vector3(-0.25 * s, 0.22 * s, 0.15 * s),
		Vector3(0.024 * s, 0.14 * s, 0.020 * s), -0.12)
	# 石缝里的亮芯：腰腹之间一条横缝
	_box(root, hot, Vector3(0.0, 0.505 * s, 0.415 * s),
		Vector3(0.44 * s, 0.026 * s, 0.020 * s), 0.0)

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


## 低分段球体 = 带棱角的岩石块；spin 绕 Y 轴转一下，避免每块石头朝向都一样。
static func _rock(parent: Node3D, mat: Material, pos: Vector3, radius: float, squash: float, spin: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0 * squash
	sm.radial_segments = 8
	sm.rings = 4
	mi.mesh = sm
	mi.material_override = mat
	mi.position = pos
	mi.rotation.y = spin
	parent.add_child(mi)
	return mi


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
