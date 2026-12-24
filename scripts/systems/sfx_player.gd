extends Node

## One-shot sound effects, from assets/Emberfall_SFX (see its own README for
## the mixing notes this follows: pitch variation on common impacts,
## alternating enemy_hit_01/02, a single shared poison-puddle loop instead of
## one per hazard, and a pool instead of a single player so overlapping hits
## don't cut each other off).

const SFX_DIR := "res://assets/audio/sfx"
const POOL_SIZE := 12
const IMPACT_PITCH_RANGE := Vector2(0.94, 1.06)

var _pool: Array[AudioStreamPlayer] = []
var _next_pool_index := 0
var _stream_cache: Dictionary = {}
var _enemy_hit_toggle := 0
## The same impact again within this time is inaudible on top of the first
## (a swarm can land over 100 hits in one frame) but still costs a voice.
const REPEAT_GAP_MS := 40
var _last_played := {} # path -> msec

var _poison_loop_player: AudioStreamPlayer
var _poison_loop_refcount := 0

func _ready() -> void:
	for i in POOL_SIZE:
		var player := AudioStreamPlayer.new()
		player.bus = "SFX"
		add_child(player)
		_pool.append(player)
	_poison_loop_player = AudioStreamPlayer.new()
	_poison_loop_player.bus = "SFX"
	add_child(_poison_loop_player)
	var loop_stream := _load("abilities/poison_puddle_loop.ogg")
	if loop_stream is AudioStreamOggVorbis:
		loop_stream.loop = true
	_poison_loop_player.stream = loop_stream
	GameState.effects_enabled_changed.connect(_on_effects_enabled_changed)

func _load(rel_path: String) -> AudioStream:
	if not _stream_cache.has(rel_path):
		_stream_cache[rel_path] = load("%s/%s" % [SFX_DIR, rel_path])
	return _stream_cache[rel_path]

## Folders with the sounds a run can play.
const RUN_FOLDERS: Array[String] = ["abilities", "boss", "combat", "economy", "progression", "status"]

## Their paths, for the loading screen.
func run_paths() -> Array[String]:
	var paths: Array[String] = []
	for folder in RUN_FOLDERS:
		for file in ResourceLoader.list_directory("%s/%s" % [SFX_DIR, folder]):
			if file.get_extension().to_lower() in ["wav", "ogg"]:
				paths.append("%s/%s/%s" % [SFX_DIR, folder, file])
	return paths

## Keeps those sounds ready, so the first play of each doesn't read the disk.
func warm_run_sounds() -> void:
	for path in run_paths():
		_load(path.trim_prefix(SFX_DIR + "/"))

## `pitch_variation` follows the pack's own guidance: vary common impacts,
## but not one-off cues like fanfares or UI taps (pass false for those).
func play(rel_path: String, pitch_variation: bool = true, bus: String = "SFX") -> void:
	if not GameState.effects_enabled:
		return
	if pitch_variation and _is_repeat(rel_path):
		return
	var player := _pool[_next_pool_index]
	_next_pool_index = (_next_pool_index + 1) % _pool.size()
	player.bus = bus
	player.stream = _load(rel_path)
	player.pitch_scale = randf_range(IMPACT_PITCH_RANGE.x, IMPACT_PITCH_RANGE.y) if pitch_variation else 1.0
	player.play()

func _is_repeat(key: String) -> bool:
	var now := Time.get_ticks_msec()
	if now - int(_last_played.get(key, -REPEAT_GAP_MS)) < REPEAT_GAP_MS:
		return true
	_last_played[key] = now
	return false

func play_ui(rel_path: String) -> void:
	play(rel_path, false, "UI")

## Alternates enemy_hit_01/02 instead of picking either at random, per the
## pack's README.
func play_enemy_hit() -> void:
	if not GameState.effects_enabled or _is_repeat("enemy_hit"):
		return
	_enemy_hit_toggle = 1 - _enemy_hit_toggle
	play("combat/enemy_hit_%02d.wav" % (_enemy_hit_toggle + 1))

## One shared loop for however many poison puddles are alive at once, not one
## per puddle — callers must pair every start with a stop (poison_pool.gd
## calls this in _ready()/tree_exiting so it's always balanced).
func start_poison_loop() -> void:
	_poison_loop_refcount += 1
	if _poison_loop_refcount == 1 and GameState.effects_enabled:
		_poison_loop_player.play()

func stop_poison_loop() -> void:
	_poison_loop_refcount = maxi(0, _poison_loop_refcount - 1)
	if _poison_loop_refcount == 0:
		_poison_loop_player.stop()

func _on_effects_enabled_changed(enabled: bool) -> void:
	if not enabled:
		for player in _pool:
			player.stop()
		_poison_loop_player.stop()
	elif _poison_loop_refcount > 0:
		_poison_loop_player.play()
