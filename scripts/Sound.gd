extends Node
## 音效系统：塔攻击改为 assets/audio/towers/ 下的真实 OGG（King's Rush 纯塔发射音，
## 无人声、按塔型分派、多随机变体）；UI / 命中 / 爆炸等通用提示音仍由代码合成。
## 通过 autoload 注册为单例 Sound，通用音效调 Sound.play("hit")，
## 塔开火调 Sound.play_tower_attack(kind, volume_db)。
##
## 音色约定（避免刺耳）：
##   - 合成基频都压在中低频（约 50~600Hz），不再用 1kHz 上下的纯高频正弦；
##   - 每个合成音效首尾都做 2~25ms 淡入淡出 + 峰值归一化，避免硬起音「啪」声和削波失真；
##   - 噪声类（爆炸 / 死亡）先经过低通滤成闷响的棕噪，不再直接播放白噪嘶声；
##   - play() 额外加统一衰减，想整体调音量只改 MASTER_TRIM_DB；真实塔音另加 TOWER_TRIM_DB。

const SAMPLE_RATE := 22050
## 同时存在的播放器上限：子弹密集时如果无限 new 会一直堆节点
const MAX_PLAYERS := 20
## 全局音量微调：合成音色本身已经变柔，这里再整体压一点，避免叠音时发冲
const MASTER_TRIM_DB := -2.0
## 真实录音比合成音更响更亮，塔攻击音整体再压低，密集开火时不盖住其它音效
const TOWER_TRIM_DB := -6.0
## 单塔型额外衰减：炮塔实测均值 -17.4dB / 峰值 -1.6dB，是 7 组里最响的；
## 雷电塔与毒瓶塔高频尖、听感冲，单独再压一点（其余塔为 0 不动）
const TOWER_KIND_TRIM_DB := {
	TowerData.Kind.CANNON: -7.0,
	TowerData.Kind.TESLA: -4.0,
	TowerData.Kind.POISON: -4.0,
}
## 同类型塔连续开火的最小间隔（秒）：避免高攻速变异把播放器叠爆
const TOWER_ATTACK_COOLDOWN := 0.045
const TOWER_DIR := "res://assets/audio/towers"

var _players: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}
var _tower_attacks: Dictionary = {}
var _tower_last_ms: Dictionary = {}


func _ready() -> void:
	_streams = {
		"shoot": _shoot(),
		"hit": _hit(),
		"explosion": _explosion(),
		"place": _place(),
		"sell": _sell(),
		"wave": _wave(),
		"leak": _leak(),
		"levelup": _levelup(),
		"click": _click(),
		"coin": _coin(),
		"death": _death(),
	}
	_load_tower_attacks()


## 按塔类型加载纯发射音（全部不含人声，语音独立在 kr_voice_* / kr_<unit>_* 中）
func _load_tower_attacks() -> void:
	var groups := {
		"arrow": [
			"kr6_sfx_towers_archerGarrison_basicAttack_cast_var2_v1.ogg",
			"kr6_sfx_towers_archerGarrison_basicAttack_cast_var3_v1.ogg",
			"kr6_sfx_towers_archerGarrison_basicAttack_cast_var4_v1.ogg",
			"kr6_sfx_towers_archerGarrison_basicAttack_cast_var5_v1.ogg",
			"kr6_sfx_towers_archerGarrison_basicAttack_cast_var6_v1.ogg",
		],
		"cannon": [
			"kr6_sfx_towers_dwarvenCulverin_basicAttack_var1_v1.ogg",
			"kr6_sfx_towers_dwarvenCulverin_basicAttack_var2_v1.ogg",
			"kr6_sfx_towers_dwarvenCulverin_basicAttack_var3_v1.ogg",
		],
		"frost": [
			"kr6_sfx_towers_arcaneForger_basicAttack_cast_var1_v1.ogg",
			"kr6_sfx_towers_arcaneForger_basicAttack_cast_var2_v1.ogg",
			"kr6_sfx_towers_arcaneForger_basicAttack_cast_var3_v1.ogg",
		],
		"tesla": [
			"kr6_sfx_towers_sunrayMaster_basicAttack_rapidFire_var1_v1.ogg",
			"kr6_sfx_towers_sunrayMaster_basicAttack_rapidFire_var2_v1.ogg",
			"kr6_sfx_towers_sunrayMaster_basicAttack_rapidFire_var3_v1.ogg",
			"kr6_sfx_towers_sunrayMaster_basicAttack_rapidFire_var4_v1.ogg",
		],
		"flame": [
			"kr6_sfx_towers_sentryWatchtower_basicAttack_cast_var1_v1.ogg",
			"kr6_sfx_towers_sentryWatchtower_basicAttack_cast_var2_v1.ogg",
			"kr6_sfx_towers_sentryWatchtower_basicAttack_cast_var3_v1.ogg",
		],
		"poison": [
			"kr6_sfx_towers_alchemistShack_basicAttack_cast_var1_v1.ogg",
			"kr6_sfx_towers_alchemistShack_basicAttack_cast_var2_v1.ogg",
			"kr6_sfx_towers_alchemistShack_basicAttack_cast_var3_v1.ogg",
		],
		"miner": [
			"kr6_sfx_towers_royalCatapult_basicAttack_cast_var1_v1.ogg",
			"kr6_sfx_towers_royalCatapult_basicAttack_cast_var2_v1.ogg",
			"kr6_sfx_towers_royalCatapult_basicAttack_cast_var3_v1.ogg",
		],
	}
	for key in groups.keys():
		var arr: Array[AudioStream] = []
		for name in groups[key]:
			var s: AudioStream = load(TOWER_DIR + "/" + name)
			if s != null:
				arr.append(s)
		if not arr.is_empty():
			_tower_attacks[key] = arr
	# 兼容旧调用：Sound.play("shoot") 也走真实箭塔发射音
	if _tower_attacks.has("arrow"):
		_streams["shoot"] = (_tower_attacks["arrow"] as Array[AudioStream])[0]


