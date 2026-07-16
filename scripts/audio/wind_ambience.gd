extends AudioStreamPlayer
## Temporary wind bed (M4 "temporary ambience") on the Ambience bus:
## a few seconds of smoothed noise baked once into a looping AudioStreamWAV
## at load. Deliberately quiet and featureless; replaced by authored city
## ambience later (GDD §21.1). Baked WAV instead of AudioStreamGenerator:
## no per-frame feeding cost. Note: quitting the game while ANY audio is
## playing makes the engine report one "leaked" stream/playback at exit —
## that is engine teardown ordering (audio server releases after the
## ObjectDB check), cosmetic, and not ours to fix.

@export_range(0.0, 1.0) var intensity: float = 0.5

const SAMPLE_RATE: int = 22050
const LOOP_SECONDS: float = 5.0

func _ready() -> void:
	var frame_count: int = int(SAMPLE_RATE * LOOP_SECONDS)
	var data: PackedByteArray = PackedByteArray()
	data.resize(frame_count * 2)  # 16-bit mono
	var level: float = 0.0
	var gust: float = 0.4
	for i: int in range(frame_count):
		if i % 2205 == 0:  # slow gusting so the wind breathes
			gust = clampf(gust + randf_range(-0.15, 0.15), 0.2, 0.9)
		level = lerpf(level, randf_range(-1.0, 1.0), 0.02)
		var sample: int = int(clampf(level * gust * intensity, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, sample)
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = frame_count
	stream = wav
	bus = &"Ambience"
	volume_db = -20.0
	play()
