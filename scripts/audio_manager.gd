extends Node

## Realistic, punchy & minimalistic 15-sound SFX + Main Theme manager.
## All SFX assets live in res://assets/audio/sfx/ and support direct CC0/Earshot/Real SFX drop-ins.

const SFX_DIR: String = "res://assets/audio/sfx/"
const MAIN_THEME_PATH: String = "res://assets/NewAudioSFX/redline_horizon.mp3"
const EXT_CANDIDATES: Array[String] = [".ogg", ".wav", ".mp3"]
const AUDIO_SAVE_PATH: String = "user://save_data.cfg"
const AUDIO_SECTION: String = "audio"

const BUS_SFX: StringName = &"SFX"
const BUS_BGM: StringName = &"BGM"
const SILENT_DB: float = -80.0

var bgm_enabled: bool = true
var sfx_enabled: bool = true

var _streams: Dictionary = {}
var _cooldowns: Dictionary = {}
var _roll_player: AudioStreamPlayer
var _drift_player: AudioStreamPlayer
var _grind_player: AudioStreamPlayer
var _bgm_player: AudioStreamPlayer
var _bgm_tween: Tween = null
var _bgm_base_db: float = -6.0
var _oneshot_pool: Array[AudioStreamPlayer] = []
var _oneshot_idx: int = 0

var _sfx_bus_idx: int = -1
var _bgm_bus_idx: int = -1
var _reverb_effect_idx: int = -1
var _is_dead: bool = false
var _last_time_msec: int = 0

var _coffee_streak: int = 0
var _last_coffee_msec: int = -10000


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	_ensure_audio_buses()
	_load_audio_settings()
	_setup_players()
	_load_all_sfx()


func stop_loops() -> void:
	for p: AudioStreamPlayer in [_roll_player, _drift_player, _grind_player]:
		if p != null:
			p.stop()
			p.volume_db = SILENT_DB
	set_tunnel_reverb(false)


func _exit_tree() -> void:
	stop_loops()
	if _bgm_tween != null and _bgm_tween.is_valid():
		_bgm_tween.kill()
	if _bgm_player != null:
		_bgm_player.stop()
		_bgm_player.stream = null
	for p: AudioStreamPlayer in [_roll_player, _drift_player, _grind_player]:
		if p != null:
			p.stream = null
	for p: AudioStreamPlayer in _oneshot_pool:
		if p != null:
			p.stop()
			p.stream = null
	_streams.clear()


func _ensure_audio_buses() -> void:
	_sfx_bus_idx = AudioServer.get_bus_index(BUS_SFX)
	if _sfx_bus_idx < 0:
		AudioServer.add_bus()
		_sfx_bus_idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(_sfx_bus_idx, BUS_SFX)
		AudioServer.set_bus_send(_sfx_bus_idx, &"Master")

	var has_comp: bool = false
	_reverb_effect_idx = -1
	for i: int in range(AudioServer.get_bus_effect_count(_sfx_bus_idx)):
		var eff: AudioEffect = AudioServer.get_bus_effect(_sfx_bus_idx, i)
		if eff is AudioEffectCompressor:
			has_comp = true
		elif eff is AudioEffectReverb:
			_reverb_effect_idx = i

	if not has_comp:
		var comp := AudioEffectCompressor.new()
		comp.threshold = -8.0
		comp.ratio = 4.0
		comp.attack_us = 20.0
		comp.release_ms = 110.0
		AudioServer.add_bus_effect(_sfx_bus_idx, comp)

	if _reverb_effect_idx < 0:
		var rev := AudioEffectReverb.new()
		rev.room_size = 0.55
		rev.damping = 0.45
		rev.dry = 1.0
		rev.wet = 0.25
		AudioServer.add_bus_effect(_sfx_bus_idx, rev)
		_reverb_effect_idx = AudioServer.get_bus_effect_count(_sfx_bus_idx) - 1

	AudioServer.set_bus_effect_enabled(_sfx_bus_idx, _reverb_effect_idx, false)

	_bgm_bus_idx = AudioServer.get_bus_index(BUS_BGM)
	if _bgm_bus_idx < 0:
		AudioServer.add_bus()
		_bgm_bus_idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(_bgm_bus_idx, BUS_BGM)
		AudioServer.set_bus_send(_bgm_bus_idx, &"Master")
		AudioServer.set_bus_volume_db(_bgm_bus_idx, -9.0)


