extends Node
class_name EmberfallPerfMonitor

## Measures how smoothly a run plays, for the result screen's performance tab
## (testers copy it and send it). game_world owns one; it only counts frames of
## real play, so pauses, level-up cards and the app in background stay out.
## Nothing is sent or stored: the report lives in GameState.last_run_summary.

## Frame times are counted in buckets of this size, so a long run costs the
## same memory as a short one.
const BUCKET_MS := 0.5
const BUCKETS := 500 # 250 ms; anything slower goes in the last one
## A frame this long is felt as a stutter.
const HITCH_MS := 50.0
## Below 30 FPS.
const SLOW_MS := 33.4
const SAMPLE_INTERVAL := 0.5

var world: Node
## Live values for the HUD's FPS counter.
var live_fps := 0
var live_worst_ms := 0.0

var _buckets := PackedInt32Array()
var _frames := 0
var _total_ms := 0.0
var _worst_ms := 0.0
var _worst_at := 0
var _worst_enemies := 0
var _slow := 0
var _hitches := 0
var _peak_enemies := 0
var _script_ms := 0.0
var _script_peak_ms := 0.0
var _peak_draws := 0
var _peak_nodes := 0
var _peak_video := 0
var _script_frames := 0
var _script_from := 0
## One entry per minute of the run clock: [frames, ms, worst ms, most enemies].
var _minutes := {}
var _last_usec := 0
var _sample_ms := 0.0
var _sample_frames := 0
var _sample_worst := 0.0

func _init() -> void:
	_buckets.resize(BUCKETS)

func _enter_tree() -> void:
	get_tree().physics_frame.connect(_on_logic_start)
	get_tree().process_frame.connect(_on_logic_start)
	RenderingServer.frame_pre_draw.connect(_on_logic_end)

func _exit_tree() -> void:
	get_tree().physics_frame.disconnect(_on_logic_start)
	get_tree().process_frame.disconnect(_on_logic_start)
	RenderingServer.frame_pre_draw.disconnect(_on_logic_end)

## Game logic of one frame: from its first physics step (or its process step,
## when it has none) until drawing starts. Close to the whole frame means the
## processor is the limit; far below it, drawing is. The engine's own
## TIME_PROCESS is the worst of each second, so it can't be averaged.
func _on_logic_start() -> void:
	if _script_from == 0:
		_script_from = Time.get_ticks_usec()

func _on_logic_end() -> void:
	if _script_from > 0 and GameState.screen == "playing":
		var ms := (Time.get_ticks_usec() - _script_from) / 1000.0
		_script_ms += ms
		_script_peak_ms = maxf(_script_peak_ms, ms)
		_script_frames += 1
	_script_from = 0

func _process(_delta: float) -> void:
	# The real clock: `delta` is smoothed and slows down with hit stops.
	var now := Time.get_ticks_usec()
	var last := _last_usec
	_last_usec = now if GameState.screen == "playing" else 0
	if last > 0 and _last_usec > 0:
		add_frame((now - last) / 1000.0, world.enemies.size(), world.elapsed)

func add_frame(ms: float, enemies: int, elapsed: float) -> void:
	_buckets[clampi(int(ms / BUCKET_MS), 0, BUCKETS - 1)] += 1
	_frames += 1
	_total_ms += ms
	_peak_enemies = maxi(_peak_enemies, enemies)
	if ms > _worst_ms:
		_worst_ms = ms
		_worst_at = int(elapsed)
		_worst_enemies = enemies
	if ms > SLOW_MS:
		_slow += 1
	if ms > HITCH_MS:
		_hitches += 1
	var minute := int(elapsed / 60.0)
	if not _minutes.has(minute):
		_minutes[minute] = [0, 0.0, 0.0, 0]
	var entry: Array = _minutes[minute]
	entry[0] += 1
	entry[1] += ms
	entry[2] = maxf(entry[2], ms)
	entry[3] = maxi(entry[3], enemies)
	_sample_ms += ms
	_sample_frames += 1
	_sample_worst = maxf(_sample_worst, ms)
	if _sample_ms >= SAMPLE_INTERVAL * 1000.0:
		_sample()

## Engine counters, twice a second: reading them every frame would add cost.
func _sample() -> void:
	live_fps = int(round(_sample_frames * 1000.0 / _sample_ms))
	live_worst_ms = _sample_worst
	_sample_ms = 0.0
	_sample_frames = 0
	_sample_worst = 0.0
	_peak_draws = maxi(_peak_draws, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	_peak_nodes = maxi(_peak_nodes, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
	_peak_video = maxi(_peak_video, int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)))

## Average FPS of the slowest 1% of the frames.
func low_fps() -> float:
	var wanted := maxi(1, int(ceilf(_frames * 0.01)))
	var left := wanted
	var ms := 0.0
	for i in range(BUCKETS - 1, -1, -1):
		var taken := mini(left, _buckets[i])
		ms += taken * (i + 0.5) * BUCKET_MS
		left -= taken
		if left <= 0:
			break
	return wanted * 1000.0 / ms if ms > 0.0 else 0.0

