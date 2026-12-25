extends RefCounted
class_name LavaBossModel
## 熔心之主（第三张图「炎龙洞穴」最终 boss）的 3D 造型。
##
## 参照用户给的骷髅头首领参考图：巨大的骨白头骨（深眼窝、外露牙齿、额头熔火宝石）、
## 铜褐色的弯角头冠、暗红长袍/披风、两侧岸上各撑着一只巨大的苍白石拳。
## 为 2.5D 俯视角和火山地形做的改造：
##   - 参考图里两侧的蓝色晶簇改成黑曜石棱柱（带一点熔火蓝紫反光与火晶尖刺）；
##   - 头骨略向后仰，正脸、眼窝、牙列都往 +Z 凸出，斜俯视也能一眼读出骷髅脸；
##   - 双手按火山图第 7 行两侧岸地（世界 x ≈ ±11）摆位，掌底贴地 y = 0，不悬空；
##     手臂是可动结构：放技能时由 pose_arm() 驱动整条手臂伸进湖里抓岩浆、举起、掷出再收回；
##   - 躯干底沉进熔岩湖，长袍与肩部裂缝透出熔岩光；
##   - 模型中心比 boss 格中心向 +X 偏 0.30*s（≈ 1 世界单位），正好对齐熔岩湖中轴。
## 主骨骼材质通过 meta("body_mat") 交给 Enemy，状态染色与呼吸动画走 apply_state / animate。

const BONE := Color(0.90, 0.84, 0.68)
const BONE_SHADE := Color(0.72, 0.62, 0.45)
const TOOTH := Color(0.96, 0.91, 0.76)
const SOCKET := Color(0.035, 0.022, 0.018)
const ROBE_DARK := Color(0.20, 0.04, 0.035)
const ROBE := Color(0.38, 0.08, 0.06)
const ROBE_LIGHT := Color(0.56, 0.13, 0.08)
const STONE := Color(0.84, 0.76, 0.61)
const STONE_LIGHT := Color(0.93, 0.86, 0.72)
const STONE_SHADE := Color(0.55, 0.45, 0.33)
const BRONZE := Color(0.36, 0.21, 0.10)
const BRONZE_LIGHT := Color(0.58, 0.36, 0.16)
const GOLD := Color(0.86, 0.58, 0.22)
const OBSIDIAN := Color(0.13, 0.14, 0.20)
const GLOW := Color(1.0, 0.42, 0.06)
const GLOW_HOT := Color(1.0, 0.74, 0.24)
const FISSURE := Color(0.95, 0.28, 0.04)

const SKULL_TILT := -0.14       # 头骨后仰角：正脸朝向斜俯视镜头