## 塔开火音效：按塔型随机挑一个变体并轻微变调，避免连发听起来机械重复
func play_tower_attack(kind: int = TowerData.Kind.ARROW, volume_db: float = 0.0) -> void:
	var key := "arrow"
	match kind:
		TowerData.Kind.CANNON: key = "cannon"
		TowerData.Kind.FROST: key = "frost"
		TowerData.Kind.TESLA: key = "tesla"
		TowerData.Kind.FLAME: key = "flame"
		TowerData.Kind.POISON: key = "poison"
		TowerData.Kind.MINER: key = "miner"
	var arr: Array = _tower_attacks.get(key, [])
	if arr.is_empty():
		return
	var now := Time.get_ticks_msec()
	var last := int(_tower_last_ms.get(key, -10000))
	if now - last < int(TOWER_ATTACK_COOLDOWN * 1000.0):
		return
	_tower_last_ms[key] = now
	var s: AudioStream = arr[randi() % arr.size()]
	var p := _get_player()
	p.stream = s
	p.volume_db = volume_db + MASTER_TRIM_DB + TOWER_TRIM_DB + float(TOWER_KIND_TRIM_DB.get(kind, 0.0))
	p.pitch_scale = randf_range(0.96, 1.04)
	p.play()


## 播放音效；若同时播放过多会自动加新播放器
func play(sound_name: String, volume_db: float = 0.0) -> void:
	var s: AudioStream = _streams.get(sound_name)
	if s == null:
		return
	var p := _get_player()
	p.stream = s
	p.volume_db = volume_db + MASTER_TRIM_DB
	p.pitch_scale = 1.0
	p.play()


func _get_player() -> AudioStreamPlayer:
	for p in _players:
		if p != null and is_instance_valid(p) and not p.playing:
			return p
	# 已经到上限：抢占「播得最靠后」的那个（音效都很短，听不出被截断）
	if _players.size() >= MAX_PLAYERS:
		var pick: AudioStreamPlayer = _players[0]
		var far := -1.0
		for p in _players:
			if p == null or not is_instance_valid(p):
				continue
			var pos := p.get_playback_position()
			if pos > far:
				far = pos
				pick = p
		return pick
	var p := AudioStreamPlayer.new()
	add_child(p)
	_players.append(p)
	return p


# ---------------------------------------------------------------- 合成工具

static func _to_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v := clampi(int(samples[i] * 32767.0), -32768, 32767)
		bytes.encode_s16(i * 2, v)
	wav.data = bytes
	return wav


## 填充一段固定时长的样本
static func _buf(dur: float) -> PackedFloat32Array:
	var s := PackedFloat32Array()
	s.resize(int(dur * SAMPLE_RATE))
	return s


## 一阶低通：cutoff 越低越闷，passes 多次滤波更柔
static func _lowpass(s: PackedFloat32Array, cutoff: float, passes: int = 1) -> void:
	var a := 1.0 - exp(-TAU * cutoff / float(SAMPLE_RATE))
	for _p in range(passes):
		var y := 0.0
		for i in range(s.size()):
			y += a * (s[i] - y)
			s[i] = y


## 收尾：首尾淡入淡出防止爆音，再按峰值归一化（同时保留各音效的相对响度）
static func _finish(s: PackedFloat32Array, peak: float, attack_sec: float = 0.004,
		release_sec: float = 0.012) -> AudioStreamWAV:
	var n := s.size()
	var att := maxi(1, int(attack_sec * SAMPLE_RATE))
	var rel := maxi(1, int(release_sec * SAMPLE_RATE))
	var mx := 0.0001
	for i in range(n):
		var v := s[i]
		if i < att:
			v *= float(i) / float(att)
		if i > n - 1 - rel:
			v *= clampf(float(n - 1 - i) / float(rel), 0.0, 1.0)
		s[i] = v
		var av := absf(v)
		if av > mx:
			mx = av
	var k := peak / mx
	for i in range(n):
		s[i] *= k
	return _to_wav(s)


