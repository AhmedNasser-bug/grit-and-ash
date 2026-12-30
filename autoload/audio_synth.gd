extends Node

const MIX_RATE: int = 22050
const POOL_SIZE: int = 16

var _clips: Dictionary[String, AudioStreamWAV] = {}
var _pool: Array[AudioStreamPlayer] = []
var _cursor: int = 0
var _muted: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 42077
	_muted = DisplayServer.get_name() == "headless"
	for i: int in range(POOL_SIZE):
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_pool.append(p)
	_build_all_clips()

func play_sfx(sfx_name: String, volume_db: float = 0.0, pitch_scale: float = 1.0, jitter: float = 0.05) -> void:
	if _muted or not _clips.has(sfx_name):
		return
	var p: AudioStreamPlayer = _pool[_cursor]
	_cursor = (_cursor + 1) % POOL_SIZE
	p.stream = _clips[sfx_name]
	p.volume_db = volume_db
	var rand_j: float = _rng.randf_range(-jitter, jitter) if jitter > 0.0 else 0.0
	p.pitch_scale = maxf(0.25, pitch_scale + rand_j)
	p.play()

func _make_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var n: int = samples.size()
	var buf: PackedByteArray = PackedByteArray()
	buf.resize(n * 2)
	for i: int in range(n):
		var s: float = clampf(samples[i], -1.0, 1.0)
		buf.encode_s16(i * 2, int(s * 32767.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = buf
	return wav

func _build_all_clips() -> void:
	_clips["hit_light"] = _synth_hit(0.085, 190.0, 62.0, 0.45, 0.72)
	_clips["hit_heavy"] = _synth_hit(0.17, 130.0, 34.0, 0.52, 0.92)
	_clips["hit_cleave"] = _synth_cleave()
	_clips["parry_clang"] = _synth_parry()
	_clips["poise_break"] = _synth_poise_break()
	_clips["block_thud"] = _synth_hit(0.09, 280.0, 110.0, 0.25, 0.65)
	_clips["dodge_whoosh"] = _synth_whoosh(0.14, 0.35, 0.08)
	_clips["jump_whoosh"] = _synth_sweep(0.10, 190.0, 420.0, 0.16, 0.30)
	_clips["weapon_swap"] = _synth_metallic_shing()
	_clips["telegraph_gold"] = _synth_chime(0.28, 980.0, 1480.0, 0.45)
	_clips["telegraph_crimson"] = _synth_growl(0.32, 115.0, 64.0)
	_clips["telegraph_cyan"] = _synth_sweep(0.22, 620.0, 1180.0, 0.24, 0.32)
	_clips["sand_tick"] = _synth_sand_tick()
	_clips["pyre_ignite"] = _synth_fire()
	_clips["cryo_shatter"] = _synth_cryo()
	_clips["player_hurt"] = _synth_hit(0.18, 150.0, 40.0, 0.60, 0.90)
	_clips["player_shatter"] = _synth_shatter()
	_clips["boss_phase2_roar"] = _synth_roar()
	_clips["boss_defeat"] = _synth_defeat()
	_clips["ui_upgrade"] = _synth_anvil()
	_clips["ui_click"] = _synth_chime(0.06, 520.0, 740.0, 0.28)
	_clips["slash_scythe"] = _synth_sweep(0.11, 1480.0, 520.0, 0.34, 0.68)
	_clips["slash_spear"] = _synth_sweep(0.12, 920.0, 2100.0, 0.28, 0.66)
	_clips["hammer_quake"] = _synth_hit(0.32, 110.0, 24.0, 0.58, 0.98)
	_clips["chakram_whir"] = _synth_whir()
	_clips["volt_arc"] = _synth_volt()
	_clips["venom_hiss"] = _synth_fire()
	_clips["aura_rank_up"] = _synth_chime(0.36, 660.0, 1320.0, 0.56)
	_clips["boss_transition"] = _synth_defeat()
	_clips["crit_slash"] = _synth_parry()

func _synth_hit(dur: float, f_start: float, f_end: float, noise_mix: float, amp: float) -> AudioStreamWAV:
	var n: int = int(dur * float(MIX_RATE))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var phase: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(n)
		var env: float = pow(1.0 - t, 2.3)
		var freq: float = lerpf(f_start, f_end, pow(t, 0.6))
		phase += TAU * freq / float(MIX_RATE)
		var body: float = sin(phase) + 0.3 * sin(phase * 2.1)
		var grit: float = _rng.randf_range(-1.0, 1.0) * pow(1.0 - t, 1.8)
		out[i] = (body * (1.0 - noise_mix) + grit * noise_mix) * env * amp
	return _make_wav(out)

func _synth_cleave() -> AudioStreamWAV:
	var n: int = int(0.24 * float(MIX_RATE))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var phase: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(n)
		var env: float = pow(1.0 - t, 1.9)
		var freq: float = lerpf(160.0, 32.0, pow(t, 0.5))
		phase += TAU * freq / float(MIX_RATE)
		var sub: float = sin(phase) * 0.72
		var scrape: float = _rng.randf_range(-1.0, 1.0) * (0.45 * pow(1.0 - t, 1.2))
		var ring: float = sin(float(i) * TAU * 740.0 / float(MIX_RATE)) * 0.14 * pow(1.0 - t, 4.0)
		out[i] = (sub + scrape + ring) * env * 0.95
	return _make_wav(out)

func _synth_parry() -> AudioStreamWAV:
	var n: int = int(0.45 * float(MIX_RATE))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var freqs: Array[float] = [880.0, 1345.0, 2110.0, 2940.0]
	var amps: Array[float] = [0.42, 0.32, 0.22, 0.14]
	for i: int in range(n):
		var t: float = float(i) / float(n)
		var sig: float = 0.0
		for k: int in range(freqs.size()):
			var decay: float = exp(-t * (3.5 + float(k) * 2.1))
			sig += sin(float(i) * TAU * freqs[k] / float(MIX_RATE)) * amps[k] * decay
		var impact: float = _rng.randf_range(-1.0, 1.0) * exp(-t * 28.0) * 0.55
		var punch: float = sin(float(i) * TAU * lerpf(210.0, 58.0, t) / float(MIX_RATE)) * exp(-t * 14.0) * 0.55
		out[i] = (sig + impact + punch) * 0.92
	return _make_wav(out)

func _synth_poise_break() -> AudioStreamWAV:
	var n: int = int(0.58 * float(MIX_RATE))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	for i: int in range(n):
		var t: float = float(i) / float(n)
		var env: float = exp(-t * 3.8)
		var gong: float = sin(float(i) * TAU * 102.0 / float(MIX_RATE)) * 0.55
		gong += sin(float(i) * TAU * 206.0 / float(MIX_RATE)) * 0.32
		gong += sin(float(i) * TAU * 319.0 / float(MIX_RATE)) * 0.20
		var crack: float = _rng.randf_range(-1.0, 1.0) * exp(-t * 22.0) * 0.65
		out[i] = gong * env + crack
	return _make_wav(out)

func _synth_whoosh(dur: float, amp: float, lp: float) -> AudioStreamWAV:
	var n: int = int(dur * float(MIX_RATE))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var prev: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(n)
		var env: float = sin(t * PI)
		var raw: float = _rng.randf_range(-1.0, 1.0)
		var alpha: float = clampf(lp + 0.35 * sin(t * PI), 0.04, 0.8)
		prev = lerpf(prev, raw, alpha)
		out[i] = prev * env * amp * 1.8
	return _make_wav(out)

func _synth_sweep(dur: float, f0: float, f1: float, noise_mix: float, amp: float) -> AudioStreamWAV:
	var n: int = int(dur * float(MIX_RATE))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var phase: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(n)
		var env: float = sin(t * PI) * (1.0 - t * 0.3)
		var freq: float = lerpf(f0, f1, t)
		phase += TAU * freq / float(MIX_RATE)
		out[i] = (sin(phase) * (1.0 - noise_mix) + _rng.randf_range(-1.0, 1.0) * noise_mix) * env * amp
	return _make_wav(out)

func _synth_metallic_shing() -> AudioStreamWAV:
	var n: int = int(0.18 * float(MIX_RATE))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var prev: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(n)
		var env: float = pow(1.0 - t, 1.6)
		var raw: float = _rng.randf_range(-1.0, 1.0)
		var hp: float = raw - prev
		prev = raw
		var tone: float = sin(float(i) * TAU * lerpf(1200.0, 2600.0, t) / float(MIX_RATE)) * 0.28
		out[i] = (hp * 0.25 + tone) * env * 0.65
	return _make_wav(out)

func _synth_chime(dur: float, f0: float, f1: float, amp: float) -> AudioStreamWAV:
	var n: int = int(dur * float(MIX_RATE))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	for i: int in range(n):
		var t: float = float(i) / float(n)
		var env: float = exp(-t * 5.2)
		var s: float = sin(float(i) * TAU * f0 / float(MIX_RATE)) * 0.55
		s += sin(float(i) * TAU * f1 / float(MIX_RATE)) * 0.35
		out[i] = s * env * amp
	return _make_wav(out)

func _synth_growl(dur: float, f0: float, f1: float) -> AudioStreamWAV:
	var n: int = int(dur * float(MIX_RATE))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var phase: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(n)
		var env: float = sin(t * PI) * 0.85
		var freq: float = lerpf(f0, f1, t)
		phase += TAU * freq / float(MIX_RATE)
		var saw: float = fmod(phase / TAU, 1.0) * 2.0 - 1.0
		var sub: float = sin(phase * 0.5)
		var rasp: float = _rng.randf_range(-0.3, 0.3)
		out[i] = (saw * 0.35 + sub * 0.5 + rasp) * env * 0.55
	return _make_wav(out)

func _synth_sand_tick() -> AudioStreamWAV:
	var n: int = int(0.055 * float(MIX_RATE))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	for i: int in range(n):
		var t: float = float(i) / float(n)
		var env: float = exp(-t * 9.0)
		var ping: float = sin(float(i) * TAU * 1560.0 / float(MIX_RATE)) * 0.25
		var grain: float = _rng.randf_range(-1.0, 1.0) * 0.14
		out[i] = (ping + grain) * env * 0.6
	return _make_wav(out)

func _synth_fire() -> AudioStreamWAV:
	var n: int = int(0.20 * float(MIX_RATE))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var prev: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(n)
		var env: float = pow(1.0 - t, 1.4) * minf(1.0, t * 14.0)
		var raw: float = _rng.randf_range(-1.0, 1.0)
		prev = lerpf(prev, raw, 0.22)
		var crackle: float = 1.0 if _rng.randf() < 0.03 else 0.0
		out[i] = (prev * 0.65 + crackle * 0.35) * env * 0.72
	return _make_wav(out)

func _synth_cryo() -> AudioStreamWAV:
	var n: int = int(0.26 * float(MIX_RATE))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var freqs: Array[float] = [1840.0, 2410.0, 3290.0, 4120.0]
	for i: int in range(n):
		var t: float = float(i) / float(n)
		var env: float = exp(-t * 5.8)
		var s: float = 0.0
		for k: int in range(freqs.size()):
			s += sin(float(i) * TAU * freqs[k] / float(MIX_RATE)) * (0.24 - float(k) * 0.04)
		var sparkle: float = _rng.randf_range(-1.0, 1.0) * exp(-t * 14.0) * 0.25
		out[i] = (s + sparkle) * env * 0.78
	return _make_wav(out)

func _synth_shatter() -> AudioStreamWAV:
	var n: int = int(0.45 * float(MIX_RATE))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var phase: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(n)
		var env: float = pow(1.0 - t, 1.5)
		phase += TAU * lerpf(150.0, 28.0, t) / float(MIX_RATE)
		var boom: float = sin(phase) * exp(-t * 4.5) * 0.65
		var sand: float = _rng.randf_range(-1.0, 1.0) * env * 0.42
		var crack: float = sin(float(i) * TAU * 1420.0 / float(MIX_RATE)) * exp(-t * 16.0) * 0.22
		out[i] = (boom + sand + crack) * 0.88
	return _make_wav(out)

func _synth_roar() -> AudioStreamWAV:
	var n: int = int(0.75 * float(MIX_RATE))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var phase: float = 0.0
	var prev: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(n)
		var env: float = sin(t * PI) * 0.9
		var freq: float = lerpf(85.0, 44.0, t) + sin(t * 28.0) * 8.0
		phase += TAU * freq / float(MIX_RATE)
		var raw: float = _rng.randf_range(-1.0, 1.0)
		prev = lerpf(prev, raw, 0.14)
		var horn: float = sin(phase) * 0.45 + sin(phase * 1.5) * 0.25
		out[i] = (horn + prev * 0.55) * env * 0.85
	return _make_wav(out)

func _synth_defeat() -> AudioStreamWAV:
	var n: int = int(0.95 * float(MIX_RATE))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var chord: Array[float] = [110.0, 165.0, 220.0, 330.0]
	for i: int in range(n):
		var t: float = float(i) / float(n)
		var env: float = exp(-t * 2.5)
		var s: float = 0.0
		for k: int in range(chord.size()):
			s += sin(float(i) * TAU * chord[k] / float(MIX_RATE)) * (0.28 - float(k) * 0.04)
		var cascade: float = _rng.randf_range(-1.0, 1.0) * pow(1.0 - t, 1.3) * 0.24
		out[i] = (s + cascade) * env * 0.90
	return _make_wav(out)

func _synth_anvil() -> AudioStreamWAV:
	var n: int = int(0.28 * float(MIX_RATE))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	for i: int in range(n):
		var t: float = float(i) / float(n)
		var s: float = sin(float(i) * TAU * 1040.0 / float(MIX_RATE)) * exp(-t * 8.0) * 0.36
		s += sin(float(i) * TAU * 2085.0 / float(MIX_RATE)) * exp(-t * 11.0) * 0.26
		s += sin(float(i) * TAU * 290.0 / float(MIX_RATE)) * exp(-t * 18.0) * 0.35
		out[i] = s * 0.85
	return _make_wav(out)

func _synth_whir() -> AudioStreamWAV:
	var n: int = int(0.22 * float(MIX_RATE))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var phase: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(n)
		var env: float = sin(t * PI)
		var f: float = 420.0 + sin(t * 36.0) * 180.0
		phase += TAU * f / float(MIX_RATE)
		out[i] = (sin(phase) * 0.55 + _rng.randf_range(-1.0, 1.0) * 0.24) * env * 0.68
	return _make_wav(out)

func _synth_volt() -> AudioStreamWAV:
	var n: int = int(0.18 * float(MIX_RATE))
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(n)
	var phase: float = 0.0
	for i: int in range(n):
		var t: float = float(i) / float(n)
		var env: float = exp(-t * 9.0)
		var f: float = lerpf(1850.0, 460.0, t) + (680.0 if (i / 18) % 2 == 0 else -420.0)
		phase += TAU * f / float(MIX_RATE)
		var zap: float = 1.0 if sin(phase) > 0.0 else -1.0
		out[i] = (zap * 0.42 + _rng.randf_range(-1.0, 1.0) * 0.48) * env * 0.65
	return _make_wav(out)
