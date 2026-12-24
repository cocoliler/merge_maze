extends Node3D
class_name LavaBlob
## 熔心之主二阶段掷出的「岩浆团」：先在首领掌中成形（抓取阶段挂在手节点上跟着手走），
## 脱手后沿抛物线飞向红圈预警的塔，落地调用 Main.destroy_tower_by_lava() 把塔吞掉。
##
## 造型全程序化：发光熔岩球 + 几块半埋的黑褐结壳 + 表面亮黄熔芯斑点，飞行中翻滚、拖火星。
## 首领倒下时由 Enemy 调 cancel() 让还在手里 / 半空中的岩浆团散成火星消失（不再毁塔）。

const FIRE := Color(1.0, 0.44, 0.10)
const HOT := Color(1.0, 0.78, 0.28)
const TRAIL_INTERVAL := 0.055

var _target = null
var _main: Node = null
var _fx_parent: Node = null
var _cancelled := false
var _arrived := false
var _flying := false
var _built := false
var _t := 0.0
var _age := 0.0
var _duration := 0.8
var _arc := 3.0
var _start := Vector3.ZERO
var _end := Vector3.ZERO
var _spin := Vector3.ZERO
var _trail_t := 0.0
var _visual: Node3D
var _core_mat: StandardMaterial3D
var _crust_mat: StandardMaterial3D
var _hot_mat: StandardMaterial3D


func is_active() -> bool:
	return not _arrived and not _cancelled


## 在掌中成形：挂到手节点上，局部坐标 local_pos，半径 radius（随即由小放大弹出）。
func hold_on(hand: Node3D, local_pos: Vector3, radius: float, fx_parent: Node = null) -> void:
	_fx_parent = fx_parent if fx_parent != null else get_parent()
	prepare(radius)
	if get_parent() != hand:
		reparent(hand, false)
	position = local_pos
	rotation = Vector3.ZERO
	scale = Vector3.ONE * 0.25
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var fx = _fx_parent
	if fx != null and is_instance_valid(fx):
		var bp := global_position
		Fx.ring(fx, Vector3(bp.x, maxf(bp.y - radius * 0.9, 0.0), bp.z), Color(1.0, 0.45, 0.12), radius * 1.25, 0.38)
		Fx.flash(fx, bp, Color(1.0, 0.55, 0.16), radius * 0.65, 0.25)
		Fx.sparks(fx, bp, Vector3.UP, Color(1.0, 0.78, 0.28), 4, 1.2, 2.2, 0.15, 0.28)


## 没有模型时的回退：直接在指定世界位置成形并弹出
func appear_at(world_pos: Vector3, radius: float, fx_parent: Node = null) -> void:
	_fx_parent = fx_parent if fx_parent != null else get_parent()
	prepare(radius)
	global_position = world_pos
	scale = Vector3.ONE * 0.25
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var fx = _fx_parent
	if fx != null and is_instance_valid(fx):
		Fx.flash(fx, world_pos, Color(1.0, 0.55, 0.16), radius * 0.65, 0.25)
		Fx.sparks(fx, world_pos, Vector3.UP, Color(1.0, 0.78, 0.28), 4, 1.2, 2.2, 0.15, 0.28)


func prepare(radius: float) -> void:
	if _built:
		return
	_built = true
	_build(radius)


## 脱手：从当前位置沿抛物线飞向目标塔
func launch(parent_node: Node, tower, tower_pos: Vector3, duration: float) -> void:
	if _arrived or _cancelled:
		return
	prepare(1.4)
	var from := global_position
	if get_parent() != parent_node:
		reparent(parent_node, false)
	global_position = from
	_fx_parent = parent_node
	_target = tower
	_start = from
	_end = tower_pos + Vector3(0.0, 0.85, 0.0)
	_duration = maxf(duration, 0.25)
	var flat := Vector3(_end.x - _start.x, 0.0, _end.z - _start.z)
	_arc = clampf(flat.length() * 0.22, 2.4, 6.5)
	_t = 0.0
	_trail_t = 0.0
	_flying = true
	_spin = Vector3(6.5, 2.2, 4.0)
	scale = Vector3.ONE
	_main = get_tree().get_first_node_in_group("main")
	if _fx_parent != null and is_instance_valid(_fx_parent):
		Fx.flash(_fx_parent, from, Color(1.0, 0.58, 0.20), 1.1, 0.22)
		Fx.sparks(_fx_parent, from, Vector3.UP, HOT, 5, 1.6, 2.6, 0.16, 0.28)


