class_name EcosAudioBank
extends Object
## Sintetiza os efeitos sonoros em runtime (PCM16), sem arquivos de áudio no repositório.
## Tudo é estilizado: passos com traje, vento marciano, zumbido de sistema de vida e UI.

const RATE := 22050

var step_moon: AudioStreamWAV
var step_mars: AudioStreamWAV
var step_metal: AudioStreamWAV
var wind_mars: AudioStreamWAV
var suit_hum: AudioStreamWAV
var ui_click: AudioStreamWAV
var ui_open: AudioStreamWAV


func _init() -> void:
	step_moon = _make_step(0.16, 70.0, 0.45, 0.6)
	step_mars = _make_step(0.13, 130.0, 0.75, 0.5)
	step_metal = _make_step(0.10, 210.0, 0.55, 0.25)
	wind_mars = _make_wind()
	suit_hum = _make_hum()
	ui_click = _make_click()
	ui_open = _make_open()


# ---------------------------------------------------------------- helpers
static func _to_stream(samples: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var s := AudioStreamWAV.new()
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		var v := int(clampf(samples[i], -1.0, 1.0) * 32000.0)
		bytes.encode_s16(i * 2, v)
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = bytes
	if loop:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = samples.size()
	return s


# ---------------------------------------------------------------- passos
static func _make_step(dur: float, thump_hz: float, crunch: float, lp: float) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var y := 0.0
	var thump_phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var env := exp(-t * 26.0)
		var x := rng.randf_range(-1.0, 1.0)
		y += lp * 0.55 * (x - y)                      # one-pole low-pass
		thump_phase += TAU * thump_hz / RATE
		var thump := sin(thump_phase) * exp(-t * 34.0) * 0.9
		var v := (y * crunch + thump) * env
		out[i] = clampf(v * 0.9, -1.0, 1.0)
	return _to_stream(out)


# ---------------------------------------------------------------- vento marciano
static func _make_wind() -> AudioStreamWAV:
	var dur := 5.0
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var slow := 0.0
	var mid := 0.0
	var fine := 0.0
	for i in n:
		var x := rng.randf_range(-1.0, 1.0)
		slow += 0.0025 * (x - slow)    # ~8 Hz
		mid += 0.035 * (x - mid)       # ~120 Hz
		fine += 0.18 * (x - fine)      # ~630 Hz
		var t := float(i) / RATE
		var gust := 0.55 + 0.45 * sin(t * 0.9) * sin(t * 0.23 + 1.7)
		out[i] = (slow * 1.2 + mid * 0.8 + fine * 0.5) * gust * 0.8
	# emenda seamless: crossfade do fim com o começo
	var fade := int(0.6 * RATE)
	for i in fade:
		var a := float(i) / fade
		out[i] = out[i] * a + out[n - fade + i] * (1.0 - a)
	var trimmed := out.slice(0, n - fade)
	return _to_stream(trimmed, true)


# ---------------------------------------------------------------- zumbido do sistema de vida
static func _make_hum() -> AudioStreamWAV:
	var dur := 3.0
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var v := sin(TAU * 55.0 * t) * 0.5 + sin(TAU * 110.0 * t + 0.6) * 0.25 \
			+ sin(TAU * 168.0 * t) * 0.12
		out[i] = v * (0.8 + 0.2 * sin(TAU * 0.7 * t))
	# emenda seamless
	var fade := int(0.4 * RATE)
	for i in fade:
		var a := float(i) / fade
		out[i] = out[i] * a + out[n - fade + i] * (1.0 - a)
	var trimmed := out.slice(0, n - fade)
	return _to_stream(trimmed, true)


# ---------------------------------------------------------------- UI
static func _make_click() -> AudioStreamWAV:
	var n := int(0.07 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		out[i] = sin(TAU * 880.0 * t) * exp(-t * 90.0) * 0.7
	return _to_stream(out)


static func _make_open() -> AudioStreamWAV:
	var n := int(0.28 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var f := 420.0 + 380.0 * t
		out[i] = sin(TAU * f * t) * exp(-t * 9.0) * 0.55
	return _to_stream(out)
