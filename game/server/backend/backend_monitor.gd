class_name BackendMonitor
extends Node
## Periodically checks whether the Go backend is ready to serve requests.
##
## Requests are asynchronous and never delay a simulation tick.

signal availability_changed(available: bool)

const READINESS_PATH := "/readyz"
const MAX_REQUEST_SECONDS := 5
const MAX_RESPONSE_BYTES := 16 * 1024

var is_available := false

var _url: String
var _has_checked := false
var _request := HTTPRequest.new()
var _timer := Timer.new()
var _log: AppLog


func _init(base_url: String, interval_seconds: int, app_log: AppLog) -> void:
	_url = base_url + READINESS_PATH
	_log = app_log
	_request.timeout = mini(interval_seconds, MAX_REQUEST_SECONDS)
	_request.body_size_limit = MAX_RESPONSE_BYTES
	_request.max_redirects = 0
	_request.request_completed.connect(_on_request_completed)
	add_child(_request)
	_timer.wait_time = interval_seconds
	_timer.timeout.connect(check)
	add_child(_timer)


func start() -> void:
	_timer.start()
	check()


func stop() -> void:
	_timer.stop()
	_request.cancel_request()


func check() -> void:
	if _request.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		return  # The previous check is still running.
	var error := _request.request(_url)
	if error != OK:
		_update(false, error_string(error))


func _on_request_completed(
	result: int, status_code: int, _headers: PackedStringArray, _body: PackedByteArray
) -> void:
	if result != HTTPRequest.RESULT_SUCCESS:
		_update(false, "request failed (HTTPRequest result %d)" % result)
	elif status_code != HTTPClient.RESPONSE_OK:
		_update(false, "HTTP status %d" % status_code)
	else:
		_update(true, "")


func _update(available: bool, reason: String) -> void:
	if _has_checked and available == is_available:
		return
	_has_checked = true
	is_available = available
	if available:
		_log.info("backend is ready", {"url": _url})
	else:
		_log.warning("backend is not ready", {"url": _url, "reason": reason})
	availability_changed.emit(available)