static func build(s: float, body_mat: StandardMaterial3D = null) -> Node3D:
	var root := Node3D.new()
	root.name = "LavaBossBody"

	var bone_base: StandardMaterial3D = body_mat if body_mat != null else \
		_make_mat(BONE, 0.86, Color(0.55, 0.22, 0.06), 0.08)
	var mats := {
		"bone": bone_base,
		"bone_shade": _make_mat(BONE_SHADE, 0.90, Color(0.45, 0.18, 0.05), 0.05),
		"tooth": _make_mat(TOOTH, 0.55, Color(0.85, 0.72, 0.45), 0.06),
		"socket": _make_mat(SOCKET, 0.98),
		"robe_dark": _make_mat(ROBE_DARK, 0.92, Color(0.30, 0.03, 0.015), 0.12),
		"robe": _make_mat(ROBE, 0.86, Color(0.42, 0.05, 0.02), 0.16),
		"robe_light": _make_mat(ROBE_LIGHT, 0.80, Color(0.60, 0.09, 0.03), 0.22),
		"stone": _make_mat(STONE, 0.92, Color(0.40, 0.20, 0.07), 0.06),
		"stone_light": _make_mat(STONE_LIGHT, 0.88, Color(0.42, 0.22, 0.08), 0.06),
		"stone_shade": _make_mat(STONE_SHADE, 0.95),
		"bronze": _make_mat(BRONZE, 0.62, Color(0.30, 0.10, 0.02), 0.10),
		"bronze_light": _make_mat(BRONZE_LIGHT, 0.48, Color(0.42, 0.15, 0.03), 0.16),
		"gold": _make_mat(GOLD, 0.32, Color(0.88, 0.44, 0.08), 0.42),
		"obsidian": _make_mat(OBSIDIAN, 0.24, Color(0.26, 0.34, 0.58), 0.26),
		"glow": _make_mat(GLOW, 0.32, GLOW, 1.75),
		"glow_hot": _make_mat(GLOW_HOT, 0.22, GLOW_HOT, 2.35),
		"fissure": _make_mat(FISSURE, 0.45, Color(0.95, 0.20, 0.03), 1.10),
	}
	root.set_meta("body_mat", bone_base)
	root.set_meta("mats", mats)
	root.set_meta("s", s)
	root.set_meta("base_colors", {
		"bone": [bone_base.albedo_color, bone_base.emission, bone_base.emission_energy_multiplier],
		"bone_shade": [BONE_SHADE, Color(0.45, 0.18, 0.05), 0.05],
		"tooth": [TOOTH, Color(0.85, 0.72, 0.45), 0.06],
		"robe_dark": [ROBE_DARK, Color(0.30, 0.03, 0.015), 0.12],
		"robe": [ROBE, Color(0.42, 0.05, 0.02), 0.16],
		"robe_light": [ROBE_LIGHT, Color(0.60, 0.09, 0.03), 0.22],
		"obsidian": [OBSIDIAN, Color(0.26, 0.34, 0.58), 0.26],
		"glow": [GLOW, GLOW, 1.75],
		"glow_hot": [GLOW_HOT, GLOW_HOT, 2.35],
		"fissure": [FISSURE, Color(0.95, 0.20, 0.03), 1.10],
	})

	var bone: Material = mats["bone"]
	var bone_shade: Material = mats["bone_shade"]
	var tooth: Material = mats["tooth"]
	var socket: Material = mats["socket"]
	var robe_dark: Material = mats["robe_dark"]
	var robe: Material = mats["robe"]
	var robe_light: Material = mats["robe_light"]
	var stone: Material = mats["stone"]
	var stone_light: Material = mats["stone_light"]
	var stone_shade: Material = mats["stone_shade"]
	var bronze: Material = mats["bronze"]
	var bronze_light: Material = mats["bronze_light"]
	var gold: Material = mats["gold"]
	var obsidian: Material = mats["obsidian"]
	var glow: Material = mats["glow"]
	var glow_hot: Material = mats["glow_hot"]
	var fissure: Material = mats["fissure"]

	# 整体向 +X 偏 0.30*s：boss 格在湖心偏左一格，偏完正好对上熔岩湖中轴（世界 x≈0）
	var center := Node3D.new()
	center.name = "Center"
	center.position = Vector3(0.30 * s, 0.0, 0.0)
	root.add_child(center)

	# ---------------------------------------------------------------- 长袍 / 躯干
	# 底层沉进熔岩湖（y < 0 的部分被湖面盖住），往上拱成宽厚的暗红法袍
	_ball(center, robe_dark, Vector3(0.0, 0.30 * s, -0.05 * s), 1.62 * s, 0.62)
	_ball(center, robe, Vector3(0.0, 0.68 * s, 0.02 * s), 1.44 * s, 0.80)
	_ball(center, robe_light, Vector3(0.0, 1.02 * s, 0.30 * s), 0.92 * s, 0.72)
	# 背后的兜帽/背披：给骷髅头当暗红背景，把白骨头像衬出来
	_ball(center, robe_dark, Vector3(0.0, 1.36 * s, -0.42 * s), 1.02 * s, 0.95)
	# 胸腹前的熔岩裂缝（贴着长袍正面）
	for f in [[-0.34, 0.88, 0.36, 0.34], [0.30, 0.82, -0.28, 0.28], [0.04, 0.66, 0.08, 0.22]]:
		_box(center, fissure, Vector3(float(f[0]) * s, float(f[1]) * s, 1.46 * s),
			Vector3(0.055 * s, float(f[3]) * s, 0.06 * s), float(f[2]))
	_box(center, glow, Vector3(-0.02 * s, 0.78 * s, 1.485 * s),
		Vector3(0.032 * s, 0.16 * s, 0.045 * s), 0.12)

	# ---------------------------------------------------------------- 肩部 / 双臂 / 撑在岸上的双拳
	var arms := {}
	for i in range(2):
		var sx: float = 1.0 if i == 0 else -1.0
		# 肩头长袍 + 亮面披肩
		_ball(center, robe, Vector3(1.42 * s * sx, 1.28 * s, 0.10 * s), 0.64 * s, 0.88)
		_ball(center, robe_light, Vector3(1.35 * s * sx, 1.42 * s, 0.36 * s), 0.40 * s, 0.62)
		# 肩顶金箍 + 黑曜石尖刺
		_ball(center, gold, Vector3(1.48 * s * sx, 1.52 * s, 0.06 * s), 0.24 * s, 0.42)
		_taper(center, obsidian, Vector3(1.48 * s * sx, 1.56 * s, 0.04 * s),
			Vector3(1.80 * s * sx, 2.08 * s, -0.16 * s), 0.20 * s, 0.0, 5)
		_taper(center, obsidian, Vector3(1.22 * s * sx, 1.60 * s, -0.14 * s),
			Vector3(1.38 * s * sx, 2.16 * s, -0.38 * s), 0.15 * s, 0.0, 5)
		# 肩袖熔岩纹
		_box(center, fissure, Vector3(1.38 * s * sx, 1.36 * s, 0.56 * s),
			Vector3(0.22 * s, 0.05 * s, 0.05 * s), -0.42 * sx)
		# 可动手臂（肩 → 肘 → 腕 → 石拳）：平时石拳压在湖南侧左右岸地，
		# 放技能时由 pose_arm() 用两骨 IK 驱动整条手臂伸进湖里抓岩浆再挥臂掷出
		var arm := _build_arm(center, s, sx, robe, robe_light, stone, stone_light,
			stone_shade, bronze_light, gold, fissure)
		arms[int(sx)] = arm
	root.set_meta("arms", arms)

	# ---------------------------------------------------------------- 黑曜石棱晶（参考图两侧蓝晶的火山化）
	for i in range(2):
		var sx2: float = 1.0 if i == 0 else -1.0
		_taper(center, obsidian, Vector3(1.98 * s * sx2, 1.22 * s, -0.36 * s),
			Vector3(2.38 * s * sx2, 2.18 * s, -0.56 * s), 0.27 * s, 0.0, 5)
		_taper(center, obsidian, Vector3(2.46 * s * sx2, 1.02 * s, -0.54 * s),
			Vector3(3.06 * s * sx2, 1.66 * s, -0.78 * s), 0.22 * s, 0.0, 5)
		_taper(center, obsidian, Vector3(1.72 * s * sx2, 1.54 * s, -0.64 * s),
			Vector3(1.96 * s * sx2, 2.42 * s, -0.86 * s), 0.19 * s, 0.0, 5)
		# 黑曜石根部的一簇火晶，提示这是火山而不是冰原
		_taper(center, glow_hot, Vector3(2.18 * s * sx2, 1.00 * s, -0.12 * s),
			Vector3(2.52 * s * sx2, 1.56 * s, -0.22 * s), 0.075 * s, 0.0, 5)

	# ---------------------------------------------------------------- 熔岩湖面边缘的玄武岩碎块（低面数棱角岩，半沉在湖里）
	var rocks := [
		[-1.72, 0.08, 0.92, 0.40, 0.60, 0.5], [1.76, 0.07, 0.88, 0.34, 0.62, 1.8],
		[-2.08, 0.05, 0.18, 0.29, 0.58, 2.6], [2.10, 0.04, 0.24, 0.27, 0.56, 0.9],
		[-1.24, 0.05, 1.32, 0.24, 0.66, 1.2], [1.30, 0.05, 1.26, 0.22, 0.62, 2.1],
	]
	var basalt := _make_mat(Color(0.16, 0.13, 0.13), 0.95, Color(0.26, 0.06, 0.015), 0.10)
	for r in rocks:
		var rock := _ball(center, basalt, Vector3(float(r[0]) * s, float(r[1]) * s, float(r[2]) * s),
			float(r[3]) * s, float(r[4]))
		var rsm := rock.mesh as SphereMesh
		rsm.radial_segments = 6
		rsm.rings = 3
		rock.rotation.y = float(r[5])
		rock.rotation.z = 0.25 * (1.0 if float(r[0]) < 0.0 else -1.0)
	# 碎块正面的熔岩缝
	for c in [[-1.72, 0.25, 1.24, 0.30], [1.76, 0.23, 1.16, 0.26]]:
		_box(center, fissure, Vector3(float(c[0]) * s, float(c[1]) * s, float(c[2]) * s),
			Vector3(float(c[3]) * s, 0.045 * s, 0.05 * s), -0.25 if float(c[0]) > 0.0 else 0.25)

	# ---------------------------------------------------------------- 头骨（独立节点：呼吸 / 轻微点头）
	var skull := Node3D.new()
	skull.name = "Skull"
	skull.position = Vector3(0.0, 1.18 * s, 0.42 * s)
	skull.rotation.x = SKULL_TILT
	center.add_child(skull)
	root.set_meta("skull_pivot", skull)
	root.set_meta("skull_base_pos", skull.position)
	root.set_meta("skull_tilt", SKULL_TILT)

	# 颅骨：上宽下窄的骨白圆顶
	_ball(skull, bone, Vector3(0.0, 0.60 * s, -0.12 * s), 0.76 * s, 1.02)
	# 面部主体（前凸的上颌骨块）+ 颧骨
	_box(skull, bone, Vector3(0.0, 0.42 * s, 0.48 * s), Vector3(1.16 * s, 0.82 * s, 0.48 * s))
	for i in range(2):
		var sx3: float = 1.0 if i == 0 else -1.0
		_ball(skull, bone, Vector3(0.50 * s * sx3, 0.44 * s, 0.40 * s), 0.27 * s, 1.0)
		# 颧骨下沿
		_ball(skull, bone_shade, Vector3(0.46 * s * sx3, 0.24 * s, 0.52 * s), 0.17 * s, 0.9)
	# 眉骨：内低外高压出凶相
	for i in range(2):
		var sx4: float = 1.0 if i == 0 else -1.0
		_box(skull, bone, Vector3(0.37 * s * sx4, 0.76 * s, 0.70 * s),
			Vector3(0.58 * s, 0.16 * s, 0.30 * s), 0.20 * sx4)
	# 深眼窝 + 熔火瞳光
	for i in range(2):
		var sx5: float = 1.0 if i == 0 else -1.0
		_ball(skull, socket, Vector3(0.36 * s * sx5, 0.50 * s, 0.78 * s), 0.26 * s, 0.92)
		_ball(skull, glow, Vector3(0.36 * s * sx5, 0.50 * s, 0.93 * s), 0.105 * s, 0.95)
		_ball(skull, glow_hot, Vector3(0.36 * s * sx5, 0.50 * s, 1.02 * s), 0.055 * s, 0.90)
	# 鼻腔：两个斜椭圆黑洞
	for i in range(2):
		var sx6: float = 1.0 if i == 0 else -1.0
		_ball(skull, socket, Vector3(0.075 * s * sx6, 0.27 * s, 0.92 * s), 0.085 * s, 1.35)
	# 嘴腔：一条深色横槽 + 上六下五两排方牙
	_box(skull, socket, Vector3(0.0, -0.02 * s, 0.90 * s), Vector3(0.86 * s, 0.28 * s, 0.12 * s))
	for i in range(6):
		var tx := (float(i) - 2.5) * 0.135 * s
		var th := 0.20 * s if (i == 0 or i == 5) else 0.17 * s
		_box(skull, tooth, Vector3(tx, 0.085 * s - (th - 0.17 * s) * 0.5, 1.00 * s),
			Vector3(0.108 * s, th, 0.09 * s))
	for i in range(5):
		var bx := (float(i) - 2.0) * 0.148 * s
		_box(skull, tooth, Vector3(bx, -0.085 * s, 0.98 * s), Vector3(0.098 * s, 0.15 * s, 0.085 * s))
	# 下颌骨 + 下巴
	_box(skull, bone_shade, Vector3(0.0, -0.20 * s, 0.56 * s), Vector3(0.84 * s, 0.30 * s, 0.62 * s))
	_ball(skull, bone, Vector3(0.0, -0.30 * s, 0.68 * s), 0.26 * s, 0.66)

	# 额饰：铜色额带 + 金边 + 熔火宝石
	_box(skull, bronze_light, Vector3(0.0, 0.95 * s, 0.58 * s), Vector3(0.46 * s, 0.22 * s, 0.38 * s))
	_box(skull, gold, Vector3(0.0, 1.055 * s, 0.64 * s), Vector3(0.50 * s, 0.055 * s, 0.24 * s))
	for i in range(2):
		var sx7: float = 1.0 if i == 0 else -1.0
		_box(skull, bronze, Vector3(0.42 * s * sx7, 0.88 * s, 0.52 * s),
			Vector3(0.30 * s, 0.19 * s, 0.32 * s), -0.20 * sx7)
		_box(skull, gold, Vector3(0.42 * s * sx7, 0.975 * s, 0.58 * s),
			Vector3(0.28 * s, 0.05 * s, 0.20 * s), -0.20 * sx7)
	_octa(skull, gold, Vector3(0.0, 0.95 * s, 0.80 * s), 0.23 * s, 0.60 * s)
	_octa(skull, glow, Vector3(0.0, 0.95 * s, 0.90 * s), 0.155 * s, 0.42 * s)
	_octa(skull, glow_hot, Vector3(0.0, 0.95 * s, 0.99 * s), 0.075 * s, 0.24 * s)

	# 头冠：两侧粗大的铜色弯角，从颊侧向上弯过太阳穴再向内收尖
	for i in range(2):
		var sx8: float = 1.0 if i == 0 else -1.0
		var h0 := Vector3(0.86 * s * sx8, 0.08 * s, 0.24 * s)
		var h1 := Vector3(1.13 * s * sx8, 0.40 * s, 0.14 * s)
		var h2 := Vector3(1.26 * s * sx8, 0.78 * s, 0.00 * s)
		var h3 := Vector3(1.16 * s * sx8, 1.12 * s, -0.12 * s)
		var h4 := Vector3(0.92 * s * sx8, 1.40 * s, -0.22 * s)
		_taper(skull, bronze, h0, h1, 0.22 * s, 0.19 * s, 7)
		_taper(skull, bronze_light, h1, h2, 0.19 * s, 0.16 * s, 7)
		_taper(skull, bronze, h2, h3, 0.16 * s, 0.115 * s, 7)
		_taper(skull, bronze_light, h3, h4, 0.115 * s, 0.0, 7)
		# 角上的金箍与熔岩光槽
		_ball(skull, gold, h1, 0.205 * s, 0.62)
		_ball(skull, gold, h2, 0.172 * s, 0.62)
		_ball(skull, gold, h3, 0.128 * s, 0.62)
		_box(skull, fissure, Vector3(1.19 * s * sx8, 0.80 * s, 0.17 * s),
			Vector3(0.06 * s, 0.20 * s, 0.05 * s), -0.16 * sx8)

	# 头后方两侧的青铜/黑曜石背刃：把参考图里高高的冠冕/靠背补出来
	for i in range(2):
		var sx9: float = 1.0 if i == 0 else -1.0
		_taper(center, bronze, Vector3(0.78 * s * sx9, 1.62 * s, -0.62 * s),
			Vector3(0.96 * s * sx9, 2.62 * s, -0.86 * s), 0.26 * s, 0.0, 5)
		_taper(center, obsidian, Vector3(1.16 * s * sx9, 1.62 * s, -0.60 * s),
			Vector3(1.42 * s * sx9, 2.50 * s, -0.86 * s), 0.22 * s, 0.0, 5)
	_taper(center, bronze_light, Vector3(0.0, 1.78 * s, -0.66 * s),
		Vector3(0.0, 2.70 * s, -0.90 * s), 0.28 * s, 0.0, 5)
	_box(center, fissure, Vector3(0.0, 2.05 * s, -0.30 * s), Vector3(0.10 * s, 0.42 * s, 0.06 * s))

	# 颅骨风化裂纹：两小道暗缝，别让大额头看起来像一块光滑塑料
	_box(skull, bone_shade, Vector3(0.38 * s, 1.06 * s, 0.45 * s),
		Vector3(0.026 * s, 0.30 * s, 0.05 * s), 0.30)
	_box(skull, bone_shade, Vector3(-0.48 * s, 1.00 * s, 0.40 * s),
		Vector3(0.024 * s, 0.22 * s, 0.05 * s), -0.34)

	apply_state(root, false, false)
	return root


