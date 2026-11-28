extends Node

## Manages background music, evening ambience, and a pooled SFX mixer.

const AUDIO_DIR := "res://assets/audio/"
const SFX_POOL_SIZE := 6
const BGM_BASE_DB := -6.0
const AMB_BASE_DB := -14.0
const SFX_BASE_DB := -2.0

const STREAM_FILES := {
	"bgm_main": "bgm_main.ogg",
	"bgm_win": "bgm_win.ogg",
	"bgm_lose": "bgm_lose.ogg",
	"amb_cricket": "amb_cricket.ogg",
	"sfx_click": "sfx_click.wav",
	"sfx_hover": "sfx_hover.wav",
	"sfx_blip": "sfx_blip.wav",
	"sfx_book_open": "sfx_book_open.ogg",
	"sfx_book_close": "sfx_book_close.ogg",
	"sfx_correct": "sfx_correct.ogg",
	"sfx_wrong": "sfx_wrong.wav",
	"sfx_step_dirt_1": "sfx_step_dirt_1.ogg",
	"sfx_step_dirt_2": "sfx_step_dirt_2.ogg",
	"sfx_step_wood_1": "sfx_step_wood_1.ogg",
	"sfx_step_wood_2": "sfx_step_wood_2.ogg",
}

const LOOP_KEYS := ["bgm_main", "bgm_win", "bgm_lose", "amb_cricket"]

const DEFAULT_SFX_TUNING := {
	"sfx_click": [1.0, -3.0],
	"sfx_hover": [0.95, -11.0],
	"sfx_blip": [0.82, -14.0],
	"sfx_book_open": [1.0, -4.0],
	"sfx_book_close": [0.95, -4.0],
	"sfx_correct": [1.0, -4.0],
	"sfx_wrong": [0.78, -5.0],
}

var bgm_player: AudioStreamPlayer
var amb_player: AudioStreamPlayer
var sfx_player: AudioStreamPlayer

var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_cursor: int = 0
var _step_toggle: bool = false
var _streams: Dictionary = {} ## key -> AudioStream
var _sfx_vol_db: float = 0.0


func _ready() -> void:
	bgm_player = AudioStreamPlayer.new()
	bgm_player.name = "BGM"
	bgm_player.bus = "Master"
	add_child(bgm_player)

	amb_player = AudioStreamPlayer.new()
	amb_player.name = "Ambience"
	amb_player.bus = "Master"
	add_child(amb_player)

	for i in SFX_POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.name = "SFX_%d" % i
		p.bus = "Master"
		add_child(p)
		_sfx_pool.append(p)
	sfx_player = _sfx_pool[0]

	_load_default_streams()
	_apply_volumes()


func _load_default_streams() -> void:
	for key in STREAM_FILES.keys():
		var path: String = AUDIO_DIR + str(STREAM_FILES[key])
		if not ResourceLoader.exists(path):
			continue
		var stream := ResourceLoader.load(path) as AudioStream
		if stream == null:
			continue
		if key in LOOP_KEYS and stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = true
		_streams[key] = stream


func register_stream(key: String, stream: AudioStream) -> void:
	if stream == null:
		return
	_streams[key] = stream


func play_bgm(key: String = "bgm_main") -> void:
	var stream: AudioStream = _streams.get(key, null)
	if stream == null or bgm_player == null:
		return
	if bgm_player.stream != stream:
		bgm_player.stop()
		bgm_player.stream = stream
		bgm_player.play()
	elif not bgm_player.playing:
		bgm_player.play()


func stop_bgm() -> void:
	if bgm_player and bgm_player.playing:
		bgm_player.stop()


func play_ambience(key: String = "amb_cricket") -> void:
	var stream: AudioStream = _streams.get(key, null)
	if stream == null or amb_player == null:
		return
	if amb_player.stream != stream:
		amb_player.stop()
		amb_player.stream = stream
		amb_player.play()
	elif not amb_player.playing:
		amb_player.play()


func stop_ambience() -> void:
	if amb_player and amb_player.playing:
		amb_player.stop()


func play_sfx(key: String, pitch_scale: float = -1.0, db_offset: float = 0.0) -> void:
	var stream: AudioStream = _streams.get(key, null)
	if stream == null or _sfx_pool.is_empty():
		return
	var player := _next_sfx_player()
	var tuning: Array = DEFAULT_SFX_TUNING.get(key, [1.0, 0.0])
	var final_pitch := float(tuning[0]) if pitch_scale < 0.0 else pitch_scale
	var final_offset := float(tuning[1]) + db_offset
	player.stream = stream
	player.pitch_scale = final_pitch
	player.volume_db = _sfx_vol_db + final_offset
	player.play()


func play_footstep(on_wood: bool) -> void:
	_step_toggle = not _step_toggle
	var suffix := "1" if _step_toggle else "2"
	var key := ("sfx_step_wood_" if on_wood else "sfx_step_dirt_") + suffix
	var pitch := randf_range(0.84, 0.94) if on_wood else randf_range(0.92, 1.05)
	play_sfx(key, pitch, -9.0)


func bind_hover_sfx(btn: BaseButton) -> void:
	if btn == null or btn.has_meta("_hover_sfx_bound"):
		return
	btn.set_meta("_hover_sfx_bound", true)
	btn.mouse_entered.connect(func() -> void:
		if not btn.disabled:
			play_sfx("sfx_hover")
	)


func _next_sfx_player() -> AudioStreamPlayer:
	for p in _sfx_pool:
		if not p.playing:
			return p
	var p := _sfx_pool[_sfx_cursor]
	_sfx_cursor = (_sfx_cursor + 1) % _sfx_pool.size()
	return p


func _apply_volumes() -> void:
	var master := linear_to_db(clampf(SaveManager.volume_master, 0.0, 1.0))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"), master)
	if bgm_player:
		bgm_player.volume_db = linear_to_db(clampf(SaveManager.volume_bgm, 0.0, 1.0)) + BGM_BASE_DB
	if amb_player:
		amb_player.volume_db = linear_to_db(clampf(SaveManager.volume_bgm, 0.0, 1.0)) + AMB_BASE_DB
	_sfx_vol_db = linear_to_db(clampf(SaveManager.volume_sfx, 0.0, 1.0)) + SFX_BASE_DB
	for p in _sfx_pool:
		if not p.playing:
			p.volume_db = _sfx_vol_db


func refresh_volumes() -> void:
	_apply_volumes()
