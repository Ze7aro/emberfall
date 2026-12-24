extends Node

## The clock behind energy, daily gifts, free offers, missions, dungeons and
## runes. It doesn't follow the phone's date, which the player can change:
##   - online, the time comes from the `Date` header of our own page (HTTPS);
##   - from there it advances with a counter the date doesn't affect. On
##     Android it counts since the phone was turned on, also with the app
##     closed;
##   - when that counter was lost (the phone restarted), the phone's date is
##     believed, but only up to CREDIT ahead in total until the next
##     connection.
## The time can still go back when the real one arrives. GameState doesn't
## forgive what was claimed ahead: it counts as already claimed.
##
## GameState saves snapshot() and calls restore() when it loads.

## Offline and behind the phone's date: daily rewards wait for a connection.
signal connection_needed

const TIME_URL := "https://ze7aro.github.io/emberfall-privacy/"
const DAY_SECONDS := 86400.0
const CREDIT := DAY_SECONDS
## The day changes at 06:00 UTC for everyone (3:00 in Argentina, midnight in
## Mexico), so moving the time zone gives nothing.
const DAY_STARTS_AT := 6.0 * 3600.0
const RETRY_MIN := 30.0
const RETRY_MAX := 600.0
const RECHECK := 6.0 * 3600.0
const RESUME_RECHECK := 3600.0
const MONTHS := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

## The phone's date, and a counter that never goes back (seconds). The tests
## replace them.
var wall := func() -> float: return Time.get_unix_time_from_system()
var ticks := func() -> float: return Time.get_ticks_usec() / 1000000.0
## Whether `ticks` keeps counting with the app closed.
var ticks_outlive_app := false

var _time := 0.0 # the time when `ticks` was _tick
var _tick := 0.0
var _credit := CREDIT
var _confirmed := false # online at least once since the app was opened
var _confirmed_tick := 0.0
var _told := false
var _asking := false
var _retry_wait := RETRY_MIN
var _request: HTTPRequest
var _timer: Timer

func _init() -> void:
	if OS.get_name() == "Android":
		var system_clock = JavaClassWrapper.wrap("android.os.SystemClock")
		var since_boot = system_clock.elapsedRealtime() if system_clock != null else null
		if since_boot is int and since_boot > 0:
			ticks = func() -> float: return system_clock.elapsedRealtime() / 1000.0
			ticks_outlive_app = true
	restore(null)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_request = HTTPRequest.new()
	_request.use_threads = true # the TLS handshake would be a hitch in combat
	_request.timeout = 15.0
	_request.max_redirects = 0
	_request.request_completed.connect(_on_response)
	add_child(_request)
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.timeout.connect(check_online)
	add_child(_timer)
	if DisplayServer.get_name() != "headless": # tests and exports
		check_online.call_deferred()

func _notification(what: int) -> void:
	if what != NOTIFICATION_APPLICATION_RESUMED or _request == null:
		return
	if not ticks_outlive_app:
		_catch_up() # it may have stopped while the phone slept
	if not _confirmed or ticks.call() - _confirmed_tick > RESUME_RECHECK:
		_retry_wait = RETRY_MIN
		check_online()

func now() -> float:
	return _time + maxf(0.0, ticks.call() - _tick)

## Number of the current day, the same for everyone.
func today() -> int:
	return int(floor((now() - DAY_STARTS_AT) / DAY_SECONDS))

func snapshot() -> Dictionary:
	return {"time": now(), "ticks": ticks.call() if ticks_outlive_app else -1.0, "credit": _credit}

## With nothing saved (first time) the phone's date is all there is.
func restore(data: Variant) -> void:
	_tick = ticks.call()
	_time = wall.call()
	_credit = CREDIT
	_confirmed = false
	if not data is Dictionary:
		return
	var saved := {}
	for key in ["time", "ticks", "credit"]:
		var value = data.get(key)
		if not (value is float or value is int) or not is_finite(value):
			return
		saved[key] = float(value)
	if saved["time"] <= 0.0:
		return
	_time = saved["time"]
	_credit = clampf(saved["credit"], 0.0, CREDIT)
	# A smaller counter means the phone restarted. A restart that can't be
	# noticed only leaves the time behind until the next connection.
	if ticks_outlive_app and saved["ticks"] >= 0.0 and _tick >= saved["ticks"]:
		_time += _tick - saved["ticks"]
	else:
		_catch_up()

## Believes the phone's date, spending credit.
func _catch_up() -> void:
	var step := clampf(wall.call() - now(), 0.0, _credit)
	_credit -= step
	_time += step

## The real time arrived.
func confirm(real_time: float) -> void:
	_time = real_time
	_tick = ticks.call()
	_credit = CREDIT
	_confirmed = true
	_confirmed_tick = _tick

func needs_connection() -> bool:
	return not _confirmed and wall.call() - now() > 3600.0

# --- Online ----------------------------------------------------------------------

func check_online() -> void:
	if _asking:
		return
	_asking = true
	_timer.stop()
	if _request.request(TIME_URL, [], HTTPClient.METHOD_HEAD) != OK:
		_asking = false
		_retry_later()

func _on_response(result: int, _code: int, headers: PackedStringArray, _body: PackedByteArray) -> void:
	_asking = false
	if result == HTTPRequest.RESULT_SUCCESS:
		for header in headers:
			if header.to_lower().begins_with("date:"):
				var real_time := parse_http_date(header.substr(5))
				if real_time > 0.0:
					confirm(real_time)
					_retry_wait = RETRY_MIN
					_timer.start(RECHECK)
					return
	_retry_later()

func _retry_later() -> void:
	_timer.start(_retry_wait)
	_retry_wait = minf(_retry_wait * 2.0, RETRY_MAX)
	if not _told and needs_connection():
		_told = true
		connection_needed.emit()

## "Thu, 24 Dec 2026 17:00:52 GMT" -> unix time, or 0.0.
static func parse_http_date(text: String) -> float:
	var parts := text.strip_edges().split(" ", false)
	if parts.size() != 6 or parts[5] != "GMT":
		return 0.0
	var clock := parts[4].split(":")
	var month := MONTHS.find(parts[2]) + 1
	if month == 0 or clock.size() != 3 or not parts[1].is_valid_int() or not parts[3].is_valid_int() or int(parts[3]) < 2026:
		return 0.0
	for piece in clock:
		if not piece.is_valid_int():
			return 0.0
	return float(Time.get_unix_time_from_datetime_string("%s-%02d-%02dT%s" % [parts[3], month, int(parts[1]), parts[4]]))