## 可动手臂的搭建：上臂 / 前臂 / 腕部金箍都是可重新摆向的圆柱段，石拳挂在手节点上。
## 静止时各段位置与旧版静态手臂完全一致（石拳压在湖南侧岸地）；放技能时由 pose_arm() 驱动。
static func _build_arm(center: Node3D, s: float, sx: float, robe: Material, robe_light: Material,
		stone: Material, stone_light: Material, stone_shade: Material, bronze_light: Material,
		gold: Material, fissure: Material) -> Dictionary:
	var sh := Vector3(1.48 * s * sx, 1.24 * s, 0.18 * s)
	var el := Vector3(2.25 * s * sx, 0.95 * s, 1.05 * s)
	var wr := Vector3(3.08 * s * sx, 0.62 * s, 1.95 * s)
	var hand_pos := Vector3(3.235 * s * sx, 0.0, 2.338 * s)
	_ball(center, robe, sh, 0.60 * s, 0.92)
	var upper_mi := _taper(center, robe, sh, el, 0.56 * s, 0.49 * s)
	var elbow_ball := _ball(center, robe_light, el, 0.50 * s, 0.92)
	var fore_mi := _taper(center, robe_light, el, wr, 0.49 * s, 0.42 * s)
	var crack_u := _box(center, fissure, Vector3(1.88 * s * sx, 1.18 * s, 0.64 * s),
		Vector3(0.32 * s, 0.055 * s, 0.05 * s), -0.34 * sx)
	var crack_f := _box(center, fissure, Vector3(2.66 * s * sx, 0.82 * s, 1.52 * s),
		Vector3(0.30 * s, 0.05 * s, 0.055 * s), -0.34 * sx)
	var w1 := el.lerp(wr, 0.68)
	var w2 := el.lerp(wr, 0.90)
	var cuff_mi := _taper(center, gold, w1, w2, 0.47 * s, 0.44 * s, 8)
	# 石拳：根节点摆在湖南侧左右岸地（世界 x ≈ ±11、z ≈ +1.95），掌底正好贴地 y = 0
	var hand := Node3D.new()
	hand.name = "HandR" if sx > 0.0 else "HandL"
	hand.position = hand_pos
	center.add_child(hand)
	_build_hand(hand, s, stone, stone_light, stone_shade, bronze_light, gold, fissure, sx)

	var upper := _seg(upper_mi, sh, el)
	_add_follower(upper, crack_u)
	var fore := _seg(fore_mi, el, wr)
	_add_follower(fore, crack_f)
	var cuff := _seg(cuff_mi, w1, w2)
	var rest_nodes := []
	for m in [upper_mi, crack_u, elbow_ball, fore_mi, crack_f, cuff_mi]:
		rest_nodes.append([m, (m as Node3D).transform])
	rest_nodes.append([hand, hand.transform])
	return {
		"sx": sx, "s": s,
		"shoulder": sh, "rest_elbow": el,
		"elbow_ball": elbow_ball, "hand": hand,
		"wrist_local": wr - hand_pos,
		"l1": (el - sh).length(), "l2": (wr - el).length(),
		"upper": upper, "fore": fore, "cuff": cuff,
		"rest_nodes": rest_nodes, "dirty": false,
	}


