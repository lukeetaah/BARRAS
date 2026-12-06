class_name ProceduralAudio
extends Node

## Lightweight offline PCM16 audio synthesizer using deterministic in-memory AudioStreamWAV buffers.

const SAMPLE_RATE: int = 22050
const MAX_VOICES: int = 4

var muted: bool = false
var _players: Array[AudioStreamPlayer] = []
var _voice_cursor: int = 0
var _streams: Dictionary = {}

func _ready() -> void:
	for i: int in range(MAX_VOICES):
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.name = "Voice_%d" % i
		add_child(player)
		_players.append(player)

	_streams[&"hit_light"] = _synth_impact(0.085, 130.0, 48.0, 0.35)
	_streams[&"hit_heavy"] = _synth_impact(0.145, 98.0, 34.0, 0.52)
	_streams[&"dodge"] = _synth_whoosh(0.13, 210.0, 560.0, 0.24)
	_streams[&"block"] = _synth_tone(0.065, 320.0, 180.0, 0.28)
	_streams[&"parry"] = _synth_tone(0.14, 780.0, 520.0, 0.38)
	_streams[&"clue"] = _synth_tone(0.045, 1180.0, 940.0, 0.24)
	_streams[&"alert"] = _synth_dissonance(0.24, 73.4, 77.8, 0.30)
	_streams[&"step"] = _synth_impact(0.032, 95.0, 52.0, 0.14)
	_streams[&"whistle"] = _synth_whistle(0.62, 1760.0, 2140.0, 0.46)

func set_muted(value: bool) -> void:
	muted = value
	if muted:
		for player: AudioStreamPlayer in _players:
			player.stop()

func play_sfx(cue_name: StringName, db_offset: float = 0.0) -> void:
	if muted or not _streams.has(cue_name) or _players.is_empty():
		return
	var player: AudioStreamPlayer = _players[_voice_cursor]
	_voice_cursor = (_voice_cursor + 1) % _players.size()
	player.stream = _streams[cue_name] as AudioStreamWAV
	player.volume_db = -6.0 + db_offset
	player.play()

func _synth_impact(duration_s: float, f_start: float, f_end: float, amp: float) -> AudioStreamWAV:
	var count: int = maxi(1, roundi(duration_s * float(SAMPLE_RATE)))
	var pcm: PackedByteArray = PackedByteArray()
	pcm.resize(count * 2)
	var phase: float = 0.0
	var noise_state: int = 1337
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var env: float = exp(-t * 5.2)
		var freq: float = lerpf(f_start, f_end, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		noise_state = (noise_state * 1103515245 + 12345) & 0x7fffffff
		var noise: float = (float(noise_state % 2000) / 1000.0 - 1.0) * exp(-t * 14.0) * 0.45
		var sample: float = clampf((sin(phase) * 0.8 + noise) * env * amp, -1.0, 1.0)
		_write_pcm16(pcm, i, sample)
	return _wrap_wav(pcm)

func _synth_whoosh(duration_s: float, f_start: float, f_end: float, amp: float) -> AudioStreamWAV:
	var count: int = maxi(1, roundi(duration_s * float(SAMPLE_RATE)))
	var pcm: PackedByteArray = PackedByteArray()
	pcm.resize(count * 2)
	var phase: float = 0.0
	var noise_state: int = 4242
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var env: float = sin(t * PI)
		var freq: float = lerpf(f_start, f_end, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		noise_state = (noise_state * 1103515245 + 12345) & 0x7fffffff
		var noise: float = (float(noise_state % 2000) / 1000.0 - 1.0) * 0.55
		var sample: float = clampf((sin(phase) * 0.35 + noise) * env * amp, -1.0, 1.0)
		_write_pcm16(pcm, i, sample)
	return _wrap_wav(pcm)

func _synth_tone(duration_s: float, f_start: float, f_end: float, amp: float) -> AudioStreamWAV:
	var count: int = maxi(1, roundi(duration_s * float(SAMPLE_RATE)))
	var pcm: PackedByteArray = PackedByteArray()
	pcm.resize(count * 2)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var env: float = exp(-t * 4.5)
		phase += TAU * lerpf(f_start, f_end, t) / float(SAMPLE_RATE)
		var sample: float = clampf(sin(phase) * env * amp, -1.0, 1.0)
		_write_pcm16(pcm, i, sample)
	return _wrap_wav(pcm)

func _synth_dissonance(duration_s: float, f1: float, f2: float, amp: float) -> AudioStreamWAV:
	var count: int = maxi(1, roundi(duration_s * float(SAMPLE_RATE)))
	var pcm: PackedByteArray = PackedByteArray()
	pcm.resize(count * 2)
	var p1: float = 0.0
	var p2: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var env: float = sin(minf(1.0, t * 4.0) * PI * 0.5) * exp(-t * 2.5)
		p1 += TAU * f1 / float(SAMPLE_RATE)
		p2 += TAU * f2 / float(SAMPLE_RATE)
		var sample: float = clampf((sin(p1) + sin(p2)) * 0.5 * env * amp, -1.0, 1.0)
		_write_pcm16(pcm, i, sample)
	return _wrap_wav(pcm)

func _synth_whistle(duration_s: float, f_start: float, f_end: float, amp: float) -> AudioStreamWAV:
	var count: int = maxi(1, roundi(duration_s * float(SAMPLE_RATE)))
	var pcm: PackedByteArray = PackedByteArray()
	pcm.resize(count * 2)
	var phase: float = 0.0
	for i: int in range(count):
		var t: float = float(i) / float(count)
		var envelope: float = sin(clampf(t, 0.0, 1.0) * PI) ** 0.42
		var vibrato: float = sin(t * TAU * 7.0) * 24.0
		var frequency: float = lerpf(f_start, f_end, t) + vibrato
		phase += TAU * frequency / float(SAMPLE_RATE)
		var harmonic: float = sin(phase) * 0.78 + sin(phase * 2.01) * 0.16 + sin(phase * 3.0) * 0.06
		_write_pcm16(pcm, i, clampf(harmonic * envelope * amp, -1.0, 1.0))
	return _wrap_wav(pcm)

func _write_pcm16(buffer: PackedByteArray, index: int, value: float) -> void:
	var s16: int = clampi(roundi(value * 32767.0), -32768, 32767)
	var byte_idx: int = index * 2
	buffer[byte_idx] = s16 & 0xff
	buffer[byte_idx + 1] = (s16 >> 8) & 0xff

func _wrap_wav(pcm: PackedByteArray) -> AudioStreamWAV:
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = pcm
	return stream