## 平滑包络：起步慢起、中段回落，适合铺底音色
static func _swell_env(k: float, attack: float, power: float) -> float:
	if k <= 0.0 or k >= 1.0:
		return 0.0
	if k < attack:
		var x := k / attack
		return x * x * (3.0 - 2.0 * x)
	return pow(1.0 - (k - attack) / (1.0 - attack), power)


# ---------------------------------------------------------------- 各音效

## 射击：低短的气流「笃」声，音高快速下滑，取代原来 760Hz 的尖啸
static func _shoot() -> AudioStreamWAV:
	var s := _buf(0.075)
	var n := s.size()
	for i in range(n):
		var k := float(i) / float(n)
		var t := float(i) / SAMPLE_RATE
		var f := lerpf(420.0, 230.0, k)
		var env := pow(1.0 - k, 2.2)
		var body := sin(TAU * f * t) * 0.75 + sin(TAU * (f * 0.5) * t) * 0.25
		s[i] = body * env
	_lowpass(s, 1600.0, 1)
	return _finish(s, 0.46, 0.003, 0.014)


## 命中：闷实的小鼓点（180Hz 主音 + 90Hz 低频衬底）
static func _hit() -> AudioStreamWAV:
	var s := _buf(0.065)
	var n := s.size()
	for i in range(n):
		var k := float(i) / float(n)
		var t := float(i) / SAMPLE_RATE
		var env := pow(1.0 - k, 3.0)
		s[i] = (sin(TAU * 175.0 * t) * 0.7 + sin(TAU * 88.0 * t) * 0.3) * env
	_lowpass(s, 1100.0, 1)
	return _finish(s, 0.48, 0.003, 0.012)


## 爆炸：低频闷响（低通棕噪 + 下滑低音），不再用未经滤波的白噪声嘶声
static func _explosion() -> AudioStreamWAV:
	var s := _buf(0.34)
	var n := s.size()
	var seed_v := 12345
	var lp1 := 0.0
	var lp2 := 0.0
	var a1 := 1.0 - exp(-TAU * 520.0 / float(SAMPLE_RATE))
	var a2 := 1.0 - exp(-TAU * 180.0 / float(SAMPLE_RATE))
	for i in range(n):
		var k := float(i) / float(n)
		var t := float(i) / SAMPLE_RATE
		var env := _swell_env(k, 0.04, 2.0)
		seed_v = (seed_v * 1103515245 + 12345) & 0x7fffffff
		var white := float(seed_v % 1000) / 500.0 - 1.0
		lp1 += a1 * (white - lp1)
		lp2 += a2 * (white - lp2)
		var f := lerpf(88.0, 42.0, k)
		var boom := sin(TAU * f * t) * 0.55
		s[i] = (lp1 * 1.9 + lp2 * 2.6 + boom) * env
	_lowpass(s, 650.0, 1)
	return _finish(s, 0.62, 0.005, 0.03)


## 建塔：低沉的落石「咚」声（165→115Hz）
static func _place() -> AudioStreamWAV:
	var s := _buf(0.10)
	var n := s.size()
	for i in range(n):
		var k := float(i) / float(n)
		var t := float(i) / SAMPLE_RATE
		var f := lerpf(165.0, 115.0, k)
		var env := pow(1.0 - k, 2.0)
		s[i] = (sin(TAU * f * t) * 0.75 + sin(TAU * 82.0 * t) * 0.25) * env
	_lowpass(s, 900.0, 1)
	return _finish(s, 0.46, 0.004, 0.018)


## 出售：柔和下滑的「收回」提示音（340→190Hz）
static func _sell() -> AudioStreamWAV:
	var s := _buf(0.14)
	var n := s.size()
	var phase := 0.0
	for i in range(n):
		var k := float(i) / float(n)
		var f := lerpf(340.0, 190.0, k)
		phase += TAU * f / float(SAMPLE_RATE)
		var env := _swell_env(k, 0.08, 1.8)
		s[i] = (sin(phase) * 0.8 + sin(phase * 0.5) * 0.2) * env
	_lowpass(s, 1200.0, 1)
	return _finish(s, 0.42, 0.006, 0.02)