static func _seg(mi: MeshInstance3D, a: Vector3, b: Vector3) -> Dictionary:
	return {
		"mi": mi,
		"rest_dir": (b - a).normalized(),
		"rest_basis": mi.basis.orthonormalized(),
		"rest_len": (b - a).length(),
		"rest_mid": (a + b) * 0.5,
		"followers": [],
	}


## 记录附着在手臂段上的装饰（袖子裂纹等）：按段静止时的刚性坐标系存局部变换，
## 手臂摆动时跟着段一起走。
static func _add_follower(seg: Dictionary, mi: MeshInstance3D) -> void:
	var frame := Transform3D(seg["rest_basis"] as Basis, seg["rest_mid"] as Vector3)
	(seg["followers"] as Array).append({"mi": mi, "local": frame.affine_inverse() * mi.transform})


static func _pose_segment(seg: Dictionary, a: Vector3, b: Vector3) -> void:
	var dir := b - a
	var length := dir.length()
	if length < 0.0001:
		return
	var nd := dir / length
	var rd: Vector3 = seg["rest_dir"]
	var q: Quaternion
	if rd.dot(nd) < -0.9999:
		q = Quaternion(Vector3.UP, PI)
	else:
		q = Quaternion(rd, nd)
	var nb := Basis(q) * (seg["rest_basis"] as Basis)
	var ratio := length / float(seg["rest_len"])
	var mid := (a + b) * 0.5
	var mi: MeshInstance3D = seg["mi"]
	mi.transform = Transform3D(nb * Basis.from_scale(Vector3(1.0, ratio, 1.0)), mid)
	var frame := Transform3D(nb, mid)
	for f in seg["followers"]:
		(f["mi"] as MeshInstance3D).transform = frame * (f["local"] as Transform3D)


