extends Node
## Автозагрузка Sfx: пул плееров + короткие звуки (процедурные wav).

var _players: Array[AudioStreamPlayer] = []
var _streams := {}
var muted := false
var _last_shoot_ms := -100000

func _ready() -> void:
	for i in 14:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)
	for sname in SFX_NAMES:
		var path := "res://assets/sfx/%s.wav" % sname
		if ResourceLoader.exists(path):
			_streams[sname] = load(path)

const SFX_NAMES := [
	"click", "tick", "pop", "place", "shoot", "hit", "kill", "coin",
	"leak", "upgrade", "wave", "win0", "win1", "win2", "win3", "gameover",
]

func play(sname: String, pitch := 1.0, vol_db := 0.0) -> void:
	if muted:
		return
	var st: AudioStream = _streams.get(sname)
	if st == null:
		return
	for p in _players:
		if not p.playing:
			p.stream = st
			p.pitch_scale = clampf(pitch, 0.05, 16.0)
			p.volume_db = vol_db
			p.play()
			return
	# Все заняты — перехватываем нулевой.
	var p0 := _players[0]
	p0.stream = st
	p0.pitch_scale = clampf(pitch, 0.05, 16.0)
	p0.volume_db = vol_db
	p0.play()

## Выстрелы троттлим, чтобы не заглушать всё остальное.
func shoot() -> void:
	var now := Time.get_ticks_msec()
	if now - _last_shoot_ms < 70:
		return
	_last_shoot_ms = now
	play("shoot", randf_range(0.9, 1.1), -10.0)

func win_for_tier(tier: int) -> void:
	match tier:
		0, 1, 2:
			play("win0", 1.0, -4.0)
		3, 4:
			play("win1", 1.0, -3.0)
		5, 6:
			play("win2", 1.0, -2.0)
		_:
			play("win3", 1.0, 0.0)
