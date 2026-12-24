extends Node

## Cloud copy of the player's progress in their own Google account (Play Games
## saved games). GameState owns the data; this node decides when to copy it,
## when to bring it back and when the player must choose.
##
## Every copy carries a random id, and GameState.cloud_state remembers the ids
## this phone wrote or took. That is how a sync tells what it finds:
##   - no copy                     -> upload
##   - a copy with a known id      -> ours: upload if there is newer progress
##   - unknown id, nothing to lose -> take it (new install, or nothing played
##                                    here since our last confirmed copy)
##   - unknown id otherwise        -> CHOICE: the player picks (MainLayout)
##
## The plugin says "saved" before Google finished writing and stays silent on
## some errors, so a copy only counts as confirmed when a later read finds it,
## and every read has a time limit.
##
## Backends: the Android plugin (only present in builds exported with a game
## id), a simulated one in debug builds, or none.

signal status_changed
signal choice_needed
## The phone's progress was replaced: every screen must be rebuilt.
signal profile_replaced
signal notice(message: String)

enum Status { UNAVAILABLE, SIGNED_OUT, SYNCING, READY, CHOICE, ERROR, OUTDATED }

const PLUGIN := "GodotPlayGameServices"
const FILE_NAME := "emberfall"
const FORMAT := 1
const TIMEOUT := 25.0
const SYNC_INTERVAL := 300.0
const CONFIRM_DELAY := 20.0
const KNOWN_IDS := 10
const MAX_SIZE := 8 * 1024 * 1024

var status: int = Status.UNAVAILABLE
var simulated := false
## False while a run is loading or going on (set by MainLayout).
var can_sync := Callable()

var _plugin: Object
var _signed_in := false
var _asked_by_player := false
var _busy := false
var _serial := 0
var _use_timers := true
var _choice := {}
var _offered_id := ""

func _ready() -> void:
	Monetization.purchase_finished.connect(func(_id, success, _message): if success: sync())
	GameState.screen_changed.connect(_on_screen_changed)
	var timer := Timer.new()
	timer.wait_time = SYNC_INTERVAL
	timer.autostart = true
	timer.timeout.connect(sync)
	add_child(timer)
	if Engine.has_singleton(PLUGIN):
		var plugin := Engine.get_singleton(PLUGIN)
		plugin.call("initialize")
		use_backend(plugin)
	elif OS.is_debug_build() and OS.get_name() != "Android":
		simulated = true
		use_backend(SimulatedCloud.new())

## `plugin` has the Android plugin's methods and signals.
func use_backend(plugin: Object) -> void:
	_plugin = plugin
	plugin.connect("userAuthenticated", _on_authenticated, CONNECT_DEFERRED)
	plugin.connect("gameLoaded", _on_loaded, CONNECT_DEFERRED)
	plugin.connect("gameSaved", _on_saved, CONNECT_DEFERRED)
	plugin.connect("conflictEmitted", func(_json): _fail(), CONNECT_DEFERRED)
	_set_status(Status.SIGNED_OUT)
	plugin.call("isAuthenticated")

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED:
		sync()

func _on_screen_changed(screen: String) -> void:
	if screen in ["menu", "victory", "defeat"]:
		# After the run's own rewards and save.
		sync.call_deferred()

# --- For the screens ---------------------------------------------------------------

func is_available() -> bool:
	return status != Status.UNAVAILABLE

func sign_in() -> void:
	if _plugin != null and not _signed_in:
		_asked_by_player = true
		_plugin.call("signIn")

## When the last copy known to be in the cloud was made (0 for never).
func last_copy_at() -> float:
	return float(GameState.cloud_state.get("confirmed_at", 0.0))

## The copy waiting for the player's choice ({} for none).
func choice_summary() -> Dictionary:
	return _choice.get("summary", {})

## "2026-12-24 18:30" in the phone's time zone.
static func local_date(unix_time: float) -> String:
	var bias := int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	return Time.get_datetime_string_from_unix_time(int(unix_time) + bias, true).left(16)

func choice_saved_at() -> float:
	return float(_choice.get("saved_at", 0.0))