## Plain data for GameState.last_run_summary; {} if nothing was measured.
func report() -> Dictionary:
	if _frames == 0:
		return {}
	var minutes: Array[Dictionary] = []
	var keys := _minutes.keys()
	keys.sort()
	for minute: int in keys:
		var entry: Array = _minutes[minute]
		minutes.append({"minute": minute, "fps": entry[0] * 1000.0 / maxf(0.001, entry[1]), "worst_ms": entry[2], "enemies": entry[3]})
	return {
		"fps": _frames * 1000.0 / maxf(0.001, _total_ms), "low_fps": low_fps(),
		"seconds": int(_total_ms / 1000.0), "frames": _frames,
		"worst_ms": _worst_ms, "worst_at": _worst_at, "worst_enemies": _worst_enemies,
		"slow_share": float(_slow) / _frames, "hitches": _hitches,
		"enemies": _peak_enemies, "capped": int(world.capped_spawns) if is_instance_valid(world) else 0,
		"script_ms": _script_ms / maxi(1, _script_frames), "script_peak_ms": _script_peak_ms,
		"draws": _peak_draws, "nodes": _peak_nodes, "video_mb": _peak_video / 1048576.0,
		"minutes": minutes, "device": _device(),
	}

## The phone, never the person: model, system, chips and screen.
func _device() -> Dictionary:
	var screen := DisplayServer.window_get_size()
	var combat := screen
	if is_instance_valid(world) and world.is_inside_tree() and world.get_viewport() is SubViewport:
		combat = (world.get_viewport() as SubViewport).size
	return {
		"model": OS.get_model_name(), "system": "%s %s" % [OS.get_name(), OS.get_version()],
		"cpu": OS.get_processor_name(), "cores": OS.get_processor_count(), "gpu": RenderingServer.get_video_adapter_name(),
		"screen": [screen.x, screen.y], "combat": [combat.x, combat.y],
		"hz": DisplayServer.screen_get_refresh_rate(), "max_fps": Engine.max_fps,
		"quality": GameState.graphics_quality, "calm": GameState.reduce_motion,
		"version": str(ProjectSettings.get_setting("application/config/version", "")), "debug": OS.is_debug_build(),
	}

const QUALITY_NAMES := ["Baja", "Media", "Alta"]

static func _clock(seconds: int) -> String:
	return "%d:%02d" % [seconds / 60, seconds % 60]

## The report as text to paste in a chat. Always in Spanish: the team reads it.
static func to_text(summary: Dictionary, stage: Dictionary) -> String:
	var data: Dictionary = summary.get("performance", {})
	if data.is_empty():
		return ""
	var device: Dictionary = data["device"]
	var builds := PackedStringArray()
	var evolved: Array = summary.get("evolved", [])
	var skills: Dictionary = summary.get("skills", {})
	for id: String in skills:
		builds.append("%s %s" % [id, "EVO" if evolved.has(id) else str(skills[id])])
	var lines := PackedStringArray([
		"EMBERFALL · RENDIMIENTO",
		"Versión %s (%s)" % [device["version"], "prueba" if device["debug"] else "final"],
		"Equipo: %s · %s" % [device["model"], device["system"]],
		"CPU: %s (%d núcleos)" % [device["cpu"], device["cores"]],
		"GPU: %s" % device["gpu"],
		"Pantalla: %d×%d a %d Hz · límite %d FPS" % [device["screen"][0], device["screen"][1], roundi(device["hz"]), device["max_fps"]],
		"Calidad: %s · combate a %d×%d%s" % [QUALITY_NAMES[device["quality"]], device["combat"][0], device["combat"][1], " · menos movimiento" if device["calm"] else ""],
		"",
		"Mapa: %s (%s, cap. %d)" % [str(stage.get("name", "?")), str(stage.get("type", "?")), int(stage.get("chapter", 0))],
		"%s · %s de partida · nivel %d · %d bajas" % ["Victoria" if summary.get("victory", false) else "Derrota", _clock(int(summary.get("time", 0))), int(summary.get("level", 1)), int(summary.get("kills", 0))],
		"Poderes: %s" % ", ".join(builds),
		"",
		"FPS promedio: %.1f" % data["fps"],
		"FPS del 1 %% más lento: %.1f" % data["low_fps"],
		"Cuadros bajo 30 FPS: %.1f %%" % (data["slow_share"] * 100.0),
		"Tirones (más de 50 ms): %d" % data["hitches"],
		"Peor cuadro: %d ms en %s con %d enemigos" % [roundi(data["worst_ms"]), _clock(data["worst_at"]), data["worst_enemies"]],
		"Lógica: %.1f ms (máx. %.1f)" % [data["script_ms"], data["script_peak_ms"]],
		"Enemigos a la vez: %d · frenados por el tope: %d" % [data["enemies"], data["capped"]],
		"Dibujos: %d · nodos: %d · video: %d MB" % [data["draws"], data["nodes"], roundi(data["video_mb"])],
		"Medido: %s" % _clock(data["seconds"]),
		"",
		"Min | FPS | peor ms | enemigos",
	])
	for entry: Dictionary in data["minutes"]:
		lines.append("%d | %d | %d | %d" % [entry["minute"], roundi(entry["fps"]), roundi(entry["worst_ms"]), entry["enemies"]])
	return "\n".join(lines)
