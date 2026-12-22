class_name CPAudioEngine
extends Node

# 100% clean-room procedural Music-Box, Bell, Clockwork Motor & Snow-Drift synthesizer.
# Separate SFX, Engine/Drift texture, and BGM voices with strict independent volume & mute guards.

const SAMPLE_RATE := 44100.0
const TWO_PI := TAU

const MELODY_HZ := [
	523.25, 659.25, 783.99, 659.25, 880.00, 783.99, 659.25, 587.33,
	523.25, 587.33, 659.25, 523.25, 440.00, 523.25, 587.33, 0.0,
	659.25, 783.99, 1046.50, 987.77, 880.00, 783.99, 659.25, 783.99,
	698.46, 659.25, 587.33, 493.88, 523.25, 0.0, 0.0, 0.0
]
const BASS_HZ := [
	261.63, 0.0, 0.0, 0.0, 220.00, 0.0, 0.0, 0.0,
	174.61, 0.0, 0.0, 0.0, 196.00, 0.0, 0.0, 0.0,
	261.63, 0.0, 0.0, 0.0, 220.00, 0.0, 0.0, 0.0,
	174.61, 0.0, 196.00, 0.0, 261.63, 0.0, 0.0, 0.0
]

var sfx_volume: float = 0.85
var music_volume: float = 0.65
var muted: bool = false
var song_energy: float = 0.35
var bgm_active: bool = false
var paused: bool = false

# Continuous racing feedback inputs (0..1)
var engine_speed_norm: float = 0.0
var drift_intensity: float = 0.0
var drift_tier_cur: int = 0

var _player: AudioStreamPlayer
var _playback: AudioStreamGeneratorPlayback
var _voices: Array[Dictionary] = []
var _pan_toggle: float = 1.0
var _step_timer: float = 0.0
var _step_idx: int = 0
var _step_dur: float = 0.24
var _initialized: bool = false
var _motor_phase: float = 0.0
var _noise_lp: float = 0.0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 1225
	if DisplayServer.get_name() == "headless":
		return
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = SAMPLE_RATE
	gen.buffer_length = 0.14
	_player = AudioStreamPlayer.new()
	_player.stream = gen
	add_child(_player)
	_player.play()
	_playback = _player.get_stream_playback() as AudioStreamGeneratorPlayback
	_initialized = (_playback != null)

func _process(delta: float) -> void:
	if not _initialized or _playback == null:
		return
	if muted:
		_voices.clear()
		engine_speed_norm = 0.0
		drift_intensity = 0.0
		return
	if bgm_active and not paused and music_volume > 0.01:
		_step_timer -= delta
		if _step_timer <= 0.0:
			_step_timer += _step_dur
			_play_bgm_step()
	_fill_buffer()

func _play_bgm_step() -> void:
	var idx := _step_idx % MELODY_HZ.size()
	var m_hz: float = MELODY_HZ[idx]
	var b_hz: float = BASS_HZ[idx]
	var lvl := music_volume * 0.20
	if m_hz > 0.0:
		_spawn_voice(m_hz, 0.62, lvl, false, 0.004)
		if song_energy > 0.40:
			_spawn_voice(m_hz * 2.0, 0.34, lvl * 0.32 * song_energy, false, 0.003)
		if song_energy > 0.70 and idx % 2 == 0:
			_spawn_voice(m_hz * 1.5, 0.28, lvl * 0.22, false, 0.005)
	if b_hz > 0.0 and song_energy > 0.22:
		_spawn_voice(b_hz, 0.92, lvl * 0.54, false, 0.012)
	_step_idx = (_step_idx + 1) % MELODY_HZ.size()

func _spawn_voice(freq: float, dur: float, gain: float, is_sfx: bool, attack: float = 0.004) -> void:
	if muted or gain <= 0.0005 or _voices.size() > 36:
		return
	if is_sfx and sfx_volume <= 0.001:
		return
	if not is_sfx and music_volume <= 0.001:
		return
	_pan_toggle = -_pan_toggle
	var pan := (0.28 * _pan_toggle) if not is_sfx else (0.14 * _pan_toggle)
	_voices.append({
		"freq": freq,
		"phase": 0.0,
		"t": 0.0,
		"dur": dur,
		"gain": gain,
		"attack": attack,
		"pan": pan,
		"sfx": is_sfx
	})