static func _smooth01(x: float) -> float:
	var k := clampf(x, 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)


## 抓岩浆 / 举起 / 挥臂掷出的时间线（秒，p 为技能触发后的经过时间）：
##   0 ~ grab_t        石拳伸进熔岩湖并下沉抓取（grab_t 时岩浆团在掌中成形）
##   grab_t ~ +LIFT    把岩浆团举到头顶侧上方
##   ~ release_t       蓄力后甩臂前掷（release_t 时岩浆团脱手）
##   ~ +FOLLOW         顺势下压
##   ~ +RECOVER        手臂收回岸上恢复撑地
const LIFT_DUR := 0.26
const FOLLOW_DUR := 0.14
const RECOVER_DUR := 0.58


## 按当前技能进度摆一侧手臂。side: 1 = 右手（画面右侧，HandR），-1 = 左手（HandL）。
static func pose_arm(root: Node3D, side: int, p: float, grab_t: float, release_t: float) -> void:
	if root == null or not is_instance_valid(root):
		return
	var arms: Dictionary = root.get_meta("arms", {})
	var arm = arms.get(side, null)
	if arm == null:
		return
	var t_grab := maxf(grab_t, 0.05)
	var t_lift := t_grab + LIFT_DUR
	var t_rel := maxf(release_t, t_lift + 0.05)
	var t_follow := t_rel + FOLLOW_DUR
	var t_end := t_rel + RECOVER_DUR
	if p >= t_end:
		_restore_arm(arm)
		return
	var s: float = float(arm["s"])
	var sx: float = float(arm["sx"])
	# 手节点在 Center 坐标系里的位置与姿态（参数按 s 归一化，左右镜像）
	var rest_p := Vector3(3.235 * s * sx, 0.0, 2.338 * s)
	var scoop_p := Vector3(1.94 * s * sx, -0.52 * s, 2.08 * s)
	var lift_p := Vector3(2.48 * s * sx, 1.42 * s, 1.52 * s)
	var throw_p := Vector3(2.12 * s * sx, 1.46 * s, 3.05 * s)
	var follow_p := Vector3(2.28 * s * sx, 0.78 * s, 3.28 * s)
	var rest_r := Vector3.ZERO
	var scoop_r := Vector3(0.20, -0.20 * sx, -0.12 * sx)
	var lift_r := Vector3(-0.22, -0.12 * sx, 0.10 * sx)
	var throw_r := Vector3(0.62, 0.05 * sx, -0.26 * sx)
	var follow_r := Vector3(0.82, 0.05 * sx, -0.30 * sx)
	var pos: Vector3
	var rot: Vector3
	if p <= t_grab:
		var k := _smooth01(p / t_grab)
		pos = rest_p.lerp(scoop_p, k)
		rot = rest_r.lerp(scoop_r, k)
	elif p <= t_lift:
		var k := _smooth01((p - t_grab) / (t_lift - t_grab))
		pos = scoop_p.lerp(lift_p, k)
		rot = scoop_r.lerp(lift_r, k)
	elif p <= t_rel:
		var k := _smooth01((p - t_lift) / (t_rel - t_lift))
		pos = lift_p.lerp(throw_p, k)
		rot = lift_r.lerp(throw_r, k)
	elif p <= t_follow:
		var k := _smooth01((p - t_rel) / (t_follow - t_rel))
		pos = throw_p.lerp(follow_p, k)
		rot = throw_r.lerp(follow_r, k)
	else:
		var k := _smooth01((p - t_follow) / (t_end - t_follow))
		pos = follow_p.lerp(rest_p, k)
		rot = follow_r.lerp(rest_r, k)

	_drive_arm(arm, pos, rot)