## Keeps this phone's progress and replaces the copy. Purchases made on the
## other phone are delivered here.
func choose_phone() -> void:
	if _choice.is_empty() or _busy or not _may_sync():
		return
	var cloud := _choice
	_choice = {}
	GameState.absorb_purchases(cloud["profile"].get("purchase_log"))
	# Known from now on: if this upload is lost, the next sync repeats it.
	_remember(str(cloud["id"]))
	if _upload():
		notice.emit("La nube ahora guarda la partida de este teléfono.")

func choose_cloud() -> void:
	if _choice.is_empty() or _busy or not _may_sync():
		return
	var cloud := _choice
	_choice = {}
	_adopt(cloud)

# --- Sync ----------------------------------------------------------------------------

func _may_sync() -> bool:
	if can_sync.is_valid():
		return can_sync.call()
	return not GameState.screen in ["playing", "paused", "level_up"]

func sync() -> void:
	if _plugin == null or not _signed_in or _busy or not _may_sync():
		return
	_busy = true
	_serial += 1
	_set_status(Status.SYNCING)
	if _use_timers:
		var serial := _serial
		get_tree().create_timer(TIMEOUT).timeout.connect(func(): if _busy and serial == _serial: _fail())
	_plugin.call("loadGame", FILE_NAME, false)

func _on_authenticated(ok: bool) -> void:
	_signed_in = ok
	if ok:
		sync()
	else:
		_set_status(Status.SIGNED_OUT)
		if _asked_by_player:
			notice.emit("No se pudo conectar con Google Play Juegos.")
	_asked_by_player = false

func _fail() -> void:
	_busy = false
	_set_status(Status.ERROR)

func _on_saved(ok: bool, _name: String, _description: String) -> void:
	if not ok:
		_fail()

func _on_loaded(json: String) -> void:
	if not _busy:
		return # an answer that came after its time limit
	_busy = false
	if not _may_sync():
		_set_status(Status.READY)
		return
	var cloud := decode(json)
	_choice = {}
	match str(cloud["kind"]):
		"broken":
			_fail()
		"newer":
			_set_status(Status.OUTDATED)
		"none":
			if GameState.is_fresh_profile():
				_set_status(Status.READY)
			else:
				_upload()
		_:
			_compare(cloud)

func _compare(cloud: Dictionary) -> void:
	var state: Dictionary = GameState.cloud_state
	var ids: Array = state.get("ids", [])
	var id := str(cloud["id"])
	var changed: bool = GameState.progress_fingerprint() != str(state.get("fingerprint", ""))
	if id in ids:
		if id != ids.back() or changed:
			_upload()
			return
		if not cloud["pending"] and str(state.get("confirmed", "")) != id:
			state["confirmed"] = id
			state["confirmed_at"] = cloud["saved_at"]
			GameState.save()
		_set_status(Status.READY)
		return
	var ours_is_safe: bool = not changed and not ids.is_empty() and str(state.get("confirmed", "")) == str(ids.back())
	if GameState.is_fresh_profile() or ours_is_safe:
		_adopt(cloud)
		return
	_choice = cloud
	_set_status(Status.CHOICE)
	if _offered_id != id: # asked once; later from Configuración
		_offered_id = id
		choice_needed.emit()

func _remember(id: String) -> void:
	var ids: Array = GameState.cloud_state.get("ids", [])
	ids.erase(id)
	ids.append(id)
	GameState.cloud_state["ids"] = ids.slice(-KNOWN_IDS)

func _upload() -> bool:
	var id := Crypto.new().generate_random_bytes(12).hex_encode()
	var bytes := encode(id)
	_remember(id)
	GameState.cloud_state["fingerprint"] = GameState.progress_fingerprint()
	# The phone must know the id before the cloud has it, or it would take its
	# own copy for someone else's.
	if not GameState.save():
		_fail()
		return false
	_set_status(Status.READY)
	_plugin.call("saveGame", FILE_NAME, "Emberfall", bytes, 0, GameState.level * 100 + GameState.highest_stage_cleared)
	if _use_timers:
		get_tree().create_timer(CONFIRM_DELAY).timeout.connect(sync)
	return true

func _adopt(cloud: Dictionary) -> void:
	var state := {"ids": [cloud["id"]], "confirmed": cloud["id"], "confirmed_at": cloud["saved_at"]}
	if not GameState.adopt_cloud_profile(cloud["profile"], state):
		_fail()
		notice.emit("No se pudo guardar la partida de la nube en el teléfono.")
		return
	_set_status(Status.READY)
	profile_replaced.emit()
	notice.emit("Progreso recuperado de la nube.")