func _load_audio_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(AUDIO_SAVE_PATH) == OK:
		bgm_enabled = bool(cfg.get_value(AUDIO_SECTION, "bgm_enabled", true))
		sfx_enabled = bool(cfg.get_value(AUDIO_SECTION, "sfx_enabled", true))
	_apply_audio_bus_mutes()


func _save_audio_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(AUDIO_SAVE_PATH)
	cfg.set_value(AUDIO_SECTION, "bgm_enabled", bgm_enabled)
	cfg.set_value(AUDIO_SECTION, "sfx_enabled", sfx_enabled)
	cfg.save(AUDIO_SAVE_PATH)


func _apply_audio_bus_mutes() -> void:
	if _bgm_bus_idx >= 0:
		AudioServer.set_bus_mute(_bgm_bus_idx, not bgm_enabled)
	if _sfx_bus_idx >= 0:
		AudioServer.set_bus_mute(_sfx_bus_idx, not sfx_enabled)


func set_bgm_enabled(enabled: bool) -> void:
	bgm_enabled = enabled
	_apply_audio_bus_mutes()
	_save_audio_settings()


func set_sfx_enabled(enabled: bool) -> void:
	sfx_enabled = enabled
	_apply_audio_bus_mutes()
	if not enabled:
		stop_loops()
	_save_audio_settings()


func _setup_players() -> void:
	_bgm_player = AudioStreamPlayer.new()
	_bgm_player.bus = BUS_BGM
	_bgm_player.volume_db = -12.0
	add_child(_bgm_player)

	_roll_player = AudioStreamPlayer.new()
	_roll_player.bus = BUS_SFX
	_roll_player.volume_db = SILENT_DB
	add_child(_roll_player)

	_drift_player = AudioStreamPlayer.new()
	_drift_player.bus = BUS_SFX
	_drift_player.volume_db = SILENT_DB
	add_child(_drift_player)

	_grind_player = AudioStreamPlayer.new()
	_grind_player.bus = BUS_SFX
	_grind_player.volume_db = SILENT_DB
	add_child(_grind_player)

	for i: int in range(10):
		var p := AudioStreamPlayer.new()
		p.bus = BUS_SFX
		add_child(p)
		_oneshot_pool.append(p)


func _load_all_sfx() -> void:
	_streams.clear()
	_streams["wheel_roll_loop"] = _load_sfx_stream("wheel_roll_loop", true)
	_streams["wheel_drift_loop"] = _load_sfx_stream("wheel_drift_loop", true)
	_streams["rail_grind_loop"] = _load_sfx_stream("rail_grind_loop", true)

	for stem: String in [
		"chair_jump",
		"chair_land",
		"chair_flip",
		"chair_crash_dead",
		"glass_break",
		"door_break",
		"meeting_disrupt",
		"coffee_pickup",
		"turbo_boost",
		"water_splash",
		"checkpoint_chime",
		"desk_clatter",
	]:
		_streams[stem] = _load_sfx_stream(stem, false)

	if ResourceLoader.exists(MAIN_THEME_PATH):
		var bgm_res: Resource = ResourceLoader.load(MAIN_THEME_PATH)
		if bgm_res is AudioStream:
			_streams["main_theme"] = _ensure_looping(bgm_res as AudioStream)