## 死亡下沉专用：把撑在两岸的石拳收回到熔岩湖上方并曲臂，
## 否则身体沉下去时石拳会直直穿过岸地岩石（穿模）。
## k: 0 = 静止撑地，1 = 完全收拢。
static func pose_arm_retract(root: Node3D, side: int, k: float) -> void:
	if root == null or not is_instance_valid(root):
		return
	var arms: Dictionary = root.get_meta("arms", {})
	var arm = arms.get(side, null)
	if arm == null:
		return
	var t := _smooth01(k)
	var s: float = float(arm["s"])
	var sx: float = float(arm["sx"])
	var rest_p := Vector3(3.235 * s * sx, 0.0, 2.338 * s)
	var folded_p := Vector3(1.92 * s * sx, 0.72 * s, 1.02 * s)
	var rest_r := Vector3.ZERO
	var folded_r := Vector3(-0.30, -0.25 * sx, 0.22 * sx)
	_drive_arm(arm, rest_p.lerp(folded_p, t), rest_r.lerp(folded_r, t))


static func retract_arms(root: Node3D, k: float) -> void:
	if root == null or not is_instance_valid(root):
		return
	var arms: Dictionary = root.get_meta("arms", {})
	for side in arms.keys():
		pose_arm_retract(root, int(side), k)


## 两骨 IK 的公共驱动：给定手节点目标位置 / 旋转，解出肘部与三段手臂姿态。
static func _drive_arm(arm: Dictionary, pos: Vector3, rot: Vector3) -> void:
	var hand: Node3D = arm["hand"]
	var hb := Basis.from_euler(rot)
	hand.position = pos
	hand.basis = hb
	var wrist_target := pos + hb * (arm["wrist_local"] as Vector3)

	# 两骨 IK：肩点固定，肘部朝静止时那侧外上方弯出去
	var sh: Vector3 = arm["shoulder"]
	var l1: float = float(arm["l1"])
	var l2: float = float(arm["l2"])
	var sx: float = float(arm["sx"])
	var to_w := wrist_target - sh
	var dist := clampf(to_w.length(), absf(l1 - l2) + 0.001, l1 + l2 - 0.001)
	var dir := to_w.normalized() if to_w.length_squared() > 0.000001 else Vector3.DOWN
	var a := (l1 * l1 - l2 * l2 + dist * dist) / (2.0 * dist)
	var h := sqrt(maxf(l1 * l1 - a * a, 0.0))
	var elbow_base := sh + dir * a
	var rest_off: Vector3 = (arm["rest_elbow"] as Vector3) - sh
	var pole := rest_off - dir * rest_off.dot(dir)
	if pole.length_squared() < 0.0001:
		pole = Vector3(0.5 * sx, 0.8, -0.2)
		pole = pole - dir * pole.dot(dir)
		if pole.length_squared() < 0.0001:
			pole = Vector3.UP
	pole = pole.normalized()
	var elbow := elbow_base + pole * h
	var wrist_actual := elbow + (wrist_target - elbow).normalized() * l2

	(arm["elbow_ball"] as Node3D).position = elbow
	_pose_segment(arm["upper"], sh, elbow)
	_pose_segment(arm["fore"], elbow, wrist_actual)
	_pose_segment(arm["cuff"], elbow.lerp(wrist_actual, 0.68), elbow.lerp(wrist_actual, 0.90))
	arm["dirty"] = true


static func _restore_arm(arm: Dictionary) -> void:
	if not bool(arm.get("dirty", false)):
		return
	for e in arm["rest_nodes"]:
		var node = e[0]
		if node != null and is_instance_valid(node):
			(node as Node3D).transform = e[1]
	arm["dirty"] = false