func _set_status(value: int) -> void:
	status = value
	status_changed.emit()

# --- Format ----------------------------------------------------------------------------

## JSON, gzip and base64: the plugin hands bytes back as a list of signed
## numbers, so plain ASCII is the safe way through.
func encode(id: String) -> PackedByteArray:
	var envelope := {
		"format": FORMAT, "id": id, "saved_at": Time.get_unix_time_from_system(),
		"summary": GameState.progress_summary(), "profile": GameState.cloud_profile(),
	}
	var packed := JSON.stringify(envelope).to_utf8_buffer().compress(FileAccess.COMPRESSION_GZIP)
	return Marshalls.raw_to_base64(packed).to_ascii_buffer()

## {"kind": "none" | "broken" | "newer" | "ok", id, saved_at, pending, summary, profile}
func decode(json: String) -> Dictionary:
	var snapshot = JSON.parse_string(json)
	if snapshot == null:
		return {"kind": "none" if json.strip_edges() == "null" else "broken"}
	if not snapshot is Dictionary:
		return {"kind": "broken"}
	var content = snapshot.get("content")
	if not content is Array:
		return {"kind": "broken"}
	if content.is_empty():
		return {"kind": "none"} # opened once but never written
	var bytes := PackedByteArray()
	for value in content:
		if not (value is float or value is int) or value < 32 or value > 126:
			return {"kind": "broken"}
		bytes.append(int(value))
	var packed := Marshalls.base64_to_raw(bytes.get_string_from_ascii())
	# 0x1f 0x8b: checked first because decompressing anything else logs errors.
	if packed.size() < 18 or packed[0] != 0x1f or packed[1] != 0x8b:
		return {"kind": "broken"}
	var envelope = JSON.parse_string(packed.decompress_dynamic(MAX_SIZE, FileAccess.COMPRESSION_GZIP).get_string_from_utf8())
	if not envelope is Dictionary or not envelope.get("profile") is Dictionary or not envelope.get("id") is String:
		return {"kind": "broken"}
	var profile: Dictionary = envelope["profile"]
	var version = profile.get("save_version")
	var format = envelope.get("format")
	if not (version is float or version is int) or not (format is float or format is int):
		return {"kind": "broken"}
	if version > GameState.SAVE_FORMAT_VERSION or format > FORMAT:
		return {"kind": "newer"}
	var metadata = snapshot.get("metadata")
	var saved_at = envelope.get("saved_at")
	return {
		"kind": "ok", "id": envelope["id"], "profile": profile,
		"saved_at": float(saved_at) if saved_at is float or saved_at is int else 0.0,
		"summary": envelope["summary"] if envelope.get("summary") is Dictionary else {},
		"pending": metadata is Dictionary and metadata.get("hasChangePending") == true,
	}

## Desktop stand-in with the plugin's methods and signals: the "cloud" is a
## file, or only memory with an empty path. Starts signed out.
class SimulatedCloud extends RefCounted:
	signal userAuthenticated(ok: bool)
	signal gameLoaded(json: String)
	signal gameSaved(ok: bool, name: String, description: String)
	signal conflictEmitted(json: String)

	var path := "user://nube_simulada.txt"
	var content := PackedByteArray()
	var signed_in := false
	var pending := false

	func _init(file := "user://nube_simulada.txt") -> void:
		path = file
		if path != "" and FileAccess.file_exists(path):
			content = FileAccess.get_file_as_bytes(path)

	func isAuthenticated() -> void:
		userAuthenticated.emit(signed_in)

	func signIn() -> void:
		signed_in = true
		userAuthenticated.emit(true)

	func loadGame(_name: String, _create: bool) -> void:
		if content.is_empty():
			gameLoaded.emit("null")
		else:
			gameLoaded.emit(JSON.stringify({"content": Array(content), "metadata": {"hasChangePending": pending}}))

	func saveGame(name: String, description: String, data: PackedByteArray, _played: int, _progress: int) -> void:
		content = data
		if path != "":
			var file := FileAccess.open(path, FileAccess.WRITE)
			if file != null:
				file.store_buffer(data)
		gameSaved.emit(true, name, description)
