extends RefCounted
class_name CloakModel
## 隐身怪「幕行者」的 3D 造型：和其他敌人一样用程序化几何拼成，底面贴 y = 0，正面朝 +Z。
## 造型：深紫灰兜帽斗篷 + 无脸暗影面罩 + 一双青蓝发光眼 + 银边披肩 + 弯匕首 + 飘散的影子下摆。
## 主材质通过 meta("body_mat") 交给 Enemy（隐身时改 alpha）；
## 其余辅助材质列在 meta("cloak_mats")，一起随隐身状态淡出。

const CLOAK := Color(0.34, 0.31, 0.50)
const CLOAK_DARK := Color(0.14, 0.13, 0.24)
const CLOAK_LIGHT := Color(0.48, 0.45, 0.66)
const MASK := Color(0.08, 0.08, 0.15)
const TRIM := Color(0.68, 0.74, 0.88)
const EYE := Color(0.42, 0.92, 1.0)
const BLADE := Color(0.80, 0.88, 0.98)
const HILT := Color(0.32, 0.25, 0.20)


static func build(s: float, body_mat: StandardMaterial3D = null) -> Node3D:
	var root := Node3D.new()
	root.name = "CloakBody"
	var cloak := body_mat if body_mat != null else _make_mat(CLOAK, 0.78)
	cloak.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	root.set_meta("body_mat", cloak)

	var dark := _make_mat(CLOAK_DARK, 0.88)
	var light := _make_mat(CLOAK_LIGHT, 0.72)
	var mask := _make_mat(MASK, 0.92)
	var trim := _make_mat(TRIM, 0.38, TRIM, 0.18)
	var eye := _make_mat(EYE, 0.18, EYE, 3.2)
	var blade := _make_mat(BLADE, 0.24, EYE, 0.35)
	var hilt := _make_mat(HILT, 0.80)
	# 隐身时这些材质也要跟着一起淡出，否则眼睛和匕首会悬空留在原地
	root.set_meta("cloak_mats", [dark, light, mask, trim, eye, blade, hilt])

	# 斗篷主体：上窄下宽的锥筒，下摆压出几道尖角，跑起来像一团影子
	_taper(root, cloak, Vector3(0.0, 0.92 * s, 0.0), Vector3(0.0, 0.14 * s, 0.0),
		0.22 * s, 0.34 * s)
	_ball(root, cloak, Vector3(0.0, 0.62 * s, -0.02 * s), 0.27 * s, 1.05)
	for i in range(5):
		var a := TAU * float(i) / 5.0
		var px: float = sin(a) * 0.29 * s
		var pz: float = cos(a) * 0.29 * s
		_spike(root, dark, Vector3(px, 0.28 * s, pz),
			Vector3(px * 1.28, 0.04 * s, pz * 1.28), 0.095 * s)

	# 腰带 + 银扣
	var belt := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.25 * s
	bm.bottom_radius = 0.26 * s
	bm.height = 0.065 * s
	bm.radial_segments = 10
	belt.mesh = bm
	belt.material_override = dark
	belt.position = Vector3(0.0, 0.46 * s, 0.0)
	root.add_child(belt)
	_box(root, trim, Vector3(0.0, 0.46 * s, 0.255 * s), Vector3(0.10 * s, 0.085 * s, 0.035 * s))

	# 兜帽：尖顶往后压，前面留出一张深不见底的无脸面罩
	_ball(root, cloak, Vector3(0.0, 1.05 * s, -0.02 * s), 0.24 * s, 1.12)
	_spike(root, cloak, Vector3(0.0, 1.18 * s, -0.06 * s),
		Vector3(0.0, 1.40 * s, -0.18 * s), 0.19 * s)
	_ball(root, mask, Vector3(0.0, 1.02 * s, 0.13 * s), 0.17 * s, 1.05)
	# 兜帽两侧的银色包边
	for i in range(2):
		var sx: float = 1.0 if i == 0 else -1.0
		_taper(root, trim, Vector3(0.16 * s * sx, 0.92 * s, 0.16 * s),
			Vector3(0.12 * s * sx, 1.22 * s, 0.08 * s), 0.026 * s, 0.016 * s)

	# 青蓝色发光眼缝（隐身时靠这双眼给玩家一点「有东西经过」的提示）
	for i in range(2):
		var sx2: float = 1.0 if i == 0 else -1.0
		_box(root, eye, Vector3(0.062 * s * sx2, 1.045 * s, 0.278 * s),
			Vector3(0.070 * s, 0.026 * s, 0.020 * s), -0.18 * sx2)

	# 肩披与护肩：一层浅紫灰短披，肩头各压一块银边护片
	_taper(root, light, Vector3(0.0, 0.94 * s, 0.0), Vector3(0.0, 0.72 * s, 0.0),
		0.28 * s, 0.36 * s)
	for i in range(2):
		var sx3: float = 1.0 if i == 0 else -1.0
		_ball(root, light, Vector3(0.27 * s * sx3, 0.86 * s, 0.0), 0.105 * s, 0.85)
		_box(root, trim, Vector3(0.27 * s * sx3, 0.88 * s, 0.05 * s),
			Vector3(0.12 * s, 0.030 * s, 0.16 * s), 0.22 * sx3)

	# 右臂反握弯匕首，左臂自然垂下
	var r_shoulder := Vector3(0.25 * s, 0.80 * s, 0.02 * s)
	var r_elbow := Vector3(0.40 * s, 0.66 * s, 0.10 * s)
	var r_wrist := Vector3(0.36 * s, 0.50 * s, 0.22 * s)
	_taper(root, cloak, r_shoulder, r_elbow, 0.078 * s, 0.062 * s)
	_taper(root, cloak, r_elbow, r_wrist, 0.062 * s, 0.048 * s)
	_ball(root, mask, r_wrist, 0.055 * s, 0.95)
	_box(root, hilt, r_wrist + Vector3(0.0, -0.045 * s, 0.04 * s),
		Vector3(0.045 * s, 0.14 * s, 0.045 * s), 0.40)
	_spike(root, blade, r_wrist + Vector3(0.0, -0.11 * s, 0.06 * s),
		r_wrist + Vector3(0.08 * s, -0.30 * s, 0.22 * s), 0.045 * s)

	var l_shoulder := Vector3(-0.25 * s, 0.80 * s, 0.02 * s)
	var l_elbow := Vector3(-0.38 * s, 0.64 * s, 0.02 * s)
	var l_wrist := Vector3(-0.34 * s, 0.44 * s, 0.10 * s)
	_taper(root, cloak, l_shoulder, l_elbow, 0.078 * s, 0.062 * s)
	_taper(root, cloak, l_elbow, l_wrist, 0.062 * s, 0.048 * s)
	_ball(root, mask, l_wrist, 0.055 * s, 0.95)

	# 两条细腿 + 深色短靴（下摆会半遮住，跑动时还能看出在走）
	for i in range(2):
		var sx4: float = 1.0 if i == 0 else -1.0
		_taper(root, dark, Vector3(0.12 * s * sx4, 0.30 * s, 0.0),
			Vector3(0.13 * s * sx4, 0.09 * s, 0.02 * s), 0.068 * s, 0.052 * s)
		_box(root, mask, Vector3(0.13 * s * sx4, 0.05 * s, 0.07 * s),
			Vector3(0.14 * s, 0.09 * s, 0.20 * s))

	return root


static func _make_mat(albedo: Color, roughness: float, emission: Color = Color.BLACK, energy: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.roughness = roughness
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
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
	sm.radial_segments = 10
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
	cm.radial_segments = 8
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


static func _spike(parent: Node3D, mat: Material, a: Vector3, b: Vector3, radius: float) -> void:
	_taper(parent, mat, a, b, radius, 0.0)