## 破浆登场的第一阶段：只显示撑在两岸的石拳，把躯干 / 头骨 / 手臂其余段藏起来，
## 让「先伸手抓住陆地，再顶出身体」的演出成立；hands_only=false 恢复全身显示。
static func set_hands_only(root: Node3D, hands_only: bool) -> void:
	if root == null or not is_instance_valid(root):
		return
	var arms: Dictionary = root.get_meta("arms", {})
	var keep: Array[Node] = []
	for side in arms.keys():
		var arm = arms.get(side, null)
		if arm != null and arm["hand"] is Node:
			keep.append(arm["hand"] as Node)
	_set_meshes_visible_except(root, hands_only, false, keep)


static func _set_meshes_visible_except(node: Node, hide_others: bool, in_keep: bool,
		keep: Array[Node]) -> void:
	var here := in_keep or keep.has(node)
	for c in node.get_children():
		if c is MeshInstance3D:
			(c as MeshInstance3D).visible = (not hide_others) or here or keep.has(c)
		_set_meshes_visible_except(c, hide_others, here, keep)


## 立即把某侧手臂收回静止撑地姿势
static func restore_arm(root: Node3D, side: int) -> void:
	if root == null or not is_instance_valid(root):
		return
	var arms: Dictionary = root.get_meta("arms", {})
	var arm = arms.get(side, null)
	if arm != null:
		_restore_arm(arm)


## 取消所有进行中的手臂动作（首领倒下时用）
static func clear_throws(root: Node3D) -> void:
	if root == null or not is_instance_valid(root):
		return
	var arms: Dictionary = root.get_meta("arms", {})
	for side in arms.keys():
		_restore_arm(arms[side])


static func get_hand(root: Node3D, side: int) -> Node3D:
	if root == null or not is_instance_valid(root):
		return null
	var arms: Dictionary = root.get_meta("arms", {})
	var arm = arms.get(side, null)
	if arm == null:
		return null
	return arm["hand"] as Node3D


## 岩浆团在手掌上的局部位置 / 半径（按模型比例 s）
static func hold_point_local(s: float) -> Vector3:
	return Vector3(0.0, 0.92 * s, 0.18 * s)


static func blob_radius(s: float) -> float:
	return 0.42 * s


## 一侧石拳：四根竖着的粗指柱 + 顶部圆指节 + 前下方指尖 + 朝身体一侧的粗拇指。
## 掌底与指柱底面都在 y = 0，整只拳头压在岸上；掌心朝内、手背朝 +Z 镜头。
static func _build_hand(parent: Node3D, s: float, stone: Material, stone_light: Material,
		stone_shade: Material, bronze_light: Material, gold: Material, fissure: Material, sx: float) -> void:
	# 手背/掌块
	_box(parent, stone, Vector3(0.0, 0.40 * s, -0.05 * s), Vector3(1.28 * s, 0.80 * s, 1.04 * s))
	_ball(parent, stone_light, Vector3(0.0, 0.80 * s, -0.06 * s), 0.52 * s, 0.30)
	_ball(parent, stone_shade, Vector3(0.0, 0.14 * s, -0.04 * s), 0.50 * s, 0.32)
	# 四根手指：竖柱 + 圆指节 + 前下方圆指尖
	for j in range(4):
		var fx := (float(j) - 1.5) * 0.32 * s
		_box(parent, stone, Vector3(fx, 0.35 * s, 0.46 * s), Vector3(0.265 * s, 0.70 * s, 0.56 * s))
		_ball(parent, stone_light, Vector3(fx, 0.69 * s, 0.58 * s), 0.155 * s, 0.95)
		_ball(parent, stone, Vector3(fx, 0.15 * s, 0.74 * s), 0.135 * s, 0.85)
		# 指缝暗线：正面看每根手指是分开的
		_box(parent, stone_shade, Vector3(fx + 0.155 * s, 0.48 * s, 0.735 * s),
			Vector3(0.022 * s, 0.48 * s, 0.035 * s))
	# 拇指：长在朝身体的一侧（左拳在右、右拳在左）
	var inner := -sx
	_ball(parent, stone, Vector3(0.50 * s * inner, 0.50 * s, 0.20 * s), 0.22 * s, 0.95)
	_ball(parent, stone, Vector3(0.58 * s * inner, 0.38 * s, 0.44 * s), 0.19 * s, 0.90)
	_ball(parent, stone_light, Vector3(0.56 * s * inner, 0.26 * s, 0.65 * s), 0.155 * s, 0.85)
	# 手背铜箍 + 三颗金钉
	_box(parent, bronze_light, Vector3(0.0, 0.86 * s, -0.40 * s), Vector3(1.30 * s, 0.18 * s, 0.28 * s))
	for j in range(3):
		_ball(parent, gold, Vector3((float(j) - 1.0) * 0.40 * s, 0.952 * s, -0.40 * s), 0.055 * s, 1.0)
	# 手背上的熔岩裂纹
	_box(parent, fissure, Vector3(0.22 * s, 0.958 * s, -0.04 * s),
		Vector3(0.34 * s, 0.03 * s, 0.07 * s), 0.18)
	_box(parent, fissure, Vector3(-0.24 * s, 0.948 * s, 0.20 * s),
		Vector3(0.26 * s, 0.03 * s, 0.06 * s), -0.24)