## 开波 / 首领技能提示：温暖的低音号角式和弦（C3 + G3 + C4，慢起音）
static func _wave() -> AudioStreamWAV:
	var s := _buf(0.42)
	var n := s.size()
	for i in range(n):
		var k := float(i) / float(n)
		var t := float(i) / SAMPLE_RATE
		var env := _swell_env(k, 0.14, 1.5)
		var tone := sin(TAU * 130.8 * t) * 0.62 \
			+ sin(TAU * 196.0 * t) * 0.28 \
			+ sin(TAU * 261.6 * t) * 0.14
		s[i] = tone * env
	_lowpass(s, 850.0, 1)
	return _finish(s, 0.44, 0.018, 0.03)


## 漏怪 / 水晶受损：短促但柔和的降调警报（392→196Hz，带一点低八度）
static func _leak() -> AudioStreamWAV:
	var s := _buf(0.24)
	var n := s.size()
	var phase := 0.0
	for i in range(n):
		var k := float(i) / float(n)
		var f := lerpf(392.0, 196.0, k)
		phase += TAU * f / float(SAMPLE_RATE)
		var env := _swell_env(k, 0.06, 1.8)
		s[i] = (sin(phase) * 0.72 + sin(phase * 0.5) * 0.28) * env
	_lowpass(s, 1000.0, 1)
	return _finish(s, 0.45, 0.005, 0.025)


## 升级：柔和的三连上行钟音（C4 → E4 → G4），取代原来 520/780Hz 的尖亮双音
static func _levelup() -> AudioStreamWAV:
	var s := _buf(0.28)
	var n := s.size()
	var notes := [261.6, 329.6, 392.0]
	var seg := n / 3
	for i in range(n):
		var idx := mini(i / seg, 2)
		var local_k := float(i - idx * seg) / float(maxi(seg, 1))
		var t := float(i) / SAMPLE_RATE
		var env := _swell_env(local_k, 0.12, 1.9)
		# 相邻音交叠一点，听感连绵不突兀
		var note_f: float = notes[idx]
		var tail := 0.0
		if idx > 0 and local_k < 0.25:
			tail = sin(TAU * float(notes[idx - 1]) * t) * (0.35 * (1.0 - local_k * 4.0))
		s[i] = (sin(TAU * note_f * t) * 0.8 + sin(TAU * note_f * 2.0 * t) * 0.12) * env + tail
	_lowpass(s, 1500.0, 1)
	return _finish(s, 0.42, 0.005, 0.02)


## 点击：轻柔的木质「嗒」声（460Hz，极短），不再用 980Hz 的尖响
static func _click() -> AudioStreamWAV:
	var s := _buf(0.045)
	var n := s.size()
	for i in range(n):
		var k := float(i) / float(n)
		var t := float(i) / SAMPLE_RATE
		var env := pow(1.0 - k, 3.0)
		s[i] = (sin(TAU * 460.0 * t) * 0.72 + sin(TAU * 230.0 * t) * 0.28) * env
	_lowpass(s, 1300.0, 1)
	return _finish(s, 0.34, 0.003, 0.01)


## 金币到账：两声短促温暖的「叮咚」（C5 → E5），加低通与柔起音，不再刺耳
## 矿工塔每 5 秒响一次，音量由调用方压到 -11dB 以下，不会盖住战斗音。
static func _coin() -> AudioStreamWAV:
	var s := _buf(0.16)
	var n := s.size()
	var split := int(n * 0.45)
	for i in range(n):
		var k := float(i) / float(n)
		var t := float(i) / SAMPLE_RATE
		var note := 523.3 if i < split else 659.3
		var local_k := float(i) / float(maxi(split, 1)) if i < split else float(i - split) / float(maxi(n - split, 1))
		var env := _swell_env(local_k, 0.10, 2.2) if i < split else _swell_env(local_k, 0.10, 2.0)
		s[i] = (sin(TAU * note * t) * 0.82 + sin(TAU * note * 2.0 * t) * 0.12) * env
	_lowpass(s, 1900.0, 1)
	return _finish(s, 0.36, 0.004, 0.02)


## 死亡：低沉的「噗」声（下滑低音 + 低通棕噪），不再有白噪嘶声
static func _death() -> AudioStreamWAV:
	var s := _buf(0.26)
	var n := s.size()
	var seed_v := 54321
	var lp := 0.0
	var a := 1.0 - exp(-TAU * 420.0 / float(SAMPLE_RATE))
	for i in range(n):
		var k := float(i) / float(n)
		var t := float(i) / SAMPLE_RATE
		var env := _swell_env(k, 0.05, 1.9)
		seed_v = (seed_v * 1103515245 + 12345) & 0x7fffffff
		var white := float(seed_v % 1000) / 500.0 - 1.0
		lp += a * (white - lp)
		var f := lerpf(115.0, 55.0, k)
		s[i] = (lp * 2.2 + sin(TAU * f * t) * 0.55) * env
	_lowpass(s, 600.0, 1)
	return _finish(s, 0.5, 0.005, 0.025)
