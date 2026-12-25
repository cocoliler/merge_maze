extends Node3D
class_name FogBank
## 大首领「烬冠祭司」撒在路上的迷雾团。
##
## 规则在 Enemy 里结算（站在雾里 → 不可锁定 / 免疫伤害 / 看不见身影），
## 这个节点只负责两件事：**画出雾**、告诉别人**自己盖住了哪块地**。
##
## 为什么用「贴地的软边圆盘」叠三层：
##   雾必须让人一眼看出边界（否则玩家不知道自己为什么打不到怪），又要看起来是雾。
##   圆盘网格的中心浓、边缘 alpha 到 0，天然给出一圈柔边；三层不同转速 / 不同 UV 重复
##   叠在一起，交界处才会翻涌。贴图复用冰雾那张 `fx_frost_fog`（本身是白云团），
##   所以**保持白色**、只压一点点冷灰就是标准的白雾 —— 单色方块会像地上一块塑料布。
##
## 高度：必须高于路面顶（0.8 + 0.06）和拱桥顶（0.8 + 0.08 + 0.06 ≈ 0.94），
## 否则雾会被路吃掉一半，只在格子缝里露几道边。

## 半径统一读 EnemyData.FOG_RADIUS，避免表现和判定各写一份数
var radius: float = EnemyData.FOG_RADIUS
## 相对 GameGrid.SURFACE_Y(0.8) 的抬升 → 世界 y ≈ 1.04
const GROUND_Y := 0.24
const TEX_SLOT := "fx_frost_fog"
## 白雾：接近纯白的冷灰，靠 alpha 压出层次。
## 不要染成纯 1,1,1 —— 草地是亮绿，纯白会过曝成一块「贴纸」；留一点冷灰才像水汽。
const FOG_COLOR := Color(0.93, 0.95, 0.98)
## 边缘提示环：白雾配一圈淡蓝，比雾本身更亮一点，玩家靠它读「从这里开始打不到」
const EDGE_COLOR := Color(0.72, 0.86, 1.0)

## 每层：[贴图重复, 透明度, 自转, 相对半径, UV 偏移, 是否贴图]
## 第一层是**纯色底盘**：素材是一团稀疏的云，只用它铺整圈会到处透出草地，
## 看着像"路上洒了几片白斑"而不是"一坨雾"。先垫一层带顶点 alpha 的纯色圆盘，
## 上面再叠云团，才有"整片地被白雾罩住、里层还在翻涌"的层次。
## 透明度总和要够大（底盘 0.42 + 云 0.85）：雾盖在亮绿的草地上，太淡就只剩一圈提示环。
const LAYERS := [
	{"uv": 1.0, "alpha": 0.56, "spin": 0.0, "size": 1.00, "off": Vector2(0.0, 0.0), "tex": false},
	{"uv": 1.4, "alpha": 0.88, "spin": 0.05, "size": 1.00, "off": Vector2(0.17, 0.41), "tex": true},
	{"uv": 2.3, "alpha": 0.66, "spin": -0.10, "size": 0.88, "off": Vector2(0.55, 0.12), "tex": true},
	{"uv": 3.1, "alpha": 0.44, "spin": 0.16, "size": 0.66, "off": Vector2(0.77, 0.66), "tex": true},
]

var _layers: Array[MeshInstance3D] = []
var _mats: Array[StandardMaterial3D] = []
var _base_alpha: Array[float] = []
var _spins: Array[float] = []
var _t := 0.0


func _ready() -> void:
	add_to_group("fog")
	_build()


## 站在雾里？只比平面距离：雾贴地铺，敌人从桥下 / 坡上穿过都算「在雾里」
func contains(p: Vector3) -> bool:
	var dx := p.x - global_position.x
	var dz := p.z - global_position.z
	return dx * dx + dz * dz <= radius * radius


func _build() -> void:
	# 注意：这里写的是**世界 y**。雾团挂在 fog_root 下、位置由 Main 的世界坐标给定，
	# 第一版只写了 GROUND_Y(0.24)，结果整团雾埋在地面(0.8)下面，画面上什么都看不到。
	position.y = GameGrid.SURFACE_Y + GROUND_Y
	var tex := TextureLib.get_texture(TEX_SLOT)
	for cfg in LAYERS:
		_add_layer(cfg, tex)
	_add_edge()

	# 从雾心里「涌出来」：直接铺满会像刷新出来的贴图
	scale = Vector3(0.35, 1.0, 0.35)
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector3(radius, 1.0, radius), 0.55) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _add_layer(cfg: Dictionary, tex: Texture2D) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = FrostFog.soft_disc_mesh()
	mi.scale = Vector3(float(cfg["size"]), 1.0, float(cfg["size"]))
	mi.rotation.y = randf() * TAU
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	# 地面覆盖层不写深度：免得和路面 / 射程圈抢 Z
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(FOG_COLOR.r, FOG_COLOR.g, FOG_COLOR.b, float(cfg["alpha"]))
	if bool(cfg.get("tex", true)) and tex != null:
		mat.albedo_texture = tex
		mat.texture_repeat = true
		mat.uv1_scale = Vector3(float(cfg["uv"]), float(cfg["uv"]), 1.0)
		mat.uv1_offset = Vector3(cfg["off"].x, cfg["off"].y, 0.0)
	mat.emission_enabled = true
	mat.emission = FOG_COLOR
	# 白雾本来就亮，自发光只留一点点「水汽会发白」的呼吸感；给多了直接过曝成一块贴纸
	mat.emission_energy_multiplier = 0.08
	mi.material_override = mat

	add_child(mi)
	_layers.append(mi)
	_mats.append(mat)
	_base_alpha.append(float(cfg["alpha"]))
	_spins.append(float(cfg["spin"]))


## 边界环：贴地的一圈细环，慢慢呼吸。没有它的话，玩家只能靠"怪打不到"反推边界
func _add_edge() -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = 0.94
	torus.outer_radius = 1.0
	torus.rings = 32
	torus.ring_segments = 6

	var mi := MeshInstance3D.new()
	mi.mesh = torus
	mi.position.y = 0.015
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.albedo_color = Color(EDGE_COLOR.r, EDGE_COLOR.g, EDGE_COLOR.b, 0.42)
	mi.material_override = mat
	add_child(mi)
	_mats.append(mat)
	_base_alpha.append(0.42)
	_layers.append(mi)
	_spins.append(0.04)


func _process(delta: float) -> void:
	if _layers.is_empty():
		return
	_t += delta
	for i in _layers.size():
		var mi := _layers[i]
		if mi == null or not is_instance_valid(mi):
			continue
		mi.rotation.y += _spins[i] * delta
		var mat := _mats[i]
		if mat != null:
			mat.albedo_color.a = _base_alpha[i] * (0.88 + 0.12 * sin(_t * 0.9 + float(i) * 2.1))