## 状态染色：平时骨白 + 橙红熔岩光；眩晕显形转冰蓝（和水晶能量同色）；二阶段压成暗红狂热。
static func apply_state(root: Node3D, stunned: bool, enraged: bool) -> void:
	if root == null or not is_instance_valid(root):
		return
	var mats: Dictionary = root.get_meta("mats", {})
	var base: Dictionary = root.get_meta("base_colors", {})
	if mats.is_empty() or base.is_empty():
		return
	var over := {}
	if stunned:
		over = {
			"bone": [Color(0.66, 0.85, 1.0), Color(0.40, 0.75, 1.0), 0.35],
			"bone_shade": [Color(0.42, 0.60, 0.80), Color(0.30, 0.60, 0.95), 0.25],
			"tooth": [Color(0.80, 0.92, 1.0), Color(0.50, 0.80, 1.0), 0.25],
			"robe_dark": [Color(0.08, 0.13, 0.22), Color(0.20, 0.45, 0.80), 0.25],
			"robe": [Color(0.14, 0.22, 0.38), Color(0.25, 0.55, 0.90), 0.32],
			"robe_light": [Color(0.24, 0.38, 0.60), Color(0.35, 0.68, 1.0), 0.40],
			"obsidian": [Color(0.24, 0.40, 0.62), Color(0.35, 0.65, 0.98), 0.50],
			"glow": [Color(0.65, 0.93, 1.0), Color(0.45, 0.86, 1.0), 2.05],
			"glow_hot": [Color(0.88, 0.98, 1.0), Color(0.68, 0.94, 1.0), 2.65],
			"fissure": [Color(0.50, 0.82, 1.0), Color(0.35, 0.74, 1.0), 1.55],
		}
		root.set_meta("glow_base", 2.00)
	elif enraged:
		over = {
			"bone": [Color(0.92, 0.62, 0.46), Color(0.85, 0.22, 0.05), 0.30],
			"bone_shade": [Color(0.62, 0.34, 0.24), Color(0.70, 0.16, 0.04), 0.20],
			"tooth": [Color(0.98, 0.86, 0.66), Color(0.80, 0.30, 0.08), 0.18],
			"robe_dark": [Color(0.28, 0.04, 0.03), Color(0.55, 0.07, 0.02), 0.30],
			"robe": [Color(0.56, 0.10, 0.05), Color(0.85, 0.13, 0.04), 0.38],
			"robe_light": [Color(0.82, 0.20, 0.08), Color(1.0, 0.22, 0.06), 0.45],
			"obsidian": [Color(0.22, 0.11, 0.11), Color(0.95, 0.28, 0.05), 0.40],
			"glow": [Color(1.0, 0.34, 0.08), Color(1.0, 0.24, 0.04), 2.35],
			"glow_hot": [Color(1.0, 0.62, 0.20), Color(1.0, 0.48, 0.12), 2.85],
			"fissure": [Color(1.0, 0.28, 0.06), Color(1.0, 0.18, 0.03), 1.85],
		}
		root.set_meta("glow_base", 2.30)
	else:
		root.set_meta("glow_base", 1.75)
	for key in mats.keys():
		var mat = mats[key]
		if not (mat is StandardMaterial3D):
			continue
		var spec = over.get(key, base.get(key, null))
		if spec == null:
			continue
		_set_mat(mat as StandardMaterial3D, spec[0], spec[1], float(spec[2]))


## 每帧闲置动画：让头骨轻微呼吸起伏、眼窝/宝石/熔岩纹脉动。
## 手臂不在这里动 —— 平时保持撑地静止，放技能时由 Enemy 按时间线调用 pose_arm() 驱动。
static func animate(root: Node3D, t: float, stunned: bool, enraged: bool) -> void:
	if root == null or not is_instance_valid(root):
		return
	var mats: Dictionary = root.get_meta("mats", {})
	var glow = mats.get("glow", null)
	if glow is StandardMaterial3D:
		var base_e := float(root.get_meta("glow_base", 1.75))
		var speed := 5.0 if stunned else (3.6 if enraged else 2.0)
		var amp := 0.40 if stunned else (0.50 if enraged else 0.26)
		(glow as StandardMaterial3D).emission_energy_multiplier = base_e + amp * (0.5 + 0.5 * sin(t * speed))
	var skull = root.get_meta("skull_pivot", null)
	if skull != null and is_instance_valid(skull) and skull is Node3D:
		var s: float = float(root.get_meta("s", 1.0))
		var base_pos: Vector3 = root.get_meta("skull_base_pos", (skull as Node3D).position)
		var base_tilt: float = float(root.get_meta("skull_tilt", SKULL_TILT))
		var spd := 4.4 if stunned else (2.4 if enraged else 1.5)
		var bob := (0.020 if stunned else (0.030 if enraged else 0.024)) * s
		(skull as Node3D).position = base_pos + Vector3(0.0, sin(t * spd) * bob, 0.0)
		(skull as Node3D).rotation.x = base_tilt + sin(t * spd * 0.6) * (0.020 if not stunned else 0.032)


static func _set_mat(mat: StandardMaterial3D, albedo: Color, emission: Color, energy: float) -> void:
	mat.albedo_color = albedo
	if energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emission
		mat.emission_energy_multiplier = energy
	else:
		mat.emission_enabled = false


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
	sm.radial_segments = 12
	sm.rings = 6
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


## 八面体宝石：4 段 2 环的球体就是一颗菱形，radius 是腰宽，height 是上下尖高度。
static func _octa(parent: Node3D, mat: Material, pos: Vector3, radius: float, height: float) -> MeshInstance3D:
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


## 两点之间的锥形圆柱：r1 在 a 端，r2 在 b 端（r2 = 0 就是尖刺/棱晶）。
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