func _load_sfx_stream(stem: String, is_loop: bool) -> AudioStream:
	for ext: String in EXT_CANDIDATES:
		var path: String = SFX_DIR + stem + ext
		if ResourceLoader.exists(path):
			var res: Resource = ResourceLoader.load(path)
			if res is AudioStream:
				var stream: AudioStream = res as AudioStream
				if is_loop:
					stream = _ensure_looping(stream)
				return stream
	return null


func _ensure_looping(stream: AudioStream) -> AudioStream:
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
		return stream
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true
		return stream
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		var rate: int = wav.mix_rate if wav.mix_rate > 0 else 44100
		wav.loop_end = maxi(int(round(wav.get_length() * float(rate))), 1)
		return wav
	return stream


func play_main_theme(target_db: float = -6.0, fade_sec: float = 0.5) -> void:
	if _bgm_player == null:
		return
	var theme_stream: AudioStream = _streams.get("main_theme", null) as AudioStream
	if theme_stream == null and ResourceLoader.exists(MAIN_THEME_PATH):
		var res: Resource = ResourceLoader.load(MAIN_THEME_PATH)
		if res is AudioStream:
			theme_stream = _ensure_looping(res as AudioStream)
			_streams["main_theme"] = theme_stream
	if theme_stream == null:
		return
	_bgm_base_db = target_db
	if _bgm_player.stream != theme_stream:
		_bgm_player.stream = theme_stream
	if not _bgm_player.playing:
		_bgm_player.volume_db = -32.0
		_bgm_player.play()
	set_bgm_volume(target_db, fade_sec)


