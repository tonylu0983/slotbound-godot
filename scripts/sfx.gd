extends Node

var muted: bool = false
var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_idx: int = 0

const POOL_SIZE := 10
const SOUND_NAMES := [
	"click", "reel_stop", "win_line", "jackpot",
	"absorb", "evolve", "hit", "crit",
	"castle_hit", "wave_start", "wave_win"
]

func _ready() -> void:
	for sname in SOUND_NAMES:
		var path := "res://assets/audio/%s.wav" % sname
		if ResourceLoader.exists(path):
			_streams[sname] = load(path)
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)

func play(sname: String, pitch_jitter: float = 0.04, volume_db: float = -4.0) -> void:
	if muted or not _streams.has(sname):
		return
	var p := _players[_next_idx]
	_next_idx = (_next_idx + 1) % POOL_SIZE
	p.stream = _streams[sname]
	p.volume_db = volume_db
	p.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	p.play()

func vibrate(duration_ms: int = 20) -> void:
	if OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios"):
		Input.vibrate_handheld(duration_ms)
