extends GutTest

const FakeBackend := preload("res://tests/fixtures/fake_backend.gd")

const TIMEOUT_SECONDS := 3.0

var _backend: FakeBackend
var _monitor: BackendMonitor


func before_each() -> void:
	_backend = FakeBackend.new()
	add_child_autofree(_backend)
	var url := _backend.start()
	_monitor = BackendMonitor.new(url, 1, AppLog.new("test", AppLog.Level.ERROR))
	add_child_autofree(_monitor)
	watch_signals(_monitor)


func after_each() -> void:
	_monitor.stop()
	_backend.stop()


func test_ready_backend_is_available() -> void:
	_monitor.start()
	assert_true(await wait_for_signal(_monitor.availability_changed, TIMEOUT_SECONDS))
	assert_true(_monitor.is_available)
	assert_eq(_backend.request_lines[0], "GET /readyz HTTP/1.1")


func test_changes_are_detected_and_reported_once() -> void:
	_backend.status_code = 503
	_monitor.start()
	assert_true(await wait_for_signal(_monitor.availability_changed, TIMEOUT_SECONDS))
	assert_false(_monitor.is_available)

	_backend.status_code = 200
	assert_true(await wait_for_signal(_monitor.availability_changed, TIMEOUT_SECONDS))
	assert_true(_monitor.is_available)
	assert_signal_emit_count(_monitor, "availability_changed", 2)


func test_unreachable_backend_is_unavailable() -> void:
	_backend.stop()
	_monitor.start()
	assert_true(await wait_for_signal(_monitor.availability_changed, TIMEOUT_SECONDS))
	assert_false(_monitor.is_available)