## 首领倒下：手里 / 半空的岩浆团散成火星消失，不结算对塔的伤害
func cancel() -> void:
	if _arrived or _cancelled:
		return
	_cancelled = true
	_flying = false
	set_process(false)
	var fx = _fx_parent
	if fx != null and is_instance_valid(fx) and is_instance_valid(self):
		Fx.sparks(fx, global_position, Vector3.UP, HOT, 5, 1.4, 2.2, 0.15, 0.3)
		Fx.flash(fx, global_position, FIRE, 0.7, 0.22)
	_fade_out(0.16)


func _process(delta: float) -> void:
	_age += delta
	if _core_mat != null:
		_core_mat.emission_energy_multiplier = 1.95 + 0.35 * sin(_age * 9.0)
	if _hot_mat != null:
		_hot_mat.emission_energy_multiplier = 2.7 + 0.5 * sin(_age * 7.0 + 1.0)
	if not _flying:
		return
	_t += delta
	var k := clampf(_t / _duration, 0.0, 1.0)
	# 抛物线：水平匀速，竖直叠加抬升弧线；末段略加速砸下
	var hk := k
	var pos := _start.lerp(_end, hk)
	pos.y += sin(k * PI) * _arc
	global_position = pos
	if _visual != null:
		_visual.rotate_x(_spin.x * delta)
		_visual.rotate_y(_spin.y * delta)
		_visual.rotate_z(_spin.z * delta)
	scale = Vector3.ONE * (1.0 + 0.16 * k)

	_trail_t -= delta
	if _trail_t <= 0.0 and k < 1.0:
		_trail_t = TRAIL_INTERVAL
		var fx = _fx_parent
		if fx != null and is_instance_valid(fx):
			Fx.sparks(fx, global_position + Vector3(randf_range(-0.25, 0.25), -0.15, randf_range(-0.25, 0.25)),
				Vector3.DOWN, FIRE, 2, 0.8, 1.4, 0.17, 0.26)

	if k >= 1.0:
		_impact()


func _impact() -> void:
	_arrived = true
	_flying = false
	set_process(false)
	var ok := false
	if not _cancelled and _main != null and is_instance_valid(_main) and _main.has_method("destroy_tower_by_lava"):
		if _target != null and is_instance_valid(_target):
			ok = bool(_main.call("destroy_tower_by_lava", _target))
	var fx = _fx_parent
	if fx != null and is_instance_valid(fx):
		if ok:
			Fx.burst(fx, global_position, "fx_explosion", 2.2, 0.42)
			Fx.flash(fx, global_position, Color(1.0, 0.62, 0.18), 1.4, 0.28)
		else:
			Fx.sparks(fx, global_position, Vector3.UP, HOT, 3, 1.0, 1.6, 0.14, 0.25)
			Fx.flash(fx, global_position, FIRE, 0.5, 0.18)
	queue_free()


func _fade_out(dur: float) -> void:
	if not is_inside_tree():
		queue_free()
		return
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3.ONE * 0.2, dur)
	tw.tween_callback(queue_free)