func _fill_buffer() -> void:
	var frames := _playback.get_frames_available()
	if frames <= 0:
		return
	var dt := 1.0 / SAMPLE_RATE
	var play_fx := (not paused and not muted and sfx_volume > 0.01 and bgm_active)
	var motor_hz := lerpf(62.0, 148.0, clampf(engine_speed_norm, 0.0, 1.3))
	var motor_amp := sfx_volume * (0.018 + 0.022 * clampf(engine_speed_norm, 0.0, 1.0)) if play_fx else 0.0
	var drift_amp := sfx_volume * (0.042 + float(drift_tier_cur) * 0.012) * clampf(drift_intensity, 0.0, 1.0) if play_fx else 0.0

	for _f in frames:
		var sample_l := 0.0
		var sample_r := 0.0
		# Soft warm clockwork kart purr + crisp snow-drift shimmer
		if motor_amp > 0.0005:
			_motor_phase += TWO_PI * motor_hz * dt
			var purr := (sin(_motor_phase) + 0.25 * sin(_motor_phase * 2.0)) * motor_amp
			sample_l += purr
			sample_r += purr
		if drift_amp > 0.0005:
			var wn := _rng.randf_range(-1.0, 1.0)
			_noise_lp = lerpf(_noise_lp, wn, 0.16 + float(drift_tier_cur) * 0.04)
			var shimmer := (wn - _noise_lp * 0.5) * drift_amp
			sample_l += shimmer * 0.92
			sample_r += shimmer * 1.08

		var i := _voices.size() - 1
		while i >= 0:
			var v: Dictionary = _voices[i]
			var vt: float = float(v["t"]) + dt
			v["t"] = vt
			var dur: float = float(v["dur"])
			if vt >= dur:
				_voices.remove_at(i)
				i -= 1
				continue
			var env := 1.0
			var atk: float = float(v["attack"])
			if vt < atk:
				env = vt / maxf(atk, 0.0005)
			else:
				var rem := 1.0 - (vt - atk) / maxf(dur - atk, 0.001)
				env = rem * rem
			var ph: float = float(v["phase"]) + TWO_PI * float(v["freq"]) * dt
			v["phase"] = ph
			var tine := 0.16 * exp(-vt * 16.0) * sin(ph * 3.01)
			var wave := (sin(ph) + 0.12 * sin(ph * 2.003) + tine) * env * float(v["gain"])
			var p: float = float(v.get("pan", 0.0))
			sample_l += wave * (1.0 - maxf(0.0, p))
			sample_r += wave * (1.0 + minf(0.0, p))
			i -= 1
		_playback.push_frame(Vector2(clampf(sample_l, -0.88, 0.88), clampf(sample_r, -0.88, 0.88)))

# Public SFX API (strictly independent of music_volume!)
func play_note_pickup(step: int) -> void:
	var scale := [523.25, 587.33, 659.25, 783.99, 880.00, 1046.50]
	var f: float = scale[abs(step) % scale.size()]
	_spawn_voice(f, 0.42, sfx_volume * 0.25, true, 0.003)
	_spawn_voice(f * 2.0, 0.24, sfx_volume * 0.10, true, 0.003)

func play_hop() -> void:
	_spawn_voice(310.0, 0.11, sfx_volume * 0.14, true, 0.003)
	_spawn_voice(465.0, 0.09, sfx_volume * 0.08, true, 0.003)

func play_drift_bell(tier: int) -> void:
	var t := clampi(tier, 0, 3)
	if t == 0:
		return
	var freqs := [0.0, 659.25, 783.99, 1046.50]
	_spawn_voice(freqs[t], 0.30, sfx_volume * 0.26, true, 0.002)

func play_drift_release(tier: int) -> void:
	var t := clampi(tier, 0, 3)
	if t == 0:
		return
	var chords := [[], [523.25, 659.25], [659.25, 783.99, 1046.50], [783.99, 1046.50, 1318.51]]
	for f in chords[t]:
		_spawn_voice(float(f), 0.34 + t * 0.06, sfx_volume * 0.17, true, 0.003)

func play_boost_pad() -> void:
	_spawn_voice(523.25, 0.22, sfx_volume * 0.18, true, 0.004)
	_spawn_voice(783.99, 0.32, sfx_volume * 0.20, true, 0.008)

func play_ice_gate(idx: int) -> void:
	var f := 783.99 + float(idx % 4) * 110.0
	_spawn_voice(f, 0.52, sfx_volume * 0.23, true, 0.004)
	_spawn_voice(f * 1.5, 0.38, sfx_volume * 0.12, true, 0.004)

func play_gift_hitch(rare: bool) -> void:
	_spawn_voice(587.33 if not rare else 659.25, 0.32, sfx_volume * 0.22, true, 0.003)
	_spawn_voice(880.00 if not rare else 1046.50, 0.44, sfx_volume * 0.18, true, 0.006)

func play_gift_drop() -> void:
	_spawn_voice(293.66, 0.28, sfx_volume * 0.22, true, 0.004)
	_spawn_voice(220.00, 0.35, sfx_volume * 0.18, true, 0.006)

func play_fever_burst() -> void:
	for f in [523.25, 659.25, 783.99, 1046.50]:
		_spawn_voice(float(f), 0.65, sfx_volume * 0.18, true, 0.005)

func play_bell_honk() -> void:
	_spawn_voice(1046.50, 0.24, sfx_volume * 0.16, true, 0.002)
	_spawn_voice(1318.51, 0.20, sfx_volume * 0.11, true, 0.002)

func play_finale() -> void:
	for f in [523.25, 659.25, 783.99, 1046.50, 1318.51]:
		_spawn_voice(float(f), 1.15, sfx_volume * 0.17, true, 0.008)

func count_active_voices() -> int:
	return _voices.size()
