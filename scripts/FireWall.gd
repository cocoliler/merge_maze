extends Node3D
class_name FireWall
## 火翼蝠魔点起的火墙：沿道路一侧铺开的一道火幕。
## 判定上只做一件事 —— 挡在它后面（被点着的那一侧）的炮塔无法开火。
## 火墙长度按「格」给：默认 3 格 = 6 世界单位，正好罩住三个相邻塔位。

const FLAME := Color(1.0, 0.36, 0.02)
const HOT := Color(1.0, 0.78, 0.14)
const EMBER := Color(0.70, 0.11, 0.02)
const SCORCH := Color(0.09, 0.05, 0.035)

var along := Vector3.FORWARD     # 沿道路的方向（火墙的长边）
var side := Vector3.RIGHT        # 被挡住的一侧（法线）
var center := Vector3.ZERO
var half_len := 3.0
var life := 6.0

var _t := 0.0
var _flames: Array[MeshInstance3D] = []


func setup(c: Vector3, along_dir: Vector3, side_dir: Vector3, length: float, duration: float) -> void:
	center = c
	along = along_dir.normalized()
	side = side_dir.normalized()
	half_len = length * 0.5
	life = duration
	global_position = c
	rotation.y = atan2(along.x, along.z)
	add_to_group("fire_walls")
	_build(length)


## 这座塔是否被火墙挡住：既要站在被点着的那一侧，又要落在火墙的长度范围内。
func blocks_tower(p: Vector3) -> bool:
	var rel := Vector3(p.x - center.x, 0.0, p.z - center.z)
	if absf(rel.dot(along)) > half_len:
		return false
	return rel.dot(side) > 0.10


func _process(delta: float) -> void:
	_t += delta
	life -= delta
	# 跳动：整道火幕从地面往上轻微伸缩，火根不会离地
	var k := 1.0 + sin(_t * 11.0) * 0.04 + sin(_t * 23.0) * 0.02
	scale = Vector3(1.0, k, 1.0)
	if life <= 0.0:
		queue_free()


func _build(length: float) -> void:
	var dark := _mat(SCORCH, 1.0)
	# 火舌别调太亮：自发光一高，橙色会被色调映射冲成一片亮黄，看起来像一排黄锥子
	var flame := _mat(FLAME, 0.34, FLAME, 1.15)
	var hot := _mat(HOT, 0.28, HOT, 1.70)
	var ember := _mat(EMBER, 0.55, Color(0.90, 0.16, 0.02), 0.60)
	var glow := _mat(Color(1.0, 0.38, 0.05, 0.10), 0.30, Color(1.0, 0.34, 0.03), 0.90, true)

	# 地面上的烧焦带：路面比地块顶面高 ROAD_Y(0.06)，压太低会被路面盖住
	_box(dark, Vector3(0.0, 0.09, 0.0), Vector3(0.95, 0.03, length))

	# 贴地的一层半透明火光：只补火舌根部的缝，不做整面「火幕板」（矩形边缘太出戏）
	_box(glow, Vector3(0.0, 0.45, 0.0), Vector3(0.10, 0.85, length))

	# 一排高低错落、朝同一侧偏的火舌 + 一层更深色的后排，别像一排整齐的锥子
	var count := 11
	var step := length / float(count)
	for i in range(count):
		var z: float = -length * 0.5 + (float(i) + 0.5) * step
		var jx: float = sin(float(i) * 2.3) * 0.14
		var h: float = 1.20 + 1.00 * absf(sin(float(i) * 1.7 + 0.6))
		var lean: float = 0.14 + sin(float(i) * 1.31 + 0.4) * 0.12
		var base := Vector3(jx, 0.05, z)
		var knee := Vector3(jx * 0.7 + lean * 0.45, h * 0.58, z)
		var top := Vector3(jx * 0.35 + lean, h, z)
		# 三段渐变：暗红根部 → 橙色主体 → 亮黄尖端。单色锥子俯视下会糊成一片塑料挡板。
		_taper(ember, base, knee, 0.28, 0.155)
		_taper(flame, knee, top, 0.16, 0.0)
		# 内芯：短一截的亮黄火舌，从根部蹿到七成高
		_taper(hot, Vector3(jx, 0.12, z), Vector3(jx * 0.5 + lean * 0.40, h * 0.70, z), 0.095, 0.0)
		# 后排：错开半格、更矮更暗，火幕才有厚度
		var z2: float = z + step * 0.45
		if z2 > length * 0.5:
			z2 -= length
		_taper(ember, Vector3(jx * 0.5, 0.04, z2), Vector3(jx * 0.5 + lean * 0.7, h * 0.70, z2), 0.22, 0.0)


func _mat(albedo: Color, roughness: float, emission: Color = Color.BLACK,
		energy: float = 0.0, transparent: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.roughness = roughness
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if transparent:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if energy > 0.0:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = energy
	return m


func _box(mat: Material, pos: Vector3, size: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	return mi


func _taper(mat: Material, a: Vector3, b: Vector3, r1: float, r2: float) -> void:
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
	add_child(mi)
