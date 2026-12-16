extends Node3D
class_name LavaScar
## 被熔心喷发吞掉的塔位：石台被岩浆从底下顶开，留下一个**永久**的岩浆口。
## 这一格在 GameGrid 里已经被 seal_slot() 封死（不能再建塔），这里只负责「一直在冒泡」的表现：
## 一池高过台面的岩浆 + 冷却的暗壳边 + 几块浮在池边的碎岩 + 循环上浮的亮泡。
## 相对坐标：position 用的是格子地面（SURFACE_Y），局部 y = 0 就是地面。

const HOT := Color(1.0, 0.74, 0.16)
const CRUST := Color(0.30, 0.10, 0.05)

## 池面高度（相对地面）。火山图的石台顶面在 0.07 左右，池面必须高过去，
## 不然石台的碎石面会从岩浆里露出来，「塔位被吞掉」就变成了「塔位在冒泉」。
const POOL_TOP := 0.10

var _t := 0.0
var _pool_mat: StandardMaterial3D
var _bubbles: Array = []


func setup(cell_pos: Vector3) -> void:
	global_position = cell_pos
	_build()


func _process(delta: float) -> void:
	_t += delta
	# 余温呼吸：熔岩口一直在缓慢明暗，静止不动会像一块橙色贴片
	if _pool_mat != null:
		_pool_mat.emission_energy_multiplier = 0.9 + sin(_t * 1.6) * 0.12
	for b in _bubbles:
		var n: MeshInstance3D = b["n"]
		if n == null or not is_instance_valid(n):
			continue
		var k: float = fmod(_t * float(b["rate"]) + float(b["phase"]), 1.0)
		var s: float = sin(k * PI) * float(b["size"])
		n.position.y = POOL_TOP - 0.01 + k * 0.30
		n.scale = Vector3(maxf(s, 0.001), maxf(s, 0.001) * 0.75, maxf(s, 0.001))


func _build() -> void:
	# 池面：一截矮而略外扩的圆柱，顶面压在石台上方一点点，把原来的台面整块淹掉
	var pool := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.84
	cm.bottom_radius = 0.95
	cm.height = 0.18
	cm.radial_segments = 20
	pool.mesh = cm
	_pool_mat = StandardMaterial3D.new()
	# 底色是暗橙的岩浆，自发光只给一点点：给满了会在色调映射后变成一块死的纯黄
	# 圆片（远看像地上贴了张黄纸），得靠暗壳斑 / 暗壳边去分出层次
	_pool_mat.albedo_color = Color(0.92, 0.26, 0.02)
	_pool_mat.roughness = 0.5
	_pool_mat.emission_enabled = true
	_pool_mat.emission = Color(1.0, 0.42, 0.05)
	_pool_mat.emission_energy_multiplier = 0.9
	pool.material_override = _pool_mat
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pool.position = Vector3(0.0, POOL_TOP - 0.09, 0.0)
	# 压扁一点再歪一点：正圆的一池岩浆从斜俯视角看就是个「靶子」
	var squash := randf_range(0.86, 0.97)
	pool.scale = Vector3(1.0, 1.0, squash)
	add_child(pool)

	# 暗壳边：池沿一圈冷下来的黑褐色壳，让亮的池面有「被烧穿的石台」这个边界
	var rim := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.84
	tm.outer_radius = 0.99
	tm.rings = 24
	tm.ring_segments = 6
	rim.mesh = tm
	var rim_mat := StandardMaterial3D.new()
	rim_mat.albedo_color = CRUST
	rim_mat.roughness = 1.0
	rim.material_override = rim_mat
	rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rim.position = Vector3(0.0, POOL_TOP + 0.008, 0.0)
	rim.scale = Vector3(1.0, 0.5, squash)
	add_child(rim)

	# 池面上的冷却暗壳：两小块贴着液面的硬壳，把整片亮的池面切开
	for i in range(2):
		var ang := randf() * TAU
		var rr := randf_range(0.16, 0.40)
		var patch := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		var pr := randf_range(0.13, 0.22)
		pm.top_radius = pr
		pm.bottom_radius = pr * 1.05
		pm.height = 0.014
		pm.radial_segments = 9
		patch.mesh = pm
		patch.material_override = rim_mat
		patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		patch.position = Vector3(cos(ang) * rr, POOL_TOP - 0.002, sin(ang) * rr * squash)
		patch.scale = Vector3(1.0, 1.0, randf_range(0.6, 1.1))
		patch.rotation.y = ang + randf_range(-0.5, 0.5)
		add_child(patch)

	# 池边碎岩：几块被顶开的石台残渣半沉在池沿
	var hot_mat := _hot_material()
	for i in range(5):
		var ang := TAU * float(i) / 5.0 + randf_range(-0.3, 0.3)
		var rr := randf_range(0.62, 0.80)
		var rock := MeshInstance3D.new()
		var bm := BoxMesh.new()
		var sz := randf_range(0.14, 0.24)
		bm.size = Vector3(sz, sz * 0.55, sz * randf_range(0.8, 1.3))
		rock.mesh = bm
		rock.material_override = rim_mat
		rock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rock.position = Vector3(cos(ang) * rr, POOL_TOP - 0.01, sin(ang) * rr)
		rock.rotation.y = ang + randf_range(-0.6, 0.6)
		add_child(rock)

	# 亮泡：4 颗循环上浮，破在池面上方一点
	for i in range(4):
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		var r := randf_range(0.07, 0.12)
		sm.radius = r
		sm.height = r * 1.8
		sm.radial_segments = 8
		sm.rings = 4
		mi.mesh = sm
		mi.material_override = hot_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var r2 := randf_range(0.0, 0.48)
		var a2 := randf() * TAU
		mi.position = Vector3(cos(a2) * r2, POOL_TOP, sin(a2) * r2)
		mi.scale = Vector3(0.001, 0.001, 0.001)
		add_child(mi)
		_bubbles.append({
			"n": mi,
			"phase": randf(),
			"rate": randf_range(0.34, 0.62),
			"size": randf_range(0.9, 1.4),
		})


func _hot_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = HOT
	m.roughness = 0.3
	m.emission_enabled = true
	m.emission = HOT
	m.emission_energy_multiplier = 2.2
	return m