func _build(radius: float) -> void:
	_visual = Node3D.new()
	_visual.name = "BlobVisual"
	add_child(_visual)

	_core_mat = StandardMaterial3D.new()
	_core_mat.albedo_color = Color(1.0, 0.34, 0.05)
	_core_mat.roughness = 0.35
	_core_mat.emission_enabled = true
	_core_mat.emission = Color(1.0, 0.28, 0.03)
	_core_mat.emission_energy_multiplier = 1.95
	var core := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 1.78
	sm.radial_segments = 14
	sm.rings = 7
	core.mesh = sm
	core.material_override = _core_mat
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_visual.add_child(core)

	# 几团圆鼓鼓的岩浆瘤：让轮廓不是一颗规整的球，而是一滩被硬抓起来的岩浆
	var lobes := [
		[Vector3(0.55, 0.30, 0.10), 0.56], [Vector3(-0.52, 0.20, 0.30), 0.52],
		[Vector3(0.10, -0.45, -0.42), 0.50], [Vector3(0.10, 0.35, -0.62), 0.46],
	]
	for lb in lobes:
		var ldir: Vector3 = (lb[0] as Vector3).normalized()
		var lobe := MeshInstance3D.new()
		var lm := SphereMesh.new()
		var lr := radius * float(lb[1])
		lm.radius = lr
		lm.height = lr * 1.7
		lm.radial_segments = 10
		lm.rings = 5
		lobe.mesh = lm
		lobe.material_override = _core_mat
		lobe.position = ldir * radius * 0.66
		lobe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_visual.add_child(lobe)

	_crust_mat = StandardMaterial3D.new()
	_crust_mat.albedo_color = Color(0.24, 0.085, 0.045)
	_crust_mat.roughness = 0.96
	_crust_mat.emission_enabled = true
	_crust_mat.emission = Color(0.42, 0.08, 0.02)
	_crust_mat.emission_energy_multiplier = 0.35
	var crust := [
		[Vector3(0.65, 0.55, 0.52), 0.44, 0.7], [Vector3(-0.70, 0.35, 0.45), 0.38, 1.4],
		[Vector3(0.15, 0.72, -0.62), 0.42, 2.2], [Vector3(-0.35, -0.55, 0.75), 0.36, 0.4],
		[Vector3(0.62, -0.30, -0.62), 0.33, 1.9], [Vector3(-0.75, 0.15, -0.42), 0.30, 2.8],
		[Vector3(0.15, -0.72, -0.35), 0.32, 1.1],
	]
	for c in crust:
		var dir: Vector3 = (c[0] as Vector3).normalized()
		var chunk := MeshInstance3D.new()
		var cm := SphereMesh.new()
		var cr := radius * float(c[1])
		cm.radius = cr
		cm.height = cr * 1.5
		cm.radial_segments = 6
		cm.rings = 3
		chunk.mesh = cm
		chunk.material_override = _crust_mat
		chunk.position = dir * radius * 0.78
		chunk.rotation = Vector3(float(c[2]), float(c[2]) * 1.7, float(c[2]) * 0.6)
		chunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_visual.add_child(chunk)

	_hot_mat = StandardMaterial3D.new()
	_hot_mat.albedo_color = Color(1.0, 0.82, 0.34)
	_hot_mat.roughness = 0.25
	_hot_mat.emission_enabled = true
	_hot_mat.emission = HOT
	_hot_mat.emission_energy_multiplier = 2.7
	var spots := [
		Vector3(0.30, 0.55, 0.78), Vector3(-0.52, 0.10, 0.84), Vector3(0.58, -0.35, 0.72),
		Vector3(-0.20, 0.80, 0.55), Vector3(0.10, 0.15, 0.98), Vector3(-0.68, -0.45, 0.56),
	]
	for sp in spots:
		var dir: Vector3 = (sp as Vector3).normalized()
		var spot := MeshInstance3D.new()
		var hm := SphereMesh.new()
		hm.radius = radius * 0.17
		hm.height = radius * 0.30
		hm.radial_segments = 8
		hm.rings = 4
		spot.mesh = hm
		spot.material_override = _hot_mat
		spot.position = dir * radius * 0.92
		spot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_visual.add_child(spot)
