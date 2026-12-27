class_name NetworkClient
extends Node
## Connects to a game server and performs the protocol handshake.

## The handshake succeeded; the server accepted this client.
signal connected
## The attempt ended without a connection. Emitted at most once per attempt.
signal connection_failed(reason: String)
## An established connection was closed by the server or lost.
signal disconnected

enum State { OFFLINE, CONNECTING, ONLINE }

var state := State.OFFLINE

## Version announced to the server. Tests override it to provoke a rejection.
var protocol_version := Handshake.PROTOCOL_VERSION

var _api: SceneMultiplayer
var _peer: ENetMultiplayerPeer
var _timeout := Timer.new()
var _log: AppLog


func _init(app_log: AppLog) -> void:
	_log = app_log
	_timeout.one_shot = true
	_timeout.timeout.connect(_fail.bind("timed out"))
	add_child(_timeout)


## Starts connecting. The outcome is reported by [signal connected] or
## [signal connection_failed], unless an error is returned immediately.
func connect_to_server(host: String, port: int, timeout_seconds: int) -> Error:
	if state != State.OFFLINE:
		return ERR_ALREADY_IN_USE
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_client(host, port)
	if error != OK:
		return error
	_peer = peer
	state = State.CONNECTING
	_timeout.start(timeout_seconds)

	_api = SceneMultiplayer.new()
	# This node's timer covers the whole attempt, including the handshake.
	_api.auth_timeout = 0
	_api.auth_callback = _on_handshake_data
	_api.peer_authenticating.connect(_on_transport_connected)
	_api.connected_to_server.connect(_on_connected)
	_api.connection_failed.connect(_on_connection_lost)
	_api.server_disconnected.connect(_on_connection_lost)
	get_tree().set_multiplayer(_api, get_path())
	_api.multiplayer_peer = _peer
	_log.info("connecting to server", {"host": host, "port": port, "protocol": protocol_version})
	return OK


## Closes the connection or abandons the current attempt.
func disconnect_from_server() -> void:
	if state == State.OFFLINE:
		return
	_close()
	_log.info("disconnected from server")


func _on_transport_connected(server_id: int) -> void:
	_api.send_auth(server_id, Handshake.encode_hello(protocol_version))


func _on_handshake_data(server_id: int, data: PackedByteArray) -> void:
	if state != State.CONNECTING:
		return
	var reply := Handshake.decode_reply(data)
	if reply == null:
		_fail("the server sent an invalid handshake")
	elif reply.result == Handshake.Result.ACCEPTED:
		_api.complete_auth(server_id)
	elif reply.result == Handshake.Result.INCOMPATIBLE_VERSION:
		_fail(
			(
				"incompatible protocol version (client %d, server %d)"
				% [protocol_version, reply.server_version]
			)
		)
	else:
		_fail("the server rejected the handshake")


func _on_connected() -> void:
	_timeout.stop()
	state = State.ONLINE
	_log.info("connected to server", {"peer": _api.get_unique_id()})
	connected.emit()


func _on_connection_lost() -> void:
	if state == State.CONNECTING:
		_fail("the server refused or closed the connection")
	elif state == State.ONLINE:
		_close()
		_log.warning("connection to server lost")
		disconnected.emit()


func _fail(reason: String) -> void:
	_close()
	_log.error("connection failed", {"reason": reason})
	connection_failed.emit(reason)


# The multiplayer API stays installed because this can run inside its callbacks;
# the next attempt replaces it.
func _close() -> void:
	state = State.OFFLINE
	_timeout.stop()
	_peer.close()