func set_bgm_volume(target_db: float, fade_sec: float = 0.4) -> void:
	if _bgm_player == null or not _bgm_player.playing:
		return
	_bgm_base_db = target_db
	if _bgm_tween != null and _bgm_tween.is_valid():
		_bgm_tween.kill()
	_bgm_tween = create_tween()
	_bgm_tween.tween_property(_bgm_player, "volume_db", target_db, fade_sec).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _duck_bgm(dip_db: float = 3.5, hold_sec: float = 0.22) -> void:
	if _bgm_player == null or not _bgm_player.playing or _is_dead:
		return
	if _bgm_tween != null and _bgm_tween.is_valid():
		_bgm_tween.kill()
	_bgm_tween = create_tween()
	_bgm_tween.tween_property(_bgm_player, "volume_db", _bgm_base_db - dip_db, 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_bgm_tween.tween_interval(hold_sec)
	_bgm_tween.tween_property(_bgm_player, "volume_db", _bgm_base_db, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func reset_for_new_run() -> void:
	_is_dead = false
	_coffee_streak = 0
	_last_coffee_msec = -10000
	_last_time_msec = Time.get_ticks_msec()
	set_tunnel_reverb(false)
	play_main_theme(-6.0, 0.45)

	_prime_loop_player(_roll_player, "wheel_roll_loop", 0.82)
	_prime_loop_player(_drift_player, "wheel_drift_loop", 0.90)
	_prime_loop_player(_grind_player, "rail_grind_loop", 1.0)


func _prime_loop_player(player: AudioStreamPlayer, stem: String, pitch: float) -> void:
	if player == null:
		return
	var stream: AudioStream = _streams.get(stem, null) as AudioStream
	if stream == null:
		stream = _load_sfx_stream(stem, true)
		_streams[stem] = stream
	if stream != null:
		player.stream = stream
		player.volume_db = SILENT_DB
		player.pitch_scale = pitch
		if not player.playing:
			player.play()


func _compute_real_delta() -> float:
	var now_msec: int = Time.get_ticks_msec()
	var dt: float = float(now_msec - _last_time_msec) * 0.001
	_last_time_msec = now_msec
	return clampf(dt, 0.001, 0.05)


func update_speed_audio(speed_ratio: float, is_grounded: bool, is_turbo: bool = false, on_table: bool = false, on_slide: bool = false) -> void:
	if _roll_player == null or _roll_player.stream == null:
		return
	var dt: float = _compute_real_delta()
	var blend: float = clampf(14.0 * dt, 0.0, 1.0)
	if not sfx_enabled or _is_dead or not is_grounded:
		_roll_player.volume_db = lerpf(_roll_player.volume_db, SILENT_DB, blend)
		return
	if not _roll_player.playing:
		_roll_player.play()
	var t: float = clampf(speed_ratio, 0.0, 1.0)
	var target_db: float = lerpf(-17.0, -2.5, t) if t > 0.02 else SILENT_DB
	if is_turbo:
		target_db += 1.5
	if on_table or on_slide:
		target_db += 1.2
	var target_pitch: float = lerpf(0.82, 1.62, t)
	if on_table:
		target_pitch += 0.10
	elif on_slide:
		target_pitch -= 0.08
	_roll_player.volume_db = lerpf(_roll_player.volume_db, target_db, blend)
	_roll_player.pitch_scale = lerpf(_roll_player.pitch_scale, clampf(target_pitch, 0.7, 1.85), blend)


func update_turn_audio(drift_intensity: float, is_grounded: bool) -> void:
	if _drift_player == null or _drift_player.stream == null:
		return
	var blend: float = clampf(16.0 * get_process_delta_time(), 0.0, 1.0)
	if not sfx_enabled or _is_dead or not is_grounded:
		_drift_player.volume_db = lerpf(_drift_player.volume_db, SILENT_DB, blend)
		return
	if not _drift_player.playing:
		_drift_player.play()
	var d: float = clampf(drift_intensity, 0.0, 1.0)
	if d <= 0.05:
		_drift_player.volume_db = lerpf(_drift_player.volume_db, SILENT_DB, blend)
		return
	var target_db: float = lerpf(-24.0, -1.5, d)
	var target_pitch: float = lerpf(0.92, 1.30, d)
	_drift_player.volume_db = lerpf(_drift_player.volume_db, target_db, blend)
	_drift_player.pitch_scale = lerpf(_drift_player.pitch_scale, target_pitch, blend)


func update_grind_audio(is_grinding: bool, speed_ratio: float = 0.8) -> void:
	if _grind_player == null or _grind_player.stream == null:
		return
	var blend: float = clampf(18.0 * get_process_delta_time(), 0.0, 1.0)
	if not sfx_enabled or _is_dead or not is_grinding:
		_grind_player.volume_db = lerpf(_grind_player.volume_db, SILENT_DB, blend)
		return
	if not _grind_player.playing:
		_grind_player.play()
	var t: float = clampf(speed_ratio, 0.0, 1.0)
	var target_db: float = lerpf(-4.5, 2.5, t)
	var target_pitch: float = lerpf(0.95, 1.35, t)
	_grind_player.volume_db = lerpf(_grind_player.volume_db, target_db, blend)
	_grind_player.pitch_scale = lerpf(_grind_player.pitch_scale, target_pitch, blend)


func play_jump() -> void:
	_play_oneshot("chair_jump", 0.5, randf_range(0.94, 1.06), 0.08)


func play_land(impact_velocity: float) -> void:
	var norm: float = clampf((absf(impact_velocity) - 2.0) / 14.0, 0.0, 1.0)
	var vol_db: float = lerpf(-4.5, 2.5, norm)
	_play_oneshot("chair_land", vol_db, randf_range(0.92, 1.05), 0.08)
	if norm >= 0.85:
		_duck_bgm(3.0, 0.16)


func play_flip() -> void:
	_play_oneshot("chair_flip", 0.5, randf_range(0.95, 1.08), 0.10)


func play_coffee_pickup() -> void:
	var now_msec: int = Time.get_ticks_msec()
	if now_msec - _last_coffee_msec <= 1600:
		_coffee_streak = mini(_coffee_streak + 1, 7)
	else:
		_coffee_streak = 0
	_last_coffee_msec = now_msec
	var pitch: float = 1.0 + float(_coffee_streak) * 0.045 + randf_range(-0.015, 0.015)
	_play_oneshot("coffee_pickup", 0.5, pitch, 0.04)


func play_turbo_boost(tier: int = 1) -> void:
	var vol_db: float = 1.5 if tier >= 2 else -0.5
	var pitch: float = randf_range(1.04, 1.12) if tier >= 2 else randf_range(0.94, 1.03)
	_play_oneshot("turbo_boost", vol_db, pitch, 0.12)
	if tier >= 2:
		_duck_bgm(3.0, 0.18)


func play_rail_attach() -> void:
	_play_oneshot("desk_clatter", -1.0, randf_range(1.18, 1.28), 0.12)
	_play_oneshot("chair_land", -4.5, 1.25, 0.12)


func play_water_splash(heavy: bool = false) -> void:
	_play_oneshot("water_splash", 1.5 if heavy else -1.0, randf_range(0.92, 1.08), 0.18)


func play_checkpoint(pitch_scale: float = 1.0) -> void:
	_play_oneshot("checkpoint_chime", 1.0, pitch_scale * randf_range(0.98, 1.02), 0.15)


func play_victory() -> void:
	_duck_bgm(4.5, 0.45)
	_play_oneshot("checkpoint_chime", 2.0, 1.0, 0.10)
	_play_oneshot("turbo_boost", 0.5, 1.08, 0.10)


func play_desk_clatter(intensity: float = 1.0) -> void:
	var vol_db: float = lerpf(-6.5, 1.5, clampf(intensity, 0.0, 1.0))
	_play_oneshot("desk_clatter", vol_db, randf_range(0.90, 1.12), 0.16)


func play_glass_break() -> void:
	_duck_bgm(3.5, 0.25)
	_play_oneshot("glass_break", 2.0, randf_range(0.94, 1.06), 0.12)


func play_door_break() -> void:
	_duck_bgm(3.5, 0.22)
	_play_oneshot("door_break", 2.0, randf_range(0.94, 1.06), 0.16)


func play_meeting_disrupt() -> void:
	_play_oneshot("meeting_disrupt", 1.5, randf_range(0.95, 1.05), 1.40)


func play_stumble(hard_hit: bool = true) -> void:
	_duck_bgm(3.0, 0.20)
	_play_oneshot("chair_crash_dead", -1.5 if hard_hit else -5.5, randf_range(0.95, 1.10), 0.25)


func play_dead() -> void:
	_is_dead = true
	for p: AudioStreamPlayer in [_roll_player, _drift_player, _grind_player]:
		if p != null:
			p.stop()
			p.volume_db = SILENT_DB
	set_bgm_volume(-16.0, 0.35)
	_play_oneshot("chair_crash_dead", 2.5, randf_range(0.93, 1.05))


func set_tunnel_reverb(enabled: bool) -> void:
	if _sfx_bus_idx >= 0 and _reverb_effect_idx >= 0:
		AudioServer.set_bus_effect_enabled(_sfx_bus_idx, _reverb_effect_idx, enabled)


func _play_oneshot(stem: String, volume_db: float, pitch_scale: float, min_cooldown: float = 0.0) -> void:
	if not sfx_enabled:
		return
	if min_cooldown > 0.0:
		var now_sec: float = float(Time.get_ticks_msec()) * 0.001
		var last_sec: float = float(_cooldowns.get(stem, -100.0))
		if now_sec - last_sec < min_cooldown:
			return
		_cooldowns[stem] = now_sec
	var stream: AudioStream = _streams.get(stem, null) as AudioStream
	if stream == null:
		stream = _load_sfx_stream(stem, false)
		_streams[stem] = stream
	if stream == null or _oneshot_pool.is_empty():
		return
	var p: AudioStreamPlayer = _oneshot_pool[_oneshot_idx]
	_oneshot_idx = (_oneshot_idx + 1) % _oneshot_pool.size()
	p.stream = stream
	p.volume_db = volume_db
	p.pitch_scale = pitch_scale
	p.play()
