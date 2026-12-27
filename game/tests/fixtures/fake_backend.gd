extends Node
## Minimal HTTP server that answers every request with a fixed status code.

var status_code := 200
var request_lines: PackedStringArray = []

var _server := TCPServer.new()
var _connections: Array[StreamPeerTCP] = []


## Listens on a free local port and returns the base URL.
func start() -> String:
	_server.listen(0, "127.0.0.1")
	return "http://127.0.0.1:%d" % _server.get_local_port()


func stop() -> void:
	_server.stop()


func _process(_delta: float) -> void:
	if _server.is_connection_available():
		_connections.append(_server.take_connection())
	for connection: StreamPeerTCP in _connections.duplicate():
		connection.poll()
		var size := connection.get_available_bytes()
		if size > 0:
			request_lines.append(connection.get_utf8_string(size).get_slice("\r\n", 0))
			var response := "HTTP/1.1 %d Test\r\nContent-Length: 0\r\nConnection: close\r\n\r\n"
			connection.put_data((response % status_code).to_ascii_buffer())
			connection.disconnect_from_host()
			_connections.erase(connection)
